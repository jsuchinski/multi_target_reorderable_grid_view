import 'package:flutter/widgets.dart';

import 'typedefs.dart';

/// Internal drag payload passed between [DraggableItem] and
/// [ReorderableGridView]'s [DragTarget].
class GridDragData {
  GridDragData({
    required this.sourceGridId,
    required this.groupId,
    required this.item,
    required this.sourceIndex,
    required this.itemSize,
    required this.anchorCenterOffset,
  });

  /// Identity token of the source [ReorderableGridView] state.
  final Object sourceGridId;

  /// Optional group identifier used to restrict cross-grid transfers.
  final Object? groupId;

  /// The dragged item value.
  final Object? item;

  /// Original index of [item] in the source grid when the drag began.
  final int sourceIndex;

  /// Size of the grid cell where the drag started.
  final Size itemSize;

  /// Offset from the feedback widget's top-left corner to its logical center,
  /// used to map [DragTargetDetails.offset] to a grid slot.
  final Offset anchorCenterOffset;

  /// Set by a target [ReorderableGridView] when an accepted [DragTarget]
  /// blocks the drop at the final pointer slot (for example via `canPlace`),
  /// signaling the source grid not to remove the item.
  bool wasRejectedOnDrop = false;

  /// Global top-left offset of the feedback widget when a target grid rejects
  /// a drop, allowing the source grid to animate the item back to its slot.
  Offset? rejectedDropGlobalOffset;

  /// Current hover state of the dragged item, listened to by the feedback
  /// overlay so `feedbackBuilder` reruns live while dragging.
  final ValueNotifier<DragItemHoverState> hoverStateNotifier =
      ValueNotifier<DragItemHoverState>(DragItemHoverState.canPlace);

  Object? _activeHoverGridId;

  /// Updates the active hover grid and [hoverStateNotifier].
  void setHoverState({
    required Object gridId,
    required DragItemHoverState state,
  }) {
    _activeHoverGridId = gridId;
    if (hoverStateNotifier.value != state) {
      hoverStateNotifier.value = state;
    }
  }

  /// Clears [gridId] as the active hover grid and transitions to
  /// [DragItemHoverState.noDropTarget] if no other grid has taken over.
  void clearHoverGrid(Object gridId) {
    if (identical(_activeHoverGridId, gridId)) {
      _activeHoverGridId = null;
      if (hoverStateNotifier.value != DragItemHoverState.noDropTarget) {
        hoverStateNotifier.value = DragItemHoverState.noDropTarget;
      }
    }
  }
}

/// Inherited slot context provided by [ReorderableGridView] to each
/// [DraggableItem] child.
class DraggableGridSlotScope extends InheritedWidget {
  const DraggableGridSlotScope({
    super.key,
    required this.dragData,
    required this.itemSize,
    required this.canDrag,
    required this.isBeingDragged,
    required this.showGhost,
    required this.dragTrigger,
    required this.longPressDelay,
    required this.hapticFeedbackOnStart,
    required this.dragAnchorStrategy,
    required this.onSlotDragStarted,
    required this.onSlotDragUpdate,
    required this.onSlotDraggableCanceled,
    required this.onSlotDragEnd,
    required this.onSlotDragCompleted,
    this.gridFeedbackBuilder,
    this.gridGhostBuilder,
    required super.child,
  });

  final GridDragData dragData;
  final Size itemSize;
  final bool canDrag;
  final bool isBeingDragged;
  final bool showGhost;
  final GridDragTrigger dragTrigger;
  final Duration longPressDelay;
  final bool hapticFeedbackOnStart;
  final DragAnchorStrategy dragAnchorStrategy;
  final VoidCallback onSlotDragStarted;
  final DragUpdateCallback onSlotDragUpdate;
  final DraggableCanceledCallback onSlotDraggableCanceled;
  final DragEndCallback onSlotDragEnd;
  final VoidCallback onSlotDragCompleted;
  final DraggableItemFeedbackBuilder? gridFeedbackBuilder;
  final DraggableItemGhostBuilder? gridGhostBuilder;

  static DraggableGridSlotScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<DraggableGridSlotScope>();
  }

  @override
  bool updateShouldNotify(DraggableGridSlotScope oldWidget) {
    return dragData.sourceIndex != oldWidget.dragData.sourceIndex ||
        dragData.item != oldWidget.dragData.item ||
        dragData.groupId != oldWidget.dragData.groupId ||
        itemSize != oldWidget.itemSize ||
        canDrag != oldWidget.canDrag ||
        isBeingDragged != oldWidget.isBeingDragged ||
        showGhost != oldWidget.showGhost ||
        dragTrigger != oldWidget.dragTrigger ||
        longPressDelay != oldWidget.longPressDelay ||
        hapticFeedbackOnStart != oldWidget.hapticFeedbackOnStart ||
        dragAnchorStrategy != oldWidget.dragAnchorStrategy ||
        gridFeedbackBuilder != oldWidget.gridFeedbackBuilder ||
        gridGhostBuilder != oldWidget.gridGhostBuilder;
  }
}
