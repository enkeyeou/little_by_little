import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/tag.dart';
import '../../domain/tag_rules.dart';

/// A name and color chosen in the tag editor.
typedef TagDraft = ({String name, Color color});

/// Opens the editor for a new tag, or for [tag] when editing. [existing] is
/// every current tag, used to refuse duplicate names. Returns null if cancelled.
Future<TagDraft?> showTagEditorDialog(
  BuildContext context, {
  Tag? tag,
  required List<Tag> existing,
}) {
  return showDialog<TagDraft>(
    context: context,
    builder: (context) => _TagEditorDialog(tag: tag, existing: existing),
  );
}

class _TagEditorDialog extends StatefulWidget {
  final Tag? tag;
  final List<Tag> existing;

  const _TagEditorDialog({required this.tag, required this.existing});

  @override
  State<_TagEditorDialog> createState() => _TagEditorDialogState();
}

class _TagEditorDialogState extends State<_TagEditorDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.tag?.name ?? '',
  );
  late Color _color =
      widget.tag?.color ?? TagPalette.colorAt(widget.existing.length);
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final error = validateTagName(
      _controller.text,
      existing: widget.existing,
      ignoreId: widget.tag?.id,
    );

    if (error != null) {
      setState(() => _error = error);
      return;
    }

    Navigator.pop(context, (
      name: normalizeTagName(_controller.text),
      color: _color,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text(widget.tag == null ? 'New tag' : 'Edit tag'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _controller,
              autofocus: true,
              maxLength: maxTagNameLength,
              textCapitalization: TextCapitalization.sentences,
              style: const TextStyle(color: AppColors.textPrimary),
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              onSubmitted: (_) => _save(),
              decoration: InputDecoration(
                hintText: 'e.g. Work',
                counterText: '',
                errorText: _error,
                filled: true,
                fillColor: AppColors.surfaceElevated,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Color',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (var i = 0; i < TagPalette.colors.length; i++)
                  _ColorSwatch(
                    key: ValueKey('tag-color-$i'),
                    color: TagPalette.colors[i],
                    label: 'Color ${i + 1}',
                    selected: TagPalette.colors[i] == _color,
                    onTap: () => setState(() => _color = TagPalette.colors[i]),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}

class _ColorSwatch extends StatelessWidget {
  final Color color;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ColorSwatch({
    super.key,
    required this.color,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? AppColors.textPrimary : Colors.transparent,
              width: 2.5,
            ),
          ),
          child: selected
              ? const Icon(
                  Icons.check_rounded,
                  size: 18,
                  color: AppColors.background,
                )
              : null,
        ),
      ),
    );
  }
}
