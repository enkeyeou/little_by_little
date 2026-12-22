import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/daily_task.dart';
import '../../domain/overdue_tasks.dart';
import '../../domain/task_sections.dart';
import '../widgets/daily_task_calendar.dart';
import '../widgets/daily_task_list.dart';
import '../widgets/overdue_tasks_section.dart';
import '../widgets/task_list_view.dart';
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

  const DailyTasksScreen({
    super.key,
    required this.tasks,
    required this.allTasks,
    required this.selectedDate,
    required this.onDateChanged,
    required this.onTaskUpdated,
    required this.onTaskTapped,
    this.onTaskDeleted,
  });

  @override
  State<DailyTasksScreen> createState() => _DailyTasksScreenState();
}

class _DailyTasksScreenState extends State<DailyTasksScreen> {
  final ScrollController _taskScrollController = ScrollController();

  DailyTasksView _view = DailyTasksView.calendar;

  @override
  void dispose() {
    _taskScrollController.dispose();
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
    List<DailyTask> overdue,
    List<DailyTask> undated,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DailyTaskCalendar(
          allTasks: widget.allTasks,
          selectedDate: widget.selectedDate,
          onDateChanged: widget.onDateChanged,
        ),
        const SizedBox(height: 24),
        DailyTaskList(
          tasks: widget.tasks,
          onTaskUpdated: widget.onTaskUpdated,
          onTaskTapped: widget.onTaskTapped,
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

  Widget _buildListView(DateTime today) {
    return TaskListView(
      allTasks: widget.allTasks,
      today: today,
      onTaskUpdated: widget.onTaskUpdated,
      onTaskTapped: widget.onTaskTapped,
      onTaskDeleted: widget.onTaskDeleted,
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final overdue = overdueTasks(widget.allTasks, today: today);
    final undated = undatedTasks(widget.allTasks);

    final switchDuration = MediaQuery.of(context).disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 250);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          controller: _taskScrollController,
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
                        ? _buildCalendarView(today, overdue, undated)
                        : _buildListView(today),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
