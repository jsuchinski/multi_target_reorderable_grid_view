import 'package:flutter_test/flutter_test.dart';
import 'package:multi_target_reorderable_grid_view_example/main.dart';

void main() {
  testWidgets('renders both grids and transfers items in example app', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ExampleApp());

    expect(find.text('Backlog'), findsOneWidget);
    expect(find.text('In Progress'), findsOneWidget);
    expect(find.text('Icons'), findsOneWidget);
    expect(find.text('Grid UI'), findsOneWidget);

    // Drag 'Icons' from Backlog onto 'Grid UI' in In Progress
    final Offset start = tester.getCenter(find.text('Icons'));
    final Offset target = tester.getCenter(find.text('Grid UI'));
    final TestGesture gesture = await tester.startGesture(start);
    await tester.pump();
    await gesture.moveTo(target);
    await tester.pumpAndSettle();
    await gesture.up();
    await tester.pumpAndSettle();

    expect(find.text('Icons'), findsOneWidget);
    expect(find.text('Grid UI'), findsOneWidget);
    expect(find.text('LOCKED'), findsOneWidget);
  });
}
