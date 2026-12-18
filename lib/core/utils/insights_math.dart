import 'streak_math.dart';

/// One calendar day's outcome, used to draw the insights chart.
class DayStat {
  final DateTime day;
  final DayOutcome outcome;

  const DayStat({required this.day, required this.outcome});

  /// Share of due habits that were met, or null when nothing was due.
  double? get rate => outcome.isEmpty ? null : outcome.met / outcome.due;
}

/// The last [days] days ending on [today], oldest first.
List<DayStat> buildDailyStats({
  required DateTime today,
  required int days,
  required DayOutcome Function(DateTime day) outcomeFor,
}) {
  final stats = <DayStat>[];
  for (var i = days - 1; i >= 0; i--) {
    final day = DateTime(today.year, today.month, today.day - i);
    stats.add(DayStat(day: day, outcome: outcomeFor(day)));
  }
  return stats;
}

/// Overall completion rate across [stats], or null when nothing was due.
///
/// Gentle rule: an unfinished today is left out so a day still in progress
/// doesn't drag the rate down.
double? completionRate(Iterable<DayStat> stats, {required DateTime today}) {
  final end = DateTime(today.year, today.month, today.day);
  var due = 0;
  var met = 0;

  for (final stat in stats) {
    final outcome = stat.outcome;
    if (outcome.isEmpty) continue;
    if (stat.day == end && !outcome.isComplete) continue;
    due += outcome.due;
    met += outcome.met;
  }

  return due == 0 ? null : met / due;
}
