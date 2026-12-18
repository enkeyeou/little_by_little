import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../habits/data/datasources/habit_progress_local_data_source.dart';
import '../../../habits/domain/habit_outcome_calculator.dart';
import '../../../habits/domain/models/habit.dart';
import '../widgets/history_day_card.dart';

class HistoryScreen extends StatefulWidget {
  final List<Habit> habits;

  /// True while this tab is on screen. History reloads each time the tab
  /// becomes active so it reflects what was just done on Home.
  final bool isActive;

  const HistoryScreen({super.key, required this.habits, this.isActive = true});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  static const int _pageSize = 14;

  final HabitProgressLocalDataSource _progressDataSource =
      HabitProgressLocalDataSource();

  HabitOutcomeCalculator? _calculator;
  int _visibleDays = _pageSize;
  int _requestId = 0;
  late String _habitSignature;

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
              ..._buildTimeline(_calculator!),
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

  List<Widget> _buildTimeline(HabitOutcomeCalculator calculator) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final firstDay = calculator.firstHabitDay ?? today;

    final cards = <Widget>[];
    for (var i = 0; i < _visibleDays; i++) {
      final day = DateTime(today.year, today.month, today.day - i);
      if (day.isBefore(firstDay)) break;

      final entries = calculator.entriesFor(day);
      if (entries.isEmpty) continue;

      cards.add(HistoryDayCard(day: day, today: today, entries: entries));
      cards.add(const SizedBox(height: 12));
    }

    final earliestVisible = DateTime(
      today.year,
      today.month,
      today.day - (_visibleDays - 1),
    );
    final hasEarlierDays = earliestVisible.isAfter(firstDay);

    return [
      if (cards.isEmpty)
        _buildMessage(
          icon: Icons.history,
          title: 'Nothing logged yet',
          body: 'Tick off a habit on Home and it will appear here.',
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
