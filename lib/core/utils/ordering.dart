/// Returns [all] with the items in [reordered] rearranged to match it.
///
/// Only the positions already held by those items change, so items that are
/// not on screen (filtered out, completed, or not scheduled today) stay where
/// they were.
List<T> applySubsetOrder<T>(
  List<T> all,
  List<T> reordered,
  String Function(T item) idOf,
) {
  final movedIds = {for (final item in reordered) idOf(item)};
  final next = reordered.iterator;

  return [
    for (final item in all)
      if (movedIds.contains(idOf(item)) && next.moveNext())
        next.current
      else
        item,
  ];
}
