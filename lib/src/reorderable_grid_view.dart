import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'drag_data.dart';
import 'draggable_item.dart';
import 'grid_layout_math.dart';
import 'typedefs.dart';

/// A reorderable grid view built on [Draggable] and [DragTarget] that supports
/// smooth 2D wrap-like animations, ghost placeholders when dragging outside
/// the grid, and cross-grid item transfers between multiple
/// [ReorderableGridView]s.
class ReorderableGridView<T> extends StatefulWidget {
  /// Creates a reorderable grid view with either [crossAxisCount] or
  /// [maxCrossAxisExtent].
  const ReorderableGridView({
    super.key,
    required this.items,
    required this.itemBuilder,
    this.crossAxisCount,
    this.maxCrossAxisExtent,
    this.crossAxisSpacing = 8.0,
    this.mainAxisSpacing = 8.0,
    this.childAspectRatio = 1.0,
    this.mainAxisExtent,
    this.padding = EdgeInsets.zero,
    this.emptyMinHeight,
    this.emptyBuilder,
    this.itemKeyBuilder,
    this.onReorder,
    this.onItemAdded,
    this.onItemRemoved,
    this.onItemsUpdated,
    this.groupId,
    this.onWillAcceptItem,
    this.canPlace,
    this.alwaysCheckIfCanPlace = false,
    this.canDrag = true,
    this.canAcceptExternal = true,
    this.shrinkWrap = false,
    this.physics,
    this.controller,
    this.autoScroll = true,
    this.autoScrollEdgeExtent = 48.0,
    this.autoScrollSpeed = 360.0,
    this.animationDuration = const Duration(seconds: 5),
    this.animationCurve = Curves.easeOutCubic,
    this.dragTrigger = GridDragTrigger.immediate,
    this.longPressDelay = kLongPressTimeout,
    this.hapticFeedbackOnStart = true,
    this.dragAnchorStrategy = childDragAnchorStrategy,
    this.feedbackBuilder,
    this.ghostBuilder,
    this.dropPlaceholderBuilder,
  }) : assert(
         (crossAxisCount != null) ^ (maxCrossAxisExtent != null),
         'Provide either crossAxisCount or maxCrossAxisExtent, not both.',
       ),
       assert(
         crossAxisCount == null || crossAxisCount > 0,
         'crossAxisCount must be greater than 0.',
       ),
       assert(
         maxCrossAxisExtent == null || maxCrossAxisExtent > 0,
         'maxCrossAxisExtent must be greater than 0.',
       ),
       assert(childAspectRatio > 0, 'childAspectRatio must be greater than 0.'),
       assert(
         mainAxisExtent == null || mainAxisExtent > 0,
         'mainAxisExtent must be greater than 0.',
       ),
       assert(
         crossAxisSpacing >= 0 && mainAxisSpacing >= 0,
         'Grid spacing must be non-negative.',
       );

  /// Creates a reorderable grid view with a fixed number of tiles in the cross
  /// axis.
  const ReorderableGridView.count({
    super.key,
    required int this.crossAxisCount,
    required this.items,
    required this.itemBuilder,
    this.crossAxisSpacing = 8.0,
    this.mainAxisSpacing = 8.0,
    this.childAspectRatio = 1.0,
    this.mainAxisExtent,
    this.padding = EdgeInsets.zero,
    this.emptyMinHeight,
    this.emptyBuilder,
    this.itemKeyBuilder,
    this.onReorder,
    this.onItemAdded,
    this.onItemRemoved,
    this.onItemsUpdated,
    this.groupId,
    this.onWillAcceptItem,
    this.canPlace,
    this.alwaysCheckIfCanPlace = false,
    this.canDrag = true,
    this.canAcceptExternal = true,
    this.shrinkWrap = false,
    this.physics,
    this.controller,
    this.autoScroll = true,
    this.autoScrollEdgeExtent = 48.0,
    this.autoScrollSpeed = 360.0,
    this.animationDuration = const Duration(seconds: 5),
    this.animationCurve = Curves.easeOutCubic,
    this.dragTrigger = GridDragTrigger.immediate,
    this.longPressDelay = kLongPressTimeout,
    this.hapticFeedbackOnStart = true,
    this.dragAnchorStrategy = childDragAnchorStrategy,
    this.feedbackBuilder,
    this.ghostBuilder,
    this.dropPlaceholderBuilder,
  }) : maxCrossAxisExtent = null,
       assert(crossAxisCount > 0, 'crossAxisCount must be greater than 0.'),
       assert(childAspectRatio > 0, 'childAspectRatio must be greater than 0.'),
       assert(
         mainAxisExtent == null || mainAxisExtent > 0,
         'mainAxisExtent must be greater than 0.',
       ),
       assert(
         crossAxisSpacing >= 0 && mainAxisSpacing >= 0,
         'Grid spacing must be non-negative.',
       );

  /// Creates a reorderable grid view with tiles that have a maximum cross-axis
  /// extent.
  const ReorderableGridView.extent({
    super.key,
    required double this.maxCrossAxisExtent,
    required this.items,
    required this.itemBuilder,
    this.crossAxisSpacing = 8.0,
    this.mainAxisSpacing = 8.0,
    this.childAspectRatio = 1.0,
    this.mainAxisExtent,
    this.padding = EdgeInsets.zero,
    this.emptyMinHeight,
    this.emptyBuilder,
    this.itemKeyBuilder,
    this.onReorder,
    this.onItemAdded,
    this.onItemRemoved,
    this.onItemsUpdated,
    this.groupId,
    this.onWillAcceptItem,
    this.canPlace,
    this.alwaysCheckIfCanPlace = false,
    this.canDrag = true,
    this.canAcceptExternal = true,
    this.shrinkWrap = false,
    this.physics,
    this.controller,
    this.autoScroll = true,
    this.autoScrollEdgeExtent = 48.0,
    this.autoScrollSpeed = 360.0,
    this.animationDuration = const Duration(seconds: 5),
    this.animationCurve = Curves.easeOutCubic,
    this.dragTrigger = GridDragTrigger.immediate,
    this.longPressDelay = kLongPressTimeout,
    this.hapticFeedbackOnStart = true,
    this.dragAnchorStrategy = childDragAnchorStrategy,
    this.feedbackBuilder,
    this.ghostBuilder,
    this.dropPlaceholderBuilder,
  }) : crossAxisCount = null,
       assert(
         maxCrossAxisExtent > 0,
         'maxCrossAxisExtent must be greater than 0.',
       ),
       assert(childAspectRatio > 0, 'childAspectRatio must be greater than 0.'),
       assert(
         mainAxisExtent == null || mainAxisExtent > 0,
         'mainAxisExtent must be greater than 0.',
       ),
       assert(
         crossAxisSpacing >= 0 && mainAxisSpacing >= 0,
         'Grid spacing must be non-negative.',
       );

  /// The list of items rendered in this grid.
  final List<T> items;

  /// Builds each item widget (typically a [DraggableItem]).
  final ReorderableGridItemBuilder<T> itemBuilder;

  /// Fixed column count. Mutually exclusive with [maxCrossAxisExtent].
  final int? crossAxisCount;

  /// Maximum width of each tile before wrapping to more columns. Mutually
  /// exclusive with [crossAxisCount].
  final double? maxCrossAxisExtent;

  /// Horizontal spacing between grid columns.
  final double crossAxisSpacing;

  /// Vertical spacing between grid rows.
  final double mainAxisSpacing;

  /// Ratio of the cross-axis to main-axis extent of each child when
  /// [mainAxisExtent] is null.
  final double childAspectRatio;

  /// Fixed height of each tile in logical pixels. Overrides [childAspectRatio].
  final double? mainAxisExtent;

  /// Padding around the grid content.
  final EdgeInsetsGeometry padding;

  /// Minimum height of the content box when [items] is empty and no external
  /// item is hovering. Defaults to one cell height.
  final double? emptyMinHeight;

  /// Optional widget displayed when [items] is empty and no external item is
  /// hovering over the grid.
  final WidgetBuilder? emptyBuilder;

  /// Optional builder providing a stable [Key] per item so items animate
  /// smoothly across reorders and removals.
  final ReorderableGridItemKeyBuilder<T>? itemKeyBuilder;

  /// Called when an item is reordered within this grid.
  ///
  /// [newIndex] is the final insertion index after removing [oldIndex], so you
  /// can update your list directly with:
  /// ```dart
  /// final item = items.removeAt(oldIndex);
  /// items.insert(newIndex, item);
  /// ```
  final void Function(int oldIndex, int newIndex)? onReorder;

  /// Called when an item dragged from another [ReorderableGridView] is dropped
  /// into this grid at [index].
  final void Function(T item, int index)? onItemAdded;

  /// Called when an item originating from this grid is dropped into another
  /// [ReorderableGridView], allowing the source grid to remove it from [items].
  final void Function(T item, int index)? onItemRemoved;

  /// Optional callback invoked with the complete updated item list after any
  /// reorder, external insertion, or cross-grid removal.
  ///
  /// When any [DraggableItem] has [DraggableItem.isLocked] set to `true`,
  /// [onItemsUpdated] automatically preserves locked items at their positions
  /// even when unlocked items flow around them.
  final void Function(List<T> items)? onItemsUpdated;

  /// Reorders [items] moving [oldIndex] to [newIndex] while keeping items at
  /// [lockedIndices] (or matching [isLocked]) pinned at their indices.
  static List<E> reorderPreservingLocks<E>(
    List<E> items,
    int oldIndex,
    int newIndex, {
    Set<int> lockedIndices = const <int>{},
    bool Function(E item)? isLocked,
  }) {
    return GridLayoutMetrics.reorderPreservingLocks<E>(
      items,
      oldIndex,
      newIndex,
      lockedIndices: lockedIndices,
      isLocked: isLocked,
    );
  }

  /// Inserts [newItem] at [targetIndex] while keeping items at [lockedIndices]
  /// (or matching [isLocked]) pinned at their indices.
  static List<E> insertPreservingLocks<E>(
    List<E> items,
    E newItem,
    int targetIndex, {
    Set<int> lockedIndices = const <int>{},
    bool Function(E item)? isLocked,
  }) {
    return GridLayoutMetrics.insertPreservingLocks<E>(
      items,
      newItem,
      targetIndex,
      lockedIndices: lockedIndices,
      isLocked: isLocked,
    );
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
    return GridLayoutMetrics.removePreservingLocks<E>(
      items,
      removeIndex,
      lockedIndices: lockedIndices,
      isLocked: isLocked,
    );
  }

  /// Optional identifier used to restrict cross-grid drag-and-drop to grids
  /// sharing the same [groupId].
  final Object? groupId;

  /// Optional predicate to accept or reject an incoming external item at
  /// [targetIndex].
  final ReorderableGridWillAccept<T>? onWillAcceptItem;

  /// Optional map from item [Key] (as returned by [itemKeyBuilder]) to a
  /// predicate controlling whether that item may be placed at a target index.
  ///
  /// When a dragged item hovers over an index where its predicate returns
  /// `false`, no drop slot opens and dropping at that index is blocked.
  ///
  /// [DraggableItem.isLocked] always takes precedence over [canPlace]: locked
  /// items cannot be dragged or displaced, and no item can be placed onto a
  /// locked slot even if [canPlace] returns `true` for that index.
  final Map<Key, ReorderableGridCanPlace>? canPlace;

  /// When `true`, items already in the grid that have a [canPlace] predicate
  /// are checked before being displaced by a reorder or external drop. If a
  /// restricted item would be pushed into a forbidden index, it is retained at
  /// its current index and other items move around it.
  final bool alwaysCheckIfCanPlace;

  /// Whether items in this grid can be dragged.
  final bool canDrag;

  /// Whether this grid accepts items dragged from other grids. Requires
  /// [onItemAdded] to be non-null.
  final bool canAcceptExternal;

  /// Whether the grid sizes itself to its content instead of wrapping in an
  /// internal [SingleChildScrollView].
  final bool shrinkWrap;

  /// Scroll physics for the internal [SingleChildScrollView] when
  /// [shrinkWrap] is false.
  final ScrollPhysics? physics;

  /// Scroll controller for the internal [SingleChildScrollView] when
  /// [shrinkWrap] is false.
  final ScrollController? controller;

  /// Whether dragging near the top or bottom viewport edges automatically
  /// scrolls a scrollable grid.
  final bool autoScroll;

  /// Distance in logical pixels from the viewport edges where auto-scrolling
  /// activates.
  final double autoScrollEdgeExtent;

  /// Maximum auto-scroll velocity in logical pixels per second.
  final double autoScrollSpeed;

  /// Duration of item position animations when slots rearrange.
  final Duration animationDuration;

  /// Curve of item position animations when slots rearrange.
  final Curve animationCurve;

  /// Gesture used to start dragging items in this grid.
  final GridDragTrigger dragTrigger;

  /// Delay before dragging begins when [dragTrigger] is
  /// [GridDragTrigger.longPress].
  final Duration longPressDelay;

  /// Whether haptic feedback triggers when long-press dragging begins.
  final bool hapticFeedbackOnStart;

  /// Anchor strategy passed to [DraggableItem]s in this grid.
  final DragAnchorStrategy dragAnchorStrategy;

  /// Grid-level default feedback builder used when an item does not supply its
  /// own [DraggableItem.feedbackBuilder] or is not wrapped in [DraggableItem].
  final DraggableItemFeedbackBuilder? feedbackBuilder;

  /// Grid-level default ghost builder used when an item does not supply its own
  /// [DraggableItem.ghostBuilder] or is not wrapped in [DraggableItem].
  final DraggableItemGhostBuilder? ghostBuilder;

  /// Optional builder for a placeholder rendered inside the animated free drop
  /// space while an item hovers over this grid.
  final ReorderableGridPlaceholderBuilder<T>? dropPlaceholderBuilder;

  @override
  State<ReorderableGridView<T>> createState() => _ReorderableGridViewState<T>();
}

class _ReorderableGridViewState<T> extends State<ReorderableGridView<T>>
    with SingleTickerProviderStateMixin {
  final Object _gridId = Object();
  final GlobalKey _viewportKey = GlobalKey();
  final GlobalKey _gridBodyKey = GlobalKey();

  ScrollController? _internalScrollController;
  late final Ticker _autoScrollTicker;

  int? _draggingSourceIndex;
  T? _draggingSourceItem;
  GridDragData? _draggingSourceData;
  bool _isHoveringSelf = false;
  int? _selfHoverIndex;
  bool _acceptedBySelf = false;

  int? _externalHoverIndex;
  GridDragData? _activeExternalDragData;

  GridLayoutMetrics? _latestMetrics;
  Set<int> _latestLockedIndices = const <int>{};
  Offset? _lastHoverGlobalOffset;
  GridDragData? _lastHoverDragData;
  double _autoScrollVelocity = 0.0;
  Duration? _lastTickElapsed;
  Key? _pendingDropKey;
  Offset? _pendingDropStartOffset;

  ScrollController get _effectiveScrollController =>
      widget.controller ?? (_internalScrollController ??= ScrollController());

  @override
  void initState() {
    super.initState();
    _autoScrollTicker = createTicker(_handleAutoScrollTick);
  }

  @override
  void didUpdateWidget(ReorderableGridView<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller &&
        widget.controller != null) {
      _internalScrollController?.dispose();
      _internalScrollController = null;
    }

    // Re-sync _draggingSourceIndex if items changed externally mid-drag.
    final int? sourceIndex = _draggingSourceIndex;
    final T? sourceItem = _draggingSourceItem;
    if (sourceIndex != null && sourceItem != null) {
      if (sourceIndex >= widget.items.length ||
          !_itemsMatch(widget.items[sourceIndex], sourceItem)) {
        final int foundIndex = widget.items.indexWhere(
          (T candidate) => _itemsMatch(candidate, sourceItem),
        );
        if (foundIndex == -1) {
          _draggingSourceIndex = null;
          _draggingSourceItem = null;
          _draggingSourceData = null;
          _isHoveringSelf = false;
          _selfHoverIndex = null;
        } else {
          _draggingSourceIndex = foundIndex;
        }
      }
    }
  }

  @override
  void dispose() {
    _stopAutoScroll();
    _autoScrollTicker.dispose();
    _internalScrollController?.dispose();
    super.dispose();
  }

  bool _itemsMatch(T a, T b) {
    if (widget.itemKeyBuilder != null) {
      return widget.itemKeyBuilder!(a) == widget.itemKeyBuilder!(b);
    }
    return a == b;
  }

  void _stopAutoScroll() {
    _autoScrollVelocity = 0.0;
    _lastTickElapsed = null;
    if (_autoScrollTicker.isActive) {
      _autoScrollTicker.stop();
    }
  }

  ScrollPosition? _activeScrollPosition() {
    if (!widget.shrinkWrap && _effectiveScrollController.hasClients) {
      return _effectiveScrollController.position;
    }
    if (widget.shrinkWrap) {
      return Scrollable.maybeOf(context)?.position;
    }
    return null;
  }

  void _updateAutoScrollForGlobalPoint(Offset hoverGlobal) {
    if (!widget.autoScroll || widget.autoScrollEdgeExtent <= 0) {
      _stopAutoScroll();
      return;
    }

    final ScrollPosition? position = _activeScrollPosition();
    if (position == null ||
        position.maxScrollExtent <= position.minScrollExtent) {
      _stopAutoScroll();
      return;
    }

    final RenderBox? viewportBox =
        _viewportKey.currentContext?.findRenderObject() as RenderBox?;
    if (viewportBox == null || !viewportBox.hasSize) {
      _stopAutoScroll();
      return;
    }

    final Offset localInViewport = viewportBox.globalToLocal(hoverGlobal);
    final double height = viewportBox.size.height;
    final double edge = widget.autoScrollEdgeExtent;

    double velocity = 0.0;
    if (localInViewport.dy < edge &&
        position.pixels > position.minScrollExtent) {
      final double factor = ((edge - localInViewport.dy) / edge).clamp(
        0.2,
        1.0,
      );
      velocity = -widget.autoScrollSpeed * factor;
    } else if (localInViewport.dy > height - edge &&
        position.pixels < position.maxScrollExtent) {
      final double factor = ((localInViewport.dy - (height - edge)) / edge)
          .clamp(0.2, 1.0);
      velocity = widget.autoScrollSpeed * factor;
    }

    _autoScrollVelocity = velocity;
    if (velocity != 0.0) {
      if (!_autoScrollTicker.isActive) {
        _lastTickElapsed = null;
        _autoScrollTicker.start();
      }
    } else {
      _stopAutoScroll();
    }
  }

  void _handleAutoScrollTick(Duration elapsed) {
    if (_autoScrollVelocity == 0.0) {
      _stopAutoScroll();
      return;
    }
    final Duration? previousElapsed = _lastTickElapsed;
    _lastTickElapsed = elapsed;
    if (previousElapsed == null) {
      return;
    }

    final double dt = (elapsed - previousElapsed).inMicroseconds / 1000000.0;
    if (dt <= 0) {
      return;
    }

    final ScrollPosition? position = _activeScrollPosition();
    if (position == null || !position.hasPixels) {
      _stopAutoScroll();
      return;
    }

    final double nextPixels = (position.pixels + _autoScrollVelocity * dt)
        .clamp(position.minScrollExtent, position.maxScrollExtent);
    if (nextPixels == position.pixels) {
      _stopAutoScroll();
      return;
    }

    position.jumpTo(nextPixels);

    final Offset? lastOffset = _lastHoverGlobalOffset;
    final GridDragData? lastData = _lastHoverDragData;
    if (lastOffset != null && lastData != null) {
      final bool isSameGrid = identical(lastData.sourceGridId, _gridId);
      final int updatedIndex = _computeTargetIndex(
        lastOffset,
        lastData,
        isSameGrid: isSameGrid,
      );
      final int? resolvedIndex = _isCanPlaceAllowed(lastData, updatedIndex)
          ? updatedIndex
          : null;
      lastData.setHoverState(
        gridId: _gridId,
        state: resolvedIndex != null
            ? DragItemHoverState.canPlace
            : DragItemHoverState.cannotPlaceAtPosition,
      );
      if (isSameGrid && _selfHoverIndex != resolvedIndex) {
        setState(() {
          _selfHoverIndex = resolvedIndex;
        });
      } else if (!isSameGrid && _externalHoverIndex != resolvedIndex) {
        setState(() {
          _externalHoverIndex = resolvedIndex;
        });
      }
    }
  }

  ReorderableGridCanPlace? _canPlacePredicateForData(GridDragData data) {
    final Map<Key, ReorderableGridCanPlace>? canPlaceMap = widget.canPlace;
    final ReorderableGridItemKeyBuilder<T>? keyBuilder = widget.itemKeyBuilder;
    if (canPlaceMap == null || keyBuilder == null || data.item is! T) {
      return null;
    }
    return canPlaceMap[keyBuilder(data.item as T)];
  }

  bool _isCanPlaceAllowed(GridDragData data, int targetIndex) {
    if (_latestLockedIndices.contains(targetIndex)) {
      return false;
    }
    final ReorderableGridCanPlace? predicate = _canPlacePredicateForData(data);
    if (predicate == null) {
      return true;
    }
    return predicate(targetIndex);
  }

  int? _firstAllowedExternalIndex(GridDragData data) {
    final int maxIndex = widget.items.length;
    final ReorderableGridCanPlace? predicate = _canPlacePredicateForData(data);
    for (int i = 0; i <= maxIndex; i++) {
      if (_latestLockedIndices.contains(i)) {
        continue;
      }
      if (predicate == null || predicate(i)) {
        return i;
      }
    }
    return null;
  }

  Set<int> _resolveEffectivePinnedIndices({
    required Set<int> lockedIndices,
    required int? draggingSourceIndex,
    required int? hoverIndex,
    required bool isHoveringSelf,
    required int? externalHoverIndex,
  }) {
    if (!widget.alwaysCheckIfCanPlace ||
        widget.canPlace == null ||
        widget.itemKeyBuilder == null) {
      return lockedIndices;
    }

    final Set<int> pinned = Set<int>.of(lockedIndices);
    final int itemCount = widget.items.length;

    while (true) {
      final List<int?> visualIndices = GridLayoutMetrics.computeVisualIndices(
        itemCount: itemCount,
        draggingSourceIndex: draggingSourceIndex,
        hoverIndex: hoverIndex,
        isHoveringSelf: isHoveringSelf,
        externalHoverIndex: externalHoverIndex,
        lockedIndices: pinned,
      );

      bool addedAny = false;
      for (int i = 0; i < itemCount; i++) {
        if (i == draggingSourceIndex || pinned.contains(i)) {
          continue;
        }
        final int? dest = visualIndices[i];
        if (dest == null || dest == i) {
          continue;
        }
        final ReorderableGridCanPlace? predicate =
            widget.canPlace![widget.itemKeyBuilder!(widget.items[i])];
        if (predicate != null && !predicate(dest)) {
          pinned.add(i);
          addedAny = true;
        }
      }

      if (!addedAny) {
        break;
      }
    }

    return pinned;
  }

  int _computeTargetIndex(
    Offset feedbackTopLeftGlobal,
    GridDragData data, {
    required bool isSameGrid,
  }) {
    final int maxIndex = isSameGrid
        ? math.max(0, widget.items.length - 1)
        : widget.items.length;

    final GridLayoutMetrics? metrics = _latestMetrics;
    final RenderBox? bodyBox =
        _gridBodyKey.currentContext?.findRenderObject() as RenderBox?;
    if (metrics == null || bodyBox == null || !bodyBox.hasSize) {
      return isSameGrid
          ? (_selfHoverIndex ?? data.sourceIndex.clamp(0, maxIndex))
          : (_externalHoverIndex ?? maxIndex);
    }

    final Offset hoverGlobal = feedbackTopLeftGlobal + data.anchorCenterOffset;
    final Offset localPoint = bodyBox.globalToLocal(hoverGlobal);
    return metrics.hoverIndexForLocalOffset(
      localPoint,
      maxIndex: maxIndex,
      lockedIndices: _latestLockedIndices,
    );
  }

  bool _handleWillAcceptWithDetails(DragTargetDetails<GridDragData> details) {
    final GridDragData data = details.data;
    final bool isSameGrid = identical(data.sourceGridId, _gridId);

    if (isSameGrid) {
      final int targetIndex = _computeTargetIndex(
        details.offset,
        data,
        isSameGrid: true,
      );
      final int? resolvedIndex = _isCanPlaceAllowed(data, targetIndex)
          ? targetIndex
          : null;
      data.setHoverState(
        gridId: _gridId,
        state: resolvedIndex != null
            ? DragItemHoverState.canPlace
            : DragItemHoverState.cannotPlaceAtPosition,
      );
      if (!_isHoveringSelf || _selfHoverIndex != resolvedIndex) {
        setState(() {
          _isHoveringSelf = true;
          _selfHoverIndex = resolvedIndex;
        });
      }
      return true;
    }

    if (!widget.canAcceptExternal ||
        (widget.onItemAdded == null && widget.onItemsUpdated == null)) {
      return false;
    }
    if (data.groupId != widget.groupId) {
      return false;
    }
    if (data.item is! T) {
      return false;
    }

    final int? firstAllowed = _firstAllowedExternalIndex(data);
    if (firstAllowed == null) {
      return false;
    }

    final int targetIndex = _computeTargetIndex(
      details.offset,
      data,
      isSameGrid: false,
    );
    final bool canPlaceAtTarget = _isCanPlaceAllowed(data, targetIndex);
    if (widget.onWillAcceptItem != null) {
      final int checkIndex = canPlaceAtTarget ? targetIndex : firstAllowed;
      if (!widget.onWillAcceptItem!(data.item as T, checkIndex)) {
        return false;
      }
    }

    data.setHoverState(
      gridId: _gridId,
      state: canPlaceAtTarget
          ? DragItemHoverState.canPlace
          : DragItemHoverState.cannotPlaceAtPosition,
    );
    setState(() {
      _externalHoverIndex = canPlaceAtTarget ? targetIndex : null;
      _activeExternalDragData = data;
    });
    return true;
  }

  void _handleDragMove(DragTargetDetails<GridDragData> details) {
    final GridDragData data = details.data;
    final bool isSameGrid = identical(data.sourceGridId, _gridId);

    _lastHoverGlobalOffset = details.offset;
    _lastHoverDragData = data;
    _updateAutoScrollForGlobalPoint(details.offset + data.anchorCenterOffset);

    if (isSameGrid) {
      final int targetIndex = _computeTargetIndex(
        details.offset,
        data,
        isSameGrid: true,
      );
      final int? resolvedIndex = _isCanPlaceAllowed(data, targetIndex)
          ? targetIndex
          : null;
      data.setHoverState(
        gridId: _gridId,
        state: resolvedIndex != null
            ? DragItemHoverState.canPlace
            : DragItemHoverState.cannotPlaceAtPosition,
      );
      if (!_isHoveringSelf || _selfHoverIndex != resolvedIndex) {
        setState(() {
          _isHoveringSelf = true;
          _selfHoverIndex = resolvedIndex;
        });
      }
      return;
    }

    if (!identical(_activeExternalDragData, data)) {
      return;
    }

    final int targetIndex = _computeTargetIndex(
      details.offset,
      data,
      isSameGrid: false,
    );
    final bool canPlaceAtTarget = _isCanPlaceAllowed(data, targetIndex);
    final int? resolvedIndex;
    if (!canPlaceAtTarget) {
      resolvedIndex = null;
    } else if (widget.onWillAcceptItem != null &&
        !widget.onWillAcceptItem!(data.item as T, targetIndex)) {
      return;
    } else {
      resolvedIndex = targetIndex;
    }
    data.setHoverState(
      gridId: _gridId,
      state: resolvedIndex != null
          ? DragItemHoverState.canPlace
          : DragItemHoverState.cannotPlaceAtPosition,
    );
    if (_externalHoverIndex != resolvedIndex) {
      setState(() {
        _externalHoverIndex = resolvedIndex;
      });
    }
  }

  void _handleDragLeave(GridDragData? data) {
    _stopAutoScroll();
    _lastHoverGlobalOffset = null;
    _lastHoverDragData = null;
    data?.clearHoverGrid(_gridId);

    if (data == null || identical(data.sourceGridId, _gridId)) {
      if (_isHoveringSelf || _selfHoverIndex != null) {
        setState(() {
          _isHoveringSelf = false;
          _selfHoverIndex = null;
        });
      }
    }

    if (data == null || !identical(data.sourceGridId, _gridId)) {
      if (_externalHoverIndex != null || _activeExternalDragData != null) {
        setState(() {
          _externalHoverIndex = null;
          _activeExternalDragData = null;
        });
      }
    }
  }

  Key? _keyForItemValue(Object? item) {
    if (item is! T) {
      return null;
    }
    if (widget.itemKeyBuilder != null) {
      return widget.itemKeyBuilder!(item);
    }
    return ValueKey<(T, int)>((item, 0));
  }

  void _scheduleDropAnimation(Object? item, Offset globalFeedbackOffset) {
    final RenderBox? bodyBox =
        _gridBodyKey.currentContext?.findRenderObject() as RenderBox?;
    if (bodyBox == null || !bodyBox.hasSize) {
      return;
    }
    final Key? key = _keyForItemValue(item);
    if (key == null) {
      return;
    }
    final Offset localStart = bodyBox.globalToLocal(globalFeedbackOffset);
    _pendingDropKey = key;
    _pendingDropStartOffset = localStart;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      if (_pendingDropKey == key) {
        setState(() {
          _pendingDropKey = null;
          _pendingDropStartOffset = null;
        });
      }
    });
  }

  void _handleAcceptWithDetails(DragTargetDetails<GridDragData> details) {
    _stopAutoScroll();
    _lastHoverGlobalOffset = null;
    _lastHoverDragData = null;

    final GridDragData data = details.data;
    final bool isSameGrid = identical(data.sourceGridId, _gridId);

    if (isSameGrid) {
      final int sourceIndex = _draggingSourceIndex ?? data.sourceIndex;
      final int targetIndex = _computeTargetIndex(
        details.offset,
        data,
        isSameGrid: true,
      );
      final bool canPlaceAtTarget = _isCanPlaceAllowed(data, targetIndex);
      _scheduleDropAnimation(data.item, details.offset);
      setState(() {
        _acceptedBySelf = true;
        _draggingSourceIndex = null;
        _draggingSourceItem = null;
        _draggingSourceData = null;
        _isHoveringSelf = false;
        _selfHoverIndex = null;
      });
      if (canPlaceAtTarget &&
          sourceIndex >= 0 &&
          sourceIndex < widget.items.length &&
          targetIndex != sourceIndex &&
          !_latestLockedIndices.contains(sourceIndex) &&
          !_latestLockedIndices.contains(targetIndex)) {
        final Set<int> effectivePinned = _resolveEffectivePinnedIndices(
          lockedIndices: _latestLockedIndices,
          draggingSourceIndex: sourceIndex,
          hoverIndex: targetIndex,
          isHoveringSelf: true,
          externalHoverIndex: null,
        );
        final List<T>? updatedItems = widget.onItemsUpdated != null
            ? ReorderableGridView.reorderPreservingLocks<T>(
                widget.items,
                sourceIndex,
                targetIndex,
                lockedIndices: effectivePinned,
              )
            : null;
        widget.onReorder?.call(sourceIndex, targetIndex);
        if (updatedItems != null) {
          widget.onItemsUpdated!(updatedItems);
        }
      }
      return;
    }

    int targetIndex = _computeTargetIndex(
      details.offset,
      data,
      isSameGrid: false,
    );
    final bool canPlaceAtTarget = _isCanPlaceAllowed(data, targetIndex);
    if (!canPlaceAtTarget) {
      setState(() {
        _externalHoverIndex = null;
        _activeExternalDragData = null;
      });
      data.wasRejectedOnDrop = true;
      data.rejectedDropGlobalOffset = details.offset;
      return;
    }
    if (widget.onWillAcceptItem != null &&
        !widget.onWillAcceptItem!(data.item as T, targetIndex)) {
      if (_externalHoverIndex == null) {
        setState(() {
          _externalHoverIndex = null;
          _activeExternalDragData = null;
        });
        data.wasRejectedOnDrop = true;
        data.rejectedDropGlobalOffset = details.offset;
        return;
      }
      targetIndex = _externalHoverIndex!;
    }
    setState(() {
      _externalHoverIndex = null;
      _activeExternalDragData = null;
    });
    if (data.item is T) {
      final T addedItem = data.item as T;
      _scheduleDropAnimation(addedItem, details.offset);
      final Set<int> effectivePinned = _resolveEffectivePinnedIndices(
        lockedIndices: _latestLockedIndices,
        draggingSourceIndex: null,
        hoverIndex: null,
        isHoveringSelf: false,
        externalHoverIndex: targetIndex,
      );
      final List<T>? updatedItems = widget.onItemsUpdated != null
          ? ReorderableGridView.insertPreservingLocks<T>(
              widget.items,
              addedItem,
              targetIndex,
              lockedIndices: effectivePinned,
            )
          : null;
      widget.onItemAdded?.call(addedItem, targetIndex);
      if (updatedItems != null) {
        widget.onItemsUpdated!(updatedItems);
      }
    }
  }

  void _handleSlotDragStarted(int index, GridDragData dragData) {
    if (_latestLockedIndices.contains(index)) {
      return;
    }
    dragData.wasRejectedOnDrop = false;
    dragData.rejectedDropGlobalOffset = null;
    final bool canPlaceAtStart = _isCanPlaceAllowed(dragData, index);
    dragData.setHoverState(
      gridId: _gridId,
      state: canPlaceAtStart
          ? DragItemHoverState.canPlace
          : DragItemHoverState.cannotPlaceAtPosition,
    );
    setState(() {
      _draggingSourceIndex = index;
      _draggingSourceItem = widget.items[index];
      _draggingSourceData = dragData;
      _isHoveringSelf = true;
      _selfHoverIndex = canPlaceAtStart ? index : null;
      _acceptedBySelf = false;
    });
  }

  void _handleSlotDragUpdate(DragUpdateDetails details) {
    // Auto-scroll is driven by DragTarget.onMove, which uses the accurate
    // feedback/pointer offset even on the initial MultiDrag synthetic update.
  }

  void _handleSlotDraggableCanceled(Velocity velocity, Offset offset) {
    _stopAutoScroll();
    if (_draggingSourceItem != null) {
      _scheduleDropAnimation(_draggingSourceItem, offset);
    }
    setState(() {
      _acceptedBySelf = false;
      _draggingSourceIndex = null;
      _draggingSourceItem = null;
      _draggingSourceData = null;
      _isHoveringSelf = false;
      _selfHoverIndex = null;
    });
  }

  void _handleSlotDragCompleted() {
    _stopAutoScroll();
    if (_acceptedBySelf) {
      _acceptedBySelf = false;
      _draggingSourceData = null;
      return;
    }

    final bool wasRejected = _draggingSourceData?.wasRejectedOnDrop ?? false;
    final Offset? rejectedOffset =
        _draggingSourceData?.rejectedDropGlobalOffset;
    final int? removedIndex = _draggingSourceIndex;
    final T? removedItem = _draggingSourceItem;
    if (wasRejected && rejectedOffset != null && removedItem != null) {
      _scheduleDropAnimation(removedItem, rejectedOffset);
    }
    setState(() {
      _draggingSourceIndex = null;
      _draggingSourceItem = null;
      _draggingSourceData = null;
      _isHoveringSelf = false;
      _selfHoverIndex = null;
    });

    if (wasRejected) {
      return;
    }

    if (removedIndex != null &&
        removedIndex >= 0 &&
        removedIndex < widget.items.length) {
      final List<T>? updatedItems = widget.onItemsUpdated != null
          ? ReorderableGridView.removePreservingLocks<T>(
              widget.items,
              removedIndex,
              lockedIndices: _latestLockedIndices,
            )
          : null;
      widget.onItemRemoved?.call(removedItem as T, removedIndex);
      if (updatedItems != null) {
        widget.onItemsUpdated!(updatedItems);
      }
    }
  }

  void _handleSlotDragEnd(DraggableDetails details) {
    // Note: Flutter invokes onDragEnd BEFORE onDragCompleted /
    // onDraggableCanceled, so source drag state is cleared in those callbacks.
    _stopAutoScroll();
  }

  List<Key> _buildItemKeys() {
    final Map<T, int> seenCounts = <T, int>{};
    return List<Key>.generate(widget.items.length, (int i) {
      final T item = widget.items[i];
      if (widget.itemKeyBuilder != null) {
        return widget.itemKeyBuilder!(item);
      }
      final int occurrence = seenCounts[item] ?? 0;
      seenCounts[item] = occurrence + 1;
      return ValueKey<(T, int)>((item, occurrence));
    });
  }

  @override
  Widget build(BuildContext context) {
    final TextDirection textDirection = Directionality.of(context);
    final EdgeInsets resolvedPadding = widget.padding.resolve(textDirection);

    return DragTarget<GridDragData>(
      key: _viewportKey,
      hitTestBehavior: HitTestBehavior.translucent,
      onWillAcceptWithDetails: _handleWillAcceptWithDetails,
      onMove: _handleDragMove,
      onLeave: _handleDragLeave,
      onAcceptWithDetails: _handleAcceptWithDetails,
      builder:
          (
            BuildContext context,
            List<GridDragData?> candidateData,
            List<dynamic> rejectedData,
          ) {
            return LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final double availableWidth = constraints.hasBoundedWidth
                    ? constraints.maxWidth
                    : MediaQuery.sizeOf(context).width;

                final GridLayoutMetrics metrics = GridLayoutMetrics.compute(
                  availableWidth: availableWidth,
                  crossAxisCount: widget.crossAxisCount,
                  maxCrossAxisExtent: widget.maxCrossAxisExtent,
                  crossAxisSpacing: widget.crossAxisSpacing,
                  mainAxisSpacing: widget.mainAxisSpacing,
                  childAspectRatio: widget.childAspectRatio,
                  mainAxisExtent: widget.mainAxisExtent,
                  resolvedPadding: resolvedPadding,
                  textDirection: textDirection,
                );
                _latestMetrics = metrics;

                final int visibleSlotCount = _externalHoverIndex != null
                    ? widget.items.length + 1
                    : widget.items.length;

                final double contentHeight = metrics.totalHeightForSlots(
                  visibleSlotCount,
                  emptyMinHeight: widget.emptyMinHeight,
                );

                final List<Key> itemKeys = _buildItemKeys();
                final List<Widget> stackChildren = <Widget>[];

                if (widget.items.isEmpty &&
                    _externalHoverIndex == null &&
                    widget.emptyBuilder != null) {
                  stackChildren.add(
                    Positioned.fill(child: widget.emptyBuilder!(context)),
                  );
                }

                final int? activeDropSlot = _isHoveringSelf
                    ? _selfHoverIndex
                    : _externalHoverIndex;
                final Object? activeDropItem = _isHoveringSelf
                    ? _draggingSourceItem
                    : _activeExternalDragData?.item;
                if (activeDropSlot != null &&
                    activeDropItem is T &&
                    widget.dropPlaceholderBuilder != null) {
                  final Rect placeholderRect = metrics.slotRect(activeDropSlot);
                  stackChildren.add(
                    AnimatedPositioned(
                      key: const ValueKey<String>(
                        '__reorderable_grid_drop_placeholder__',
                      ),
                      duration: widget.animationDuration,
                      curve: widget.animationCurve,
                      left: placeholderRect.left,
                      top: placeholderRect.top,
                      width: placeholderRect.width,
                      height: placeholderRect.height,
                      child: IgnorePointer(
                        child: widget.dropPlaceholderBuilder!(
                          context,
                          metrics.cellSize,
                          activeDropItem,
                        ),
                      ),
                    ),
                  );
                }

                final Offset anchorCenterOffset =
                    widget.dragAnchorStrategy == pointerDragAnchorStrategy
                    ? Offset.zero
                    : Offset(metrics.cellWidth / 2, metrics.cellHeight / 2);

                final List<Widget> builtItems = List<Widget>.generate(
                  widget.items.length,
                  (int i) => widget.itemBuilder(context, widget.items[i], i),
                );
                final Set<int> lockedIndices = <int>{
                  for (int i = 0; i < builtItems.length; i++)
                    if (builtItems[i] case final DraggableItem draggableItem
                        when draggableItem.isLocked)
                      i,
                };
                _latestLockedIndices = lockedIndices;

                final Set<int> effectivePinned = _resolveEffectivePinnedIndices(
                  lockedIndices: lockedIndices,
                  draggingSourceIndex: _draggingSourceIndex,
                  hoverIndex: _selfHoverIndex,
                  isHoveringSelf: _isHoveringSelf,
                  externalHoverIndex: _externalHoverIndex,
                );

                final List<int?> visualIndices =
                    GridLayoutMetrics.computeVisualIndices(
                      itemCount: widget.items.length,
                      draggingSourceIndex: _draggingSourceIndex,
                      hoverIndex: _selfHoverIndex,
                      isHoveringSelf: _isHoveringSelf,
                      externalHoverIndex: _externalHoverIndex,
                      lockedIndices: effectivePinned,
                    );

                for (int i = 0; i < widget.items.length; i++) {
                  final T item = widget.items[i];
                  final bool isItemLocked = lockedIndices.contains(i);
                  final bool isThisBeingDragged = _draggingSourceIndex == i;
                  final bool showGhostForThis =
                      isThisBeingDragged &&
                      (!_isHoveringSelf || _selfHoverIndex == null);

                  final int? visualIndex = visualIndices[i];

                  // Keep the dragged item positioned at its source rect (so its
                  // Draggable stays mounted and its ghost appears right in place
                  // when dragged outside).
                  final Rect slotRect = metrics.slotRect(visualIndex ?? i);
                  final bool useDropStart =
                      _pendingDropKey != null &&
                      _pendingDropStartOffset != null &&
                      itemKeys[i] == _pendingDropKey;
                  final double itemLeft = useDropStart
                      ? _pendingDropStartOffset!.dx
                      : slotRect.left;
                  final double itemTop = useDropStart
                      ? _pendingDropStartOffset!.dy
                      : slotRect.top;

                  final Widget builtItem = builtItems[i];
                  final Widget itemWidget = builtItem is DraggableItem
                      ? builtItem
                      : DraggableItem(
                          feedbackBuilder: widget.feedbackBuilder,
                          ghostBuilder: widget.ghostBuilder,
                          child: builtItem,
                        );

                  final GridDragData dragData = GridDragData(
                    sourceGridId: _gridId,
                    groupId: widget.groupId,
                    item: item,
                    sourceIndex: i,
                    itemSize: metrics.cellSize,
                    anchorCenterOffset: anchorCenterOffset,
                  );

                  stackChildren.add(
                    AnimatedPositioned(
                      key: itemKeys[i],
                      duration: useDropStart
                          ? Duration.zero
                          : widget.animationDuration,
                      curve: widget.animationCurve,
                      left: itemLeft,
                      top: itemTop,
                      width: slotRect.width,
                      height: slotRect.height,
                      child: DraggableGridSlotScope(
                        dragData: dragData,
                        itemSize: metrics.cellSize,
                        canDrag: widget.canDrag && !isItemLocked,
                        isBeingDragged: isThisBeingDragged,
                        showGhost: showGhostForThis,
                        dragTrigger: widget.dragTrigger,
                        longPressDelay: widget.longPressDelay,
                        hapticFeedbackOnStart: widget.hapticFeedbackOnStart,
                        dragAnchorStrategy: widget.dragAnchorStrategy,
                        onSlotDragStarted: () =>
                            _handleSlotDragStarted(i, dragData),
                        onSlotDragUpdate: _handleSlotDragUpdate,
                        onSlotDraggableCanceled: _handleSlotDraggableCanceled,
                        onSlotDragEnd: _handleSlotDragEnd,
                        onSlotDragCompleted: _handleSlotDragCompleted,
                        gridFeedbackBuilder: widget.feedbackBuilder,
                        gridGhostBuilder: widget.ghostBuilder,
                        child: itemWidget,
                      ),
                    ),
                  );
                }

                final Widget gridBody = AnimatedContainer(
                  duration: widget.animationDuration,
                  curve: widget.animationCurve,
                  width: availableWidth,
                  height: contentHeight,
                  child: Stack(
                    key: _gridBodyKey,
                    clipBehavior: Clip.none,
                    children: stackChildren,
                  ),
                );

                if (widget.shrinkWrap) {
                  return ConstrainedBox(
                    constraints: BoxConstraints(
                      minWidth: availableWidth,
                      minHeight: constraints.hasBoundedHeight
                          ? math.min(constraints.maxHeight, contentHeight)
                          : 0.0,
                    ),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: gridBody,
                    ),
                  );
                }

                return SizedBox(
                  width: availableWidth,
                  height: constraints.hasBoundedHeight
                      ? constraints.maxHeight
                      : contentHeight,
                  child: SingleChildScrollView(
                    controller: _effectiveScrollController,
                    physics: widget.physics,
                    child: gridBody,
                  ),
                );
              },
            );
          },
    );
  }
}
