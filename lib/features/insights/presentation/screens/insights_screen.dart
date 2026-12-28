import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/utils/insights_math.dart';
import '../../../../core/utils/streak_math.dart';
import '../../../habits/data/datasources/habit_progress_local_data_source.dart';
import '../../../habits/domain/habit_outcome_calculator.dart';
import '../../../habits/domain/models/habit.dart';
import '../widgets/daily_completion_chart.dart';
import '../widgets/habit_rate_tile.dart';
import '../widgets/insights_stat_card.dart';

class InsightsScreen extends StatefulWidget {
  final List<Habit> habits;

  /// True while this tab is on screen. Insights reloads its data each time the
  /// tab becomes active so it reflects what was just done on Home.
  final bool isActive;

  const InsightsScreen({super.key, required this.habits, this.isActive = true});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  final HabitProgressLocalDataSource _progressDataSource =
      HabitProgressLocalDataSource();

  int _days = 7;
  HabitOutcomeCalculator? _calculator;
  int _requestId = 0;
  late String _habitSignature;

  @override
  void initState() {
    super.initState();
    _habitSignature = _signature();
    _load();
  }

  @override
  void didUpdateWidget(covariant InsightsScreen oldWidget) {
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
            Text('Insights', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 24),
            if (widget.habits.isEmpty)
              _buildEmptyState()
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

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Icon(
            Icons.insights_outlined,
            color: context.colors.primary,
            size: 40,
          ),
          SizedBox(height: 16),
          Text(
            'Nothing to show yet',
            style: TextStyle(
              color: context.colors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Add a habit on Home and your trends will grow here, little by little.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.colors.textSecondary,
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildContent(HabitOutcomeCalculator calculator) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final stats = buildDailyStats(
      today: today,
      days: _days,
      outcomeFor: calculator.outcomeFor,
    );
    final rate = completionRate(stats, today: today);

    final firstDay = calculator.firstDay;
    final currentStreak = firstDay == null
        ? 0
        : calculateOverallStreak(
            today: today,
            firstDay: firstDay,
            outcomeFor: calculator.outcomeFor,
          );
    final bestStreak = firstDay == null
        ? 0
        : calculateBestStreak(
            today: today,
            firstDay: firstDay,
            outcomeFor: calculator.outcomeFor,
          );

    final hasDailyData = stats.any((stat) => !stat.outcome.isEmpty);
    final habitStats = [
      for (final habit in widget.habits)
        calculator.statFor(habit, today: today, days: _days),
    ];

    return [
      _buildRangeToggle(),
      const SizedBox(height: 20),
      Row(
        children: [
          Expanded(
            child: InsightsStatCard(
              label: 'Completion',
              value: rate == null ? '—' : '${(rate * 100).round()}%',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: InsightsStatCard(
              label: 'Current streak',
              value: firstDay == null ? '—' : '${currentStreak}d',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: InsightsStatCard(
              label: 'Best streak',
              value: firstDay == null ? '—' : '${bestStreak}d',
            ),
          ),
        ],
      ),
      const SizedBox(height: 24),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Daily completion',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: context.colors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Last $_days days',
              style: TextStyle(
                color: context.colors.textSecondary,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 18),
            if (hasDailyData)
              DailyCompletionChart(stats: stats, today: today)
            else
              Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  'Daily bars appear once you have a habit that repeats every '
                  'day or on set days.',
                  style: TextStyle(
                    color: context.colors.textSecondary,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 28),
      Text('By habit', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 14),
      for (final stat in habitStats) ...[
        HabitRateTile(stat: stat),
        const SizedBox(height: 12),
      ],
    ];
  }

  Widget _buildRangeToggle() {
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<int>(
        segments: const [
          ButtonSegment(value: 7, label: Text('7 days')),
          ButtonSegment(value: 30, label: Text('30 days')),
        ],
        selected: {_days},
        showSelectedIcon: false,
        onSelectionChanged: (selection) {
          setState(() => _days = selection.first);
        },
      ),
    );
  }
}
