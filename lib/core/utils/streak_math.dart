/// How one calendar day went: how many habits were due and how many were met.
class DayOutcome {
  final int due;
  final int met;

  const DayOutcome({required this.due, required this.met});

  /// Nothing was scheduled, so the day neither extends nor breaks a streak.
  bool get isEmpty => due == 0;

  bool get isComplete => due > 0 && met >= due;
}

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

DateTime _previousDay(DateTime date) =>
    DateTime(date.year, date.month, date.day - 1);

/// Number of consecutive days, ending today, on which every due habit was met.
///
/// Gentle rules:
/// - If today still has unfinished habits, the streak is counted up to
///   yesterday instead of dropping to zero.
/// - Days with no habits due are skipped (they don't break the streak).
/// - Counting stops at [firstDay], the earliest day any habit existed.
int calculateOverallStreak({
  required DateTime today,
  required DateTime firstDay,
  required DayOutcome Function(DateTime day) outcomeFor,
}) {
  final first = _dateOnly(firstDay);
  var day = _dateOnly(today);

  final todayOutcome = outcomeFor(day);
  if (!todayOutcome.isEmpty && !todayOutcome.isComplete) {
    day = _previousDay(day);
  }

  var streak = 0;
  while (!day.isBefore(first)) {
    final outcome = outcomeFor(day);
    if (!outcome.isEmpty) {
      if (!outcome.isComplete) break;
      streak++;
    }
    day = _previousDay(day);
  }

  return streak;
}

/// Longest run of consecutive days on which every due habit was met.
///
/// Uses the same gentle rules as [calculateOverallStreak]: days with nothing
/// due are skipped, and an unfinished today neither breaks nor extends a run.
int calculateBestStreak({
  required DateTime today,
  required DateTime firstDay,
  required DayOutcome Function(DateTime day) outcomeFor,
}) {
  final end = _dateOnly(today);
  var day = _dateOnly(firstDay);
  var current = 0;
  var best = 0;

  while (!day.isAfter(end)) {
    final outcome = outcomeFor(day);
    if (!outcome.isEmpty) {
      if (outcome.isComplete) {
        current++;
        if (current > best) best = current;
      } else if (day != end) {
        current = 0;
      }
    }
    day = DateTime(day.year, day.month, day.day + 1);
  }

  return best;
}
