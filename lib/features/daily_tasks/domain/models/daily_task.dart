import '../../../../core/utils/day_labels.dart';

/// How often a task comes back after it is completed.
enum TaskRepeat { none, daily, weekly }

class DailyTask {
  final String id;
  final String title;
  final String description;

  /// The day the task is scheduled for, or null for an undated task.
  final DateTime? date;

  final bool isCompleted;
  final bool isPinned;
  final DateTime createdAt;

  /// Position among the tasks of the same day, or null if never reordered.
  final int? sortOrder;

  /// Ids of the tags on this task. They live in their own table, so [toMap]
  /// leaves them out; use [toBackupMap] when they should travel with the task.
  final List<String> tagIds;

  /// Null if never set. [TaskRepeat.none] records that it was turned off, so
  /// that turning it off is saved over the old value.
  final TaskRepeat? repeat;

  const DailyTask({
    required this.id,
    required this.title,
    this.description = '',
    required this.date,
    this.isCompleted = false,
    this.isPinned = false,
    required this.createdAt,
    this.tagIds = const [],
    this.sortOrder,
    this.repeat,
  });

  bool get repeats => repeat == TaskRepeat.daily || repeat == TaskRepeat.weekly;

  /// The occurrence that follows this one, on the first of its dates that is
  /// after this one and not before [today]. Null if the task doesn't repeat.
  DailyTask? nextOccurrence({required DateTime today}) {
    final current = date;
    if (!repeats || current == null) return null;

    final step = repeat == TaskRepeat.daily ? 1 : 7;
    var next = addDays(current, step);
    while (next.isBefore(DateTime(today.year, today.month, today.day))) {
      next = addDays(next, step);
    }

    return DailyTask(
      // The same date always gives the same id, so it is only created once.
      id: '${id.split('@').first}@${dateKey(next)}',
      title: title,
      description: description,
      date: next,
      isPinned: isPinned,
      createdAt: createdAt,
      tagIds: tagIds,
      repeat: repeat,
    );
  }

  bool get isUndated => date == null;

  /// Whether [a] and [b] are the same calendar day, or both null.
  static bool isSameDay(DateTime? a, DateTime? b) {
    if (a == null || b == null) return a == b;
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  Map<String, dynamic> toMap() {
    final date = this.date;
    return {
      'id': id,
      'title': title,
      'description': description,
      'date': date == null ? null : dateKey(date),
      'is_completed': isCompleted ? 1 : 0,
      'is_pinned': isPinned ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
      'sort_order': sortOrder,
      if (repeat != null) 'repeat': repeat!.name,
    };
  }

  /// Like [toMap], plus the task's tag ids, for backups.
  Map<String, dynamic> toBackupMap() => {...toMap(), 'tag_ids': tagIds};

  factory DailyTask.fromMap(Map<String, dynamic> map) {
    final rawDate = map['date'] as String?;

    return DailyTask(
      id: map['id'] as String,
      title: map['title'] as String,
      description: map['description'] as String,
      date: rawDate == null ? null : DateTime.parse(rawDate),
      isCompleted: (map['is_completed'] as int) == 1,
      isPinned: (map['is_pinned'] as int? ?? 0) == 1,
      createdAt: DateTime.parse(map['created_at'] as String),
      sortOrder: map['sort_order'] as int?,
      repeat: map['repeat'] == null
          ? null
          : TaskRepeat.values.byName(map['repeat'] as String),
      tagIds: [
        // Only present in backups; database rows keep tags in their own table.
        if (map['tag_ids'] is List)
          for (final id in map['tag_ids'] as List) id as String,
      ],
    );
  }

  /// Returns a copy with the given changes.
  ///
  /// Pass [clearDate] to make the task undated; a null [date] alone means
  /// "keep the current date".
  ///
  /// Moving a task to another day drops its [sortOrder], so it joins the end of
  /// that day's list.
  DailyTask copyWith({
    String? title,
    String? description,
    DateTime? date,
    bool clearDate = false,
    bool? isCompleted,
    bool? isPinned,
    List<String>? tagIds,
    int? sortOrder,
  }) {
    final newDate = clearDate ? null : (date ?? this.date);

    return DailyTask(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      date: newDate,
      isCompleted: isCompleted ?? this.isCompleted,
      isPinned: isPinned ?? this.isPinned,
      createdAt: createdAt,
      tagIds: tagIds ?? this.tagIds,
      repeat: repeat,
      sortOrder:
          sortOrder ?? (isSameDay(newDate, this.date) ? this.sortOrder : null),
    );
  }
}
