import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/features/daily_tasks/domain/models/tag.dart';
import 'package:little_by_little/features/daily_tasks/domain/tag_rules.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Tag tag(String id, String name) => Tag(
    id: id,
    name: name,
    color: const Color(0xFF80CFA0),
    createdAt: DateTime(2026, 12, 1),
  );

  group('normalizeTagName', () {
    test('trims and collapses spaces', () {
      expect(normalizeTagName('  Side   project '), 'Side project');
    });
  });

  group('validateTagName', () {
    final existing = [tag('1', 'Work'), tag('2', 'School')];

    test('accepts a new name', () {
      expect(validateTagName('Errands', existing: existing), null);
    });

    test('rejects an empty name', () {
      expect(validateTagName('', existing: existing), 'Give the tag a name.');
      expect(
        validateTagName('   ', existing: existing),
        'Give the tag a name.',
      );
    });

    test('rejects a name that is too long', () {
      final long = 'a' * (maxTagNameLength + 1);
      expect(
        validateTagName(long, existing: existing),
        'Tag names can be up to $maxTagNameLength characters.',
      );
      expect(validateTagName('a' * maxTagNameLength, existing: existing), null);
    });

    test('rejects a duplicate, ignoring capitalization and spacing', () {
      expect(
        validateTagName('work', existing: existing),
        'You already have a tag called "work".',
      );
      expect(
        validateTagName('  SCHOOL ', existing: existing),
        'You already have a tag called "SCHOOL".',
      );
    });

    test('lets a tag keep its own name when editing', () {
      expect(validateTagName('Work', existing: existing, ignoreId: '1'), null);
      expect(
        validateTagName('School', existing: existing, ignoreId: '1'),
        'You already have a tag called "School".',
      );
    });
  });

  group('missingSuggestions', () {
    test('offers every suggestion when there are no tags', () {
      expect(missingSuggestions([]), suggestedTagNames);
    });

    test('leaves out suggestions that already exist', () {
      final left = missingSuggestions([tag('1', 'work'), tag('2', 'PERSONAL')]);
      expect(left.contains('Work'), false);
      expect(left.contains('Personal'), false);
      expect(left.contains('School'), true);
    });

    test('is empty once every suggestion exists', () {
      final all = [
        for (var i = 0; i < suggestedTagNames.length; i++)
          tag('$i', suggestedTagNames[i]),
      ];
      expect(missingSuggestions(all), isEmpty);
    });
  });
}
