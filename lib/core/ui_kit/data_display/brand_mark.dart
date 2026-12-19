import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';

class AppBrandMark extends StatelessWidget {
  const AppBrandMark({this.size = 40, this.borderRadius, super.key});

  static const logoAsset = 'assets/icon/launch_logo.png';
  static const _background = Color(0xFF000000);
  static const _logoScale = 0.75;

  final double size;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: _background,
      borderRadius: borderRadius ?? context.tokens.radii.sm,
    ),
    child: Image.asset(
      logoAsset,
      width: size * _logoScale,
      filterQuality: FilterQuality.medium,
    ),
  );
}
