import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_palette.dart';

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
        leading: Icon(
          Icons.check_circle_outline,
          color: context.colors.primary,
          size: 21,
        ),
        title: Text(
          'Completed',
          style: TextStyle(
            color: context.colors.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        subtitle: Text(
          '$count ${count == 1 ? 'task' : 'tasks'} completed',
          style: TextStyle(color: context.colors.textSecondary, fontSize: 12),
        ),
        iconColor: context.colors.textSecondary,
        collapsedIconColor: context.colors.textSecondary,
        children: children,
      ),
    );
  }
}
