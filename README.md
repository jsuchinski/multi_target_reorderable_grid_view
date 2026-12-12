# multi_target_reorderable_grid_view

A Flutter package implementing a reorderable grid view built on `Draggable` and `DragTarget`, supporting smooth 2D wrap-like item animations, ghost placeholders when dragging outside a grid, and dragging items between multiple `ReorderableGridView`s.

## Features

- **`ReorderableGridView`** (`ReorderableGridView`, `.count`, `.extent`):
  - Smoothly animates a free drop slot and reflows remaining items across rows and columns like an animated wrap.
  - Displays a ghost view in the dragged item's original slot whenever the item leaves its source `DragTarget`.
  - Clears the ghost automatically when the item is dropped into another `ReorderableGridView` (transferring the item via `onItemAdded` / `onItemRemoved`) or when the drag is cancelled.
  - Supports `groupId` matching, `onWillAcceptItem` filtering, per-item index placement rules (`canPlace`), empty grid drop targets (`emptyBuilder`), custom drop space placeholders (`dropPlaceholderBuilder`), `shrinkWrap` / scrollable layouts, edge auto-scrolling, and RTL layouts.
  - Configurable drag trigger via `GridDragTrigger.immediate` (`Draggable`, default) or `GridDragTrigger.longPress` (`LongPressDraggable`).
- **`DraggableItem`**:
  - Exposes `child` / `childBuilder`, `feedbackBuilder`, and `ghostBuilder` with built-in defaults for both feedback and ghost states.
  - Supports `isLocked` (`bool`) to pin an item in place so it cannot be dragged and unlocked items flow around it without displacing it.
  - Works inside `ReorderableGridView` (optional: plain widgets returned by `itemBuilder` are automatically wrapped with defaults) as well as standalone with `DragTarget<Object>`.

## Usage

```dart
import 'package:flutter/widgets.dart';
import 'package:multi_target_reorderable_grid_view/multi_target_reorderable_grid_view.dart';

class DualGridBoard extends StatefulWidget {
  const DualGridBoard({super.key});

  @override
  State<DualGridBoard> createState() => _DualGridBoardState();
}

class _DualGridBoardState extends State<DualGridBoard> {
  final List<String> todo = <String>['Design', 'Build', 'Test', 'Ship'];
  final List<String> done = <String>['Spec'];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        ReorderableGridView<String>.count(
          crossAxisCount: 3,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          shrinkWrap: true,
          groupId: 'tasks',
          items: todo,
          onReorder: (int oldIndex, int newIndex) {
            setState(() {
              final String moved = todo.removeAt(oldIndex);
              todo.insert(newIndex, moved);
            });
          },
          onItemAdded: (String item, int index) {
            setState(() => todo.insert(index, item));
          },
          onItemRemoved: (String item, int index) {
            setState(() => todo.removeAt(index));
          },
          itemBuilder: (BuildContext context, String item, int index) {
            return DraggableItem(
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFF1E88E5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(item),
              ),
              feedbackBuilder: (BuildContext context, Widget child) {
                return Transform.scale(
                  scale: 1.06,
                  child: Opacity(opacity: 0.9, child: child),
                );
              },
              ghostBuilder: (BuildContext context, Widget child) {
                return Opacity(opacity: 0.3, child: child);
              },
            );
          },
        ),
        const SizedBox(height: 24),
        ReorderableGridView<String>.count(
          crossAxisCount: 3,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          shrinkWrap: true,
          groupId: 'tasks',
          items: done,
          onReorder: (int oldIndex, int newIndex) {
            setState(() {
              final String moved = done.removeAt(oldIndex);
              done.insert(newIndex, moved);
            });
          },
          onItemAdded: (String item, int index) {
            setState(() => done.insert(index, item));
          },
          onItemRemoved: (String item, int index) {
            setState(() => done.removeAt(index));
          },
          itemBuilder: (BuildContext context, String item, int index) {
            return DraggableItem(
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFF43A047),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(item),
              ),
            );
          },
        ),
      ],
    );
  }
}
```

Note that `onReorder(oldIndex, newIndex)` provides `newIndex` as the final insertion index after removing `oldIndex`, so `final item = items.removeAt(oldIndex); items.insert(newIndex, item);` works uniformly for both forward and backward moves.

### Locking Items in Position

Set `isLocked: true` on any `DraggableItem` to pin it in its slot. A locked item cannot be dragged, and other items dragged within or into the grid automatically flow around it without changing its index.

When locking items in the middle of a grid, prefer `onItemsUpdated` (which receives the updated list with all locked slots preserved) or use the static helpers `ReorderableGridView.reorderPreservingLocks`, `ReorderableGridView.insertPreservingLocks`, and `ReorderableGridView.removePreservingLocks`:

```dart
ReorderableGridView<Task>.count(
  crossAxisCount: 3,
  items: tasks,
  onItemsUpdated: (List<Task> updated) => setState(() => tasks = updated),
  itemBuilder: (BuildContext context, Task task, int index) {
    return DraggableItem(
      isLocked: task.isPinned,
      child: TaskCard(task),
    );
  },
)
```

### Controlling Allowed Target Indices with `canPlace`

Pass `canPlace` (`Map<Key, bool Function(int index)>`) together with `itemKeyBuilder` to control which target list indices each dragged item may be dropped at:

```dart
ReorderableGridView<Task>.count(
  crossAxisCount: 3,
  items: tasks,
  itemKeyBuilder: (Task task) => ValueKey<String>(task.id),
  canPlace: <Key, ReorderableGridCanPlace>{
    const ValueKey<String>('urgent'): (int index) => index < 3,
  },
  onItemsUpdated: (List<Task> updated) => setState(() => tasks = updated),
  itemBuilder: (BuildContext context, Task task, int index) {
    return DraggableItem(
      isLocked: task.isPinned,
      child: TaskCard(task),
    );
  },
)
```

- When hovering over an index where `canPlace` returns `false`, no drop slot opens and dropping at that index is blocked (without removing the item from a source grid).
- If `canPlace` returns `false` for all valid indices in a target grid, the grid rejects external drops upfront.
- `DraggableItem.isLocked` always takes precedence over `canPlace`: locked items cannot be dragged or displaced, and no item can be placed onto a locked slot even if `canPlace` returns `true` for that index.

See the `/example` folder for a complete interactive multi-grid demo.
