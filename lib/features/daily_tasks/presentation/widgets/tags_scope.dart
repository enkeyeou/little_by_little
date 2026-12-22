import 'package:material_ui/material_ui.dart';

import '../../domain/models/tag.dart';

/// Makes the current tags available to every task card below it, so a card can
/// show a task's tags without each screen passing them down by hand.
class TagsScope extends InheritedWidget {
  final Map<String, Tag> tagsById;

  const TagsScope({super.key, required this.tagsById, required super.child});

  /// The tags by id, or an empty map when there is no [TagsScope] above.
  static Map<String, Tag> of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<TagsScope>()?.tagsById ??
        const {};
  }

  @override
  bool updateShouldNotify(TagsScope oldWidget) => true;
}
