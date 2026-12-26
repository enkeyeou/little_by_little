const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Whole calendar days from [from] to [to] (negative if [to] is earlier).
///
/// Works on calendar dates, so a daylight-saving change between the two days
/// can't make a day count as 23 or 25 hours.
int daysBetween(DateTime from, DateTime to) {
  final start = DateTime.utc(from.year, from.month, from.day);
  final end = DateTime.utc(to.year, to.month, to.day);
  return end.difference(start).inDays;
}

/// The calendar date [days] after [date] (before it, if negative), at
/// midnight.
///
/// Use this instead of adding a [Duration]: a day is 23 or 25 hours long when
/// the clocks change, so 24-hour steps can land on the wrong date.
DateTime addDays(DateTime date, int days) =>
    DateTime(date.year, date.month, date.day + days);

/// [date] as `yyyy-MM-dd`, the form dates are stored in.
String dateKey(DateTime date) {
  return '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

/// A friendly label for [day]: "Today", "Yesterday", "Mon, Dec 14", or
/// "Mon, Dec 14, 2025" when it falls in a different year than [today].
String describeDay(DateTime day, {required DateTime today}) {
  final date = DateTime(day.year, day.month, day.day);
  final now = DateTime(today.year, today.month, today.day);
  final daysAgo = daysBetween(date, now);

  if (daysAgo == 0) return 'Today';
  if (daysAgo == 1) return 'Yesterday';

  final base =
      '${_weekdays[date.weekday - 1]}, '
      '${_months[date.month - 1]} ${date.day}';
  return date.year == now.year ? base : '$base, ${date.year}';
}
