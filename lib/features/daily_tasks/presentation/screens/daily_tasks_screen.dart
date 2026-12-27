import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/daily_task.dart';
import '../../domain/models/tag.dart';
import '../../domain/overdue_tasks.dart';
import '../../domain/task_filters.dart';
import '../../domain/task_order.dart';
import '../../domain/task_search.dart';
import '../../domain/task_sections.dart';
import '../widgets/daily_task_calendar.dart';
import '../widgets/daily_task_list.dart';
import '../widgets/overdue_tasks_section.dart';
import '../widgets/tag_filter_bar.dart';
import '../widgets/tags_scope.dart';
import '../widgets/task_list_view.dart';
import '../widgets/task_search_field.dart';
import '../widgets/task_search_results.dart';
import '../widgets/undated_tasks_section.dart';

/// The two ways to look at tasks.
enum DailyTasksView { calendar, list }

class DailyTasksScreen extends StatefulWidget {
  final List<DailyTask> tasks;
  final List<DailyTask> allTasks;
  final DateTime selectedDate;
  final ValueChanged<DateTime> onDateChanged;
  final ValueChanged<DailyTask> onTaskUpdated;
  final ValueChanged<DailyTask> onTaskTapped;
  final ValueChanged<String>? onTaskDeleted;

  /// Every tag. The tag filter shows once there is at least one.
  final List<Tag> tags;

  /// Opens tag management. When null, the filter has no manage button.
  final VoidCallback? onManageTags;

  /// Called with every task of a day, renumbered after a drag. When null,
  /// tasks can't be reordered.
  final ValueChanged<List<DailyTask>>? onTasksReordered;

  /// Swap in a fixed clock for tests.
  final DateTime Function() clock;

  const DailyTasksScreen({
    super.key,
    this.clock = DateTime.now,
    required this.tasks,
    required this.allTasks,
    required this.selectedDate,
    required this.onDateChanged,
    required this.onTaskUpdated,
    required this.onTaskTapped,
    this.onTaskDeleted,
    this.tags = const [],
    this.onManageTags,
    this.onTasksReordered,
  });

  @override
  State<DailyTasksScreen> createState() => _DailyTasksScreenState();
}

class _DailyTasksScreenState extends State<DailyTasksScreen> {
  final ScrollController _taskScrollController = ScrollController();

  DailyTasksView _view = DailyTasksView.calendar;

  /// What the List view is being searched for.
  final _searchController = TextEditingController();

  /// Tags the list is filtered by. Empty means no filter.
  final Set<String> _filterTagIds = {};

  void _toggleFilterTag(String id) {
    setState(() {
      if (!_filterTagIds.remove(id)) _filterTagIds.add(id);
    });
  }

  void _clearFilter() => setState(_filterTagIds.clear);

  ValueChanged<List<DailyTask>>? get _onReorder {
    final onTasksReordered = widget.onTasksReordered;
    if (onTasksReordered == null) return null;

    // Unfiltered, so tasks hidden by the tag filter keep their places.
    return (moved) => onTasksReordered(reorderDay(widget.allTasks, moved));
  }

  @override
  void dispose() {
    _taskScrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Widget _buildViewToggle() {
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<DailyTasksView>(
        segments: const [
          ButtonSegment(
            value: DailyTasksView.calendar,
            label: Text('Calendar'),
          ),
          ButtonSegment(value: DailyTasksView.list, label: Text('List')),
        ],
        selected: {_view},
        showSelectedIcon: false,
        onSelectionChanged: (selection) {
          setState(() => _view = selection.first);
        },
        style: SegmentedButton.styleFrom(
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          foregroundColor: AppColors.textSecondary,
          selectedForegroundColor: AppColors.primary,
          selectedBackgroundColor: AppColors.primary.withValues(alpha: 0.15),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
    );
  }

  Widget _buildUndated(DateTime today, List<DailyTask> undated) {
    return UndatedTasksSection(
      tasks: undated,
      today: today,
      onTaskUpdated: widget.onTaskUpdated,
      onTaskTapped: widget.onTaskTapped,
      onTaskDeleted: widget.onTaskDeleted,
    );
  }

  Widget _buildCalendarView(
    DateTime today,
    List<DailyTask> dayTasks,
    List<DailyTask> allTasks,
    List<DailyTask> overdue,
    List<DailyTask> undated,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DailyTaskCalendar(
          allTasks: allTasks,
          selectedDate: widget.selectedDate,
          onDateChanged: widget.onDateChanged,
        ),
        const SizedBox(height: 24),
        DailyTaskList(
          tasks: dayTasks,
          onTaskUpdated: widget.onTaskUpdated,
          onTaskTapped: widget.onTaskTapped,
          onTaskDeleted: widget.onTaskDeleted,
          onReorder: _onReorder,
        ),
        if (overdue.isNotEmpty) ...[
          const SizedBox(height: 16),
          OverdueTasksSection(
            tasks: overdue,
            today: today,
            onTaskUpdated: widget.onTaskUpdated,
            onTaskTapped: widget.onTaskTapped,
            onTaskDeleted: widget.onTaskDeleted,
          ),
        ],
        if (undated.isNotEmpty) ...[
          const SizedBox(height: 8),
          _buildUndated(today, undated),
        ],
      ],
    );
  }

  Widget _buildListView(DateTime today, List<DailyTask> allTasks) {
    final query = _searchController.text;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TaskSearchField(
          controller: _searchController,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 16),
        if (query.trim().isEmpty)
          TaskListView(
            allTasks: allTasks,
            today: today,
            onTaskUpdated: widget.onTaskUpdated,
            onTaskTapped: widget.onTaskTapped,
            onTaskDeleted: widget.onTaskDeleted,
            onReorder: _onReorder,
          )
        else
          TaskSearchResults(
            tasks: searchTasks(allTasks, query),
            today: today,
            onTaskUpdated: widget.onTaskUpdated,
            onTaskTapped: widget.onTaskTapped,
            onTaskDeleted: widget.onTaskDeleted,
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = widget.clock();
    final today = DateTime(now.year, now.month, now.day);

    // Ignore filter tags that no longer exist (for example after deleting one).
    final activeFilter = {
      for (final tag in widget.tags)
        if (_filterTagIds.contains(tag.id)) tag.id,
    };
    final dayTasks = filterTasksByTags(widget.tasks, activeFilter);
    final allTasks = filterTasksByTags(widget.allTasks, activeFilter);

    final overdue = overdueTasks(allTasks, today: today);
    final undated = undatedTasks(allTasks);

    final switchDuration = MediaQuery.of(context).disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 250);

    return TagsScope(
      tagsById: {for (final tag in widget.tags) tag.id: tag},
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            controller: _taskScrollController,
            // Room to scroll the last card above the Add Task button.
            padding: const EdgeInsets.only(bottom: 72),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Daily Tasks',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                const Text(
                  'One step at a time. One task at a time.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 20),
                _buildViewToggle(),
                if (widget.tags.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  TagFilterBar(
                    tags: widget.tags,
                    selectedIds: activeFilter,
                    onToggle: _toggleFilterTag,
                    onClear: _clearFilter,
                    onManage: widget.onManageTags,
                  ),
                ],
                const SizedBox(height: 20),
                // Full width, so the cross-fade keeps both views the same width.
                SizedBox(
                  width: double.infinity,
                  child: AnimatedSwitcher(
                    duration: switchDuration,
                    layoutBuilder: (current, previous) => Stack(
                      alignment: Alignment.topCenter,
                      fit: StackFit.passthrough,
                      children: [...previous, ?current],
                    ),
                    child: KeyedSubtree(
                      key: ValueKey(_view),
                      child: _view == DailyTasksView.calendar
                          ? _buildCalendarView(
                              today,
                              dayTasks,
                              allTasks,
                              overdue,
                              undated,
                            )
                          : _buildListView(today, allTasks),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
