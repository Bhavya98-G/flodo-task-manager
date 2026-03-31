import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/task.dart';
import '../providers/task_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

/// Full-screen task form for creating and editing tasks.
/// Restores draft data if creating a new task.
class TaskFormScreen extends StatefulWidget {
  final Task? existingTask;

  const TaskFormScreen({super.key, this.existingTask});

  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;

  String _status = 'Todo';
  String _priority = 'Medium';
  int? _blockedById;
  bool _isEditing = false;

  late AnimationController _animController;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _isEditing = widget.existingTask != null;

    _titleController = TextEditingController(
      text: widget.existingTask?.title ?? '',
    );
    _descriptionController = TextEditingController(
      text: widget.existingTask?.description ?? '',
    );

    if (_isEditing) {
      _status = widget.existingTask!.status;
      _priority = widget.existingTask!.priority;
      _blockedById = widget.existingTask!.blockedById;
    }

    _animController = AnimationController(
      duration: const Duration(milliseconds: 350),
      vsync: this,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.05),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    ));
    _animController.forward();

    // Load draft for new tasks
    if (!_isEditing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadDraft();
      });
    }
  }

  void _loadDraft() {
    final provider = context.read<TaskProvider>();
    final draft = provider.currentDraft;
    if (!draft.isEmpty) {
      setState(() {
        _titleController.text = draft.title;
        _descriptionController.text = draft.description;
        _priority = draft.priority;
        _blockedById = draft.blockedById;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.restore_rounded, color: FlodoTheme.accent),
              const SizedBox(width: 8),
              const Text('Draft restored'),
            ],
          ),
          backgroundColor: FlodoTheme.surface,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _saveDraft() {
    if (!_isEditing) {
      final provider = context.read<TaskProvider>();
      provider.updateDraft(DraftData(
        title: _titleController.text,
        description: _descriptionController.text,
        priority: _priority,
        blockedById: _blockedById,
      ));
    }
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    final provider = context.read<TaskProvider>();

    if (_isEditing) {
      final updates = <String, dynamic>{
        'title': _titleController.text.trim(),
        'description': _descriptionController.text.trim(),
        'status': _status,
        'priority': _priority,
        'blocked_by_id': _blockedById,
      };
      final success =
          await provider.updateTask(widget.existingTask!.id!, updates);
      if (success && mounted) {
        Navigator.of(context).pop(true);
      }
    } else {
      final task = Task(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        status: _status,
        priority: _priority,
        blockedById: _blockedById,
      );
      final success = await provider.createTask(task);
      if (success && mounted) {
        Navigator.of(context).pop(true);
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TaskProvider>();
    final availableTasks = provider.tasks
        .where((t) => t.id != widget.existingTask?.id)
        .toList();

    return Scaffold(
      backgroundColor: FlodoTheme.background,
      body: SafeArea(
        child: SlideTransition(
          position: _slideAnimation,
          child: FadeTransition(
            opacity: _animController,
            child: Column(
              children: [
                // ─── App Bar ───
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_rounded),
                        onPressed: () {
                          _saveDraft();
                          Navigator.of(context).pop();
                        },
                        style: IconButton.styleFrom(
                          backgroundColor: FlodoTheme.surface,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Text(
                        _isEditing ? 'Edit Task' : 'New Task',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: FlodoTheme.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      if (!_isEditing)
                        TextButton.icon(
                          onPressed: () {
                            final provider = context.read<TaskProvider>();
                            provider.clearDraft();
                            setState(() {
                              _titleController.clear();
                              _descriptionController.clear();
                              _priority = 'Medium';
                              _blockedById = null;
                            });
                          },
                          icon: const Icon(Icons.clear_all_rounded, size: 18),
                          label: const Text('Clear Draft'),
                          style: TextButton.styleFrom(
                            foregroundColor: FlodoTheme.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                // ─── Form Body ───
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Title
                          _buildSectionLabel('Title *'),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _titleController,
                            onChanged: (_) => _saveDraft(),
                            decoration: const InputDecoration(
                              hintText: 'Enter task title...',
                              prefixIcon:
                                  Icon(Icons.title_rounded, size: 20),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Title is required';
                              }
                              return null;
                            },
                            style: const TextStyle(
                              color: FlodoTheme.textPrimary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Description
                          _buildSectionLabel('Description'),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _descriptionController,
                            onChanged: (_) => _saveDraft(),
                            maxLines: 4,
                            decoration: const InputDecoration(
                              hintText: 'Describe your task...',
                              prefixIcon: Padding(
                                padding: EdgeInsets.only(bottom: 60),
                                child: Icon(Icons.description_rounded,
                                    size: 20),
                              ),
                            ),
                            style: const TextStyle(
                              color: FlodoTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Status & Priority Row
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    _buildSectionLabel('Status'),
                                    const SizedBox(height: 8),
                                    _buildDropdown<String>(
                                      value: _status,
                                      items: ['Todo', 'In Progress', 'Done'],
                                      onChanged: (val) {
                                        setState(() => _status = val!);
                                      },
                                      itemBuilder: (item) => Row(
                                        children: [
                                          Icon(
                                            FlodoTheme.statusIcon(item),
                                            size: 16,
                                            color:
                                                FlodoTheme.statusColor(item),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(item),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    _buildSectionLabel('Priority'),
                                    const SizedBox(height: 8),
                                    _buildDropdown<String>(
                                      value: _priority,
                                      items: ['Low', 'Medium', 'High'],
                                      onChanged: (val) {
                                        setState(() {
                                          _priority = val!;
                                          _saveDraft();
                                        });
                                      },
                                      itemBuilder: (item) => Row(
                                        children: [
                                          Icon(
                                            FlodoTheme.priorityIcon(item),
                                            size: 16,
                                            color:
                                                FlodoTheme.priorityColor(item),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(item),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),

                          // Blocked By
                          _buildSectionLabel('Blocked By'),
                          const SizedBox(height: 4),
                          Text(
                            'Select a task that must complete before this one',
                            style: TextStyle(
                              fontSize: 12,
                              color: FlodoTheme.textMuted,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _buildDropdown<int?>(
                            value: _blockedById,
                            items: [
                              null,
                              ...availableTasks.map((t) => t.id),
                            ],
                            onChanged: (val) {
                              setState(() {
                                _blockedById = val;
                                _saveDraft();
                              });
                            },
                            itemBuilder: (item) {
                              if (item == null) {
                                return const Row(
                                  children: [
                                    Icon(Icons.block_rounded,
                                        size: 16,
                                        color: FlodoTheme.textMuted),
                                    SizedBox(width: 8),
                                    Text('None'),
                                  ],
                                );
                              }
                              final task = availableTasks
                                  .firstWhere((t) => t.id == item);
                              return Row(
                                children: [
                                  Icon(
                                    FlodoTheme.statusIcon(task.status),
                                    size: 16,
                                    color:
                                        FlodoTheme.statusColor(task.status),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '#${task.id} ${task.title}',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 40),

                          // Error message
                          if (provider.errorMessage != null) ...[
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: FlodoTheme.error.withOpacity(0.1),
                                borderRadius: FlodoTheme.borderRadiusMd,
                                border: Border.all(
                                  color: FlodoTheme.error.withOpacity(0.3),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.error_outlined,
                                      color: FlodoTheme.error, size: 20),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      provider.errorMessage!,
                                      style: const TextStyle(
                                        color: FlodoTheme.error,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],

                          // Save Button
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: ElevatedButton(
                              onPressed:
                                  provider.isSaving ? null : _handleSave,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: provider.isSaving
                                    ? FlodoTheme.primaryDark
                                    : FlodoTheme.primary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: FlodoTheme.borderRadiusMd,
                                ),
                              ),
                              child: provider.isSaving
                                  ? Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor:
                                                AlwaysStoppedAnimation(
                                              Colors.white.withOpacity(0.7),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        const Text(
                                          'Saving...',
                                          style: TextStyle(
                                            color: Colors.white70,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    )
                                  : Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          _isEditing
                                              ? Icons.save_rounded
                                              : Icons.add_rounded,
                                          size: 20,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          _isEditing
                                              ? 'Update Task'
                                              : 'Create Task',
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: FlodoTheme.textSecondary,
        letterSpacing: 0.5,
      ),
    );
  }

  Widget _buildDropdown<T>({
    required T value,
    required List<T> items,
    required void Function(T?) onChanged,
    required Widget Function(T) itemBuilder,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: FlodoTheme.surfaceLight,
        borderRadius: FlodoTheme.borderRadiusMd,
        border: Border.all(
          color: FlodoTheme.textMuted.withOpacity(0.2),
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          dropdownColor: FlodoTheme.surface,
          borderRadius: FlodoTheme.borderRadiusMd,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          icon: const Icon(Icons.expand_more_rounded,
              color: FlodoTheme.textSecondary),
          items: items.map((item) {
            return DropdownMenuItem<T>(
              value: item,
              child: itemBuilder(item),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}
