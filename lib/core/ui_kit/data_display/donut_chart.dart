import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../feedback/skeleton.dart';
import '../theme/app_tokens.dart';

class AppDonutSlice {
  const AppDonutSlice({
    required this.value,
    required this.color,
    required this.label,
  });

  final double value;
  final Color color;
  final String label;
}

class AppDonutChart extends StatelessWidget {
  const AppDonutChart({
    required this.slices,
    this.selected,
    this.onSelected,
    this.center,
    this.size = defaultSize,
    this.thickness = defaultThickness,
    super.key,
  });

  static const defaultSize = 220.0;
  static const defaultThickness = 26.0;
  static const lift = 6.0;

  final List<AppDonutSlice> slices;
  final int? selected;
  final ValueChanged<int?>? onSelected;
  final Widget? center;
  final double size;
  final double thickness;

  static const _gap = 2.0;

  int? _sliceAt(Offset position) {
    final offset = position - Offset(size / 2, size / 2);
    final outer = size / 2;
    final inner = outer - thickness - lift;
    if (offset.distance > outer || offset.distance < inner) return null;
    final angle =
        (math.atan2(offset.dy, offset.dx) + math.pi / 2) % (2 * math.pi);
    final total = _total;
    var start = 0.0;
    for (var i = 0; i < slices.length; i++) {
      final sweep = slices[i].value / total * 2 * math.pi;
      if (angle >= start && angle < start + sweep) return i;
      start += sweep;
    }
    return null;
  }

  double get _total => slices.fold(0.0, (sum, slice) => sum + slice.value);

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final onSelected = this.onSelected;
    return Semantics(
      container: true,
      label: slices.map((slice) => slice.label).join(', '),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: onSelected == null
            ? null
            : (details) {
                final index = _sliceAt(details.localPosition);
                onSelected(index == selected ? null : index);
              },
        child: SizedBox.square(
          dimension: size,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: tokens.motion.route,
            curve: Curves.easeOutCubic,
            builder: (context, progress, child) => CustomPaint(
              painter: _DonutPainter(
                slices: slices,
                total: _total,
                selected: selected,
                progress: progress,
                thickness: thickness,
                lift: lift,
                gap: _gap,
                track: tokens.palette.shade,
              ),
              child: child,
            ),
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(thickness + lift + 8),
                child: center,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AppDonutSkeleton extends StatelessWidget {
  const AppDonutSkeleton({
    this.center,
    this.size = AppDonutChart.defaultSize,
    this.thickness = AppDonutChart.defaultThickness,
    super.key,
  });

  final Widget? center;
  final double size;
  final double thickness;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: Stack(
      fit: StackFit.expand,
      children: [
        AppPulse(
          child: CustomPaint(
            painter: _DonutPainter(
              slices: const [],
              total: 0,
              selected: null,
              progress: 1,
              thickness: thickness,
              lift: AppDonutChart.lift,
              gap: 0,
              track: context.tokens.palette.shade,
            ),
          ),
        ),
        Center(child: center),
      ],
    ),
  );
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter({
    required this.slices,
    required this.total,
    required this.selected,
    required this.progress,
    required this.thickness,
    required this.lift,
    required this.gap,
    required this.track,
  });

  final List<AppDonutSlice> slices;
  final double total;
  final int? selected;
  final double progress;
  final double thickness;
  final double lift;
  final double gap;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - lift - thickness / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness;

    if (total <= 0) {
      canvas.drawArc(rect, 0, 2 * math.pi, false, stroke..color = track);
      return;
    }

    final gapAngle = slices.length > 1 ? gap / radius : 0.0;
    var start = -math.pi / 2;
    for (var i = 0; i < slices.length; i++) {
      final slice = slices[i];
      final sweep = slice.value / total * 2 * math.pi * progress;
      final visible = sweep - gapAngle;
      if (visible > 0) {
        final active = selected == null || selected == i;
        final lifted = selected == i;
        final paint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = lifted ? thickness + lift : thickness
          ..color = active ? slice.color : slice.color.withValues(alpha: 0.3);
        canvas.drawArc(
          lifted
              ? Rect.fromCircle(center: center, radius: radius + lift / 2)
              : rect,
          start + gapAngle / 2,
          visible,
          false,
          paint,
        );
      }
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.slices != slices ||
      old.selected != selected ||
      old.progress != progress ||
      old.track != track;
}
