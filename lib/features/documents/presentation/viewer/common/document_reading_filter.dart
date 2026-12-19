import 'package:flutter/widgets.dart';

/// A warm tint over [child] for low-light reading comfort.
class DocumentReadingFilter extends StatelessWidget {
  const DocumentReadingFilter({
    required this.enabled,
    required this.child,
    super.key,
  });

  final bool enabled;
  final Widget child;

  @override
  Widget build(BuildContext context) => enabled
      ? CustomPaint(foregroundPainter: const _WarmTintPainter(), child: child)
      : child;
}

/// Blends directly into the existing canvas instead of compositing the whole
/// scrolling viewer through a color-filter layer on every frame.
class _WarmTintPainter extends CustomPainter {
  const _WarmTintPainter();

  static final _warmPaint = Paint()
    ..color = const Color(0xFFFFD9A0)
    ..blendMode = BlendMode.modulate;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, _warmPaint);
  }

  @override
  bool shouldRepaint(covariant _WarmTintPainter oldDelegate) => false;
}
