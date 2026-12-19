import 'package:flutter/widgets.dart';

/// Determines which pointer gesture initiates dragging an item.
enum GridDragTrigger {
  /// Starts dragging immediately as the pointer drags (uses [Draggable]).
  immediate,

  /// Starts dragging after a long press (uses [LongPressDraggable]).
  longPress,
}

/// Builds a grid item widget for [item] at [index].
///
/// The returned widget is typically a [DraggableItem], or any [Widget] (which
/// [ReorderableGridView] automatically wraps in a default [DraggableItem]).
typedef ReorderableGridItemBuilder<T> =
    Widget Function(BuildContext context, T item, int index);

/// Builds the main widget rendered by a [DraggableItem].
typedef DraggableItemChildBuilder = Widget Function(BuildContext context);

/// Describes the current drop eligibility of a dragged item under the pointer.
enum DragItemHoverState {
  /// The item can be placed at the current target position.
  canPlace,

  /// The item is hovering over a [ReorderableGridView], but cannot be placed
  /// at the current position.
  cannotPlaceAtPosition,

  /// There is no accepting drop target below the pointer.
  noDropTarget,
}

/// Builds the floating feedback widget displayed under the pointer while
/// dragging, given the rendered [child] widget and current [hoverState].
typedef DraggableItemFeedbackBuilder =
    Widget Function(
      BuildContext context,
      Widget child,
      DragItemHoverState hoverState,
    );

/// Builds the ghost placeholder widget displayed in an item's original slot
/// when it is dragged outside its source [ReorderableGridView], given the
/// rendered [child] widget.
typedef DraggableItemGhostBuilder =
    Widget Function(BuildContext context, Widget child);

/// Returns a stable [Key] identifying [item] across reorders and cross-grid
/// moves.
typedef ReorderableGridItemKeyBuilder<T> = Key Function(T item);

/// Builds a placeholder widget inside the animated free space of a target grid
/// while an [item] is hovering over it.
typedef ReorderableGridPlaceholderBuilder<T> =
    Widget Function(BuildContext context, Size itemSize, T item);

/// Predicate called before a grid accepts an external [item] at [targetIndex].
typedef ReorderableGridWillAccept<T> = bool Function(T item, int targetIndex);

/// Predicate determining whether a dragged item can be placed at [index].
typedef ReorderableGridCanPlace = bool Function(int index);
