/// Pure helpers for Display Order dirty-state and reorder math.
library;

bool displayOrderIdsEqual(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Flutter [ReorderableListView] `newIndex` adjustment after removal.
({int from, int to}) displayOrderNormalizeMove(int oldIndex, int newIndex) {
  var to = newIndex;
  if (to > oldIndex) to -= 1;
  return (from: oldIndex, to: to);
}

List<T> displayOrderApplyMove<T>(List<T> source, int oldIndex, int newIndex) {
  final next = [...source];
  final move = displayOrderNormalizeMove(oldIndex, newIndex);
  final item = next.removeAt(move.from);
  next.insert(move.to, item);
  return next;
}

/// For [ReorderableListView.onReorderItem] where [newIndex] is already adjusted.
List<T> displayOrderApplyMoveAdjusted<T>(
  List<T> source,
  int oldIndex,
  int newIndex,
) {
  final next = [...source];
  final item = next.removeAt(oldIndex);
  next.insert(newIndex.clamp(0, next.length), item);
  return next;
}
