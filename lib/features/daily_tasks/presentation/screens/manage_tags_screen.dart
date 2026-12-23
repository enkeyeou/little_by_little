import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../data/datasources/tag_local_data_source.dart';
import '../../domain/models/tag.dart';
import '../../domain/tag_rules.dart';
import '../widgets/tag_editor_dialog.dart';

/// Create, rename, recolor and delete tags. Changes are saved straight away.
class ManageTagsScreen extends StatefulWidget {
  /// Swap in a fake for tests; defaults to the real database-backed source.
  final TagLocalDataSource? dataSource;

  const ManageTagsScreen({super.key, this.dataSource});

  @override
  State<ManageTagsScreen> createState() => _ManageTagsScreenState();
}

class _ManageTagsScreenState extends State<ManageTagsScreen> {
  late final TagLocalDataSource _source =
      widget.dataSource ?? TagLocalDataSource();

  List<Tag> _tags = const [];
  Map<String, int> _counts = const {};
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final tags = await _source.getAllTags();
    final counts = await _source.getTaskCounts();

    if (!mounted) return;
    setState(() {
      _tags = tags;
      _counts = counts;
      _loaded = true;
    });
  }

  Future<void> _createTag() async {
    final draft = await showTagEditorDialog(context, existing: _tags);
    if (draft == null) return;
    await _add(draft.name, draft.color);
  }

  Future<void> _add(String name, Color color) async {
    final now = DateTime.now();
    await _source.insertTag(
      Tag(
        id: now.microsecondsSinceEpoch.toString(),
        name: name,
        color: color,
        createdAt: now,
      ),
    );
    await _load();
  }

  Future<void> _editTag(Tag tag) async {
    final draft = await showTagEditorDialog(context, tag: tag, existing: _tags);
    if (draft == null) return;

    await _source.updateTag(tag.copyWith(name: draft.name, color: draft.color));
    await _load();
  }

  Future<void> _deleteTag(Tag tag) async {
    final uses = _counts[tag.id] ?? 0;
    final message = uses == 0
        ? '"${tag.name}" will be deleted.'
        : '"${tag.name}" will be removed from $uses '
              '${uses == 1 ? 'task' : 'tasks'}. The tasks themselves are kept.';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Delete tag?'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await _source.deleteTag(tag.id);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final suggestions = missingSuggestions(_tags);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Tags')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Group your tasks by the parts of your life they belong to. '
              'Deleting a tag never deletes the tasks that use it.',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),
            if (!_loaded)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_tags.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.sell_outlined,
                      color: AppColors.primary,
                      size: 36,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'No tags yet',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Create your own, or start from a suggestion below.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              )
            else
              for (final tag in _tags)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _TagRow(
                    tag: tag,
                    uses: _counts[tag.id] ?? 0,
                    onEdit: () => _editTag(tag),
                    onDelete: () => _deleteTag(tag),
                  ),
                ),
            if (_loaded) ...[
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _createTag,
                icon: const Icon(Icons.add_rounded),
                label: const Text('New tag'),
              ),
              if (suggestions.isNotEmpty) ...[
                const SizedBox(height: 28),
                const Text(
                  'Suggestions',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final name in suggestions)
                      ActionChip(
                        avatar: const Icon(
                          Icons.add_rounded,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        label: Text(name),
                        onPressed: () =>
                            _add(name, TagPalette.colorAt(_tags.length)),
                        backgroundColor: AppColors.surface,
                        side: const BorderSide(color: AppColors.border),
                        labelStyle: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _TagRow extends StatelessWidget {
  final Tag tag;
  final int uses;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _TagRow({
    required this.tag,
    required this.uses,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final usage = uses == 0
        ? 'Not used yet'
        : '$uses ${uses == 1 ? 'task' : 'tasks'}';

    return Material(
      color: AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: tag.color.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                ),
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: tag.color,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tag.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      usage,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onEdit,
                tooltip: 'Edit tag',
                icon: const Icon(
                  Icons.edit_outlined,
                  color: AppColors.textMuted,
                ),
              ),
              IconButton(
                onPressed: onDelete,
                tooltip: 'Delete tag',
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
