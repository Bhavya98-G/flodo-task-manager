import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/task.dart';
import '../providers/task_provider.dart';
import '../theme/app_theme.dart';
import 'common_widgets.dart';

/// A premium task card with blocked-state visual distinction.
class TaskCard extends StatefulWidget {
  final Task task;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const TaskCard({
    super.key,
    required this.task,
    this.onTap,
    this.onEdit,
    this.onDelete,
  });

  @override
  State<TaskCard> createState() => _TaskCardState();
}

class _TaskCardState extends State<TaskCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  bool _isHovered = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.read<TaskProvider>();
    final blockerTask = widget.task.blockedById != null
        ? provider.findById(widget.task.blockedById!)
        : null;

    return FadeTransition(
      opacity: _fadeAnimation,
      child: MouseRegion(
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: widget.task.isBlocked ? 0.5 : 1.0,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              gradient: FlodoTheme.cardGradient,
              borderRadius: FlodoTheme.borderRadiusLg,
              border: Border.all(
                color: widget.task.isBlocked
                    ? FlodoTheme.blockedColor.withOpacity(0.3)
                    : _isHovered
                        ? FlodoTheme.primary.withOpacity(0.4)
                        : FlodoTheme.textMuted.withOpacity(0.1),
                width: _isHovered ? 1.5 : 1,
              ),
              boxShadow: _isHovered
                  ? FlodoTheme.elevatedShadow
                  : FlodoTheme.cardShadow,
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: widget.onTap,
                borderRadius: FlodoTheme.borderRadiusLg,
                splashColor: FlodoTheme.primary.withOpacity(0.1),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ─── Header Row ───
                      Row(
                        children: [
                          // Blocked icon
                          if (widget.task.isBlocked) ...[
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: FlodoTheme.blockedColor.withOpacity(0.15),
                                borderRadius: FlodoTheme.borderRadiusSm,
                              ),
                              child: const Icon(
                                Icons.lock_rounded,
                                size: 16,
                                color: FlodoTheme.blockedColor,
                              ),
                            ),
                            const SizedBox(width: 10),
                          ],
                          // Title
                          Expanded(
                            child: Text(
                              widget.task.title,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: widget.task.isBlocked
                                    ? FlodoTheme.textMuted
                                    : FlodoTheme.textPrimary,
                                decoration: widget.task.status == 'Done'
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          // Actions
                          if (_isHovered) ...[
                            _ActionButton(
                              icon: Icons.edit_rounded,
                              color: FlodoTheme.primaryLight,
                              onPressed: widget.onEdit,
                              tooltip: 'Edit',
                            ),
                            const SizedBox(width: 4),
                            _ActionButton(
                              icon: Icons.delete_rounded,
                              color: FlodoTheme.error,
                              onPressed: widget.onDelete,
                              tooltip: 'Delete',
                            ),
                          ],
                        ],
                      ),
                      // ─── Description ───
                      if (widget.task.description.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          widget.task.description,
                          style: TextStyle(
                            fontSize: 13,
                            color: widget.task.isBlocked
                                ? FlodoTheme.textMuted.withOpacity(0.6)
                                : FlodoTheme.textSecondary,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      const SizedBox(height: 12),
                      // ─── Footer Row ───
                      Row(
                        children: [
                          StatusBadge(
                            status: widget.task.status,
                            compact: true,
                          ),
                          const SizedBox(width: 8),
                          PriorityBadge(priority: widget.task.priority),
                          const Spacer(),
                          // Blocked-by indicator
                          if (widget.task.blockedById != null &&
                              blockerTask != null) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: widget.task.isBlocked
                                    ? FlodoTheme.blockedColor.withOpacity(0.1)
                                    : FlodoTheme.success.withOpacity(0.1),
                                borderRadius: FlodoTheme.borderRadiusSm,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    widget.task.isBlocked
                                        ? Icons.link_off_rounded
                                        : Icons.link_rounded,
                                    size: 12,
                                    color: widget.task.isBlocked
                                        ? FlodoTheme.blockedColor
                                        : FlodoTheme.success,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    widget.task.isBlocked
                                        ? 'Blocked by #${blockerTask.id}'
                                        : 'Unblocked',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: widget.task.isBlocked
                                          ? FlodoTheme.blockedColor
                                          : FlodoTheme.success,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback? onPressed;
  final String tooltip;

  const _ActionButton({
    required this.icon,
    required this.color,
    this.onPressed,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        borderRadius: FlodoTheme.borderRadiusSm,
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: FlodoTheme.borderRadiusSm,
          ),
          child: Icon(icon, size: 16, color: color),
        ),
      ),
    );
  }
}
