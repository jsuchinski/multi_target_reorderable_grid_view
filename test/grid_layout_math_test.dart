import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multi_target_reorderable_grid_view/src/grid_layout_math.dart';

void main() {
  group('GridLayoutMetrics', () {
    test('computes fixed crossAxisCount metrics and slot rects (LTR)', () {
      final GridLayoutMetrics metrics = GridLayoutMetrics.compute(
        availableWidth: 340,
        crossAxisCount: 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 20,
        childAspectRatio: 1.0,
        resolvedPadding: const EdgeInsets.all(10),
        textDirection: TextDirection.ltr,
      );

      // innerWidth = 340 - 20 = 320; total spacing = 20; cellWidth = 300 / 3 = 100
      expect(metrics.columns, 3);
      expect(metrics.cellWidth, 100);
      expect(metrics.cellHeight, 100);

      expect(metrics.slotRect(0), const Rect.fromLTWH(10, 10, 100, 100));
      expect(metrics.slotRect(1), const Rect.fromLTWH(120, 10, 100, 100));
      expect(metrics.slotRect(2), const Rect.fromLTWH(230, 10, 100, 100));
      expect(metrics.slotRect(3), const Rect.fromLTWH(10, 130, 100, 100));
    });

    test('mirrors columns in RTL', () {
      final GridLayoutMetrics metrics = GridLayoutMetrics.compute(
        availableWidth: 320,
        crossAxisCount: 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 2.0,
        resolvedPadding: EdgeInsets.zero,
        textDirection: TextDirection.rtl,
      );

      // cellWidth = (320 - 20) / 3 = 100; cellHeight = 100 / 2 = 50
      expect(metrics.cellWidth, 100);
      expect(metrics.cellHeight, 50);
      expect(metrics.slotRect(0), const Rect.fromLTWH(220, 0, 100, 50));
      expect(metrics.slotRect(1), const Rect.fromLTWH(110, 0, 100, 50));
      expect(metrics.slotRect(2), const Rect.fromLTWH(0, 0, 100, 50));
    });

    test('computes maxCrossAxisExtent column count and mainAxisExtent', () {
      final GridLayoutMetrics metrics = GridLayoutMetrics.compute(
        availableWidth: 320,
        maxCrossAxisExtent: 100,
        crossAxisSpacing: 10,
        mainAxisSpacing: 8,
        childAspectRatio: 1.0,
        mainAxisExtent: 75,
        resolvedPadding: EdgeInsets.zero,
        textDirection: TextDirection.ltr,
      );

      expect(metrics.columns, 3);
      expect(metrics.cellWidth, 100);
      expect(metrics.cellHeight, 75);

      final GridLayoutMetrics fourCols = GridLayoutMetrics.compute(
        availableWidth: 321,
        maxCrossAxisExtent: 100,
        crossAxisSpacing: 10,
        mainAxisSpacing: 8,
        childAspectRatio: 1.0,
        resolvedPadding: EdgeInsets.zero,
        textDirection: TextDirection.ltr,
      );
      expect(fourCols.columns, 4);
      expect(fourCols.cellWidth, lessThanOrEqualTo(100));
    });

    test('totalHeightForSlots handles empty and multi-row grids', () {
      final GridLayoutMetrics metrics = GridLayoutMetrics.compute(
        availableWidth: 210,
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 12,
        childAspectRatio: 1.0,
        resolvedPadding: const EdgeInsets.symmetric(vertical: 8),
        textDirection: TextDirection.ltr,
      );

      // cellWidth = 100, cellHeight = 100
      expect(metrics.totalHeightForSlots(0), 116);
      expect(metrics.totalHeightForSlots(0, emptyMinHeight: 60), 76);
      expect(metrics.totalHeightForSlots(2), 116);
      expect(metrics.totalHeightForSlots(3), 228);
      expect(metrics.totalHeightForSlots(4), 228);
    });

    test(
      'hoverIndexForLocalOffset maps points accurately with midpoint snap',
      () {
        final GridLayoutMetrics metrics = GridLayoutMetrics.compute(
          availableWidth: 320,
          crossAxisCount: 3,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.0,
          resolvedPadding: EdgeInsets.zero,
          textDirection: TextDirection.ltr,
        );

        // Slot 0: [0..100], gap: [100..110], Slot 1: [110..210]
        expect(
          metrics.hoverIndexForLocalOffset(const Offset(50, 50), maxIndex: 4),
          0,
        );
        expect(
          metrics.hoverIndexForLocalOffset(const Offset(104, 50), maxIndex: 4),
          0,
        );
        expect(
          metrics.hoverIndexForLocalOffset(const Offset(106, 50), maxIndex: 4),
          1,
        );
        expect(
          metrics.hoverIndexForLocalOffset(const Offset(50, 150), maxIndex: 4),
          3,
        );
        // Clamped past the end of items
        expect(
          metrics.hoverIndexForLocalOffset(const Offset(280, 150), maxIndex: 4),
          4,
        );
      },
    );

    test('visualIndexForItem maps all four drag states accurately', () {
      // Idle
      expect(
        GridLayoutMetrics.visualIndexForItem(
          itemIndex: 2,
          draggingSourceIndex: null,
          hoverIndex: null,
          isHoveringSelf: false,
          externalHoverIndex: null,
        ),
        2,
      );

      // Same-grid forward drag: source=1 -> hover=3 (items: [0, 2, 3, _, 4])
      final List<int?> forwardMap = List<int?>.generate(
        5,
        (int i) => GridLayoutMetrics.visualIndexForItem(
          itemIndex: i,
          draggingSourceIndex: 1,
          hoverIndex: 3,
          isHoveringSelf: true,
          externalHoverIndex: null,
        ),
      );
      expect(forwardMap, <int?>[0, null, 1, 2, 4]);

      // Same-grid backward drag: source=3 -> hover=1 (items: [0, _, 1, 2, 4])
      final List<int?> backwardMap = List<int?>.generate(
        5,
        (int i) => GridLayoutMetrics.visualIndexForItem(
          itemIndex: i,
          draggingSourceIndex: 3,
          hoverIndex: 1,
          isHoveringSelf: true,
          externalHoverIndex: null,
        ),
      );
      expect(backwardMap, <int?>[0, 2, 3, null, 4]);

      // Outside source grid: all items return to original slots (ghost at 1)
      final List<int?> outsideMap = List<int?>.generate(
        5,
        (int i) => GridLayoutMetrics.visualIndexForItem(
          itemIndex: i,
          draggingSourceIndex: 1,
          hoverIndex: null,
          isHoveringSelf: false,
          externalHoverIndex: null,
        ),
      );
      expect(outsideMap, <int?>[0, 1, 2, 3, 4]);

      // External hover at index 1 in 3-item grid: [0, _, 1, 2]
      final List<int?> externalMap = List<int?>.generate(
        3,
        (int i) => GridLayoutMetrics.visualIndexForItem(
          itemIndex: i,
          draggingSourceIndex: null,
          hoverIndex: null,
          isHoveringSelf: false,
          externalHoverIndex: 1,
        ),
      );
      expect(externalMap, <int?>[0, 2, 3]);
    });

    test(
      'hoverIndexForLocalOffset snaps past locked indices to nearest unlocked slot',
      () {
        final GridLayoutMetrics metrics = GridLayoutMetrics.compute(
          availableWidth: 210,
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.0,
          resolvedPadding: EdgeInsets.zero,
          textDirection: TextDirection.ltr,
        );

        // Slot 0: (0, 0), Slot 1 (LOCKED): (110, 0), Slot 2: (0, 110), Slot 3: (110, 110)
        expect(
          metrics.hoverIndexForLocalOffset(
            const Offset(125, 50),
            maxIndex: 3,
            lockedIndices: const <int>{1},
          ),
          0,
        );
        expect(
          metrics.hoverIndexForLocalOffset(
            const Offset(160, 95),
            maxIndex: 3,
            lockedIndices: const <int>{1},
          ),
          3,
        );

        // All items locked -> external drop snaps to append slot (maxIndex = 2)
        expect(
          metrics.hoverIndexForLocalOffset(
            const Offset(50, 50),
            maxIndex: 2,
            lockedIndices: const <int>{0, 1},
          ),
          2,
        );
      },
    );

    test(
      'computeVisualIndices keeps locked items pinned while unlocked flow around',
      () {
        // [A(0), B*(1), C(2), D(3), E*(4), F(5)], dragging F(5) to 0
        expect(
          GridLayoutMetrics.computeVisualIndices(
            itemCount: 6,
            draggingSourceIndex: 5,
            hoverIndex: 0,
            isHoveringSelf: true,
            externalHoverIndex: null,
            lockedIndices: const <int>{1, 4},
          ),
          <int?>[2, 1, 3, 5, 4, null],
        );

        // Same list, dragging A(0) to 5
        expect(
          GridLayoutMetrics.computeVisualIndices(
            itemCount: 6,
            draggingSourceIndex: 0,
            hoverIndex: 5,
            isHoveringSelf: true,
            externalHoverIndex: null,
            lockedIndices: const <int>{1, 4},
          ),
          <int?>[null, 1, 0, 2, 4, 3],
        );

        // External hover at 0 in [B0(0), B1*(1), B2(2)]
        expect(
          GridLayoutMetrics.computeVisualIndices(
            itemCount: 3,
            draggingSourceIndex: null,
            hoverIndex: null,
            isHoveringSelf: false,
            externalHoverIndex: 0,
            lockedIndices: const <int>{1},
          ),
          <int?>[2, 1, 3],
        );
      },
    );

    test('lock-preserving list helpers keep locked items pinned', () {
      final List<String> items = <String>['A', 'B*', 'C', 'D', 'E*', 'F'];
      expect(
        GridLayoutMetrics.reorderPreservingLocks<String>(
          items,
          5,
          0,
          lockedIndices: const <int>{1, 4},
        ),
        <String>['F', 'B*', 'A', 'C', 'E*', 'D'],
      );

      expect(
        GridLayoutMetrics.reorderPreservingLocks<String>(
          items,
          0,
          5,
          isLocked: (String item) => item.endsWith('*'),
        ),
        <String>['C', 'B*', 'D', 'F', 'E*', 'A'],
      );

      expect(
        GridLayoutMetrics.insertPreservingLocks<String>(
          <String>['A', 'B*', 'C'],
          'X',
          0,
          lockedIndices: const <int>{1},
        ),
        <String>['X', 'B*', 'A', 'C'],
      );

      expect(
        GridLayoutMetrics.removePreservingLocks<String>(
          <String>['A', 'B*', 'C', 'D'],
          0,
          lockedIndices: const <int>{1},
        ),
        <String>['C', 'B*', 'D'],
      );

      // When removing shrinks list past trailing locked index, clamp gracefully
      expect(
        GridLayoutMetrics.removePreservingLocks<String>(
          <String>['A', 'B*'],
          0,
          lockedIndices: const <int>{1},
        ),
        <String>['B*'],
      );
    });
  });
}
