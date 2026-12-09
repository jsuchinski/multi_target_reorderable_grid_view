import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Pure geometry and slot-mapping calculations for a reorderable grid.
class GridLayoutMetrics {
  /// Creates computed layout metrics for the given container and grid settings.
  factory GridLayoutMetrics.compute({
    required double availableWidth,
    int? crossAxisCount,
    double? maxCrossAxisExtent,
    required double crossAxisSpacing,
    required double mainAxisSpacing,
    required double childAspectRatio,
    double? mainAxisExtent,
    required EdgeInsets resolvedPadding,
    required TextDirection textDirection,
  }) {
    assert(
      (crossAxisCount != null) ^ (maxCrossAxisExtent != null),
      'Provide either crossAxisCount or maxCrossAxisExtent, not both.',
    );
    assert(
      crossAxisCount == null || crossAxisCount > 0,
      'crossAxisCount must be greater than 0.',
    );
    assert(
      maxCrossAxisExtent == null || maxCrossAxisExtent > 0,
      'maxCrossAxisExtent must be greater than 0.',
    );
    assert(childAspectRatio > 0, 'childAspectRatio must be greater than 0.');
    assert(
      mainAxisExtent == null || mainAxisExtent > 0,
      'mainAxisExtent must be greater than 0.',
    );

    final double innerWidth = math.max(
      0.0,
      availableWidth - resolvedPadding.horizontal,
    );

    final int columns;
    if (crossAxisCount != null) {
      columns = math.max(1, crossAxisCount);
    } else {
      final double divisor = maxCrossAxisExtent! + crossAxisSpacing;
      final double rawColumns = divisor > 0
          ? (innerWidth + crossAxisSpacing) / divisor
          : 1.0;
      columns = math.max(1, (rawColumns - 1e-9).ceil());
    }

    final double totalCrossSpacing = crossAxisSpacing * (columns - 1);
    final double cellWidth = math.max(
      0.0,
      (innerWidth - totalCrossSpacing) / columns,
    );
    final double cellHeight = mainAxisExtent ?? (cellWidth / childAspectRatio);

    return GridLayoutMetrics._(
      columns: columns,
      cellWidth: cellWidth,
      cellHeight: cellHeight,
      crossAxisSpacing: crossAxisSpacing,
      mainAxisSpacing: mainAxisSpacing,
      resolvedPadding: resolvedPadding,
      textDirection: textDirection,
    );
  }

  const GridLayoutMetrics._({
    required this.columns,
    required this.cellWidth,
    required this.cellHeight,
    required this.crossAxisSpacing,
    required this.mainAxisSpacing,
    required this.resolvedPadding,
    required this.textDirection,
  });

  /// Number of columns in the grid.
  final int columns;

  /// Width of each grid cell.
  final double cellWidth;

  /// Height of each grid cell.
  final double cellHeight;

  /// Horizontal spacing between columns.
  final double crossAxisSpacing;

  /// Vertical spacing between rows.
  final double mainAxisSpacing;

  /// Resolved LTR/RTL padding around the grid content.
  final EdgeInsets resolvedPadding;

  /// Text direction used to resolve horizontal column placement.
  final TextDirection textDirection;

  /// Size of a single grid cell.
  Size get cellSize => Size(cellWidth, cellHeight);

  double get _pitchX => cellWidth + crossAxisSpacing;
  double get _pitchY => cellHeight + mainAxisSpacing;

  /// Returns the bounding rectangle for [visualIndex] inside the grid's inner
  /// coordinate space.
  Rect slotRect(int visualIndex) {
    assert(visualIndex >= 0, 'visualIndex must be non-negative.');
    final int row = visualIndex ~/ columns;
    final int logicalCol = visualIndex % columns;
    final int visualCol = textDirection == TextDirection.rtl
        ? (columns - 1 - logicalCol)
        : logicalCol;

    final double left = resolvedPadding.left + visualCol * _pitchX;
    final double top = resolvedPadding.top + row * _pitchY;
    return Rect.fromLTWH(left, top, cellWidth, cellHeight);
  }

  /// Total vertical height needed to render [slotCount] slots.
  ///
  /// When [slotCount] is 0, ensures a hit-testable drop target height using
  /// [emptyMinHeight] (defaults to one cell height).
  double totalHeightForSlots(int slotCount, {double? emptyMinHeight}) {
    if (slotCount <= 0) {
      return resolvedPadding.vertical + (emptyMinHeight ?? cellHeight);
    }
    final int rows = (slotCount + columns - 1) ~/ columns;
    return resolvedPadding.vertical +
        rows * cellHeight +
        math.max(0, rows - 1) * mainAxisSpacing;
  }

  /// Maps a [localPoint] inside the grid content box to a target slot index in
  /// `[0, maxIndex]`, skipping any slots in [lockedIndices] by snapping to the
  /// nearest unlocked candidate slot.
  int hoverIndexForLocalOffset(
    Offset localPoint, {
    required int maxIndex,
    Set<int> lockedIndices = const <int>{},
  }) {
    if (maxIndex <= 0) {
      return 0;
    }

    final double relX = localPoint.dx - resolvedPadding.left;
    final double relY = localPoint.dy - resolvedPadding.top;

    final int visualCol = _pitchX > 0
        ? ((relX + crossAxisSpacing / 2) / _pitchX).floor().clamp(
            0,
            columns - 1,
          )
        : 0;
    final int logicalCol = textDirection == TextDirection.rtl
        ? (columns - 1 - visualCol)
        : visualCol;

    final int maxRow = maxIndex ~/ columns;
    final int row = _pitchY > 0
        ? ((relY + mainAxisSpacing / 2) / _pitchY).floor().clamp(0, maxRow)
        : 0;

    final int rawIndex = (row * columns + logicalCol).clamp(0, maxIndex);
    if (!lockedIndices.contains(rawIndex)) {
      return rawIndex;
    }

    int? bestIndex;
    double bestDistSq = double.infinity;
    for (int candidate = 0; candidate <= maxIndex; candidate++) {
      if (lockedIndices.contains(candidate)) {
        continue;
      }
      final Offset center = slotRect(candidate).center;
      final double dx = localPoint.dx - center.dx;
      final double dy = localPoint.dy - center.dy;
      final double distSq = dx * dx + dy * dy;
      if (distSq < bestDistSq) {
        bestDistSq = distSq;
        bestIndex = candidate;
      }
    }
    return bestIndex ?? rawIndex;
  }

  /// Computes visual slot indices for all items in a grid of length
  /// [itemCount], keeping every index in [lockedIndices] pinned at its own
  /// slot while unlocked items flow around them.
  ///
  /// An entry is `null` if that item is currently collapsed under the pointer
  /// while hovering inside its own grid.
  static List<int?> computeVisualIndices({
    required int itemCount,
    required int? draggingSourceIndex,
    required int? hoverIndex,
    required bool isHoveringSelf,
    required int? externalHoverIndex,
    Set<int> lockedIndices = const <int>{},
  }) {
    if (itemCount <= 0) {
      return const <int?>[];
    }

    if (draggingSourceIndex != null) {
      if (!isHoveringSelf || hoverIndex == null) {
        // Dragged outside source grid: all items occupy their original slots,
        // and the source slot displays the ghost view.
        return List<int?>.generate(itemCount, (int i) => i);
      }

      final List<int?> result = List<int?>.filled(itemCount, null);
      final List<int> unlockedSlots = <int>[];
      final List<int> unlockedItems = <int>[];

      for (int i = 0; i < itemCount; i++) {
        if (lockedIndices.contains(i)) {
          result[i] = i;
        } else {
          unlockedSlots.add(i);
          if (i != draggingSourceIndex) {
            unlockedItems.add(i);
          }
        }
      }

      if (unlockedSlots.isEmpty) {
        return List<int?>.generate(itemCount, (int i) => i);
      }

      int hoverPos = unlockedSlots.indexOf(hoverIndex);
      if (hoverPos == -1) {
        hoverPos = unlockedSlots.indexOf(draggingSourceIndex);
        if (hoverPos == -1) {
          hoverPos = 0;
        }
      }

      for (int k = 0; k < unlockedItems.length; k++) {
        final int itemIdx = unlockedItems[k];
        result[itemIdx] = unlockedSlots[k < hoverPos ? k : k + 1];
      }
      return result;
    }

    if (externalHoverIndex != null) {
      final List<int?> result = List<int?>.filled(itemCount, null);
      final List<int> unlockedSlots = <int>[];
      final List<int> unlockedItems = <int>[];

      for (int s = 0; s <= itemCount; s++) {
        if (s < itemCount && lockedIndices.contains(s)) {
          result[s] = s;
        } else {
          unlockedSlots.add(s);
          if (s < itemCount) {
            unlockedItems.add(s);
          }
        }
      }

      int hoverPos = unlockedSlots.indexOf(externalHoverIndex);
      if (hoverPos == -1) {
        hoverPos = unlockedSlots.length - 1;
      }

      for (int k = 0; k < unlockedItems.length; k++) {
        final int itemIdx = unlockedItems[k];
        result[itemIdx] = unlockedSlots[k < hoverPos ? k : k + 1];
      }
      return result;
    }

    return List<int?>.generate(itemCount, (int i) => i);
  }

  /// Computes the visual slot index for an item at [itemIndex] in the source
  /// list, or `null` if the item is currently collapsed under the pointer
  /// while hovering inside its own grid.
  static int? visualIndexForItem({
    required int itemIndex,
    required int? draggingSourceIndex,
    required int? hoverIndex,
    required bool isHoveringSelf,
    required int? externalHoverIndex,
    Set<int> lockedIndices = const <int>{},
    int? itemCount,
  }) {
    if (lockedIndices.isNotEmpty) {
      final int inferredCount =
          itemCount ??
          (math.max(
                itemIndex,
                math.max(
                  draggingSourceIndex ?? 0,
                  math.max(hoverIndex ?? 0, externalHoverIndex ?? 0),
                ),
              ) +
              1);
      final List<int?> all = computeVisualIndices(
        itemCount: inferredCount,
        draggingSourceIndex: draggingSourceIndex,
        hoverIndex: hoverIndex,
        isHoveringSelf: isHoveringSelf,
        externalHoverIndex: externalHoverIndex,
        lockedIndices: lockedIndices,
      );
      return all[itemIndex];
    }

    if (draggingSourceIndex != null) {
      if (isHoveringSelf && hoverIndex != null) {
        if (itemIndex == draggingSourceIndex) {
          return null;
        }
        final int collapsedIndex = itemIndex < draggingSourceIndex
            ? itemIndex
            : itemIndex - 1;
        return collapsedIndex < hoverIndex
            ? collapsedIndex
            : collapsedIndex + 1;
      }
      return itemIndex;
    }

    if (externalHoverIndex != null) {
      return itemIndex < externalHoverIndex ? itemIndex : itemIndex + 1;
    }

    return itemIndex;
  }

  /// Resolves the effective set of locked indices combining explicit
  /// [lockedIndices] and any items matching [isLocked].
  static Set<int> resolveLockedIndices<E>(
    List<E> items, {
    Set<int> lockedIndices = const <int>{},
    bool Function(E item)? isLocked,
  }) {
    return <int>{
      for (final int idx in lockedIndices)
        if (idx >= 0 && idx < items.length) idx,
      if (isLocked != null)
        for (int i = 0; i < items.length; i++)
          if (isLocked(items[i])) i,
    };
  }

  /// Reorders [items] moving [oldIndex] to [newIndex] while keeping every item
  /// at [lockedIndices] (or matching [isLocked]) pinned at its index.
  static List<E> reorderPreservingLocks<E>(
    List<E> items,
    int oldIndex,
    int newIndex, {
    Set<int> lockedIndices = const <int>{},
    bool Function(E item)? isLocked,
  }) {
    final Set<int> effectiveLocked = resolveLockedIndices(
      items,
      lockedIndices: lockedIndices,
      isLocked: isLocked,
    );
    if (oldIndex < 0 ||
        oldIndex >= items.length ||
        newIndex < 0 ||
        newIndex >= items.length ||
        oldIndex == newIndex ||
        effectiveLocked.contains(oldIndex) ||
        effectiveLocked.contains(newIndex)) {
      return List<E>.of(items);
    }

    if (effectiveLocked.isEmpty) {
      final List<E> result = List<E>.of(items);
      final E moved = result.removeAt(oldIndex);
      result.insert(newIndex, moved);
      return result;
    }

    final List<int> unlockedSlots = <int>[];
    final List<E> unlockedItems = <E>[];
    for (int i = 0; i < items.length; i++) {
      if (!effectiveLocked.contains(i)) {
        unlockedSlots.add(i);
        unlockedItems.add(items[i]);
      }
    }

    final int oldPos = unlockedSlots.indexOf(oldIndex);
    final int newPos = unlockedSlots.indexOf(newIndex);
    final E moved = unlockedItems.removeAt(oldPos);
    unlockedItems.insert(newPos, moved);

    final List<E> result = List<E>.of(items);
    for (int k = 0; k < unlockedSlots.length; k++) {
      result[unlockedSlots[k]] = unlockedItems[k];
    }
    return result;
  }

  /// Inserts [newItem] at [targetIndex] while keeping every existing item at
  /// [lockedIndices] (or matching [isLocked]) pinned at its index.
  static List<E> insertPreservingLocks<E>(
    List<E> items,
    E newItem,
    int targetIndex, {
    Set<int> lockedIndices = const <int>{},
    bool Function(E item)? isLocked,
  }) {
    final Set<int> effectiveLocked = resolveLockedIndices(
      items,
      lockedIndices: lockedIndices,
      isLocked: isLocked,
    );
    final int clampedTarget = targetIndex.clamp(0, items.length);
    if (effectiveLocked.isEmpty) {
      return List<E>.of(items)..insert(clampedTarget, newItem);
    }

    final List<int> unlockedSlots = <int>[];
    final List<E> unlockedItems = <E>[];
    for (int s = 0; s <= items.length; s++) {
      if (s < items.length && effectiveLocked.contains(s)) {
        continue;
      }
      unlockedSlots.add(s);
      if (s < items.length) {
        unlockedItems.add(items[s]);
      }
    }

    int insertPos = unlockedSlots.indexOf(clampedTarget);
    if (insertPos == -1) {
      insertPos = unlockedSlots.indexWhere((int slot) => slot > clampedTarget);
      if (insertPos == -1) {
        insertPos = unlockedSlots.length - 1;
      }
    }
    unlockedItems.insert(insertPos, newItem);

    final List<E> result = <E>[];
    int unlockedCursor = 0;
    for (int s = 0; s <= items.length; s++) {
      if (s < items.length && effectiveLocked.contains(s)) {
        result.add(items[s]);
      } else {
        result.add(unlockedItems[unlockedCursor++]);
      }
    }
    return result;
  }

  /// Removes the item at [removeIndex] while keeping remaining items at
  /// [lockedIndices] (or matching [isLocked]) pinned at their indices whenever
  /// those indices remain within bounds of the shortened list.
  static List<E> removePreservingLocks<E>(
    List<E> items,
    int removeIndex, {
    Set<int> lockedIndices = const <int>{},
    bool Function(E item)? isLocked,
  }) {
    if (removeIndex < 0 || removeIndex >= items.length) {
      return List<E>.of(items);
    }

    final Set<int> effectiveLocked = resolveLockedIndices(
      items,
      lockedIndices: lockedIndices,
      isLocked: isLocked,
    );
    if (effectiveLocked.isEmpty) {
      return List<E>.of(items)..removeAt(removeIndex);
    }

    final int newLength = items.length - 1;
    final Set<int> pinnedSlots = <int>{
      for (final int idx in effectiveLocked)
        if (idx != removeIndex && idx < newLength) idx,
    };

    final List<E> unpinnedItems = <E>[];
    for (int i = 0; i < items.length; i++) {
      if (i == removeIndex || pinnedSlots.contains(i)) {
        continue;
      }
      unpinnedItems.add(items[i]);
    }

    final List<E> result = <E>[];
    int unpinnedCursor = 0;
    for (int s = 0; s < newLength; s++) {
      if (pinnedSlots.contains(s)) {
        result.add(items[s]);
      } else {
        result.add(unpinnedItems[unpinnedCursor++]);
      }
    }
    return result;
  }
}
