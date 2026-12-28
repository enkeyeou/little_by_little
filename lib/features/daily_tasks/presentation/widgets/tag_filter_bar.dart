import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_palette.dart';
import '../../domain/models/tag.dart';
import 'tag_chip.dart';

/// A scrolling row of tag chips for filtering tasks. Tapping tags selects or
/// deselects them; "All" clears the filter. A trailing button opens tag
/// management.
class TagFilterBar extends StatelessWidget {
  final List<Tag> tags;
  final Set<String> selectedIds;
  final ValueChanged<String> onToggle;
  final VoidCallback onClear;
  final VoidCallback? onManage;

  const TagFilterBar({
    super.key,
    required this.tags,
    required this.selectedIds,
    required this.onToggle,
    required this.onClear,
    this.onManage,
  });

  @override
  Widget build(BuildContext context) {
    final noFilter = selectedIds.isEmpty;

    return Row(
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Semantics(
                  button: true,
                  selected: noFilter,
                  label: 'Show all tasks',
                  excludeSemantics: true,
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      onTap: onClear,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 40),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: noFilter
                              ? context.colors.primary.withValues(alpha: 0.15)
                              : context.colors.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: noFilter
                                ? context.colors.primary
                                : context.colors.border,
                          ),
                        ),
                        child: Text(
                          'All',
                          style: TextStyle(
                            color: noFilter
                                ? context.colors.primary
                                : context.colors.textSecondary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                for (final tag in tags) ...[
                  const SizedBox(width: 8),
                  TagSelectChip(
                    tag: tag,
                    selected: selectedIds.contains(tag.id),
                    onTap: () => onToggle(tag.id),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (onManage != null)
          IconButton(
            onPressed: onManage,
            tooltip: 'Manage tags',
            icon: Icon(
              Icons.sell_outlined,
              color: context.colors.textSecondary,
            ),
          ),
      ],
    );
  }
}
