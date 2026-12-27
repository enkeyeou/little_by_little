import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/features/habits/domain/habit_detail_stats.dart';
import 'package:little_by_little/features/habits/domain/models/habit.dart';
import 'package:little_by_little/features/habits/domain/models/habit_progress.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Habit habit({HabitScheduleType schedule = HabitScheduleType.everyDay}) =>
      Habit(
        id: '1',
        name: 'Run',
        emoji: '',
        color: const Color(0xFF80CFA0),
        trackingType: TrackingType.completion,
        scheduleType: schedule,
        weeklyTarget: 1,
        createdAt: DateTime(2026, 5, 31),
      );

  HabitProgress done(int day) => HabitProgress(
    habitId: '1',
    date: DateTime(2026, 6, day),
    isCompleted: true,
  );

  test('paused days are not due, and resuming makes it due again', () {
    final resumed = habit()
        .pause(today: DateTime(2026, 6, 10))
        .resume(today: DateTime(2026, 6, 13));

    expect(resumed.isScheduledFor(DateTime(2026, 6, 9)), isTrue);
    expect(resumed.isScheduledFor(DateTime(2026, 6, 10)), isFalse);
    expect(resumed.isScheduledFor(DateTime(2026, 6, 12)), isFalse);
    expect(resumed.isScheduledFor(DateTime(2026, 6, 13)), isTrue);
    expect(resumed.isPaused, isFalse);
  });

  test('a pause does not break a daily streak', () {
    final resumed = habit()
        .pause(today: DateTime(2026, 6, 10))
        .resume(today: DateTime(2026, 6, 13));
    final stats = HabitDetailStats(
      habit: resumed,
      history: [done(8), done(9), done(13)],
      now: () => DateTime(2026, 6, 13),
    );

    expect(stats.currentStreak(), 3);
  });

  test('a paused week does not break a weekly streak', () {
    final resumed = habit(schedule: HabitScheduleType.weeklyTarget)
        .pause(today: DateTime(2026, 6, 7))
        .resume(today: DateTime(2026, 6, 14));
    final stats = HabitDetailStats(
      habit: resumed,
      history: [done(2), done(16)],
      now: () => DateTime(2026, 6, 17),
    );

    expect(stats.currentStreak(), 2);
  });

  test('archiving a paused habit keeps the day it stopped', () {
    final archived = habit()
        .pause(today: DateTime(2026, 6, 10))
        .pause(today: DateTime(2026, 6, 12), archived: true);

    expect(archived.isArchived, isTrue);
    expect(archived.breaks, hasLength(1));
    expect(archived.breaks.single.from, DateTime(2026, 6, 10));
  });

  test('pauses survive saving, and editing the habit', () {
    final paused = habit().pause(today: DateTime(2026, 6, 10));
    final edited = habit().keepingHistoryOf(
      paused,
      today: DateTime(2026, 6, 11),
    );

    expect(Habit.fromMap(paused.toMap()).isPaused, isTrue);
    expect(edited.isPaused, isTrue);
  });
}
