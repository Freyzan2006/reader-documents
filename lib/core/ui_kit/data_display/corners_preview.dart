import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';
import '../tokens/app_palette.dart';
import '../tokens/app_radius.dart';

class AppCornersPreview extends StatelessWidget {
  const AppCornersPreview({required this.style, super.key});

  final AppCornerStyle style;

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;
    final radii = AppRadii.of(style);
    return ClipRRect(
      borderRadius: context.tokens.radii.sm,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: context.tokens.radii.sm,
          border: Border.all(color: palette.rule),
        ),
        child: ColoredBox(
          color: palette.paper,
          child: LayoutBuilder(
            builder: (context, constraints) => _Scene(
              unit: constraints.maxWidth / 24,
              radii: radii,
              palette: palette,
            ),
          ),
        ),
      ),
    );
  }
}

class _Scene extends StatelessWidget {
  const _Scene({
    required this.unit,
    required this.radii,
    required this.palette,
  });

  final double unit;
  final AppRadii radii;
  final AppPalette palette;

  Widget _bar(double width, Color color) => Container(
    width: width,
    height: unit * 0.9,
    decoration: BoxDecoration(
      color: color,
      borderRadius: radii.circular(unit * 0.45),
    ),
  );

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.all(unit * 2.2),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: unit * 1.4,
      children: [
        Container(
          padding: EdgeInsets.all(unit * 1.4),
          decoration: BoxDecoration(
            color: palette.sheet,
            borderRadius: radii.circular(unit * 1.6),
            border: Border.all(color: palette.rule),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: unit * 0.8,
            children: [
              _bar(unit * 10, palette.ink2),
              _bar(unit * 14, palette.shadeStrong),
            ],
          ),
        ),
        Row(
          spacing: unit,
          children: [
            Container(
              width: unit * 9,
              height: unit * 3.4,
              decoration: BoxDecoration(
                color: palette.ink,
                borderRadius: radii.pill,
              ),
            ),
            Container(
              width: unit * 3.4,
              height: unit * 3.4,
              decoration: BoxDecoration(
                color: palette.shade,
                borderRadius: radii.pill,
                border: Border.all(color: palette.rule),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}
