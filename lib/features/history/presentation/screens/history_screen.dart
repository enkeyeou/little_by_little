import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/day_labels.dart';
import '../../../habits/data/datasources/habit_progress_local_data_source.dart';
import '../../../habits/domain/habit_outcome_calculator.dart';
import '../../../habits/domain/models/habit.dart';
import '../../../habits/presentation/screens/habit_details_screen.dart';
import '../widgets/history_day_card.dart';

class HistoryScreen extends StatefulWidget {
  final List<Habit> habits;

  /// True while this tab is on screen. History reloads each time the tab
  /// becomes active so it reflects what was just done on Home.
  final bool isActive;

  final Future<void> Function(Habit habit)? onHabitUpdated;
  final Future<bool> Function(String id)? onHabitDeleted;

  /// Called after the person returns from editing a day, so other tabs (Home)
  /// can re-read progress.
  final VoidCallback? onProgressChanged;

  /// Swap in a fake for tests; defaults to the real database-backed source.
  final HabitProgressLocalDataSource? progressDataSource;

  const HistoryScreen({
    super.key,
    required this.habits,
    this.isActive = true,
    this.onHabitUpdated,
    this.onHabitDeleted,
    this.onProgressChanged,
    this.progressDataSource,
  });

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  static const int _pageSize = 14;

  late final HabitProgressLocalDataSource _progressDataSource =
      widget.progressDataSource ?? HabitProgressLocalDataSource();

  HabitOutcomeCalculator? _calculator;
  int _visibleDays = _pageSize;
  int _requestId = 0;
  late String _habitSignature;

  /// Habit to show, or null for all habits.
  String? _filterHabitId;

  /// Newest day to show, or null for today.
  DateTime? _anchorDay;

  @override
  void initState() {
    super.initState();
    _habitSignature = _signature();
    _load();
  }

  @override
  void didUpdateWidget(covariant HistoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final signature = _signature();
    final habitsChanged = signature != _habitSignature;
    final becameActive = !oldWidget.isActive && widget.isActive;
    if (!habitsChanged && !becameActive) return;
    _habitSignature = signature;
    _load();
  }

  String _signature() =>
      widget.habits.map((habit) => habit.toMap().toString()).join('|');

  Future<void> _load() async {
    final requestId = ++_requestId;
    if (widget.habits.isEmpty) return;

    final history = await _progressDataSource.getProgressForHabits(
      widget.habits.map((habit) => habit.id).toList(),
    );

    if (!mounted || requestId != _requestId) return;
    setState(() {
      _calculator = HabitOutcomeCalculator(
        habits: widget.habits,
        progress: history,
      );
    });
  }

  Future<void> _openEntry(HabitDayEntry entry, DateTime day) async {
    final updatedHabit = await Navigator.push<Habit>(
      context,
      MaterialPageRoute(
        builder: (context) => HabitDetailsScreen(
          habit: entry.habit,
          initialDate: day,
          onHabitDeleted: widget.onHabitDeleted,
        ),
      ),
    );

    if (updatedHabit != null) {
      await widget.onHabitUpdated?.call(updatedHabit);
    }

    if (!mounted) return;
    await _load();
    widget.onProgressChanged?.call();
  }

  Future<void> _pickDate(
    DateTime firstDay,
    DateTime today,
    DateTime current,
  ) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: firstDay,
      lastDate: today,
      helpText: 'Jump to a day',
    );
    if (picked == null || !mounted) return;

    final day = DateTime(picked.year, picked.month, picked.day);
    setState(() {
      _anchorDay = day == today ? null : day;
      _visibleDays = _pageSize;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('History', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 6),
            Text(
              'A look back at your days.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            if (widget.habits.isEmpty)
              _buildMessage(
                icon: Icons.history,
                title: 'No history yet',
                body: 'Once you add habits and start ticking them off, your days will show up here.',
              )
            else if (_calculator == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              ..._buildContent(_calculator!),
          ],
        ),
      ),
    );
  }

  Widget _buildMessage({
    required IconData icon,
    required String title,
    required String body,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(icon, color: AppColors.primary, size: 40),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            body,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip({
    required Widget label,
    required bool selected,
    required VoidCallback onPressed,
  }) {
    return ChoiceChip(
      label: label,
      selected: selected,
      onSelected: (_) => onPressed(),
      showCheckmark: false,
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.primary.withValues(alpha: 0.18),
      side: BorderSide(color: selected ? AppColors.primary : AppColors.border),
      labelStyle: TextStyle(
        color: selected ? AppColors.primary : AppColors.textSecondary,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _buildFilterChips(String? selectedId) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _chip(
            label: const Text('All habits'),
            selected: selectedId == null,
            onPressed: () => setState(() {
              _filterHabitId = null;
              _visibleDays = _pageSize;
            }),
          ),
          for (final habit in widget.habits) ...[
            const SizedBox(width: 8),
            _chip(
              label: Text(habit.name),
              selected: selectedId == habit.id,
              onPressed: () => setState(() {
                _filterHabitId = habit.id;
                _visibleDays = _pageSize;
              }),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildContent(HabitOutcomeCalculator calculator) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    var firstDay = calculator.firstHabitDay ?? today;
    if (firstDay.isAfter(today)) firstDay = today;

    // Ignore a filter or jump date that no longer makes sense (for example
    // after the habit was deleted).
    final filterId = widget.habits.any((habit) => habit.id == _filterHabitId)
        ? _filterHabitId
        : null;
    final jump = _anchorDay;
    final anchor =
        jump != null && !jump.isBefore(firstDay) && !jump.isAfter(today)
        ? jump
        : today;
    final isJumped = anchor != today;

    final cards = <Widget>[];
    for (var i = 0; i < _visibleDays; i++) {
      final day = DateTime(anchor.year, anchor.month, anchor.day - i);
      if (day.isBefore(firstDay)) break;

      var entries = calculator.entriesFor(day);
      if (filterId != null) {
        entries = entries.where((entry) => entry.habit.id == filterId).toList();
      }
      if (entries.isEmpty) continue;

      cards.add(
        HistoryDayCard(
          day: day,
          today: today,
          entries: entries,
          onEntryTap: (entry) => _openEntry(entry, day),
        ),
      );
      cards.add(const SizedBox(height: 12));
    }

    final earliestVisible = DateTime(
      anchor.year,
      anchor.month,
      anchor.day - (_visibleDays - 1),
    );
    final hasEarlierDays = earliestVisible.isAfter(firstDay);

    return [
      Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ActionChip(
            avatar: const Icon(
              Icons.calendar_month_outlined,
              size: 16,
              color: AppColors.primary,
            ),
            label: Text(
              isJumped
                  ? 'From ${describeDay(anchor, today: today)}'
                  : 'Jump to date',
            ),
            onPressed: () => _pickDate(firstDay, today, anchor),
            backgroundColor: AppColors.surface,
            side: const BorderSide(color: AppColors.border),
            labelStyle: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (isJumped)
            ActionChip(
              label: const Text('Back to today'),
              onPressed: () => setState(() {
                _anchorDay = null;
                _visibleDays = _pageSize;
              }),
              backgroundColor: AppColors.surface,
              side: const BorderSide(color: AppColors.border),
              labelStyle: const TextStyle(
                color: AppColors.primary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
      const SizedBox(height: 12),
      _buildFilterChips(filterId),
      const SizedBox(height: 20),
      if (cards.isEmpty)
        _buildMessage(
          icon: Icons.history,
          title: filterId == null
              ? 'Nothing logged yet'
              : 'Nothing for this habit yet',
          body: filterId == null
              ? 'Tick off a habit on Home and it will appear here.'
              : 'Nothing is recorded for this habit in these days. '
                    'Try another habit, or look further back.',
        )
      else
        ...cards,
      if (hasEarlierDays)
        Center(
          child: TextButton(
            onPressed: () => setState(() => _visibleDays += _pageSize),
            style: TextButton.styleFrom(foregroundColor: AppColors.primary),
            child: const Text('Show earlier days'),
          ),
        ),
    ];
  }
}
