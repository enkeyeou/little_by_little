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

/// A friendly label for [day]: "Today", "Yesterday", "Mon, Dec 14", or
/// "Mon, Dec 14, 2025" when it falls in a different year than [today].
String describeDay(DateTime day, {required DateTime today}) {
  final date = DateTime(day.year, day.month, day.day);
  final now = DateTime(today.year, today.month, today.day);
  final daysAgo = now.difference(date).inDays;

  if (daysAgo == 0) return 'Today';
  if (daysAgo == 1) return 'Yesterday';

  final base =
      '${_weekdays[date.weekday - 1]}, '
      '${_months[date.month - 1]} ${date.day}';
  return date.year == now.year ? base : '$base, ${date.year}';
}
