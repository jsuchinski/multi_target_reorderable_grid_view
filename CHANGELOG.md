## 0.0.8

* Updates for public release - repo cleanup and added license

## 0.0.7

* Kept the item ghost visible in its original slot when hovering over a forbidden (`cannotPlaceAtPosition`) position within the same `ReorderableGridView`.

## 0.0.6

* Animated dropped items from the dragged feedback position to their destination slot for both same-grid reorders (snapping to the drop position with `Duration.zero` before animating) and cross-grid drops.
* Animated items returning from the feedback position back to their original slot when released over a forbidden position (`cannotPlaceAtPosition`) on the same or external grid, or when released with no drop target (`noDropTarget`).

## 0.0.5

* Added `alwaysCheckIfCanPlace` (`bool`, default `false`) to `ReorderableGridView` to prevent reorders and external drops from pushing existing items with `canPlace` restrictions into forbidden indices; restricted items that would be displaced to a forbidden slot remain at their current position while other items move around them.

## 0.0.4

* Added `DragItemHoverState` (`canPlace`, `cannotPlaceAtPosition`, `noDropTarget`) to `DraggableItem.feedbackBuilder` and dynamically rerun `feedbackBuilder` during drags via `ValueListenableBuilder` so dragged feedback can reflect live drop eligibility.
* Added typed `item` parameter to `ReorderableGridView.dropPlaceholderBuilder` (`ReorderableGridPlaceholderBuilder<T>`).
* Updated `/example` app with a red cross overlay for `cannotPlaceAtPosition`, a grey overlay for `noDropTarget`, and an item-aware drop placeholder in the backlog grid.

## 0.0.3

* Added `canPlace` (`Map<Key, ReorderableGridCanPlace>?`) to `ReorderableGridView` to control which target indices each dragged item (identified via `itemKeyBuilder`) may be dropped at.
* Blocked opening drop slots and dropping items on forbidden indices without losing items during cross-grid drags (`GridDragData.wasRejectedOnDrop`), and rejected external drops upfront when all valid target indices are forbidden.
* Preserved `DraggableItem.isLocked` precedence over `canPlace` so locked items cannot be dragged or displaced even when `canPlace` returns `true`.
* Exported `ReorderableGridCanPlace` typedef and documented `canPlace` in `README.md`.

## 0.0.2

* Added `isLocked` (`bool`, default `false`) on `DraggableItem` to prevent dragging locked items and keep them pinned in position while unlocked items flow around them during same-grid reorders and cross-grid drops.
* Added `onItemsUpdated` callback on `ReorderableGridView` to deliver updated item lists with locked slots preserved across reorders, external insertions, and cross-grid removals.
* Added static lock-preserving list helpers on `ReorderableGridView`: `reorderPreservingLocks`, `insertPreservingLocks`, and `removePreservingLocks`.
* Updated `GridLayoutMetrics` to snap hover targets past locked slots to the nearest unlocked slot.
* Updated `README.md` and `/example` app to demonstrate locking items in position.

## 0.0.1

* Initial release of `multi_target_reorderable_grid_view`.
* Added `ReorderableGridView` (default, `.count`, and `.extent` constructors) built on `Draggable` and `DragTarget`.
* Added animated 2D wrap-like slot reflow when hovering inside a grid and cross-grid item transfers with optional `groupId` and `onWillAcceptItem` filtering.
* Added automatic ghost placeholder display in the original slot when dragging outside the source `DragTarget`, clearing when dropped into another grid or cancelled.
* Added `DraggableItem` with customizable `child` / `childBuilder`, `feedbackBuilder`, and `ghostBuilder` (with sensible defaults included).
* Added configurable `GridDragTrigger` (`immediate` or `longPress`) and edge auto-scrolling for scrollable grids.
