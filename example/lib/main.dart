import 'package:flutter/widgets.dart';
import 'package:multi_target_reorderable_grid_view/multi_target_reorderable_grid_view.dart';

void main() {
  runApp(const ExampleApp());
}

class _BoardItem {
  const _BoardItem({
    required this.id,
    required this.label,
    required this.color,
  });

  final String id;
  final String label;
  final Color color;
}

class ExampleApp extends StatefulWidget {
  const ExampleApp({super.key});

  @override
  State<ExampleApp> createState() => _ExampleAppState();
}

class _ExampleAppState extends State<ExampleApp> {
  final List<_BoardItem> _backlog = <_BoardItem>[
    const _BoardItem(id: '1', label: 'Icons', color: Color(0xFF1E88E5)),
    const _BoardItem(id: '2', label: 'Charts', color: Color(0xFF3949AB)),
    const _BoardItem(id: '3', label: 'Auth', color: Color(0xFF00897B)),
    const _BoardItem(id: '4', label: 'Theme', color: Color(0xFF8E24AA)),
    const _BoardItem(id: '5', label: 'Tests', color: Color(0xFFF4511E)),
  ];

  final List<_BoardItem> _active = <_BoardItem>[
    const _BoardItem(id: '6', label: 'Grid UI', color: Color(0xFF43A047)),
    const _BoardItem(id: '7', label: 'Drag', color: Color(0xFF039BE5)),
  ];

  GridDragTrigger _trigger = GridDragTrigger.immediate;

  @override
  Widget build(BuildContext context) {
    return WidgetsApp(
      color: const Color(0xFFF5F7FA),
      textStyle: const TextStyle(color: Color(0xFF1F2937), fontSize: 14),
      pageRouteBuilder: <T>(RouteSettings settings, WidgetBuilder builder) {
        return PageRouteBuilder<T>(
          settings: settings,
          pageBuilder:
              (
                BuildContext context,
                Animation<double> animation,
                Animation<double> secondaryAnimation,
              ) {
                return builder(context);
              },
        );
      },
      home: Container(
        color: const Color(0xFFF5F7FA),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    const Expanded(
                      child: Text(
                        'Multi-Target Reorderable Grids',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1F2937),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _trigger = _trigger == GridDragTrigger.immediate
                              ? GridDragTrigger.longPress
                              : GridDragTrigger.immediate;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE5E7EB),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _trigger == GridDragTrigger.immediate
                              ? 'Mode: Immediate'
                              : 'Mode: Long Press',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF111827),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  'Backlog',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF374151),
                  ),
                ),
                const SizedBox(height: 8),
                _buildGrid(_backlog),
                const SizedBox(height: 24),
                const Text(
                  'In Progress',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF374151),
                  ),
                ),
                const SizedBox(height: 8),
                _buildGrid(_active),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGrid(List<_BoardItem> targetList) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD1D5DB)),
      ),
      child: ReorderableGridView<_BoardItem>.extent(
        maxCrossAxisExtent: 120,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        shrinkWrap: true,
        groupId: 'board',
        dragTrigger: _trigger,
        items: targetList,
        itemKeyBuilder: (_BoardItem item) => ValueKey<String>(item.id),
        onReorder: (int oldIndex, int newIndex) {
          setState(() {
            final _BoardItem moved = targetList.removeAt(oldIndex);
            targetList.insert(newIndex, moved);
          });
        },
        onItemAdded: (_BoardItem item, int index) {
          setState(() => targetList.insert(index, item));
        },
        onItemRemoved: (_BoardItem item, int index) {
          setState(() => targetList.removeAt(index));
        },
        emptyBuilder: (BuildContext context) {
          return const Center(
            child: Text(
              'Drop items here',
              style: TextStyle(color: Color(0xFF9CA3AF)),
            ),
          );
        },
        dropPlaceholderBuilder: (BuildContext context, Size itemSize) {
          return Container(
            decoration: BoxDecoration(
              color: const Color(0x143B82F6),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0x663B82F6), width: 1.5),
            ),
          );
        },
        itemBuilder: (BuildContext context, _BoardItem item, int index) {
          return DraggableItem(
            child: Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: item.color,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                item.label,
                style: const TextStyle(
                  color: Color(0xFFFFFFFF),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            feedbackBuilder: (BuildContext context, Widget child) {
              return Transform.scale(
                scale: 1.07,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: const <BoxShadow>[
                      BoxShadow(
                        color: Color(0x40000000),
                        blurRadius: 14,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: child,
                ),
              );
            },
            ghostBuilder: (BuildContext context, Widget child) {
              return Opacity(
                opacity: 0.35,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: const Color(0xFF9CA3AF),
                      width: 1.5,
                    ),
                  ),
                  child: child,
                ),
              );
            },
          );
        },
      ),
    );
  }
}
