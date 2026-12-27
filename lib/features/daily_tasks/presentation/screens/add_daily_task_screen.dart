import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/daily_task.dart';
import '../../domain/models/tag.dart';
import '../../domain/task_sections.dart';
import '../widgets/tag_editor_dialog.dart';
import '../widgets/tag_picker.dart';

class AddDailyTaskScreen extends StatefulWidget {
  final DateTime initialDate;
  final DailyTask? task;
  final ValueChanged<String> onDelete;

  /// The tags the task can be given.
  final List<Tag> tags;

  /// Saves a new tag and returns it. When null, tags can't be created here.
  final Future<Tag?> Function(String name, Color color)? onCreateTag;

  const AddDailyTaskScreen({
    super.key,
    required this.initialDate,
    this.task,
    required this.onDelete,
    this.tags = const [],
    this.onCreateTag,
  });

  @override
  State<AddDailyTaskScreen> createState() => _AddDailyTaskScreenState();
}

class _AddDailyTaskScreenState extends State<AddDailyTaskScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;

  /// The date used when the task has one. For an undated task it is only the
  /// starting point if the person switches to "On a date".
  late DateTime _selectedDate;

  /// False when the task should have no date.
  late bool _hasDate;
  late TaskRepeat _repeat;

  /// The tags on offer (grows when a new tag is created from this screen).
  late List<Tag> _tags;

  late Set<String> _selectedTagIds;

  final _scrollController = ScrollController();
  bool _showTitleError = false;

  bool get _isEditing => widget.task != null;

  @override
  void initState() {
    super.initState();

    _titleController = TextEditingController(text: widget.task?.title ?? '');
    _descriptionController = TextEditingController(
      text: widget.task?.description ?? '',
    );
    _selectedDate = widget.task?.date ?? widget.initialDate;
    _hasDate = widget.task == null || !widget.task!.isUndated;
    _repeat = widget.task?.repeat ?? TaskRepeat.none;
    _tags = List.of(widget.tags);
    _selectedTagIds = {...?widget.task?.tagIds};
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (selected != null) {
      setState(() {
        _selectedDate = selected;
      });
    }
  }

  void _toggleTag(String id) {
    setState(() {
      if (!_selectedTagIds.remove(id)) _selectedTagIds.add(id);
    });
  }

  Future<void> _addTag(String name, Color color) async {
    final tag = await widget.onCreateTag!(name, color);
    if (tag == null || !mounted) return;

    setState(() {
      _tags.add(tag);
      _selectedTagIds.add(tag.id);
    });
  }

  Future<void> _createTag() async {
    final draft = await showTagEditorDialog(context, existing: _tags);
    if (draft == null) return;
    await _addTag(draft.name, draft.color);
  }

  Future<void> _addSuggestedTag(String name) {
    return _addTag(name, TagPalette.colorAt(_tags.length));
  }

  void _saveTask() {
    if (_titleController.text.trim().isEmpty) {
      setState(() => _showTitleError = true);
      // The title is at the top, and may be scrolled out of view.
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
      return;
    }

    final now = DateTime.now();

    // Only a task with a date can repeat.
    final repeat = _hasDate ? _repeat : TaskRepeat.none;

    final task = DailyTask(
      repeat: repeat == TaskRepeat.none && widget.task?.repeat == null
          ? null
          : repeat,
      id: widget.task?.id ?? now.microsecondsSinceEpoch.toString(),
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      date: _hasDate ? _selectedDate : null,
      isCompleted: widget.task?.isCompleted ?? false,
      isPinned: widget.task?.isPinned ?? false,
      createdAt: widget.task?.createdAt ?? now,
      // Keep the position unless the task moved to another day.
      sortOrder:
          DailyTask.isSameDay(
            widget.task?.date,
            _hasDate ? _selectedDate : null,
          )
          ? widget.task?.sortOrder
          : null,
      tagIds: [
        for (final tag in _tags)
          if (_selectedTagIds.contains(tag.id)) tag.id,
      ],
    );

    Navigator.pop(context, task);
  }

  Future<void> _confirmDeleteTask() async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Delete task?'),
        content: const Text(
          'This task will be permanently removed. Are you sure?',
        ),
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

    if (shouldDelete != true || !mounted) return;

    widget.onDelete(widget.task!.id);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text(_isEditing ? 'Edit task' : 'New task')),
      body: SafeArea(
        child: ListView(
          controller: _scrollController,
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'What needs to get done?',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),

            // Task Title
            const Text(
              'Task title',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (value) {
                if (_showTitleError && value.trim().isNotEmpty) {
                  setState(() => _showTitleError = false);
                }
              },
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: 'e.g. Submit assignment',
                errorText: _showTitleError
                    ? 'Please enter a task title.'
                    : null,
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Description
            const Text(
              'Description (optional)',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _descriptionController,
              textCapitalization: TextCapitalization.sentences,
              style: const TextStyle(color: AppColors.textPrimary),
              minLines: 3,
              maxLines: 3,
              textAlignVertical: TextAlignVertical.top,
              decoration: InputDecoration(
                hintText: 'Add a little more detail...',
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
            ),

            const SizedBox(height: 24),
            const Text(
              'Tags (optional)',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            TagPicker(
              tags: _tags,
              selectedIds: _selectedTagIds,
              onToggle: _toggleTag,
              onCreate: widget.onCreateTag == null ? null : _createTag,
              onAddSuggestion: widget.onCreateTag == null
                  ? null
                  : _addSuggestedTag,
            ),
            const SizedBox(height: 24),
            const Text(
              'Task date',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: Text('On a date')),
                  ButtonSegment(value: false, label: Text('No date')),
                ],
                selected: {_hasDate},
                showSelectedIcon: false,
                onSelectionChanged: (selection) {
                  setState(() => _hasDate = selection.first);
                },
                style: SegmentedButton.styleFrom(
                  foregroundColor: AppColors.textSecondary,
                  selectedForegroundColor: AppColors.primary,
                  selectedBackgroundColor: AppColors.primary.withValues(
                    alpha: 0.15,
                  ),
                  side: const BorderSide(color: AppColors.border),
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (_hasDate)
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.calendar_month_outlined,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Scheduled for',
                              style: TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              describeTaskDay(
                                _selectedDate,
                                today: DateTime.now(),
                              ),
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right,
                        color: AppColors.textMuted,
                      ),
                    ],
                  ),
                ),
              )
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.inbox_outlined, color: AppColors.textSecondary),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'This task will wait in the Undated section until '
                        'you give it a date.',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (_hasDate) ...[
              const SizedBox(height: 24),
              const Text(
                'Repeat',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<TaskRepeat>(
                  segments: const [
                    ButtonSegment(value: TaskRepeat.none, label: Text('Never')),
                    ButtonSegment(
                      value: TaskRepeat.daily,
                      label: Text('Daily'),
                    ),
                    ButtonSegment(
                      value: TaskRepeat.weekly,
                      label: Text('Weekly'),
                    ),
                  ],
                  selected: {_repeat},
                  showSelectedIcon: false,
                  onSelectionChanged: (selection) {
                    setState(() => _repeat = selection.first);
                  },
                  style: SegmentedButton.styleFrom(
                    foregroundColor: AppColors.textSecondary,
                    selectedForegroundColor: AppColors.primary,
                    selectedBackgroundColor: AppColors.primary.withValues(
                      alpha: 0.15,
                    ),
                    side: const BorderSide(color: AppColors.border),
                  ),
                ),
              ),
              if (_repeat != TaskRepeat.none) ...[
                const SizedBox(height: 8),
                const Text(
                  'The next one is added when you complete this one.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ],
            const SizedBox(height: 32),
            FilledButton(
              onPressed: _saveTask,
              child: Text(_isEditing ? 'Save changes' : 'Add task'),
            ),
            if (_isEditing) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _confirmDeleteTask,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Delete task'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger,
                  side: BorderSide(
                    color: AppColors.danger.withValues(alpha: 0.5),
                  ),
                  minimumSize: const Size(double.infinity, 52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
