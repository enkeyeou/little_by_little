import 'models/tag.dart';

/// The longest a tag name can be, so chips stay compact.
const int maxTagNameLength = 24;

/// Tags offered as one-tap suggestions until the person has made their own.
const List<String> suggestedTagNames = [
  'Personal',
  'School',
  'Work',
  'Errands',
  'Health',
  'Home',
];

/// Trims a name and collapses repeated spaces.
String normalizeTagName(String raw) {
  return raw.trim().replaceAll(RegExp(r'\s+'), ' ');
}

/// Why [raw] can't be used as a tag name, or null if it is fine.
///
/// [existing] is every current tag; pass [ignoreId] when editing a tag so it
/// doesn't clash with itself. Names are compared ignoring capitalization.
String? validateTagName(
  String raw, {
  required Iterable<Tag> existing,
  String? ignoreId,
}) {
  final name = normalizeTagName(raw);

  if (name.isEmpty) return 'Give the tag a name.';
  if (name.length > maxTagNameLength) {
    return 'Tag names can be up to $maxTagNameLength characters.';
  }

  final lower = name.toLowerCase();
  final taken = existing.any(
    (tag) => tag.id != ignoreId && tag.name.toLowerCase() == lower,
  );
  if (taken) return 'You already have a tag called "$name".';

  return null;
}

/// The suggested names the person doesn't already have.
List<String> missingSuggestions(Iterable<Tag> existing) {
  final have = {for (final tag in existing) tag.name.toLowerCase()};
  return [
    for (final name in suggestedTagNames)
      if (!have.contains(name.toLowerCase())) name,
  ];
}
