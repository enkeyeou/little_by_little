import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_palette.dart';

/// A collapsed-by-default section with an icon, a title, a count badge and a
/// one-line summary, in the same style as Completed, Backlog and Undated.
class CollapsibleTaskSection extends StatelessWidget {
  /// Keeps the open/closed state while the list rebuilds.
  final String storageId;

  final IconData icon;
  final Color? iconColor;
  final String title;
  final int count;
  final String subtitle;
  final Color? subtitleColor;
  final List<Widget> children;

  const CollapsibleTaskSection({
    super.key,
    required this.storageId,
    required this.icon,
    required this.title,
    required this.count,
    required this.subtitle,
    required this.children,
    this.iconColor,
    this.subtitleColor,
  });

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        key: PageStorageKey<String>(storageId),
        initiallyExpanded: false,
        tilePadding: const EdgeInsets.symmetric(horizontal: 4),
        childrenPadding: const EdgeInsets.only(top: 8),
        leading: Icon(
          icon,
          color: (iconColor ?? context.colors.textSecondary),
          size: 21,
        ),
        title: Row(
          children: [
            Flexible(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: context.colors.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: context.colors.surfaceElevated,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  color: context.colors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(
            color: (subtitleColor ?? context.colors.textSecondary),
            fontSize: 12,
          ),
        ),
        iconColor: context.colors.textSecondary,
        collapsedIconColor: context.colors.textSecondary,
        children: children,
      ),
    );
  }
}
