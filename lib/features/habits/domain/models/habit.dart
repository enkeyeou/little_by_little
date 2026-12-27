import 'package:material_ui/material_ui.dart';

import 'dart:convert';

import '../../../../core/utils/day_labels.dart';
import 'habit_icon.dart';

enum TrackingType { completion, counter }

enum HabitScheduleType { everyDay, selectedDays, everyNDays, weeklyTarget }

enum CounterGoalPeriod { daily, weekly }

/// A habit's earlier tracking and schedule settings.
class PastRules {
  /// The first day these settings no longer applied.
  final DateTime until;

  /// The habit as it was set up before [until].
  final Habit habit;

  const PastRules({required this.until, required this.habit});
}

/// A stretch of days a habit was paused or archived.
class HabitBreak {
  /// The first day off.
  final DateTime from;

  /// The first day back, or null while the break is still going.
  final DateTime? until;

  /// Archived habits are put away; paused ones are expected back.
  final bool archived;

  const HabitBreak({required this.from, this.until, this.archived = false});

  bool includes(DateTime day) =>
      !day.isBefore(from) && (until == null || day.isBefore(until!));
}

class Habit {
  final String id;
  final String name;
  final String description;
  final String emoji; // Legacy value, retained for compatibility.
  final String iconKey;
  final Color color;

  final TrackingType trackingType;

  final int? counterGoal;
  final String counterUnit;
  final CounterGoalPeriod counterGoalPeriod;

  final HabitScheduleType scheduleType;
  final Set<int> selectedWeekdays;
  final int everyNDays;
  final int weeklyTarget;

  final DateTime createdAt;

  /// Position in the habit list, or null if never reordered.
  final int? sortOrder;

  /// Settings replaced by edits, oldest first. Past days are judged by these.
  final List<PastRules> pastRules;

  /// Pauses and archives, oldest first. Only the last one can be ongoing.
  final List<HabitBreak> breaks;

  /// When to remind, in minutes after midnight. Null if never set, and -1
  /// once turned off, so that turning it off is saved over the old time.
  final int? reminderMinutes;

  /// The saved fields that decide whether a day was due or done.
  static const _ruleKeys = [
    'tracking_type',
    'counter_goal',
    'counter_goal_period',
    'schedule_type',
    'selected_weekdays',
    'every_n_days',
    'weekly_target',
  ];

  const Habit({
    required this.id,
    required this.name,
    this.description = '',
    required this.emoji,
    this.iconKey = 'sprout',
    required this.color,
    required this.trackingType,
    this.counterGoal,
    this.counterUnit = 'times',
    this.counterGoalPeriod = CounterGoalPeriod.daily,
    required this.scheduleType,
    this.selectedWeekdays = const {},
    this.everyNDays = 2,
    this.weeklyTarget = 3,
    required this.createdAt,
    this.sortOrder,
    this.pastRules = const [],
    this.breaks = const [],
    this.reminderMinutes,
  });

  bool get hasReminder => (reminderMinutes ?? -1) >= 0;

  HabitBreak? get _ongoingBreak =>
      breaks.isNotEmpty && breaks.last.until == null ? breaks.last : null;

  bool get isPaused => _ongoingBreak?.archived == false;

  bool get isArchived => _ongoingBreak?.archived == true;

  /// Whether [date] falls in a pause or archive.
  bool isInactiveOn(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    return breaks.any((pause) => pause.includes(day));
  }

  /// Stops the habit being due from [today]. Also switches a paused habit to
  /// archived, or back, keeping the day it first stopped.
  Habit pause({required DateTime today, bool archived = false}) {
    final ongoing = _ongoingBreak;

    return _withBreaks([
      ...breaks.take(ongoing == null ? breaks.length : breaks.length - 1),
      HabitBreak(
        from: ongoing?.from ?? DateTime(today.year, today.month, today.day),
        archived: archived,
      ),
    ]);
  }

  /// Makes a paused or archived habit due again from [today].
  Habit resume({required DateTime today}) {
    final ongoing = _ongoingBreak;
    if (ongoing == null) return this;

    // A same-day resume leaves an empty range, which covers no days.
    return _withBreaks([
      ...breaks.take(breaks.length - 1),
      HabitBreak(
        from: ongoing.from,
        until: DateTime(today.year, today.month, today.day),
        archived: ongoing.archived,
      ),
    ]);
  }

  Habit _withBreaks(List<HabitBreak> changed) =>
      Habit.fromMap({...toMap(), 'breaks': _encodeBreaks(changed)});

  static String _encodeBreaks(List<HabitBreak> breaks) {
    return jsonEncode([
      for (final pause in breaks)
        {
          'from': dateKey(pause.from),
          'until': pause.until == null ? null : dateKey(pause.until!),
          'archived': pause.archived,
        },
    ]);
  }

  static List<HabitBreak> _decodeBreaks(Map<String, dynamic> map) {
    final encoded = map['breaks'] as String?;
    if (encoded == null) return const [];

    return [
      for (final entry in jsonDecode(encoded) as List)
        HabitBreak(
          from: DateTime.parse((entry as Map)['from'] as String),
          until: entry['until'] == null
              ? null
              : DateTime.parse(entry['until'] as String),
          archived: entry['archived'] as bool,
        ),
    ];
  }

  /// The habit with the settings that applied on [date].
  Habit rulesOn(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    for (final past in pastRules) {
      if (day.isBefore(past.until)) return past.habit;
    }
    return this;
  }

  /// This edited habit, remembering [previous]'s settings for the days before
  /// [today]. The new settings apply from [today] on.
  Habit keepingHistoryOf(Habit previous, {required DateTime today}) {
    final day = DateTime(today.year, today.month, today.day);
    final history = previous.pastRules;

    // Nothing to keep for a habit created today. After a second edit on one
    // day, the settings from before the first edit are already recorded.
    final needsRecord =
        previous.createdAt.isBefore(day) &&
        (history.isEmpty || history.last.until.isBefore(day)) &&
        _ruleSignature(previous) != _ruleSignature(this);

    return Habit.fromMap({
      ...toMap(),
      // The form doesn't know about pauses, so carry them over.
      'breaks': previous.breaks.isEmpty ? null : _encodeBreaks(previous.breaks),
      'past_rules': _encodeRules([
        ...history,
        if (needsRecord) PastRules(until: day, habit: previous),
      ]),
    });
  }

  static String _ruleSignature(Habit habit) {
    final map = habit.toMap();
    final weekdays = habit.selectedWeekdays.toList()..sort();
    return jsonEncode([
      for (final key in _ruleKeys)
        key == 'selected_weekdays' ? weekdays : map[key],
    ]);
  }

  static String _encodeRules(List<PastRules> rules) {
    return jsonEncode([
      for (final past in rules)
        {
          'until': dateKey(past.until),
          for (final key in _ruleKeys) key: past.habit.toMap()[key],
        },
    ]);
  }

  static List<PastRules> _decodeRules(Map<String, dynamic> map) {
    final encoded = map['past_rules'] as String?;
    if (encoded == null) return const [];

    // Each entry only holds the rules; the rest comes from the habit itself.
    final base = {...map}..remove('past_rules');

    return [
      for (final entry in jsonDecode(encoded) as List)
        PastRules(
          until: DateTime.parse((entry as Map)['until'] as String),
          habit: Habit.fromMap({...base, ...Map<String, dynamic>.from(entry)}),
        ),
    ];
  }

  /// Returns a copy at a new position in the habit list.
  Habit withSortOrder(int sortOrder) =>
      Habit.fromMap({...toMap(), 'sort_order': sortOrder});

  bool isScheduledFor(DateTime date) {
    if (isInactiveOn(date)) return false;

    final rules = rulesOn(date);

    switch (rules.scheduleType) {
      case HabitScheduleType.everyDay:
        return true;

      case HabitScheduleType.selectedDays:
        return rules.selectedWeekdays.contains(date.weekday);

      case HabitScheduleType.everyNDays:
        if (rules.everyNDays <= 0) return false;

        final difference = daysBetween(createdAt, date);

        return difference >= 0 && difference % rules.everyNDays == 0;

      case HabitScheduleType.weeklyTarget:
        return true;
    }
  }

  // Convert Habit into a database-friendly map.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'emoji': emoji,
      'icon_key': iconKey,
      'color_value': color.toARGB32(),
      'tracking_type': trackingType.name,
      'counter_goal': counterGoal,
      'counter_unit': counterUnit,
      'counter_goal_period': counterGoalPeriod.name,
      'schedule_type': scheduleType.name,
      'selected_weekdays': jsonEncode(selectedWeekdays.toList()),
      'every_n_days': everyNDays,
      'weekly_target': weeklyTarget,
      'created_at': createdAt.toIso8601String(),
      'sort_order': sortOrder,
      if (pastRules.isNotEmpty) 'past_rules': _encodeRules(pastRules),
      if (breaks.isNotEmpty) 'breaks': _encodeBreaks(breaks),
      if (reminderMinutes != null) 'reminder_minutes': reminderMinutes,
    };
  }

  // Reconstruct Habit from database data.
  factory Habit.fromMap(Map<String, dynamic> map) {
    return Habit(
      id: map['id'] as String,
      name: map['name'] as String,
      description: map['description'] as String,
      emoji: map['emoji'] as String,
      iconKey:
          map['icon_key'] as String? ??
          HabitIconCatalog.keyFromLegacyEmoji(map['emoji'] as String?),
      color: Color(map['color_value'] as int),
      trackingType: TrackingType.values.byName(map['tracking_type'] as String),
      counterGoal: map['counter_goal'] as int?,
      counterUnit: map['counter_unit'] as String,
      counterGoalPeriod: CounterGoalPeriod.values.byName(
        map['counter_goal_period'] as String,
      ),
      scheduleType: HabitScheduleType.values.byName(
        map['schedule_type'] as String,
      ),
      selectedWeekdays: Set<int>.from(
        (jsonDecode(map['selected_weekdays'] as String) as List).map(
          (day) => day as int,
        ),
      ),
      everyNDays: map['every_n_days'] as int,
      weeklyTarget: map['weekly_target'] as int,
      createdAt: DateTime.parse(map['created_at'] as String),
      sortOrder: map['sort_order'] as int?,
      pastRules: _decodeRules(map),
      breaks: _decodeBreaks(map),
      reminderMinutes: map['reminder_minutes'] as int?,
    );
  }
}
