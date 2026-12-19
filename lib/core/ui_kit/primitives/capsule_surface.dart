import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';
import 'frosted_surface.dart';

class AppCapsuleSurface extends StatelessWidget {
  const AppCapsuleSurface({
    required this.child,
    this.padding = const EdgeInsets.all(inset),
    this.borderRadius,
    super.key,
  });

  static const inset = 4.0;

  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final palette = tokens.palette;
    final borderRadius = this.borderRadius ?? tokens.radii.pill;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: tokens.elevation.pop,
      ),
      child: AppFrostedSurface(
        color: palette.sheet,
        borderRadius: borderRadius,
        border: Border.all(color: palette.rule),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class AppCapsuleGroup extends StatelessWidget {
  const AppCapsuleGroup({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppCapsuleSurface(
    child: Row(mainAxisSize: MainAxisSize.min, children: children),
  );
}
