/// A time-of-day greeting for the home screen.
///
/// 5:00-11:59 morning, 12:00-16:59 afternoon, 17:00-21:59 evening, otherwise
/// night.
String greetingFor(DateTime now) {
  final hour = now.hour;
  if (hour >= 5 && hour < 12) return 'Good morning.';
  if (hour >= 12 && hour < 17) return 'Good afternoon.';
  if (hour >= 17 && hour < 22) return 'Good evening.';
  return 'Good night.';
}
