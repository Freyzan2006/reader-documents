import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';
import 'spinner.dart';

/// Circular determinate progress around an optional [child] (an icon).
/// With a `null` [value] it falls back to an [AppSpinner].
class AppProgressRing extends StatelessWidget {
  const AppProgressRing({
    required this.value,
    this.size = 28,
    this.stroke = 2.5,
    this.child,
    super.key,
  });

  final double? value;
  final double size;
  final double stroke;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;
    final value = this.value;

    return Semantics(
      value: value == null ? null : '${(value * 100).round()}%',
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (value == null)
              const AppSpinner(size: AppSpinnerSize.lg)
            else
              CustomPaint(
                size: Size.square(size),
                painter: _RingPainter(
                  value: value.clamp(0.0, 1.0),
                  track: palette.shadeStrong,
                  fill: palette.ink,
                  stroke: stroke,
                ),
              ),
            ?child,
          ],
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.value,
    required this.track,
    required this.fill,
    required this.stroke,
  });

  final double value;
  final Color track;
  final Color fill;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawArc(rect, 0, math.pi * 2, false, paint..color = track)
      ..drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * value,
        false,
        paint..color = fill,
      );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value ||
      old.track != track ||
      old.fill != fill ||
      old.stroke != stroke;
}
