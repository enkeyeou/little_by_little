import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Calls [onNewDay] when the date changes, whether the app was left open past
/// midnight or comes back from the background.
class DayWatcher with WidgetsBindingObserver {
  final DateTime Function() clock;
  final void Function(DateTime previous, DateTime today) onNewDay;

  late DateTime _today;
  Timer? _midnightTimer;

  DayWatcher({required this.clock, required this.onNewDay});

  void start() {
    _today = _currentDay;
    WidgetsBinding.instance.addObserver(this);
    _scheduleMidnightCheck();
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _midnightTimer?.cancel();
  }

  /// Timers don't reliably run while the app is in the background, so check
  /// again on return.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  DateTime get _currentDay {
    final now = clock();
    return DateTime(now.year, now.month, now.day);
  }

  void _scheduleMidnightCheck() {
    _midnightTimer?.cancel();
    final now = clock();
    final nextDay = DateTime(now.year, now.month, now.day + 1);
    _midnightTimer = Timer(
      nextDay.difference(now) + const Duration(seconds: 1),
      _check,
    );
  }

  void _check() {
    _scheduleMidnightCheck();

    final today = _currentDay;
    if (today == _today) return;

    final previous = _today;
    _today = today;
    onNewDay(previous, today);
  }
}
