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
  /// `[0, maxIndex]`.
  int hoverIndexForLocalOffset(Offset localPoint, {required int maxIndex}) {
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

    final int rawIndex = row * columns + logicalCol;
    return rawIndex.clamp(0, maxIndex);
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
  }) {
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
      // Dragged outside source grid: all items occupy their original slots,
      // and the source slot displays the ghost view.
      return itemIndex;
    }

    if (externalHoverIndex != null) {
      return itemIndex < externalHoverIndex ? itemIndex : itemIndex + 1;
    }

    return itemIndex;
  }
}
