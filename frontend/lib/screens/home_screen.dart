import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/task.dart';
import '../providers/task_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/task_card.dart';
import 'task_form_screen.dart';

/// Main dashboard screen with task list, search, and stats.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  String _filterStatus = 'All';
  late AnimationController _fabAnimController;

  @override
  void initState() {
    super.initState();
    _fabAnimController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TaskProvider>().fetchTasks();
      _fabAnimController.forward();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _fabAnimController.dispose();
    super.dispose();
  }

  List<Task> _getFilteredTasks(TaskProvider provider) {
    List<Task> tasks = provider.filteredTasks;
    if (_filterStatus != 'All') {
      tasks = tasks.where((t) => t.status == _filterStatus).toList();
    }
    return tasks;
  }

  void _navigateToForm({Task? task}) async {
    final result = await Navigator.of(context).push<bool>(
      PageRouteBuilder(
        pageBuilder: (_, animation, __) =>
            TaskFormScreen(existingTask: task),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.03, 0),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
              )),
              child: child,
            ),
          );
        },
        transitionDuration: const Duration(milliseconds: 300),
      ),
    );
    if (result == true) {
      if (mounted) {
        context.read<TaskProvider>().fetchTasks();
      }
    }
  }

  void _confirmDelete(Task task) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: FlodoTheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: FlodoTheme.borderRadiusLg,
        ),
        title: const Text('Delete Task'),
        content: Text(
          'Are you sure you want to delete "${task.title}"?\nThis action cannot be undone.',
          style: const TextStyle(color: FlodoTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await context.read<TaskProvider>().deleteTask(task.id!);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: FlodoTheme.error,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TaskProvider>();
    final filteredTasks = _getFilteredTasks(provider);
    final counts = provider.statusCounts;
    final screenWidth = MediaQuery.of(context).size.width;
    final isWide = screenWidth > 800;

    return Scaffold(
      backgroundColor: FlodoTheme.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => provider.fetchTasks(),
          color: FlodoTheme.primary,
          backgroundColor: FlodoTheme.surface,
          child: CustomScrollView(
            slivers: [
              // ─── Header ───
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: isWide ? 40 : 20,
                    vertical: 20,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Logo & Title Row
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              gradient: FlodoTheme.primaryGradient,
                              borderRadius: FlodoTheme.borderRadiusMd,
                              boxShadow: [
                                BoxShadow(
                                  color: FlodoTheme.primary.withOpacity(0.4),
                                  blurRadius: 16,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.task_alt_rounded,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ShaderMask(
                                shaderCallback: (bounds) =>
                                    FlodoTheme.primaryGradient
                                        .createShader(bounds),
                                child: const Text(
                                  'Flodo',
                                  style: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    letterSpacing: -1,
                                  ),
                                ),
                              ),
                              const Text(
                                'Task Manager',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: FlodoTheme.textMuted,
                                  fontWeight: FontWeight.w500,
                                  letterSpacing: 1,
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          // Task count
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: FlodoTheme.surface,
                              borderRadius: FlodoTheme.borderRadiusXl,
                              border: Border.all(
                                color: FlodoTheme.textMuted.withOpacity(0.2),
                              ),
                            ),
                            child: Text(
                              '${provider.tasks.length} tasks',
                              style: const TextStyle(
                                color: FlodoTheme.textSecondary,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // ─── Stats Row ───
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            StatCounter(
                              label: 'Todo',
                              value: counts['Todo'] ?? 0,
                              color: FlodoTheme.todoColor,
                              icon: Icons.radio_button_unchecked_rounded,
                            ),
                            const SizedBox(width: 10),
                            StatCounter(
                              label: 'Active',
                              value: counts['In Progress'] ?? 0,
                              color: FlodoTheme.inProgressColor,
                              icon: Icons.autorenew_rounded,
                            ),
                            const SizedBox(width: 10),
                            StatCounter(
                              label: 'Done',
                              value: counts['Done'] ?? 0,
                              color: FlodoTheme.doneColor,
                              icon: Icons.check_circle_rounded,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // ─── Search Bar ───
                      Container(
                        decoration: BoxDecoration(
                          color: FlodoTheme.surface,
                          borderRadius: FlodoTheme.borderRadiusLg,
                          border: Border.all(
                            color: FlodoTheme.textMuted.withOpacity(0.15),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: TextField(
                          controller: _searchController,
                          onChanged: (value) {
                            provider.setSearchQuery(value);
                          },
                          style:
                              const TextStyle(color: FlodoTheme.textPrimary),
                          decoration: InputDecoration(
                            hintText: 'Search tasks...',
                            prefixIcon: const Icon(Icons.search_rounded,
                                color: FlodoTheme.textMuted),
                            suffixIcon: _searchController.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear_rounded,
                                        color: FlodoTheme.textMuted),
                                    onPressed: () {
                                      _searchController.clear();
                                      provider.clearSearch();
                                    },
                                  )
                                : null,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            fillColor: Colors.transparent,
                            filled: true,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // ─── Filter Chips ───
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _FilterChip(
                              label: 'All',
                              isSelected: _filterStatus == 'All',
                              onTap: () =>
                                  setState(() => _filterStatus = 'All'),
                            ),
                            const SizedBox(width: 8),
                            _FilterChip(
                              label: 'Todo',
                              isSelected: _filterStatus == 'Todo',
                              color: FlodoTheme.todoColor,
                              onTap: () =>
                                  setState(() => _filterStatus = 'Todo'),
                            ),
                            const SizedBox(width: 8),
                            _FilterChip(
                              label: 'In Progress',
                              isSelected: _filterStatus == 'In Progress',
                              color: FlodoTheme.inProgressColor,
                              onTap: () => setState(
                                  () => _filterStatus = 'In Progress'),
                            ),
                            const SizedBox(width: 8),
                            _FilterChip(
                              label: 'Done',
                              isSelected: _filterStatus == 'Done',
                              color: FlodoTheme.doneColor,
                              onTap: () =>
                                  setState(() => _filterStatus = 'Done'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ─── Task List ───
              if (provider.isLoading && provider.tasks.isEmpty)
                const SliverFillRemaining(
                  child: FlodoLoader(message: 'Loading tasks...'),
                )
              else if (provider.errorMessage != null &&
                  provider.tasks.isEmpty)
                SliverFillRemaining(
                  child: EmptyState(
                    icon: Icons.error_outline_rounded,
                    title: 'Something went wrong',
                    subtitle: provider.errorMessage!,
                    action: ElevatedButton.icon(
                      onPressed: () => provider.fetchTasks(),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Retry'),
                    ),
                  ),
                )
              else if (filteredTasks.isEmpty)
                SliverFillRemaining(
                  child: EmptyState(
                    icon: _filterStatus == 'All'
                        ? Icons.inbox_rounded
                        : Icons.filter_list_off_rounded,
                    title: _filterStatus == 'All'
                        ? 'No tasks yet'
                        : 'No $_filterStatus tasks',
                    subtitle: _filterStatus == 'All'
                        ? 'Create your first task to get started!'
                        : 'Try changing the filter to see tasks',
                    action: _filterStatus == 'All'
                        ? ElevatedButton.icon(
                            onPressed: () => _navigateToForm(),
                            icon: const Icon(Icons.add_rounded),
                            label: const Text('Create Task'),
                          )
                        : null,
                  ),
                )
              else
                SliverPadding(
                  padding: EdgeInsets.symmetric(
                    horizontal: isWide ? 40 : 20,
                  ),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final task = filteredTasks[index];
                        return TaskCard(
                          task: task,
                          onTap: () => _navigateToForm(task: task),
                          onEdit: () => _navigateToForm(task: task),
                          onDelete: () => _confirmDelete(task),
                        );
                      },
                      childCount: filteredTasks.length,
                    ),
                  ),
                ),

              // Bottom padding
              const SliverToBoxAdapter(
                child: SizedBox(height: 80),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: ScaleTransition(
        scale: CurvedAnimation(
          parent: _fabAnimController,
          curve: Curves.elasticOut,
        ),
        child: FloatingActionButton.extended(
          onPressed: () => _navigateToForm(),
          icon: const Icon(Icons.add_rounded),
          label: const Text('New Task'),
          backgroundColor: FlodoTheme.primary,
          foregroundColor: Colors.white,
          elevation: 8,
          shape: RoundedRectangleBorder(
            borderRadius: FlodoTheme.borderRadiusXl,
          ),
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color? color;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.isSelected,
    this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final chipColor = color ?? FlodoTheme.primary;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: FlodoTheme.borderRadiusXl,
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected
                  ? chipColor.withOpacity(0.2)
                  : FlodoTheme.surface,
              borderRadius: FlodoTheme.borderRadiusXl,
              border: Border.all(
                color: isSelected
                    ? chipColor.withOpacity(0.5)
                    : FlodoTheme.textMuted.withOpacity(0.15),
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: isSelected ? chipColor : FlodoTheme.textSecondary,
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
