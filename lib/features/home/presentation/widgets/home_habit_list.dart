import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/drag_handle.dart';
import '../../../habits/domain/models/habit.dart';
import 'completed_habits_header.dart';
import 'home_habit_tile.dart';

/// Today's habits: the ones still to do, then a collapsible Completed section.
///
/// Rows are fixed-height and absolutely positioned, so when a habit is
/// completed it slides down into the Completed section while the others
/// slide up. The section starts collapsed; its rows then fade out instead of
/// taking up space.
class HomeHabitList extends StatefulWidget {
  final List<Habit> pending;
  final List<Habit> completed;
  final bool completedExpanded;
  final VoidCallback onToggleCompleted;

  /// Called with [pending] in its new order. When null, nothing can be dragged.
  final ValueChanged<List<Habit>>? onReorder;

  final Widget Function(Habit habit, Widget? dragHandle) tileBuilder;

  const HomeHabitList({
    super.key,
    required this.pending,
    required this.completed,
    required this.completedExpanded,
    required this.onToggleCompleted,
    required this.tileBuilder,
    this.onReorder,
  });

  @override
  State<HomeHabitList> createState() => _HomeHabitListState();
}

class _HomeHabitListState extends State<HomeHabitList> {
  /// The habit being dragged, where it is, and the order it would drop into.
  String? _draggedId;
  double _draggedTop = 0;
  List<String> _draggedOrder = [];

  static const double _tileGap = 12;
  static const double _tileStride = HomeHabitTile.height + _tileGap;
  static const double _completedHeaderHeight = 52;
  static const double _completedHeaderGap = 8;

  @override
  Widget build(BuildContext context) {
    final pending = _inDragOrder(widget.pending);
    final completed = widget.completed;
    final hasCompleted = completed.isNotEmpty;

    const stride = _tileStride;
    final canReorder = widget.onReorder != null && pending.length > 1;
    final duration = MediaQuery.of(context).disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 380);

    final headerTop = pending.length * stride;
    final completedTop =
        headerTop + _completedHeaderHeight + _completedHeaderGap;

    final double height;
    if (!hasCompleted) {
      height = pending.length * stride - _tileGap;
    } else if (widget.completedExpanded) {
      height = completedTop + completed.length * stride - _tileGap;
    } else {
      height = headerTop + _completedHeaderHeight;
    }

    return AnimatedContainer(
      duration: duration,
      curve: Curves.easeInOutCubic,
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = 0; i < pending.length; i++)
            if (pending[i].id != _draggedId)
              _positionedTile(
                pending[i],
                top: i * stride,
                visible: true,
                duration: duration,
                dragHandle: canReorder ? _buildDragHandle(pending, i) : null,
              ),
          if (hasCompleted)
            AnimatedPositioned(
              key: const ValueKey('completed-header'),
              duration: duration,
              curve: Curves.easeInOutCubic,
              top: headerTop,
              left: 0,
              right: 0,
              height: _completedHeaderHeight,
              child: CompletedHabitsHeader(
                count: completed.length,
                expanded: widget.completedExpanded,
                onTap: widget.onToggleCompleted,
              ),
            ),
          for (var j = 0; j < completed.length; j++)
            _positionedTile(
              completed[j],
              top: completedTop + j * stride,
              visible: widget.completedExpanded,
              duration: duration,
            ),
          // Last, so the dragged row is drawn above the others. It follows the
          // finger, and glides into its slot when let go.
          for (var i = 0; i < pending.length; i++)
            if (pending[i].id == _draggedId)
              _positionedTile(
                pending[i],
                top: _draggedTop,
                visible: true,
                duration: Duration.zero,
                dragHandle: _buildDragHandle(pending, i),
              ),
        ],
      ),
    );
  }

  Widget _positionedTile(
    Habit habit, {
    required double top,
    required bool visible,
    required Duration duration,
    Widget? dragHandle,
  }) {
    return AnimatedPositioned(
      key: ValueKey(habit.id),
      duration: duration,
      curve: Curves.easeInOutCubic,
      top: top,
      left: 0,
      right: 0,
      height: HomeHabitTile.height,
      child: AnimatedOpacity(
        key: ValueKey('habit-visibility-${habit.id}'),
        duration: duration,
        opacity: visible ? 1 : 0,
        child: IgnorePointer(
          ignoring: !visible,
          child: ExcludeSemantics(
            excluding: !visible,
            child: widget.tileBuilder(habit, dragHandle),
          ),
        ),
      ),
    );
  }

  /// [pending] in the order shown while a drag is in progress.
  List<Habit> _inDragOrder(List<Habit> pending) {
    if (_draggedId == null) return pending;

    final byId = {for (final habit in pending) habit.id: habit};
    return [for (final id in _draggedOrder) ?byId[id]];
  }

  void _startDrag(List<Habit> pending, int index) {
    setState(() {
      _draggedId = pending[index].id;
      _draggedTop = index * _tileStride;
      _draggedOrder = [for (final habit in pending) habit.id];
    });
  }

  void _updateDrag(double delta) {
    final id = _draggedId;
    if (id == null) return;

    final last = _draggedOrder.length - 1;
    setState(() {
      _draggedTop = (_draggedTop + delta).clamp(0.0, last * _tileStride);
      _draggedOrder
        ..remove(id)
        ..insert((_draggedTop / _tileStride).round(), id);
    });
  }

  void _endDrag() {
    if (_draggedId == null) return;

    final pending = widget.pending;
    final reordered = _inDragOrder(pending);
    setState(() => _draggedId = null);
    _commitOrder(pending, reordered);
  }

  void _moveHabit(List<Habit> pending, int from, int to) {
    final reordered = pending.toList();
    reordered.insert(to, reordered.removeAt(from));
    _commitOrder(pending, reordered);
  }

  /// Reports a new order, unless nothing moved.
  void _commitOrder(List<Habit> before, List<Habit> after) {
    final unchanged =
        before.map((habit) => habit.id).join('|') ==
        after.map((habit) => habit.id).join('|');
    if (!unchanged) widget.onReorder?.call(after);
  }

  Widget _buildDragHandle(List<Habit> pending, int index) {
    final habit = pending[index];

    return Semantics(
      key: ValueKey('drag-habit-${habit.id}'),
      container: true,
      label: 'Reorder ${habit.name}',
      // Screen readers can't drag, so offer the same moves as actions.
      customSemanticsActions: {
        if (index > 0)
          const CustomSemanticsAction(label: 'Move up'): () =>
              _moveHabit(pending, index, index - 1),
        if (index < pending.length - 1)
          const CustomSemanticsAction(label: 'Move down'): () =>
              _moveHabit(pending, index, index + 1),
      },
      child: GestureDetector(
        excludeFromSemantics: true,
        dragStartBehavior: DragStartBehavior.down,
        onVerticalDragStart: (_) => _startDrag(pending, index),
        onVerticalDragUpdate: (details) => _updateDrag(details.delta.dy),
        onVerticalDragEnd: (_) => _endDrag(),
        onVerticalDragCancel: () {
          if (_draggedId != null) setState(() => _draggedId = null);
        },
        child: const DragHandle(),
      ),
    );
  }
}
