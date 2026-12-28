import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/habit_detail_stats.dart';
import '../../domain/models/habit.dart';
import 'add_habit_screen.dart';
import '../../data/datasources/habit_progress_local_data_source.dart';
import '../../domain/models/habit_progress.dart';
import '../widgets/delete_habit_dialog.dart';
import '../widgets/habit_details_header.dart';
import '../widgets/habit_details_progress_calendar.dart';
import '../widgets/habit_information_section.dart';
import '../widgets/habit_statistics_card.dart';
import '../widgets/progress_sheets.dart';

class HabitDetailsScreen extends StatefulWidget {
  final Habit habit;
  final Future<bool> Function(String id)? onHabitDeleted;

  /// When set, the screen opens straight onto this date's progress sheet, so
  /// the person can review or edit that day (used by the History tab).
  final DateTime? initialDate;

  /// Swap in a fake for tests; defaults to the real database-backed source.
  final HabitProgressLocalDataSource? progressDataSource;

  const HabitDetailsScreen({
    super.key,
    required this.habit,
    this.onHabitDeleted,
    this.initialDate,
    this.progressDataSource,
  });

  @override
  State<HabitDetailsScreen> createState() => _HabitDetailsScreenState();
}

class _HabitDetailsScreenState extends State<HabitDetailsScreen> {
  late final HabitProgressLocalDataSource _progressDataSource =
      widget.progressDataSource ?? HabitProgressLocalDataSource();

  List<HabitProgress> _progressHistory = [];
  bool _isLoadingProgress = true;

  @override
  void initState() {
    super.initState();
    _loadProgressHistory();

    final initialDate = widget.initialDate;
    if (initialDate != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showDateProgress(initialDate);
      });
    }
  }

  Future<void> _loadProgressHistory() async {
    final history = await _progressDataSource.getProgressForHabit(
      widget.habit.id,
    );

    if (!mounted) return;

    setState(() {
      _progressHistory = history;
      _isLoadingProgress = false;
    });
  }

  Future<void> _showDateProgress(DateTime date) async {
    final progress = await _progressDataSource.getProgress(
      widget.habit.id,
      date,
    );

    if (!mounted) return;

    final formattedDate = MaterialLocalizations.of(context)
        .formatFullDate(date);

    final normalizedDate = _dateOnly(date);

    final isBeforeCreation = normalizedDate.isBefore(_createdDate);
    final isFutureDate = normalizedDate.isAfter(_today);

    final String progressDescription;

    if (isBeforeCreation) {
      progressDescription = 'Habit not created yet.';
    } else if (isFutureDate) {
      progressDescription = 'Upcoming';
    } else if (progress == null) {
      progressDescription = 'No progress recorded for this date.';
    } else if (widget.habit.rulesOn(date).trackingType ==
        TrackingType.completion) {
      progressDescription = progress.isCompleted
          ? 'Completed'
          : 'Not completed';
    } else {
      progressDescription = '${progress.count} ${widget.habit.counterUnit}';
    }

    final shouldEdit = await showDateProgressSheet(
      context,
      formattedDate: formattedDate,
      progressDescription: progressDescription,
      canEdit: !isBeforeCreation && !isFutureDate,
    );

    if (shouldEdit == true && mounted && !isBeforeCreation && !isFutureDate) {
      if (widget.habit.rulesOn(date).trackingType == TrackingType.completion) {
        await _editCompletion(date, progress);
      } else {
        await _editCounter(date, progress);
      }
    }
  }

  HabitDetailStats get _stats =>
      HabitDetailStats(habit: widget.habit, history: _progressHistory);

  Future<void> _reloadIfMounted() async {
    if (mounted) await _loadProgressHistory();
  }

  Future<void> _editCounter(DateTime date, HabitProgress? progress) {
    final habit = widget.habit.rulesOn(date);

    return showCounterProgressEditor(
      context,
      habit: habit,
      date: date,
      progress: progress,
      onSave: (count) {
        final isCompleted = habit.counterGoal == null
            ? false
            : habit.counterGoalPeriod == CounterGoalPeriod.daily
            ? count >= habit.counterGoal!
            : _stats.weeklyCounterTotal(date, count) >= habit.counterGoal!;

        return _progressDataSource.saveProgress(
          HabitProgress(
            habitId: habit.id,
            date: _dateOnly(date),
            isCompleted: isCompleted,
            count: count,
          ),
        );
      },
      onSaved: _reloadIfMounted,
    );
  }

  Future<void> _editCompletion(DateTime date, HabitProgress? progress) {
    return showCompletionProgressEditor(
      context,
      date: date,
      progress: progress,
      onSave: (isCompleted) => _progressDataSource.saveProgress(
        HabitProgress(
          habitId: widget.habit.id,
          date: date,
          isCompleted: isCompleted,
          count: progress?.count ?? 0,
        ),
      ),
      onSaved: _reloadIfMounted,
    );
  }

  DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  DateTime get _today => _dateOnly(DateTime.now());

  DateTime get _createdDate => _dateOnly(widget.habit.createdAt);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Habit details'),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit habit',
            onPressed: () async {
              final updatedHabit = await Navigator.push<Habit>(
                context,
                MaterialPageRoute(
                  builder: (context) => AddHabitScreen(habit: widget.habit),
                ),
              );

              if (updatedHabit != null && context.mounted) {
                Navigator.pop(context, updatedHabit);
              }
            },
          ),
          PopupMenuButton<Habit>(
            tooltip: 'Pause or archive',
            // The caller saves the returned habit, as it does after an edit.
            onSelected: (changed) => Navigator.pop(context, changed),
            itemBuilder: (context) {
              final habit = widget.habit;

              return [
                if (!habit.isPaused && !habit.isArchived)
                  PopupMenuItem(
                    value: habit.pause(today: _today),
                    child: const Text('Pause'),
                  ),
                if (habit.isPaused)
                  PopupMenuItem(
                    value: habit.resume(today: _today),
                    child: const Text('Resume'),
                  ),
                if (!habit.isArchived)
                  PopupMenuItem(
                    value: habit.pause(today: _today, archived: true),
                    child: const Text('Archive'),
                  )
                else
                  PopupMenuItem(
                    value: habit.resume(today: _today),
                    child: const Text('Unarchive'),
                  ),
              ];
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Delete habit',
            onPressed: () async {
              final shouldDelete = await showDeleteHabitDialog(
                context,
                habitName: widget.habit.name,
              );

              if (shouldDelete != true || !context.mounted) return;

              final deleted =
                  await widget.onHabitDeleted?.call(widget.habit.id) ?? false;

              if (deleted && context.mounted) {
                Navigator.pop(context);
              }
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            HabitDetailsHeader(habit: widget.habit),

            if (widget.habit.isPaused || widget.habit.isArchived) ...[
              const SizedBox(height: 12),
              Text(
                widget.habit.isArchived
                    ? 'Archived. Its history is kept.'
                    : 'Paused. Days off do not break your streak.',
                style: const TextStyle(color: AppColors.warning, fontSize: 13),
              ),
            ],

            const SizedBox(height: 32),

            const Text(
              'Statistics',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            if (_isLoadingProgress)
              const Center(child: CircularProgressIndicator())
            else
              HabitStatisticsCard(stats: _stats),

            if (!_isLoadingProgress) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: HabitDetailsProgressCalendar(
                  habit: widget.habit,
                  progressHistory: _progressHistory,
                  isSuccessfulForDate: _stats.isCompletedOn,
                  onDateSelected: _showDateProgress,
                ),
              ),
            ],

            const SizedBox(height: 32),

            HabitInformationSection(habit: widget.habit),
          ],
        ),
      ),
    );
  }
}
