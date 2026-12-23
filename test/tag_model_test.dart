import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/features/daily_tasks/domain/models/tag.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final created = DateTime(2026, 12, 1, 9, 30);

  Tag work() => Tag(
    id: 'work',
    name: 'Work',
    color: const Color(0xFF80B8CF),
    createdAt: created,
  );

  group('Tag', () {
    test('stores its color as a number', () {
      expect(work().toMap()['color_value'], 0xFF80B8CF);
    });

    test('round trips through a map', () {
      final copy = Tag.fromMap(work().toMap());
      expect(copy.toMap().toString(), work().toMap().toString());
      expect(copy.name, 'Work');
      expect(copy.createdAt, created);
    });

    test('copyWith changes the name and color but never identity', () {
      final changed = work().copyWith(
        name: 'Office',
        color: const Color(0xFFE5A0B5),
      );
      expect(changed.name, 'Office');
      expect(changed.color, const Color(0xFFE5A0B5));
      expect(changed.id, 'work');
      expect(changed.createdAt, created);
    });
  });

  group('TagPalette', () {
    test('has distinct colors', () {
      expect(TagPalette.colors.toSet().length, TagPalette.colors.length);
    });

    test('colorAt wraps around', () {
      expect(TagPalette.colorAt(0), TagPalette.colors.first);
      expect(
        TagPalette.colorAt(TagPalette.colors.length),
        TagPalette.colors.first,
      );
      expect(TagPalette.colorAt(1), TagPalette.colors[1]);
    });
  });
}
