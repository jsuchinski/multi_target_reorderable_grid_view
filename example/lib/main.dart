import 'package:flutter/widgets.dart';
import 'package:multi_target_reorderable_grid_view/multi_target_reorderable_grid_view.dart';

void main() {
  runApp(const ExampleApp());
}

class _BoardItem {
  const _BoardItem({
    required this.id,
    required this.label,
    this.subtext,
    required this.color,
    this.isLocked = false,
  });

  final String id;
  final String label;
  final String? subtext;
  final Color color;
  final bool isLocked;

  _BoardItem copyWith({bool? isLocked}) {
    return _BoardItem(
      id: id,
      label: label,
      subtext: subtext,
      color: color,
      isLocked: isLocked ?? this.isLocked,
    );
  }
}

class ExampleApp extends StatefulWidget {
  const ExampleApp({super.key});

  @override
  State<ExampleApp> createState() => _ExampleAppState();
}

class _ExampleAppState extends State<ExampleApp> {
  List<_BoardItem> _backlog = <_BoardItem>[
    const _BoardItem(id: '1', label: 'Icons', color: Color(0xFF1E88E5)),
    const _BoardItem(id: '2', label: 'Charts', color: Color(0xFF3949AB)),
    const _BoardItem(
      id: '3',
      label: 'Auth',
      color: Color(0xFF00897B),
      isLocked: true,
    ),
    const _BoardItem(id: '4', label: 'Theme', color: Color(0xFF8E24AA)),
    const _BoardItem(id: '5', label: 'Tests', color: Color(0xFFF4511E)),
  ];

  List<_BoardItem> _active = <_BoardItem>[
    const _BoardItem(
      id: '6',
      label: 'Grid UI',
      subtext: "disallowed backlog indices: 0,1,5,7",
      color: Color(0xFF43A047),
    ),
    const _BoardItem(id: '7', label: 'Drag', color: Color(0xFF039BE5)),
  ];

  GridDragTrigger _trigger = GridDragTrigger.immediate;

  void _toggleLock(_BoardItem item, bool isBacklog) {
    setState(() {
      final List<_BoardItem> source = isBacklog ? _backlog : _active;
      final List<_BoardItem> updated = source
          .map(
            (_BoardItem entry) => entry.id == item.id
                ? entry.copyWith(isLocked: !entry.isLocked)
                : entry,
          )
          .toList();
      if (isBacklog) {
        _backlog = updated;
      } else {
        _active = updated;
      }
    });
  }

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
                const SizedBox(height: 6),
                const Text(
                  'Tap any tile to toggle its lock state.',
                  style: TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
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
                _buildGrid(
                  items: _backlog,
                  isBacklog: true,
                  onItemsUpdated: (List<_BoardItem> updated) {
                    setState(() => _backlog = updated);
                  },
                ),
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
                _buildGrid(
                  items: _active,
                  isBacklog: false,
                  onItemsUpdated: (List<_BoardItem> updated) {
                    setState(() => _active = updated);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGrid({
    required List<_BoardItem> items,
    required bool isBacklog,
    required ValueChanged<List<_BoardItem>> onItemsUpdated,
  }) {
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
        items: items,
        itemKeyBuilder: (_BoardItem item) => ValueKey<String>(item.id),
        onItemsUpdated: onItemsUpdated,
        alwaysCheckIfCanPlace: isBacklog,
        canPlace: isBacklog
            ? {
                ValueKey<String>('6'): (index) {
                  bool canPlace = true;
                  if (index < 2 || [5, 7].contains(index)) {
                    canPlace = false;
                  }
                  return canPlace;
                },
              }
            : null,
        emptyBuilder: (BuildContext context) {
          return const Center(
            child: Text(
              'Drop items here',
              style: TextStyle(color: Color(0xFF9CA3AF)),
            ),
          );
        },
        dropPlaceholderBuilder:
            (BuildContext context, Size itemSize, _BoardItem item) {
              if (isBacklog) {
                return Container(
                  alignment: Alignment.center,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: item.color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: item.color.withValues(alpha: 0.6),
                      width: 1.5,
                    ),
                  ),
                  child: Text(
                    item.label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: item.color,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                );
              }
              return Container(
                decoration: BoxDecoration(
                  color: const Color(0x143B82F6),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: const Color(0x663B82F6),
                    width: 1.5,
                  ),
                ),
              );
            },
        itemBuilder: (BuildContext context, _BoardItem item, int index) {
          return DraggableItem(
            isLocked: item.isLocked,
            child: GestureDetector(
              onTap: () => _toggleLock(item, isBacklog),
              child: Container(
                alignment: Alignment.center,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: item.color,
                  borderRadius: BorderRadius.circular(10),
                  border: item.isLocked
                      ? Border.all(color: const Color(0xFFFBBF24), width: 2.5)
                      : null,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      item.label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFFFCFCFC),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (item.subtext != null)
                      Text(
                        item.subtext!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFFEAEAEA),
                          fontWeight: FontWeight.w100,
                        ),
                      ),
                    if (item.isLocked) ...<Widget>[
                      const SizedBox(height: 4),
                      const Text(
                        'LOCKED',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFFEF3C7),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            feedbackBuilder:
                (
                  BuildContext context,
                  Widget child,
                  DragItemHoverState hoverState,
                ) {
                  Widget content = child;
                  if (hoverState == DragItemHoverState.cannotPlaceAtPosition) {
                    content = Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        child,
                        Container(
                          decoration: BoxDecoration(
                            color: const Color(0x55EF4444),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const CustomPaint(painter: _RedCrossPainter()),
                        ),
                      ],
                    );
                  } else if (hoverState == DragItemHoverState.noDropTarget) {
                    content = Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        child,
                        Container(
                          decoration: BoxDecoration(
                            color: const Color(0x889CA3AF),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ],
                    );
                  }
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
                      child: content,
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

class _RedCrossPainter extends CustomPainter {
  const _RedCrossPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = const Color(0xFFDC2626)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    const double inset = 14;
    canvas.drawLine(
      const Offset(inset, inset),
      Offset(size.width - inset, size.height - inset),
      paint,
    );
    canvas.drawLine(
      Offset(size.width - inset, inset),
      Offset(inset, size.height - inset),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
