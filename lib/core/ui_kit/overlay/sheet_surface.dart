import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';
import '../tokens/app_radius.dart';
import '../tokens/app_shadows.dart';
import 'edge.dart';

class SheetSurface extends StatelessWidget {
  const SheetSurface({
    required this.side,
    required this.child,
    this.expand = true,
    this.onHandleDismiss,
    this.onHandleCollapse,
    this.onHandleExpand,
    this.onHandleTap,
    super.key,
  });

  final AppEdge side;
  final Widget child;
  final bool expand;
  final VoidCallback? onHandleDismiss;
  final VoidCallback? onHandleCollapse;
  final VoidCallback? onHandleExpand;
  final VoidCallback? onHandleTap;

  BorderRadius? get _radius => switch (side) {
    AppEdge.bottom => BorderRadius.only(
      topLeft: AppRadii.lg.topLeft,
      topRight: AppRadii.lg.topRight,
    ),
    AppEdge.top => BorderRadius.only(
      bottomLeft: AppRadii.lg.bottomLeft,
      bottomRight: AppRadii.lg.bottomRight,
    ),
    AppEdge.left || AppEdge.right => null,
  };

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final palette = tokens.palette;
    final surface = DecoratedBox(
      decoration: BoxDecoration(
        color: palette.sheet,
        borderRadius: _radius,
        border: switch (side) {
          AppEdge.left => Border(right: BorderSide(color: palette.rule)),
          AppEdge.right => Border(left: BorderSide(color: palette.rule)),
          AppEdge.top || AppEdge.bottom => null,
        },
        boxShadow: side == AppEdge.bottom
            ? tokens.elevation.sheet
            : AppShadows.towards(side.freeEdgeDirection),
      ),
      child: SafeArea(
        child: side.vertical
            ? Column(
                mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
                children: [
                  const _Handle(),
                  if (expand)
                    Expanded(child: child)
                  else
                    Flexible(child: child),
                ],
              )
            : child,
      ),
    );
    final content = expand ? SizedBox.expand(child: surface) : surface;
    final interactive =
        side == AppEdge.bottom &&
        (onHandleDismiss != null ||
            onHandleCollapse != null ||
            onHandleExpand != null ||
            onHandleTap != null);
    if (!interactive) return content;

    return Stack(
      children: [
        content,
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: _HandleGesture.hitHeight,
          child: _HandleGesture(
            onDismiss: onHandleDismiss,
            onCollapse: onHandleCollapse,
            onExpand: onHandleExpand,
            onTap: onHandleTap,
          ),
        ),
      ],
    );
  }
}

class _Handle extends StatelessWidget {
  const _Handle();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Center(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.tokens.palette.ruleStrong,
          borderRadius: AppRadii.pill,
        ),
        child: const SizedBox(width: 36, height: 4),
      ),
    ),
  );
}

class _HandleGesture extends StatefulWidget {
  const _HandleGesture({
    this.onDismiss,
    this.onCollapse,
    this.onExpand,
    this.onTap,
  });

  static const hitHeight = 40.0;

  static const _dismissVelocity = 400.0;
  static const _dismissDistance = 120.0;
  static const _collapseVelocity = 100.0;
  static const _toggleDistance = 12.0;

  final VoidCallback? onDismiss;
  final VoidCallback? onCollapse;
  final VoidCallback? onExpand;
  final VoidCallback? onTap;

  @override
  State<_HandleGesture> createState() => _HandleGestureState();
}

class _HandleGestureState extends State<_HandleGesture> {
  double _drag = 0;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: widget.onTap,
    onVerticalDragStart: (_) => _drag = 0,
    onVerticalDragUpdate: (details) => _drag += details.delta.dy,
    onVerticalDragEnd: (details) {
      final velocity = details.primaryVelocity ?? 0;
      if (velocity > _HandleGesture._dismissVelocity ||
          _drag > _HandleGesture._dismissDistance) {
        widget.onDismiss?.call();
      } else if (_drag >= _HandleGesture._toggleDistance ||
          velocity > _HandleGesture._collapseVelocity) {
        widget.onCollapse?.call();
      } else if (_drag <= -_HandleGesture._toggleDistance ||
          velocity < -_HandleGesture._collapseVelocity) {
        widget.onExpand?.call();
      }
    },
  );
}
