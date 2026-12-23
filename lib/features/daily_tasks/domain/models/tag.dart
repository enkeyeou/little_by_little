import 'package:material_ui/material_ui.dart';

/// A label with a name and a color. Generic on purpose: tasks use it today,
/// and other things (such as habits) can link to tags later.
class Tag {
  final String id;
  final String name;
  final Color color;
  final DateTime createdAt;

  const Tag({
    required this.id,
    required this.name,
    required this.color,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'color_value': color.toARGB32(),
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Tag.fromMap(Map<String, dynamic> map) {
    return Tag(
      id: map['id'] as String,
      name: map['name'] as String,
      color: Color(map['color_value'] as int),
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Tag copyWith({String? name, Color? color}) {
    return Tag(
      id: id,
      name: name ?? this.name,
      color: color ?? this.color,
      createdAt: createdAt,
    );
  }
}

/// The colors a tag can be given, matching the habit colors.
class TagPalette {
  static const List<Color> colors = [
    Color(0xFF80CFA0),
    Color(0xFF80B8CF),
    Color(0xFF9B91D4),
    Color(0xFFE5A0B5),
    Color(0xFFE8BE78),
    Color(0xFFDA9178),
    Color(0xFF9BA7B8),
    Color(0xFF7FD1C9),
    Color(0xFFC9D67F),
  ];

  /// The palette color for the n-th tag, wrapping around.
  static Color colorAt(int index) => colors[index % colors.length];
}
