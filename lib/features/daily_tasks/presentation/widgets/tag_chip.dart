import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_palette.dart';
import '../../domain/models/tag.dart';
import 'tags_scope.dart';

/// A small read-only label: a colored dot and the tag's name.
class TagChip extends StatelessWidget {
  final Tag tag;

  const TagChip({super.key, required this.tag});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Tag: ${tag.name}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: tag.color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: tag.color.withValues(alpha: 0.45)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: tag.color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                tag.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: context.colors.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The chips for a task's tags, shown under its title. Shows nothing when the
/// task has no tags (or none that still exist).
class TagChipList extends StatelessWidget {
  final List<String> tagIds;

  const TagChipList({super.key, required this.tagIds});

  @override
  Widget build(BuildContext context) {
    final known = TagsScope.of(context);
    final tags = [
      for (final id in tagIds)
        if (known[id] != null) known[id]!,
    ];

    if (tags.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [for (final tag in tags) TagChip(tag: tag)],
      ),
    );
  }
}

/// A tappable chip for choosing or filtering by tags. Selected chips take on
/// the tag's color so they are easy to tell apart.
class TagSelectChip extends StatelessWidget {
  final Tag tag;
  final bool selected;
  final VoidCallback onTap;

  const TagSelectChip({
    super.key,
    required this.tag,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: tag.name,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: selected
                  ? tag.color.withValues(alpha: 0.22)
                  : context.colors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: selected ? tag.color : context.colors.border,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: tag.color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    tag.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected
                          ? context.colors.textPrimary
                          : context.colors.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (selected) ...[
                  const SizedBox(width: 6),
                  Icon(
                    Icons.check_rounded,
                    size: 16,
                    color: context.colors.textPrimary,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
