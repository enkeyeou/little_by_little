import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';

/// The "Completed" dropdown, collapsed by default. Used by the Calendar and
/// List views.
class CompletedTasksSection extends StatelessWidget {
  /// How many tasks are done, shown under the title.
  final int count;

  final List<Widget> children;

  const CompletedTasksSection({
    super.key,
    required this.count,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 4),
        childrenPadding: const EdgeInsets.only(top: 8),
        leading: const Icon(
          Icons.check_circle_outline,
          color: AppColors.primary,
          size: 21,
        ),
        title: const Text(
          'Completed',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        subtitle: Text(
          '$count ${count == 1 ? 'task' : 'tasks'} completed',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
        iconColor: AppColors.textSecondary,
        collapsedIconColor: AppColors.textSecondary,
        children: children,
      ),
    );
  }
}
