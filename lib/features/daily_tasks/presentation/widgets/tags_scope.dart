import 'package:material_ui/material_ui.dart';

import '../../domain/models/tag.dart';

/// Makes the current tags available to every task card below it, so a card can
/// show a task's tags without each screen passing them down by hand.
///
/// It is an [InheritedTheme] so a card keeps its tags while being dragged,
/// when it is drawn in the overlay.
class TagsScope extends InheritedTheme {
  final Map<String, Tag> tagsById;

  const TagsScope({super.key, required this.tagsById, required super.child});

  /// The tags by id, or an empty map when there is no [TagsScope] above.
  static Map<String, Tag> of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<TagsScope>()?.tagsById ??
        const {};
  }

  @override
  Widget wrap(BuildContext context, Widget child) =>
      TagsScope(tagsById: tagsById, child: child);

  @override
  bool updateShouldNotify(TagsScope oldWidget) => true;
}
