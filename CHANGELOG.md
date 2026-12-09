## 0.0.1

* Initial release of `multi_target_reorderable_grid_view`.
* Added `ReorderableGridView` (default, `.count`, and `.extent` constructors) built on `Draggable` and `DragTarget`.
* Added animated 2D wrap-like slot reflow when hovering inside a grid and cross-grid item transfers with optional `groupId` and `onWillAcceptItem` filtering.
* Added automatic ghost placeholder display in the original slot when dragging outside the source `DragTarget`, clearing when dropped into another grid or cancelled.
* Added `DraggableItem` with customizable `child` / `childBuilder`, `feedbackBuilder`, and `ghostBuilder` (with sensible defaults included).
* Added configurable `GridDragTrigger` (`immediate` or `longPress`) and edge auto-scrolling for scrollable grids.
