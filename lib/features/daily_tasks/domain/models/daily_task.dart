class DailyTask {
  final String id;
  final String title;
  final String description;

  /// The day the task is scheduled for, or null for an undated task.
  final DateTime? date;

  final bool isCompleted;
  final bool isPinned;
  final DateTime createdAt;

  /// Ids of the tags on this task. They live in their own table, so [toMap]
  /// leaves them out; use [toBackupMap] when they should travel with the task.
  final List<String> tagIds;

  const DailyTask({
    required this.id,
    required this.title,
    this.description = '',
    required this.date,
    this.isCompleted = false,
    this.isPinned = false,
    required this.createdAt,
    this.tagIds = const [],
  });

  bool get isUndated => date == null;

  static String _formatDate(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  Map<String, dynamic> toMap() {
    final date = this.date;
    return {
      'id': id,
      'title': title,
      'description': description,
      'date': date == null ? null : _formatDate(date),
      'is_completed': isCompleted ? 1 : 0,
      'is_pinned': isPinned ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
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
  DailyTask copyWith({
    String? title,
    String? description,
    DateTime? date,
    bool clearDate = false,
    bool? isCompleted,
    bool? isPinned,
    List<String>? tagIds,
  }) {
    return DailyTask(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      date: clearDate ? null : (date ?? this.date),
      isCompleted: isCompleted ?? this.isCompleted,
      isPinned: isPinned ?? this.isPinned,
      createdAt: createdAt,
      tagIds: tagIds ?? this.tagIds,
    );
  }
}
