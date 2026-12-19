import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import 'drag_data.dart';
import 'typedefs.dart';

/// A draggable item designed for [ReorderableGridView] (and usable standalone
/// with any compatible [DragTarget]).
///
/// Exposes builders for:
/// - [child] / [childBuilder]: the main widget rendered in the grid cell.
/// - [feedbackBuilder]: the floating widget rendered under the pointer while
///   dragging (defaults to a slightly scaled, translucent copy of the child).
/// - [ghostBuilder]: the ghost placeholder rendered in the item's original
///   slot when dragged outside its source grid (defaults to a dimmed,
///   grayscale copy of the child).
class DraggableItem extends StatelessWidget {
  /// Creates a draggable grid item.
  ///
  /// Either [child] or [childBuilder] must be non-null.
  const DraggableItem({
    super.key,
    this.child,
    this.childBuilder,
    this.feedbackBuilder,
    this.ghostBuilder,
    this.data,
    this.feedbackSize,
    this.isLocked = false,
    this.dragTrigger,
    this.longPressDelay,
    this.hapticFeedbackOnStart,
    this.dragAnchorStrategy,
    this.hitTestBehavior = HitTestBehavior.deferToChild,
    this.maxSimultaneousDrags,
    this.axis,
    this.ignoringFeedbackSemantics = true,
    this.ignoringFeedbackPointer = true,
    this.onDragStarted,
    this.onDragUpdate,
    this.onDraggableCanceled,
    this.onDragEnd,
    this.onDragCompleted,
  }) : assert(
         child != null || childBuilder != null,
         'Either child or childBuilder must be provided.',
       );

  /// Static main widget to render. Used when [childBuilder] is null.
  final Widget? child;

  /// Builder for the main widget to render. Takes precedence over [child].
  final DraggableItemChildBuilder? childBuilder;

  /// Builder for the widget shown under the pointer while dragging.
  ///
  /// Receives the item's built child widget. Falls back to the parent
  /// [ReorderableGridView.feedbackBuilder] or [defaultFeedbackBuilder].
  final DraggableItemFeedbackBuilder? feedbackBuilder;

  /// Builder for the ghost placeholder shown in the original slot while the
  /// item is dragged outside its source [ReorderableGridView] (or while
  /// dragging in standalone mode).
  ///
  /// Receives the item's built child widget. Falls back to the parent
  /// [ReorderableGridView.ghostBuilder] or [defaultGhostBuilder].
  final DraggableItemGhostBuilder? ghostBuilder;

  /// Optional payload used when [DraggableItem] is placed outside a
  /// [ReorderableGridView]. Ignored inside [ReorderableGridView], which
  /// manages drag payloads internally.
  final Object? data;

  /// Optional fixed size applied to the feedback widget in standalone mode.
  /// Inside [ReorderableGridView], the grid cell size is used automatically.
  final Size? feedbackSize;

  /// Locks this item in its current grid position so it cannot be dragged
  /// and cannot be displaced when other items are reordered or dropped around
  /// it.
  final bool isLocked;

  /// Overrides the drag activation gesture ([GridDragTrigger.immediate] or
  /// [GridDragTrigger.longPress]).
  final GridDragTrigger? dragTrigger;

  /// Overrides the delay before a long-press drag starts.
  final Duration? longPressDelay;

  /// Overrides whether haptic feedback is triggered when a long-press drag
  /// starts.
  final bool? hapticFeedbackOnStart;

  /// Overrides the anchor strategy used to position the feedback widget.
  final DragAnchorStrategy? dragAnchorStrategy;

  /// Hit test behavior passed to the underlying [Draggable] or
  /// [LongPressDraggable].
  final HitTestBehavior hitTestBehavior;

  /// Maximum number of simultaneous drags allowed on this item.
  final int? maxSimultaneousDrags;

  /// Optional axis constraint for dragging.
  final Axis? axis;

  /// Whether the feedback widget is excluded from semantics.
  final bool ignoringFeedbackSemantics;

  /// Whether the feedback widget ignores pointer hit testing.
  final bool ignoringFeedbackPointer;

  /// Called when the item begins being dragged.
  final VoidCallback? onDragStarted;

  /// Called when the pointer moves while dragging this item.
  final DragUpdateCallback? onDragUpdate;

  /// Called if the drag ends without being accepted by any [DragTarget].
  final DraggableCanceledCallback? onDraggableCanceled;

  /// Called when the drag completes or is cancelled.
  final DragEndCallback? onDragEnd;

  /// Called when the item is accepted by a [DragTarget].
  final VoidCallback? onDragCompleted;

  static const ColorFilter _grayscaleFilter = ColorFilter.matrix(<double>[
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0,
    0,
    0,
    1,
    0,
  ]);

  /// Default feedback appearance: slightly scaled-up, subtly translucent copy
  /// of [child].
  static Widget defaultFeedbackBuilder(
    BuildContext context,
    Widget child,
    DragItemHoverState hoverState,
  ) {
    return Transform.scale(
      scale: 1.05,
      child: Opacity(opacity: 0.92, child: child),
    );
  }

  /// Default ghost appearance: translucent, desaturated copy of [child].
  static Widget defaultGhostBuilder(BuildContext context, Widget child) {
    return Opacity(
      opacity: 0.35,
      child: ColorFiltered(colorFilter: _grayscaleFilter, child: child),
    );
  }

  Widget _buildChildWidget(BuildContext context) {
    return childBuilder != null ? childBuilder!(context) : child!;
  }

  @override
  Widget build(BuildContext context) {
    final DraggableGridSlotScope? scope = DraggableGridSlotScope.maybeOf(
      context,
    );
    final Widget mainChild = _buildChildWidget(context);

    final bool canDragItem = !isLocked && (scope == null || scope.canDrag);
    final int? effectiveMaxSimultaneousDrags = canDragItem
        ? maxSimultaneousDrags
        : 0;

    final DraggableItemFeedbackBuilder effectiveFeedbackBuilder =
        feedbackBuilder ?? scope?.gridFeedbackBuilder ?? defaultFeedbackBuilder;
    final DraggableItemGhostBuilder effectiveGhostBuilder =
        ghostBuilder ?? scope?.gridGhostBuilder ?? defaultGhostBuilder;

    final GridDragTrigger effectiveTrigger =
        dragTrigger ?? scope?.dragTrigger ?? GridDragTrigger.immediate;
    final Duration effectiveLongPressDelay =
        longPressDelay ?? scope?.longPressDelay ?? kLongPressTimeout;
    final bool effectiveHaptic =
        hapticFeedbackOnStart ?? scope?.hapticFeedbackOnStart ?? true;
    final DragAnchorStrategy effectiveAnchorStrategy =
        dragAnchorStrategy ??
        scope?.dragAnchorStrategy ??
        childDragAnchorStrategy;

    final Size? resolvedFeedbackSize = scope?.itemSize ?? feedbackSize;
    final Widget feedbackChildSource = childBuilder != null
        ? childBuilder!(context)
        : mainChild;
    final Widget feedbackContent;
    if (scope != null) {
      feedbackContent = ValueListenableBuilder<DragItemHoverState>(
        valueListenable: scope.dragData.hoverStateNotifier,
        builder:
            (
              BuildContext context,
              DragItemHoverState hoverState,
              Widget? _,
            ) {
              final Widget rawFeedback = effectiveFeedbackBuilder(
                context,
                feedbackChildSource,
                hoverState,
              );
              return resolvedFeedbackSize != null
                  ? SizedBox.fromSize(
                      size: resolvedFeedbackSize,
                      child: rawFeedback,
                    )
                  : rawFeedback;
            },
      );
    } else {
      final Widget rawFeedback = effectiveFeedbackBuilder(
        context,
        feedbackChildSource,
        DragItemHoverState.canPlace,
      );
      feedbackContent = resolvedFeedbackSize != null
          ? SizedBox.fromSize(size: resolvedFeedbackSize, child: rawFeedback)
          : rawFeedback;
    }

    final Widget wrappedFeedback = DefaultTextStyle(
      style: DefaultTextStyle.of(context).style,
      child: IconTheme(data: IconTheme.of(context), child: feedbackContent),
    );

    final Widget ghostChildSource = childBuilder != null
        ? childBuilder!(context)
        : mainChild;
    final Widget childWhenDragging;
    if (scope != null) {
      childWhenDragging = scope.showGhost
          ? IgnorePointer(
              child: effectiveGhostBuilder(context, ghostChildSource),
            )
          : const SizedBox.shrink();
    } else {
      childWhenDragging = IgnorePointer(
        child: effectiveGhostBuilder(context, ghostChildSource),
      );
    }

    void handleDragStarted() {
      scope?.onSlotDragStarted();
      onDragStarted?.call();
    }

    void handleDragUpdate(DragUpdateDetails details) {
      scope?.onSlotDragUpdate(details);
      onDragUpdate?.call(details);
    }

    void handleDraggableCanceled(Velocity velocity, Offset offset) {
      scope?.onSlotDraggableCanceled(velocity, offset);
      onDraggableCanceled?.call(velocity, offset);
    }

    void handleDragEnd(DraggableDetails details) {
      scope?.onSlotDragEnd(details);
      onDragEnd?.call(details);
    }

    void handleDragCompleted() {
      scope?.onSlotDragCompleted();
      onDragCompleted?.call();
    }

    if (scope != null) {
      return IgnorePointer(
        ignoring: scope.isBeingDragged,
        child: _buildDraggable<GridDragData>(
          data: scope.dragData,
          effectiveTrigger: effectiveTrigger,
          effectiveLongPressDelay: effectiveLongPressDelay,
          effectiveHaptic: effectiveHaptic,
          effectiveAnchorStrategy: effectiveAnchorStrategy,
          wrappedFeedback: wrappedFeedback,
          childWhenDragging: childWhenDragging,
          mainChild: mainChild,
          effectiveMaxSimultaneousDrags: effectiveMaxSimultaneousDrags,
          onDragStarted: handleDragStarted,
          onDragUpdate: handleDragUpdate,
          onDraggableCanceled: handleDraggableCanceled,
          onDragEnd: handleDragEnd,
          onDragCompleted: handleDragCompleted,
        ),
      );
    }

    return _buildDraggable<Object>(
      data: data ?? const Object(),
      effectiveTrigger: effectiveTrigger,
      effectiveLongPressDelay: effectiveLongPressDelay,
      effectiveHaptic: effectiveHaptic,
      effectiveAnchorStrategy: effectiveAnchorStrategy,
      wrappedFeedback: wrappedFeedback,
      childWhenDragging: childWhenDragging,
      mainChild: mainChild,
      effectiveMaxSimultaneousDrags: effectiveMaxSimultaneousDrags,
      onDragStarted: handleDragStarted,
      onDragUpdate: handleDragUpdate,
      onDraggableCanceled: handleDraggableCanceled,
      onDragEnd: handleDragEnd,
      onDragCompleted: handleDragCompleted,
    );
  }

  Widget _buildDraggable<D extends Object>({
    required D data,
    required GridDragTrigger effectiveTrigger,
    required Duration effectiveLongPressDelay,
    required bool effectiveHaptic,
    required DragAnchorStrategy effectiveAnchorStrategy,
    required Widget wrappedFeedback,
    required Widget childWhenDragging,
    required Widget mainChild,
    required int? effectiveMaxSimultaneousDrags,
    required VoidCallback onDragStarted,
    required DragUpdateCallback onDragUpdate,
    required DraggableCanceledCallback onDraggableCanceled,
    required DragEndCallback onDragEnd,
    required VoidCallback onDragCompleted,
  }) {
    if (effectiveTrigger == GridDragTrigger.longPress) {
      return LongPressDraggable<D>(
        data: data,
        delay: effectiveLongPressDelay,
        hapticFeedbackOnStart: effectiveHaptic,
        dragAnchorStrategy: effectiveAnchorStrategy,
        hitTestBehavior: hitTestBehavior,
        maxSimultaneousDrags: effectiveMaxSimultaneousDrags,
        axis: axis,
        ignoringFeedbackSemantics: ignoringFeedbackSemantics,
        ignoringFeedbackPointer: ignoringFeedbackPointer,
        feedback: wrappedFeedback,
        childWhenDragging: childWhenDragging,
        onDragStarted: onDragStarted,
        onDragUpdate: onDragUpdate,
        onDraggableCanceled: onDraggableCanceled,
        onDragEnd: onDragEnd,
        onDragCompleted: onDragCompleted,
        child: mainChild,
      );
    }

    return Draggable<D>(
      data: data,
      dragAnchorStrategy: effectiveAnchorStrategy,
      hitTestBehavior: hitTestBehavior,
      maxSimultaneousDrags: effectiveMaxSimultaneousDrags,
      axis: axis,
      ignoringFeedbackSemantics: ignoringFeedbackSemantics,
      ignoringFeedbackPointer: ignoringFeedbackPointer,
      feedback: wrappedFeedback,
      childWhenDragging: childWhenDragging,
      onDragStarted: onDragStarted,
      onDragUpdate: onDragUpdate,
      onDraggableCanceled: onDraggableCanceled,
      onDragEnd: onDragEnd,
      onDragCompleted: onDragCompleted,
      child: mainChild,
    );
  }
}
