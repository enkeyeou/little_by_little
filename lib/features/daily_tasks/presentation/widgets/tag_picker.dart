import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_palette.dart';
import '../../domain/models/tag.dart';
import '../../domain/tag_rules.dart';
import 'tag_chip.dart';

/// Choosing tags for a task: every tag as a selectable chip, a "New tag"
/// button, and (until some exist) one-tap suggestions like Personal or Work.
class TagPicker extends StatelessWidget {
  final List<Tag> tags;
  final Set<String> selectedIds;
  final ValueChanged<String> onToggle;

  /// When null, the person can't create tags from here.
  final VoidCallback? onCreate;

  /// Creates a tag from a suggested name. When null, suggestions are hidden.
  final ValueChanged<String>? onAddSuggestion;

  const TagPicker({
    super.key,
    required this.tags,
    required this.selectedIds,
    required this.onToggle,
    this.onCreate,
    this.onAddSuggestion,
  });

  @override
  Widget build(BuildContext context) {
    final suggestions = tags.isEmpty && onAddSuggestion != null
        ? missingSuggestions(tags)
        : const <String>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (tags.isEmpty && onCreate == null)
          Text(
            'No tags yet. You can create them from Settings.',
            style: TextStyle(color: context.colors.textSecondary, fontSize: 13),
          ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final tag in tags)
              TagSelectChip(
                tag: tag,
                selected: selectedIds.contains(tag.id),
                onTap: () => onToggle(tag.id),
              ),
            if (onCreate != null)
              ActionChip(
                avatar: Icon(
                  Icons.add_rounded,
                  size: 18,
                  color: context.colors.primary,
                ),
                label: const Text('New tag'),
                onPressed: onCreate,
                backgroundColor: context.colors.surface,
                side: BorderSide(color: context.colors.border),
                labelStyle: TextStyle(
                  color: context.colors.primary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
        if (suggestions.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            'Suggestions',
            style: TextStyle(color: context.colors.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final name in suggestions)
                ActionChip(
                  label: Text(name),
                  onPressed: () => onAddSuggestion!(name),
                  backgroundColor: context.colors.surface,
                  side: BorderSide(color: context.colors.border),
                  labelStyle: TextStyle(
                    color: context.colors.textSecondary,
                    fontSize: 13,
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
