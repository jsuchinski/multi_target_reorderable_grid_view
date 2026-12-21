import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multi_target_reorderable_grid_view/multi_target_reorderable_grid_view.dart';

class _TestOverlayHost extends StatefulWidget {
  const _TestOverlayHost({required this.child});

  final Widget child;

  @override
  State<_TestOverlayHost> createState() => _TestOverlayHostState();
}

class _TestOverlayHostState extends State<_TestOverlayHost> {
  late final OverlayEntry _entry;

  @override
  void initState() {
    super.initState();
    _entry = OverlayEntry(
      builder: (BuildContext context) {
        return Align(alignment: Alignment.topLeft, child: widget.child);
      },
    );
  }

  @override
  void didUpdateWidget(_TestOverlayHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    _entry.markNeedsBuild();
  }

  @override
  Widget build(BuildContext context) {
    return Overlay(initialEntries: <OverlayEntry>[_entry]);
  }
}

Widget _wrapApp(Widget child) {
  return Directionality(
    textDirection: TextDirection.ltr,
    child: MediaQuery(
      data: const MediaQueryData(size: Size(800, 600)),
      child: _TestOverlayHost(child: child),
    ),
  );
}

Widget _tileBox(String label, {Key? key}) {
  return Container(
    key: key,
    alignment: Alignment.center,
    color: const Color(0xFF42A5F5),
    child: Text(label),
  );
}

void main() {
  group('ReorderableGridView & DraggableItem', () {
    testWidgets('renders items in grid layout and supports wrap rows', (
      WidgetTester tester,
    ) async {
      final List<String> items = <String>['A', 'B', 'C', 'D', 'E'];

      await tester.pumpWidget(
        _wrapApp(
          SizedBox(
            width: 320,
            child: ReorderableGridView<String>.count(
              crossAxisCount: 3,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              shrinkWrap: true,
              items: items,
              itemBuilder: (BuildContext context, String item, int index) {
                return DraggableItem(
                  child: _tileBox(item, key: ValueKey<String>('tile_$item')),
                );
              },
            ),
          ),
        ),
      );

      expect(
        tester.getRect(find.byKey(const ValueKey<String>('tile_A'))),
        const Rect.fromLTWH(0, 0, 100, 100),
      );
      expect(
        tester.getRect(find.byKey(const ValueKey<String>('tile_C'))),
        const Rect.fromLTWH(220, 0, 100, 100),
      );
      expect(
        tester.getRect(find.byKey(const ValueKey<String>('tile_D'))),
        const Rect.fromLTWH(0, 110, 100, 100),
      );
      expect(
        tester.getRect(find.byKey(const ValueKey<String>('tile_E'))),
        const Rect.fromLTWH(110, 110, 100, 100),
      );
    });

    testWidgets(
      'reorders item within same grid, animates free slot & wrap reflow',
      (WidgetTester tester) async {
        List<String> items = <String>['A', 'B', 'C', 'D', 'E'];
        final List<(int, int)> reorders = <(int, int)>[];

        await tester.pumpWidget(
          _wrapApp(
            StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return SizedBox(
                  width: 320,
                  child: ReorderableGridView<String>.count(
                    crossAxisCount: 3,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    shrinkWrap: true,
                    items: items,
                    dropPlaceholderBuilder:
                        (BuildContext context, Size size, String item) {
                          return Container(
                            key: const ValueKey<String>('drop_placeholder'),
                            color: const Color(0x22000000),
                          );
                        },
                    onReorder: (int oldIndex, int newIndex) {
                      reorders.add((oldIndex, newIndex));
                      setState(() {
                        final String moved = items.removeAt(oldIndex);
                        items.insert(newIndex, moved);
                      });
                    },
                    itemBuilder:
                        (BuildContext context, String item, int index) {
                          return DraggableItem(
                            child: _tileBox(
                              item,
                              key: ValueKey<String>('tile_$item'),
                            ),
                          );
                        },
                  ),
                );
              },
            ),
          ),
        );

        // Start dragging 'B' (center at (160, 50))
        final TestGesture gesture = await tester.startGesture(
          const Offset(160, 50),
        );
        await tester.pump();
        // Move to slot 3 (row 1, col 0 -> center (50, 160))
        await gesture.moveTo(const Offset(50, 160));
        await tester.pumpAndSettle();

        // While hovering inside own grid: no ghost, drop placeholder opens at slot 3
        expect(
          find.byKey(const ValueKey<String>('drop_placeholder')),
          findsOneWidget,
        );
        expect(
          tester.getRect(
            find.byKey(const ValueKey<String>('drop_placeholder')),
          ),
          const Rect.fromLTWH(0, 110, 100, 100),
        );

        // C wrapped back to slot 1, D wrapped up from row 1 to slot 2 (row 0 col 2)!
        expect(
          tester.getTopLeft(find.byKey(const ValueKey<String>('tile_C'))),
          const Offset(110, 0),
        );
        expect(
          tester.getTopLeft(find.byKey(const ValueKey<String>('tile_D'))),
          const Offset(220, 0),
        );
        expect(
          tester.getTopLeft(find.byKey(const ValueKey<String>('tile_E'))),
          const Offset(110, 110),
        );

        // Drop B at slot 3
        await gesture.up();
        await tester.pumpAndSettle();

        expect(reorders, <(int, int)>[(1, 3)]);
        expect(items, <String>['A', 'C', 'D', 'B', 'E']);
        expect(
          tester.getTopLeft(find.byKey(const ValueKey<String>('tile_B'))),
          const Offset(0, 110),
        );
      },
    );

    testWidgets(
      'shows ghost in original place when dragged outside DragTarget, hides on return or cancel',
      (WidgetTester tester) async {
        final List<String> items = <String>['A', 'B', 'C', 'D'];
        bool reorderCalled = false;

        await tester.pumpWidget(
          _wrapApp(
            SizedBox(
              width: 400,
              height: 400,
              child: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: 210,
                  child: ReorderableGridView<String>.count(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    shrinkWrap: true,
                    items: items,
                    onReorder: (int oldIndex, int newIndex) {
                      reorderCalled = true;
                    },
                    itemBuilder:
                        (BuildContext context, String item, int index) {
                          return DraggableItem(
                            feedbackBuilder:
                                (
                                  BuildContext ctx,
                                  Widget child,
                                  DragItemHoverState hoverState,
                                ) {
                                  return Container(
                                    key: ValueKey<String>('feedback_$item'),
                                    child: child,
                                  );
                                },
                            ghostBuilder: (BuildContext ctx, Widget child) {
                              return Container(
                                key: ValueKey<String>('ghost_$item'),
                                child: child,
                              );
                            },
                            child: _tileBox(
                              item,
                              key: ValueKey<String>('tile_$item'),
                            ),
                          );
                        },
                  ),
                ),
              ),
            ),
          ),
        );

        // Pick up 'B' at (160, 50)
        final TestGesture gesture = await tester.startGesture(
          const Offset(160, 50),
        );
        await tester.pump();
        expect(
          find.byKey(const ValueKey<String>('feedback_B')),
          findsOneWidget,
        );
        // Inside own grid: no ghost yet
        expect(find.byKey(const ValueKey<String>('ghost_B')), findsNothing);

        // Drag outside the 210x210 grid to (320, 300)
        await gesture.moveTo(const Offset(320, 300));
        await tester.pumpAndSettle();

        // Ghost of B appears in B's original slot (110, 0)
        final Finder ghostFinder = find.byKey(
          const ValueKey<String>('ghost_B'),
        );
        expect(ghostFinder, findsOneWidget);
        expect(
          tester.getRect(ghostFinder),
          const Rect.fromLTWH(110, 0, 100, 100),
        );

        // C and D stay in their original positions (row 1)
        expect(
          tester.getTopLeft(find.byKey(const ValueKey<String>('tile_C'))),
          const Offset(0, 110),
        );
        expect(
          tester.getTopLeft(find.byKey(const ValueKey<String>('tile_D'))),
          const Offset(110, 110),
        );

        // Move back inside grid over slot 0 (50, 50) -> ghost disappears
        await gesture.moveTo(const Offset(50, 50));
        await tester.pumpAndSettle();
        expect(ghostFinder, findsNothing);
        expect(
          tester.getTopLeft(find.byKey(const ValueKey<String>('tile_A'))),
          const Offset(110, 0),
        );

        // Drag back outside and release to cancel
        await gesture.moveTo(const Offset(320, 300));
        await tester.pumpAndSettle();
        expect(ghostFinder, findsOneWidget);

        await gesture.up();
        await tester.pumpAndSettle();

        expect(ghostFinder, findsNothing);
        expect(reorderCalled, isFalse);
        expect(
          tester.getTopLeft(find.byKey(const ValueKey<String>('tile_B'))),
          const Offset(110, 0),
        );
      },
    );

    testWidgets(
      'transfers item from Grid A to Grid B and removes ghost on drop',
      (WidgetTester tester) async {
        final List<String> itemsA = <String>['A0', 'A1', 'A2'];
        final List<String> itemsB = <String>['B0', 'B1'];

        await tester.pumpWidget(
          _wrapApp(
            StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return SizedBox(
                  width: 320,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      ReorderableGridView<String>.count(
                        key: const ValueKey<String>('grid_A'),
                        crossAxisCount: 3,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        shrinkWrap: true,
                        items: itemsA,
                        onReorder: (int oldIdx, int newIdx) {
                          setState(() {
                            final String moved = itemsA.removeAt(oldIdx);
                            itemsA.insert(newIdx, moved);
                          });
                        },
                        onItemAdded: (String item, int index) {
                          setState(() => itemsA.insert(index, item));
                        },
                        onItemRemoved: (String item, int index) {
                          setState(() => itemsA.removeAt(index));
                        },
                        itemBuilder:
                            (BuildContext context, String item, int index) {
                              return DraggableItem(
                                ghostBuilder: (BuildContext ctx, Widget child) {
                                  return Container(
                                    key: ValueKey<String>('ghost_$item'),
                                    child: child,
                                  );
                                },
                                child: _tileBox(
                                  item,
                                  key: ValueKey<String>('tile_$item'),
                                ),
                              );
                            },
                      ),
                      const SizedBox(height: 40),
                      ReorderableGridView<String>.count(
                        key: const ValueKey<String>('grid_B'),
                        crossAxisCount: 3,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        shrinkWrap: true,
                        items: itemsB,
                        onReorder: (int oldIdx, int newIdx) {
                          setState(() {
                            final String moved = itemsB.removeAt(oldIdx);
                            itemsB.insert(newIdx, moved);
                          });
                        },
                        onItemAdded: (String item, int index) {
                          setState(() => itemsB.insert(index, item));
                        },
                        onItemRemoved: (String item, int index) {
                          setState(() => itemsB.removeAt(index));
                        },
                        itemBuilder:
                            (BuildContext context, String item, int index) {
                              return DraggableItem(
                                child: _tileBox(
                                  item,
                                  key: ValueKey<String>('tile_$item'),
                                ),
                              );
                            },
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );

        // Grid A is y=[0..100]; gap is [100..140]; Grid B is y=[140..240]
        // Drag A1 from (160, 50)
        final TestGesture gesture = await tester.startGesture(
          const Offset(160, 50),
        );
        await tester.pump();

        // Move into Grid B slot 1 (between B0 and B1 -> center (160, 190))
        await gesture.moveTo(const Offset(160, 190));
        await tester.pumpAndSettle();

        // Ghost of A1 is still visible in Grid A's original slot!
        expect(find.byKey(const ValueKey<String>('ghost_A1')), findsOneWidget);
        expect(
          tester.getRect(find.byKey(const ValueKey<String>('ghost_A1'))),
          const Rect.fromLTWH(110, 0, 100, 100),
        );

        // Meanwhile in Grid B, B1 shifted right to slot 2 (x = 220) to make space!
        expect(
          tester.getTopLeft(find.byKey(const ValueKey<String>('tile_B0'))),
          const Offset(0, 140),
        );
        expect(
          tester.getTopLeft(find.byKey(const ValueKey<String>('tile_B1'))),
          const Offset(220, 140),
        );

        // Drop into Grid B
        await gesture.up();
        await tester.pumpAndSettle();

        expect(itemsA, <String>['A0', 'A2']);
        expect(itemsB, <String>['B0', 'A1', 'B1']);
        // Ghost disappeared!
        expect(find.byKey(const ValueKey<String>('ghost_A1')), findsNothing);
        // A2 slid into slot 1 in Grid A
        expect(
          tester.getTopLeft(find.byKey(const ValueKey<String>('tile_A2'))),
          const Offset(110, 0),
        );
        // A1 sits at slot 1 in Grid B
        expect(
          tester.getTopLeft(find.byKey(const ValueKey<String>('tile_A1'))),
          const Offset(110, 140),
        );
      },
    );

    testWidgets('respects groupId filtering and onWillAcceptItem rejection', (
      WidgetTester tester,
    ) async {
      final List<String> itemsA = <String>['A0', 'A1'];
      final List<String> itemsB = <String>['B0'];
      final List<String> itemsC = <String>['C0'];

      await tester.pumpWidget(
        _wrapApp(
          StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return SizedBox(
                width: 320,
                child: Column(
                  children: <Widget>[
                    ReorderableGridView<String>.count(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      shrinkWrap: true,
                      groupId: 'group_1',
                      items: itemsA,
                      onItemRemoved: (String item, int idx) =>
                          setState(() => itemsA.removeAt(idx)),
                      itemBuilder: (_, String item, _) =>
                          _tileBox(item, key: ValueKey<String>('tile_$item')),
                    ),
                    const SizedBox(height: 20),
                    // Different groupId -> rejected
                    ReorderableGridView<String>.count(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      shrinkWrap: true,
                      groupId: 'group_2',
                      items: itemsB,
                      onItemAdded: (String item, int idx) =>
                          setState(() => itemsB.insert(idx, item)),
                      itemBuilder: (_, String item, _) =>
                          _tileBox(item, key: ValueKey<String>('tile_$item')),
                    ),
                    const SizedBox(height: 20),
                    // Same groupId, but onWillAcceptItem returns false -> rejected
                    ReorderableGridView<String>.count(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      shrinkWrap: true,
                      groupId: 'group_1',
                      items: itemsC,
                      onWillAcceptItem: (String item, int idx) => item != 'A0',
                      onItemAdded: (String item, int idx) =>
                          setState(() => itemsC.insert(idx, item)),
                      itemBuilder: (_, String item, _) =>
                          _tileBox(item, key: ValueKey<String>('tile_$item')),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );

      // Cell size = (320 - 10) / 2 = 155; Grid A y=[0..155]; Grid B y=[175..330]; Grid C y=[350..505]
      final TestGesture g1 = await tester.startGesture(const Offset(50, 50));
      await tester.pump();
      await g1.moveTo(const Offset(50, 220));
      await tester.pumpAndSettle();
      // B0 must NOT have shifted because group_2 rejects group_1
      expect(
        tester.getTopLeft(find.byKey(const ValueKey<String>('tile_B0'))),
        const Offset(0, 175),
      );
      await g1.up();
      await tester.pumpAndSettle();
      expect(itemsA, <String>['A0', 'A1']);
      expect(itemsB, <String>['B0']);

      // Try dropping A0 into Grid C (rejected by onWillAcceptItem)
      final TestGesture g2 = await tester.startGesture(const Offset(50, 50));
      await tester.pump();
      await g2.moveTo(const Offset(50, 400));
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.byKey(const ValueKey<String>('tile_C0'))),
        const Offset(0, 350),
      );
      await g2.up();
      await tester.pumpAndSettle();
      expect(itemsA, <String>['A0', 'A1']);
      expect(itemsC, <String>['C0']);
    });

    testWidgets('allows dropping into an empty target grid', (
      WidgetTester tester,
    ) async {
      final List<String> itemsA = <String>['A0', 'A1'];
      final List<String> itemsB = <String>[];

      await tester.pumpWidget(
        _wrapApp(
          StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return SizedBox(
                width: 210,
                child: Column(
                  children: <Widget>[
                    ReorderableGridView<String>.count(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      shrinkWrap: true,
                      items: itemsA,
                      onItemRemoved: (String item, int idx) =>
                          setState(() => itemsA.removeAt(idx)),
                      itemBuilder: (_, String item, _) =>
                          _tileBox(item, key: ValueKey<String>('tile_$item')),
                    ),
                    const SizedBox(height: 20),
                    ReorderableGridView<String>.count(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      shrinkWrap: true,
                      items: itemsB,
                      emptyBuilder: (_) => const Center(child: Text('Empty')),
                      onItemAdded: (String item, int idx) =>
                          setState(() => itemsB.insert(idx, item)),
                      itemBuilder: (_, String item, _) =>
                          _tileBox(item, key: ValueKey<String>('tile_$item')),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );

      expect(find.text('Empty'), findsOneWidget);

      final TestGesture gesture = await tester.startGesture(
        const Offset(50, 50),
      );
      await tester.pump();
      await gesture.moveTo(const Offset(50, 160));
      await tester.pumpAndSettle();
      // Empty builder hides while external item hovers
      expect(find.text('Empty'), findsNothing);

      await gesture.up();
      await tester.pumpAndSettle();

      expect(itemsA, <String>['A1']);
      expect(itemsB, <String>['A0']);
    });

    testWidgets(
      'supports GridDragTrigger.longPress and default DraggableItem builders',
      (WidgetTester tester) async {
        final List<String> items = <String>['A', 'B'];
        final List<(int, int)> reorders = <(int, int)>[];

        await tester.pumpWidget(
          _wrapApp(
            SizedBox(
              width: 300,
              height: 300,
              child: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: 210,
                  child: ReorderableGridView<String>.count(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    shrinkWrap: true,
                    dragTrigger: GridDragTrigger.longPress,
                    longPressDelay: const Duration(milliseconds: 300),
                    items: items,
                    onReorder: (int oldIdx, int newIdx) {
                      reorders.add((oldIdx, newIdx));
                      final String moved = items.removeAt(oldIdx);
                      items.insert(newIdx, moved);
                    },
                    itemBuilder: (_, String item, _) => DraggableItem(
                      child: _tileBox(
                        item,
                        key: ValueKey<String>('tile_$item'),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        // Quick drag before longPressDelay does NOT reorder
        final TestGesture quick = await tester.startGesture(
          const Offset(50, 50),
        );
        await tester.pump(const Duration(milliseconds: 50));
        await quick.moveTo(const Offset(160, 50));
        await quick.up();
        await tester.pumpAndSettle();
        expect(reorders, isEmpty);

        // Hold for longPressDelay, drag outside (default ghost renders), then drop at slot 1
        final TestGesture hold = await tester.startGesture(
          const Offset(50, 50),
        );
        await tester.pump(const Duration(milliseconds: 350));
        await hold.moveTo(const Offset(260, 260));
        await tester.pumpAndSettle();

        // Default ghost uses ColorFiltered + Opacity
        expect(find.byType(ColorFiltered), findsOneWidget);

        await hold.moveTo(const Offset(160, 50));
        await tester.pumpAndSettle();
        await hold.up();
        await tester.pumpAndSettle();

        expect(reorders, <(int, int)>[(0, 1)]);
        expect(items, <String>['B', 'A']);
      },
    );

    testWidgets('auto-scrolls scrollable grid when dragging near bottom edge', (
      WidgetTester tester,
    ) async {
      final ScrollController scrollController = ScrollController();
      addTearDown(scrollController.dispose);
      final List<int> items = List<int>.generate(12, (int i) => i);

      await tester.pumpWidget(
        _wrapApp(
          SizedBox(
            width: 210,
            height: 200,
            child: ReorderableGridView<int>.count(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              controller: scrollController,
              autoScrollEdgeExtent: 40,
              autoScrollSpeed: 400,
              items: items,
              onReorder: (int oldIdx, int newIdx) {
                final int moved = items.removeAt(oldIdx);
                items.insert(newIdx, moved);
              },
              itemBuilder: (_, int item, _) =>
                  _tileBox('$item', key: ValueKey<int>(item)),
            ),
          ),
        ),
      );

      expect(scrollController.offset, 0);

      // Drag item 0 near bottom edge (y = 190, within 40px of 200px viewport)
      final TestGesture gesture = await tester.startGesture(
        const Offset(50, 50),
      );
      await tester.pump();
      await gesture.moveTo(const Offset(50, 190));
      // Pump several animation ticks to let Ticker advance auto-scroll
      for (int i = 0; i < 15; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }

      expect(scrollController.offset, greaterThan(20));

      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets('standalone DraggableItem works with DragTarget<Object>', (
      WidgetTester tester,
    ) async {
      Object? accepted;

      await tester.pumpWidget(
        _wrapApp(
          SizedBox(
            width: 300,
            height: 200,
            child: Row(
              children: <Widget>[
                SizedBox(
                  width: 100,
                  height: 100,
                  child: DraggableItem(
                    data: 'payload',
                    feedbackSize: const Size(100, 100),
                    ghostBuilder: (_, Widget child) => Container(
                      key: const ValueKey<String>('standalone_ghost'),
                      child: child,
                    ),
                    child: _tileBox('DragMe'),
                  ),
                ),
                const SizedBox(width: 50),
                SizedBox(
                  width: 100,
                  height: 100,
                  child: DragTarget<Object>(
                    onAcceptWithDetails: (DragTargetDetails<Object> details) {
                      accepted = details.data;
                    },
                    builder: (_, _, _) => _tileBox('DropHere'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      final TestGesture gesture = await tester.startGesture(
        const Offset(50, 50),
      );
      await tester.pump();
      expect(
        find.byKey(const ValueKey<String>('standalone_ghost')),
        findsOneWidget,
      );
      await gesture.moveTo(const Offset(200, 50));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      expect(accepted, 'payload');
    });

    testWidgets(
      'supports ReorderableGridView.extent, itemKeyBuilder, childBuilder & backward wrap reorder',
      (WidgetTester tester) async {
        final List<({String id, String label})> items =
            <({String id, String label})>[
              (id: '1', label: 'A'),
              (id: '2', label: 'B'),
              (id: '3', label: 'C'),
              (id: '4', label: 'D'),
              (id: '5', label: 'E'),
            ];

        await tester.pumpWidget(
          _wrapApp(
            StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return SizedBox(
                  width: 320,
                  child:
                      ReorderableGridView<({String id, String label})>.extent(
                        maxCrossAxisExtent: 110,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        shrinkWrap: true,
                        items: items,
                        itemKeyBuilder: (({String id, String label}) item) =>
                            ValueKey<String>(item.id),
                        onReorder: (int oldIdx, int newIdx) {
                          setState(() {
                            final ({String id, String label}) moved = items
                                .removeAt(oldIdx);
                            items.insert(newIdx, moved);
                          });
                        },
                        itemBuilder:
                            (
                              BuildContext context,
                              ({String id, String label}) item,
                              int index,
                            ) {
                              return DraggableItem(
                                childBuilder: (BuildContext context) =>
                                    _tileBox(
                                      item.label,
                                      key: ValueKey<String>('item_${item.id}'),
                                    ),
                              );
                            },
                      ),
                );
              },
            ),
          ),
        );

        // 320 width with maxCrossAxisExtent=110 & spacing=10 -> 3 cols of 100px
        expect(
          tester.getTopLeft(find.byKey(const ValueKey<String>('item_5'))),
          const Offset(110, 110),
        );

        // Drag E (slot 4 at (160, 160)) backward to slot 0 ((50, 50))
        final TestGesture gesture = await tester.startGesture(
          const Offset(160, 160),
        );
        await tester.pump();
        await gesture.moveTo(const Offset(50, 50));
        await tester.pumpAndSettle();

        // C wrapped forward from row 0 col 2 -> row 1 col 0!
        expect(
          tester.getTopLeft(find.byKey(const ValueKey<String>('item_3'))),
          const Offset(0, 110),
        );

        await gesture.up();
        await tester.pumpAndSettle();

        expect(
          items.map((({String id, String label}) e) => e.label).toList(),
          <String>['E', 'A', 'B', 'C', 'D'],
        );
      },
    );

    testWidgets(
      'supports appending external item at end of grid and leaving target without drop',
      (WidgetTester tester) async {
        final List<String> itemsA = <String>['A0', 'A1'];
        final List<String> itemsB = <String>['B0', 'B1'];

        await tester.pumpWidget(
          _wrapApp(
            StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return SizedBox(
                  width: 320,
                  child: Column(
                    children: <Widget>[
                      ReorderableGridView<String>.count(
                        crossAxisCount: 3,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        shrinkWrap: true,
                        items: itemsA,
                        onItemRemoved: (String item, int idx) =>
                            setState(() => itemsA.removeAt(idx)),
                        itemBuilder: (_, String item, _) => DraggableItem(
                          ghostBuilder: (_, Widget child) => Container(
                            key: ValueKey<String>('ghost_$item'),
                            child: child,
                          ),
                          child: _tileBox(
                            item,
                            key: ValueKey<String>('tile_$item'),
                          ),
                        ),
                      ),
                      const SizedBox(height: 30),
                      ReorderableGridView<String>.count(
                        crossAxisCount: 3,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        shrinkWrap: true,
                        items: itemsB,
                        onItemAdded: (String item, int idx) =>
                            setState(() => itemsB.insert(idx, item)),
                        itemBuilder: (_, String item, _) =>
                            _tileBox(item, key: ValueKey<String>('tile_$item')),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );

        // Grid A y=[0..100], gap=[100..130], Grid B y=[130..230]
        // Drag A0 into Grid B slot 0 (shifts B0, B1), then leave Grid B!
        final TestGesture gesture = await tester.startGesture(
          const Offset(50, 50),
        );
        await tester.pump();
        await gesture.moveTo(const Offset(50, 180));
        await tester.pumpAndSettle();

        expect(
          tester.getTopLeft(find.byKey(const ValueKey<String>('tile_B0'))),
          const Offset(110, 130),
        );

        // Leave Grid B into the gap (y = 115) -> B0 returns to (0, 130)
        await gesture.moveTo(const Offset(50, 115));
        await tester.pumpAndSettle();
        expect(
          tester.getTopLeft(find.byKey(const ValueKey<String>('tile_B0'))),
          const Offset(0, 130),
        );
        expect(find.byKey(const ValueKey<String>('ghost_A0')), findsOneWidget);

        // Move to empty slot 2 at end of Grid B ((270, 180)) and drop
        await gesture.moveTo(const Offset(270, 180));
        await tester.pumpAndSettle();
        await gesture.up();
        await tester.pumpAndSettle();

        expect(itemsA, <String>['A1']);
        expect(itemsB, <String>['B0', 'B1', 'A0']);
      },
    );

    testWidgets(
      'inherits grid-level builders, allows item overrides, and respects canDrag',
      (WidgetTester tester) async {
        final List<String> items = <String>['X', 'Y'];

        await tester.pumpWidget(
          _wrapApp(
            SizedBox(
              width: 300,
              height: 300,
              child: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: 210,
                  child: ReorderableGridView<String>.count(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    shrinkWrap: true,
                    items: items,
                    ghostBuilder: (_, Widget child) => Container(
                      key: const ValueKey<String>('grid_default_ghost'),
                      child: child,
                    ),
                    itemBuilder: (_, String item, int index) {
                      if (index == 0) {
                        // Uses grid-level ghostBuilder
                        return DraggableItem(child: _tileBox(item));
                      }
                      // Overrides with item-level ghostBuilder
                      return DraggableItem(
                        ghostBuilder: (_, Widget child) => Container(
                          key: const ValueKey<String>('item_custom_ghost'),
                          child: child,
                        ),
                        child: _tileBox(item),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        );

        // Drag X outside -> grid_default_ghost appears
        final TestGesture g1 = await tester.startGesture(const Offset(50, 50));
        await tester.pump();
        await g1.moveTo(const Offset(250, 250));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('grid_default_ghost')),
          findsOneWidget,
        );
        await g1.up();
        await tester.pumpAndSettle();

        // Drag Y outside -> item_custom_ghost appears
        final TestGesture g2 = await tester.startGesture(const Offset(160, 50));
        await tester.pump();
        await g2.moveTo(const Offset(250, 250));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('item_custom_ghost')),
          findsOneWidget,
        );
        await g2.up();
        await tester.pumpAndSettle();

        // Now render with canDrag: false -> dragging does nothing
        await tester.pumpWidget(
          _wrapApp(
            SizedBox(
              width: 300,
              height: 300,
              child: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: 210,
                  child: ReorderableGridView<String>.count(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    shrinkWrap: true,
                    canDrag: false,
                    items: items,
                    ghostBuilder: (_, Widget child) => Container(
                      key: const ValueKey<String>('grid_default_ghost'),
                      child: child,
                    ),
                    itemBuilder: (_, String item, _) =>
                        DraggableItem(child: _tileBox(item)),
                  ),
                ),
              ),
            ),
          ),
        );

        final TestGesture g3 = await tester.startGesture(const Offset(50, 50));
        await tester.pump();
        await g3.moveTo(const Offset(250, 250));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('grid_default_ghost')),
          findsNothing,
        );
        await g3.up();
      },
    );

    testWidgets('auto-scrolls UP when dragging near top edge', (
      WidgetTester tester,
    ) async {
      final ScrollController scrollController = ScrollController();
      addTearDown(scrollController.dispose);
      final List<int> items = List<int>.generate(12, (int i) => i);

      await tester.pumpWidget(
        _wrapApp(
          SizedBox(
            width: 210,
            height: 200,
            child: ReorderableGridView<int>.count(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              controller: scrollController,
              autoScrollEdgeExtent: 40,
              autoScrollSpeed: 400,
              items: items,
              itemBuilder: (_, int item, _) =>
                  _tileBox('$item', key: ValueKey<int>(item)),
            ),
          ),
        ),
      );

      scrollController.jumpTo(220);
      await tester.pump();
      final double startOffset = scrollController.offset;
      expect(startOffset, 220);

      // Item 4 is at y = 220 -> visible top y = 0..100; grab at (50, 50)
      final TestGesture gesture = await tester.startGesture(
        const Offset(50, 50),
      );
      await tester.pump();
      await gesture.moveTo(const Offset(50, 10));
      for (int i = 0; i < 15; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }

      expect(scrollController.offset, lessThan(startOffset - 20));
      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets(
      'isLocked prevents dragging DraggableItem and pins it when other items reorder around it',
      (WidgetTester tester) async {
        List<String> items = <String>['A', 'B_LOCKED', 'C', 'D'];
        bool lockedDragStarted = false;

        await tester.pumpWidget(
          _wrapApp(
            StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return SizedBox(
                  width: 210,
                  child: ReorderableGridView<String>.count(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    shrinkWrap: true,
                    items: items,
                    onItemsUpdated: (List<String> updated) {
                      setState(() => items = updated);
                    },
                    itemBuilder: (_, String item, int index) {
                      final bool locked = item == 'B_LOCKED';
                      return DraggableItem(
                        isLocked: locked,
                        onDragStarted: locked
                            ? () => lockedDragStarted = true
                            : null,
                        ghostBuilder: (_, Widget child) => Container(
                          key: ValueKey<String>('ghost_$item'),
                          child: child,
                        ),
                        child: _tileBox(
                          item,
                          key: ValueKey<String>('tile_$item'),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        );

        // Attempt to drag B_LOCKED from (160, 50) -> does not move or start drag
        final TestGesture lockedGesture = await tester.startGesture(
          const Offset(160, 50),
        );
        await tester.pump();
        await lockedGesture.moveTo(const Offset(50, 50));
        await tester.pumpAndSettle();
        await lockedGesture.up();
        await tester.pumpAndSettle();

        expect(lockedDragStarted, isFalse);
        expect(items, <String>['A', 'B_LOCKED', 'C', 'D']);

        // Drag D (slot 3 at (160, 160)) onto slot 0 ((50, 50))
        final TestGesture dragD = await tester.startGesture(
          const Offset(160, 160),
        );
        await tester.pump();
        await dragD.moveTo(const Offset(50, 50));
        await tester.pumpAndSettle();

        // While hovering at 0: B_LOCKED remains pinned at (110, 0)!
        // A flowed over B_LOCKED into slot 2 (0, 110)!
        expect(
          tester.getTopLeft(
            find.byKey(const ValueKey<String>('tile_B_LOCKED')),
          ),
          const Offset(110, 0),
        );
        expect(
          tester.getTopLeft(find.byKey(const ValueKey<String>('tile_A'))),
          const Offset(0, 110),
        );

        // Hovering directly over B_LOCKED's left side ((125, 50)) snaps to slot 0, keeping B_LOCKED pinned
        await dragD.moveTo(const Offset(125, 50));
        await tester.pumpAndSettle();
        expect(
          tester.getTopLeft(
            find.byKey(const ValueKey<String>('tile_B_LOCKED')),
          ),
          const Offset(110, 0),
        );

        await dragD.up();
        await tester.pumpAndSettle();

        // Final list kept B_LOCKED pinned at index 1!
        expect(items, <String>['D', 'B_LOCKED', 'A', 'C']);
        expect(
          tester.getTopLeft(
            find.byKey(const ValueKey<String>('tile_B_LOCKED')),
          ),
          const Offset(110, 0),
        );
      },
    );

    testWidgets(
      'isLocked keeps item pinned during cross-grid drops using onItemsUpdated and works standalone',
      (WidgetTester tester) async {
        List<String> itemsA = <String>['A0', 'A1'];
        List<String> itemsB = <String>['B0', 'B1_LOCKED', 'B2'];
        Object? standaloneDropped;

        await tester.pumpWidget(
          _wrapApp(
            StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return SizedBox(
                  width: 320,
                  child: Column(
                    children: <Widget>[
                      ReorderableGridView<String>.count(
                        crossAxisCount: 3,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        shrinkWrap: true,
                        items: itemsA,
                        onItemsUpdated: (List<String> updated) {
                          setState(() => itemsA = updated);
                        },
                        itemBuilder: (_, String item, _) => DraggableItem(
                          child: _tileBox(
                            item,
                            key: ValueKey<String>('tile_$item'),
                          ),
                        ),
                      ),
                      const SizedBox(height: 30),
                      ReorderableGridView<String>.count(
                        crossAxisCount: 3,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        shrinkWrap: true,
                        items: itemsB,
                        onItemsUpdated: (List<String> updated) {
                          setState(() => itemsB = updated);
                        },
                        itemBuilder: (_, String item, _) => DraggableItem(
                          isLocked: item == 'B1_LOCKED',
                          child: _tileBox(
                            item,
                            key: ValueKey<String>('tile_$item'),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: <Widget>[
                          SizedBox(
                            width: 80,
                            height: 60,
                            child: DraggableItem(
                              isLocked: true,
                              data: 'locked_payload',
                              child: _tileBox('LockedStandalone'),
                            ),
                          ),
                          SizedBox(
                            width: 80,
                            height: 60,
                            child: DragTarget<Object>(
                              onAcceptWithDetails:
                                  (DragTargetDetails<Object> d) =>
                                      standaloneDropped = d.data,
                              builder: (_, _, _) => _tileBox('Target'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );

        // Standalone locked DraggableItem cannot be dragged to Target
        final TestGesture standaloneGesture = await tester.startGesture(
          const Offset(40, 280),
        );
        await tester.pump();
        await standaloneGesture.moveTo(const Offset(120, 280));
        await standaloneGesture.up();
        await tester.pumpAndSettle();
        expect(standaloneDropped, isNull);

        // Drag A0 from Grid A (50, 50) into Grid B slot 0 (50, 180)
        final TestGesture crossDrag = await tester.startGesture(
          const Offset(50, 50),
        );
        await tester.pump();
        await crossDrag.moveTo(const Offset(50, 180));
        await tester.pumpAndSettle();

        // B1_LOCKED stays pinned at (110, 130) while B0 jumps over it to (220, 130)
        expect(
          tester.getTopLeft(
            find.byKey(const ValueKey<String>('tile_B1_LOCKED')),
          ),
          const Offset(110, 130),
        );
        expect(
          tester.getTopLeft(find.byKey(const ValueKey<String>('tile_B0'))),
          const Offset(220, 130),
        );

        await crossDrag.up();
        await tester.pumpAndSettle();

        expect(itemsA, <String>['A1']);
        expect(itemsB, <String>['A0', 'B1_LOCKED', 'B0', 'B2']);
      },
    );

    testWidgets('allows toggling DraggableItem.isLocked dynamically', (
      WidgetTester tester,
    ) async {
      List<String> items = <String>['A', 'B'];
      bool lockA = true;

      await tester.pumpWidget(
        _wrapApp(
          StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return SizedBox(
                width: 210,
                child: Column(
                  children: <Widget>[
                    ReorderableGridView<String>.count(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      shrinkWrap: true,
                      items: items,
                      onItemsUpdated: (List<String> updated) {
                        setState(() => items = updated);
                      },
                      itemBuilder: (_, String item, _) => DraggableItem(
                        isLocked: item == 'A' && lockA,
                        child: _tileBox(
                          item,
                          key: ValueKey<String>('tile_$item'),
                        ),
                      ),
                    ),
                    GestureDetector(
                      key: const ValueKey<String>('toggle_lock'),
                      onTap: () => setState(() => lockA = !lockA),
                      child: const SizedBox(
                        width: 100,
                        height: 40,
                        child: Text('Toggle'),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );

      // Initially locked -> A cannot move to B's slot
      final TestGesture g1 = await tester.startGesture(const Offset(50, 50));
      await tester.pump();
      await g1.moveTo(const Offset(160, 50));
      await g1.up();
      await tester.pumpAndSettle();
      expect(items, <String>['A', 'B']);

      // Unlock A
      await tester.tap(find.byKey(const ValueKey<String>('toggle_lock')));
      await tester.pumpAndSettle();

      // Now A drags cleanly to slot 1
      final TestGesture g2 = await tester.startGesture(const Offset(50, 50));
      await tester.pump();
      await g2.moveTo(const Offset(160, 50));
      await tester.pumpAndSettle();
      await g2.up();
      await tester.pumpAndSettle();
      expect(items, <String>['B', 'A']);
    });

    testWidgets(
      'canPlace prevents opening slot and dropping on forbidden indices in same grid',
      (WidgetTester tester) async {
        List<String> items = <String>['A', 'B', 'C', 'D'];

        await tester.pumpWidget(
          _wrapApp(
            StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return SizedBox(
                  width: 210,
                  child: ReorderableGridView<String>.count(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    shrinkWrap: true,
                    items: items,
                    itemKeyBuilder: (String item) => ValueKey<String>(item),
                    canPlace: <Key, ReorderableGridCanPlace>{
                      const ValueKey<String>('D'): (int index) => index != 0,
                    },
                    dropPlaceholderBuilder: (_, _, _) => Container(
                      key: const ValueKey<String>('can_place_placeholder'),
                    ),
                    onItemsUpdated: (List<String> updated) {
                      setState(() => items = updated);
                    },
                    itemBuilder: (_, String item, _) => DraggableItem(
                      child: _tileBox(
                        item,
                        key: ValueKey<String>('tile_$item'),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );

        // Drag D (160, 160) to forbidden slot 0 (50, 50)
        final TestGesture forbiddenDrag = await tester.startGesture(
          const Offset(160, 160),
        );
        await tester.pump();
        await forbiddenDrag.moveTo(const Offset(50, 50));
        await tester.pumpAndSettle();

        // Slot 0 must NOT open and A must stay at (0, 0)
        expect(
          find.byKey(const ValueKey<String>('can_place_placeholder')),
          findsNothing,
        );
        expect(
          tester.getTopLeft(find.byKey(const ValueKey<String>('tile_A'))),
          const Offset(0, 0),
        );

        // Dropping at forbidden slot 0 keeps list unchanged
        await forbiddenDrag.up();
        await tester.pumpAndSettle();
        expect(items, <String>['A', 'B', 'C', 'D']);

        // Drag D (160, 160) to allowed slot 1 (160, 50)
        final TestGesture allowedDrag = await tester.startGesture(
          const Offset(160, 160),
        );
        await tester.pump();
        await allowedDrag.moveTo(const Offset(160, 50));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('can_place_placeholder')),
          findsOneWidget,
        );
        expect(
          tester.getRect(
            find.byKey(const ValueKey<String>('can_place_placeholder')),
          ),
          const Rect.fromLTWH(110, 0, 100, 100),
        );

        await allowedDrag.up();
        await tester.pumpAndSettle();
        expect(items, <String>['A', 'D', 'B', 'C']);
      },
    );

    testWidgets(
      'canPlace handles cross-grid partial blocks without losing source item and rejects fully-forbidden targets',
      (WidgetTester tester) async {
        List<String> itemsA = <String>['A0', 'A1'];
        List<String> itemsB = <String>['B0', 'B1'];

        await tester.pumpWidget(
          _wrapApp(
            StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return SizedBox(
                  width: 320,
                  child: Column(
                    children: <Widget>[
                      ReorderableGridView<String>.count(
                        crossAxisCount: 3,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        shrinkWrap: true,
                        items: itemsA,
                        itemKeyBuilder: (String item) => ValueKey<String>(item),
                        onItemsUpdated: (List<String> updated) {
                          setState(() => itemsA = updated);
                        },
                        itemBuilder: (_, String item, _) => DraggableItem(
                          ghostBuilder: (_, Widget child) => Container(
                            key: ValueKey<String>('ghost_$item'),
                            child: child,
                          ),
                          child: _tileBox(
                            item,
                            key: ValueKey<String>('tile_$item'),
                          ),
                        ),
                      ),
                      const SizedBox(height: 30),
                      ReorderableGridView<String>.count(
                        crossAxisCount: 3,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        shrinkWrap: true,
                        items: itemsB,
                        itemKeyBuilder: (String item) => ValueKey<String>(item),
                        canPlace: <Key, ReorderableGridCanPlace>{
                          const ValueKey<String>('A0'): (int idx) => idx != 0,
                          const ValueKey<String>('A1'): (int _) => false,
                        },
                        dropPlaceholderBuilder: (_, _, _) => Container(
                          key: const ValueKey<String>('b_placeholder'),
                        ),
                        onItemsUpdated: (List<String> updated) {
                          setState(() => itemsB = updated);
                        },
                        itemBuilder: (_, String item, _) => DraggableItem(
                          child: _tileBox(
                            item,
                            key: ValueKey<String>('tile_$item'),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );

        // 1) Drag A1 (all indices forbidden in Grid B) -> rejected upfront
        final TestGesture dragA1 = await tester.startGesture(
          const Offset(160, 50),
        );
        await tester.pump();
        await dragA1.moveTo(const Offset(50, 180));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('b_placeholder')),
          findsNothing,
        );
        expect(
          tester.getTopLeft(find.byKey(const ValueKey<String>('tile_B0'))),
          const Offset(0, 130),
        );

        await dragA1.up();
        await tester.pumpAndSettle();
        expect(itemsA, <String>['A0', 'A1']);
        expect(itemsB, <String>['B0', 'B1']);

        // 2) Drag A0 onto forbidden slot 0 in Grid B and release -> blocked without deleting A0!
        final TestGesture dragA0Forbidden = await tester.startGesture(
          const Offset(50, 50),
        );
        await tester.pump();
        await dragA0Forbidden.moveTo(const Offset(50, 180));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('b_placeholder')),
          findsNothing,
        );
        expect(
          tester.getTopLeft(find.byKey(const ValueKey<String>('tile_B0'))),
          const Offset(0, 130),
        );

        await dragA0Forbidden.up();
        await tester.pumpAndSettle();
        expect(itemsA, <String>['A0', 'A1']);
        expect(itemsB, <String>['B0', 'B1']);
        expect(find.byKey(const ValueKey<String>('ghost_A0')), findsNothing);

        // 3) Drag A0 into forbidden slot 0, then slide to allowed slot 1 and drop -> transfers!
        final TestGesture dragA0MoveAllowed = await tester.startGesture(
          const Offset(50, 50),
        );
        await tester.pump();
        await dragA0MoveAllowed.moveTo(const Offset(50, 180));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('b_placeholder')),
          findsNothing,
        );

        await dragA0MoveAllowed.moveTo(const Offset(160, 180));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('b_placeholder')),
          findsOneWidget,
        );

        await dragA0MoveAllowed.up();
        await tester.pumpAndSettle();
        expect(itemsA, <String>['A1']);
        expect(itemsB, <String>['B0', 'A0', 'B1']);
      },
    );

    testWidgets(
      'isLocked takes precedence over canPlace in both same-grid and cross-grid drops',
      (WidgetTester tester) async {
        List<String> itemsA = <String>['X'];
        List<String> itemsB = <String>['P_LOCKED', 'B1', 'B2'];

        await tester.pumpWidget(
          _wrapApp(
            StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return SizedBox(
                  width: 320,
                  child: Column(
                    children: <Widget>[
                      ReorderableGridView<String>.count(
                        crossAxisCount: 3,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        shrinkWrap: true,
                        items: itemsA,
                        itemKeyBuilder: (String item) => ValueKey<String>(item),
                        onItemsUpdated: (List<String> updated) {
                          setState(() => itemsA = updated);
                        },
                        itemBuilder: (_, String item, _) => DraggableItem(
                          child: _tileBox(
                            item,
                            key: ValueKey<String>('tile_$item'),
                          ),
                        ),
                      ),
                      const SizedBox(height: 30),
                      ReorderableGridView<String>.count(
                        crossAxisCount: 3,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        shrinkWrap: true,
                        items: itemsB,
                        itemKeyBuilder: (String item) => ValueKey<String>(item),
                        // Even though canPlace returns true for index 0 and false for 1..3,
                        // index 0 is locked (P_LOCKED), so X cannot be dropped at 0 and
                        // P_LOCKED cannot be dragged even though canPlace allows all slots for it.
                        canPlace: <Key, ReorderableGridCanPlace>{
                          const ValueKey<String>('P_LOCKED'): (int _) => true,
                          const ValueKey<String>('B2'): (int idx) => idx == 0,
                          const ValueKey<String>('X'): (int idx) => idx == 0,
                        },
                        dropPlaceholderBuilder: (_, _, _) => Container(
                          key: const ValueKey<String>('locked_placeholder'),
                        ),
                        onItemsUpdated: (List<String> updated) {
                          setState(() => itemsB = updated);
                        },
                        itemBuilder: (_, String item, _) => DraggableItem(
                          isLocked: item == 'P_LOCKED',
                          child: _tileBox(
                            item,
                            key: ValueKey<String>('tile_$item'),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );

        // 1) Locked item P_LOCKED still cannot be dragged despite canPlace returning true
        final TestGesture dragLocked = await tester.startGesture(
          const Offset(50, 180),
        );
        await tester.pump();
        await dragLocked.moveTo(const Offset(160, 180));
        await tester.pumpAndSettle();
        await dragLocked.up();
        await tester.pumpAndSettle();
        expect(itemsB, <String>['P_LOCKED', 'B1', 'B2']);

        // 2) Dragging B2 over locked slot 0 snaps to 1, where canPlace(1) is false -> no slot opens
        final TestGesture dragB2 = await tester.startGesture(
          const Offset(270, 180),
        );
        await tester.pump();
        await dragB2.moveTo(const Offset(50, 180));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('locked_placeholder')),
          findsNothing,
        );
        await dragB2.up();
        await tester.pumpAndSettle();
        expect(itemsB, <String>['P_LOCKED', 'B1', 'B2']);

        // 3) Dragging external X (only canPlace(0) == true) onto Grid B -> rejected because 0 is locked!
        final TestGesture dragX = await tester.startGesture(
          const Offset(50, 50),
        );
        await tester.pump();
        await dragX.moveTo(const Offset(50, 180));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('locked_placeholder')),
          findsNothing,
        );
        await dragX.up();
        await tester.pumpAndSettle();
        expect(itemsA, <String>['X']);
        expect(itemsB, <String>['P_LOCKED', 'B1', 'B2']);
      },
    );

    testWidgets(
      'feedbackBuilder reruns live with DragItemHoverState (canPlace, cannotPlaceAtPosition, noDropTarget) and ghost stays visible on same-grid forbidden slot',
      (WidgetTester tester) async {
        final List<String> items = <String>['A', 'B', 'C', 'D'];
        final List<DragItemHoverState> observedStates = <DragItemHoverState>[];

        await tester.pumpWidget(
          _wrapApp(
            SizedBox(
              width: 400,
              height: 400,
              child: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: 210,
                  child: ReorderableGridView<String>.count(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    shrinkWrap: true,
                    items: items,
                    itemKeyBuilder: (String item) => ValueKey<String>(item),
                    canPlace: <Key, ReorderableGridCanPlace>{
                      const ValueKey<String>('D'): (int index) => index != 0,
                    },
                    itemBuilder: (_, String item, _) => DraggableItem(
                      feedbackBuilder:
                          (
                            BuildContext ctx,
                            Widget child,
                            DragItemHoverState hoverState,
                          ) {
                            if (item == 'D') {
                              observedStates.add(hoverState);
                            }
                            return Container(
                              key: ValueKey<String>(
                                'feedback_${item}_${hoverState.name}',
                              ),
                              child: child,
                            );
                          },
                      ghostBuilder: (_, Widget child) => Container(
                        key: ValueKey<String>('ghost_$item'),
                        child: child,
                      ),
                      child: _tileBox(
                        item,
                        key: ValueKey<String>('tile_$item'),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        // Pick up D (slot 3 at (160, 160)) -> starts in canPlace
        final TestGesture gesture = await tester.startGesture(
          const Offset(160, 160),
        );
        await tester.pump();
        expect(
          find.byKey(const ValueKey<String>('feedback_D_canPlace')),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey<String>('ghost_D')), findsNothing);

        // Move over forbidden slot 0 (50, 50) -> cannotPlaceAtPosition & ghost stays visible!
        await gesture.moveTo(const Offset(50, 50));
        await tester.pumpAndSettle();
        expect(
          find.byKey(
            const ValueKey<String>('feedback_D_cannotPlaceAtPosition'),
          ),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey<String>('ghost_D')), findsOneWidget);
        expect(
          tester.getRect(find.byKey(const ValueKey<String>('ghost_D'))),
          const Rect.fromLTWH(110, 110, 100, 100),
        );

        // Move outside the grid -> noDropTarget & ghost remains visible
        await gesture.moveTo(const Offset(350, 350));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('feedback_D_noDropTarget')),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey<String>('ghost_D')), findsOneWidget);

        // Move back to allowed slot 1 (160, 50) -> canPlace & ghost hides
        await gesture.moveTo(const Offset(160, 50));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('feedback_D_canPlace')),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey<String>('ghost_D')), findsNothing);

        await gesture.up();
        await tester.pumpAndSettle();

        expect(observedStates, contains(DragItemHoverState.canPlace));
        expect(
          observedStates,
          contains(DragItemHoverState.cannotPlaceAtPosition),
        );
        expect(observedStates, contains(DragItemHoverState.noDropTarget));
      },
    );

    testWidgets(
      'dropPlaceholderBuilder receives typed dragged item for same-grid and cross-grid hovers',
      (WidgetTester tester) async {
        final List<String> itemsA = <String>['A0', 'A1'];
        final List<String> itemsB = <String>['B0', 'B1'];
        String? lastPlaceholderA;
        String? lastPlaceholderB;

        await tester.pumpWidget(
          _wrapApp(
            StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return SizedBox(
                  width: 320,
                  child: Column(
                    children: <Widget>[
                      ReorderableGridView<String>.count(
                        crossAxisCount: 3,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        shrinkWrap: true,
                        items: itemsA,
                        dropPlaceholderBuilder: (_, _, String item) {
                          lastPlaceholderA = item;
                          return Text(
                            'ph_A_$item',
                            key: const ValueKey<String>('ph_A'),
                          );
                        },
                        itemBuilder: (_, String item, _) => _tileBox(
                          item,
                          key: ValueKey<String>('tile_$item'),
                        ),
                      ),
                      const SizedBox(height: 30),
                      ReorderableGridView<String>.count(
                        crossAxisCount: 3,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        shrinkWrap: true,
                        items: itemsB,
                        onItemAdded: (String item, int index) {
                          setState(() => itemsB.insert(index, item));
                        },
                        dropPlaceholderBuilder: (_, _, String item) {
                          lastPlaceholderB = item;
                          return Text(
                            'ph_B_$item',
                            key: const ValueKey<String>('ph_B'),
                          );
                        },
                        itemBuilder: (_, String item, _) => _tileBox(
                          item,
                          key: ValueKey<String>('tile_$item'),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );

        // Same-grid hover in A
        final TestGesture g1 = await tester.startGesture(const Offset(50, 50));
        await tester.pump();
        await g1.moveTo(const Offset(160, 50));
        await tester.pumpAndSettle();
        expect(lastPlaceholderA, 'A0');
        expect(find.text('ph_A_A0'), findsOneWidget);

        // Cross-grid hover into B
        await g1.moveTo(const Offset(50, 180));
        await tester.pumpAndSettle();
        expect(lastPlaceholderB, 'A0');
        expect(find.text('ph_B_A0'), findsOneWidget);

        await g1.up();
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'alwaysCheckIfCanPlace prevents pushing restricted items into forbidden indices during reorder and cross-grid drop',
      (WidgetTester tester) async {
        List<String> itemsA = <String>['X'];
        List<String> itemsB = <String>['B0', 'B1', 'RESTRICTED', 'B3'];

        await tester.pumpWidget(
          _wrapApp(
            StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return SizedBox(
                  width: 320,
                  child: Column(
                    children: <Widget>[
                      ReorderableGridView<String>.count(
                        crossAxisCount: 3,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        shrinkWrap: true,
                        items: itemsA,
                        itemKeyBuilder: (String item) => ValueKey<String>(item),
                        onItemsUpdated: (List<String> updated) {
                          setState(() => itemsA = updated);
                        },
                        itemBuilder: (_, String item, _) => _tileBox(
                          item,
                          key: ValueKey<String>('tile_$item'),
                        ),
                      ),
                      const SizedBox(height: 30),
                      ReorderableGridView<String>.count(
                        crossAxisCount: 4,
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                        shrinkWrap: true,
                        items: itemsB,
                        alwaysCheckIfCanPlace: true,
                        itemKeyBuilder: (String item) => ValueKey<String>(item),
                        // RESTRICTED is at index 2 and may NOT be pushed to index 3
                        canPlace: <Key, ReorderableGridCanPlace>{
                          const ValueKey<String>('RESTRICTED'): (int idx) =>
                              idx != 3,
                        },
                        onItemsUpdated: (List<String> updated) {
                          setState(() => itemsB = updated);
                        },
                        itemBuilder: (_, String item, _) => _tileBox(
                          item,
                          key: ValueKey<String>('tile_$item'),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );

        // Grid B cellWidth = (320 - 24) / 4 = 74, pitch = 82
        // Grid A height = 100, gap = 30 -> Grid B starts at y = 130
        // Drag B3 (index 3, center x = 3*82 + 37 = 283, y = 167) to index 0 (x = 37, y = 167)
        final TestGesture reorder = await tester.startGesture(
          const Offset(283, 167),
        );
        await tester.pump();
        await reorder.moveTo(const Offset(37, 167));
        await tester.pumpAndSettle();

        // RESTRICTED would be pushed to index 3 (forbidden), so it stays at index 2 (x = 164)
        expect(
          tester.getTopLeft(
            find.byKey(const ValueKey<String>('tile_RESTRICTED')),
          ),
          const Offset(164, 130),
        );

        await reorder.up();
        await tester.pumpAndSettle();
        // RESTRICTED stayed at index 2, B1 moved around it to index 3!
        expect(itemsB, <String>['B3', 'B0', 'RESTRICTED', 'B1']);

        // Now drag external X from Grid A (50, 50) to Grid B index 0 (37, 167)
        final TestGesture cross = await tester.startGesture(
          const Offset(50, 50),
        );
        await tester.pump();
        await cross.moveTo(const Offset(37, 167));
        await tester.pumpAndSettle();
        await cross.up();
        await tester.pumpAndSettle();

        // RESTRICTED is still retained at index 2!
        expect(itemsA, isEmpty);
        expect(itemsB.indexOf('RESTRICTED'), 2);
      },
    );

    testWidgets(
      'animates same-grid reorder and cancelled drop from feedback position',
      (WidgetTester tester) async {
        List<String> items = <String>['A', 'B', 'C', 'D'];

        await tester.pumpWidget(
          _wrapApp(
            SizedBox(
              width: 400,
              height: 400,
              child: Align(
                alignment: Alignment.topLeft,
                child: StatefulBuilder(
                  builder: (BuildContext context, StateSetter setState) {
                    return SizedBox(
                      width: 210,
                      child: ReorderableGridView<String>.count(
                        crossAxisCount: 2,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        shrinkWrap: true,
                        animationDuration: const Duration(milliseconds: 200),
                        items: items,
                        itemKeyBuilder: (String item) => ValueKey<String>(item),
                        onItemsUpdated: (List<String> updated) {
                          setState(() => items = updated);
                        },
                        itemBuilder: (_, String item, _) => _tileBox(
                          item,
                          key: ValueKey<String>('tile_$item'),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        );

        // Drag A (50, 50) to slot 3 (160, 160), then release
        final TestGesture reorder = await tester.startGesture(
          const Offset(50, 50),
        );
        await tester.pump();
        await reorder.moveTo(const Offset(160, 160));
        await tester.pump();
        await reorder.up();
        // Frame 0: snapped to feedback drop position (110, 110) with Duration.zero
        await tester.pump();
        expect(
          tester.getTopLeft(find.byKey(const ValueKey<String>('tile_A'))),
          const Offset(110, 110),
        );
        await tester.pumpAndSettle();
        expect(items, <String>['B', 'C', 'D', 'A']);

        // Drag A (now at slot 3 -> (160, 160)) outside grid to (330, 330) and release
        final TestGesture cancel = await tester.startGesture(
          const Offset(160, 160),
        );
        await tester.pump();
        await cancel.moveTo(const Offset(330, 330));
        await tester.pump();
        await cancel.up();
        // Frame 0: snapped to feedback offset (280, 280), then animates back to (110, 110)
        await tester.pump();
        expect(
          tester.getTopLeft(find.byKey(const ValueKey<String>('tile_A'))),
          const Offset(280, 280),
        );
        await tester.pumpAndSettle();
        expect(
          tester.getTopLeft(find.byKey(const ValueKey<String>('tile_A'))),
          const Offset(110, 110),
        );
      },
    );
  });
}
