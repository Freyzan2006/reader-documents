import 'package:flutter/widgets.dart';

import '../controls/icon_button.dart';
import '../data_display/text.dart';
import '../layout/scaffold.dart';
import '../primitives/capsule_surface.dart';
import '../theme/graphics_mode.dart';
import '../theme/app_tokens.dart';
import '../tokens/app_icons.dart';
import '../tokens/app_spacing.dart';
import 'title_island.dart';

class AppHeader extends StatelessWidget {
  const AppHeader({
    required this.title,
    this.subtitle,
    this.collapsible = false,
    this.onMenuTap,
    this.onBackTap,
    this.backLabel,
    this.menuLabel,
    this.actions = const [],
    super.key,
  });

  static const double height = 56;

  static double topInset(BuildContext context) =>
      MediaQuery.paddingOf(context).top + height;

  final String title;
  final String? subtitle;
  final bool collapsible;
  final VoidCallback? onMenuTap;
  final VoidCallback? onBackTap;
  final String? backLabel;
  final String? menuLabel;
  final List<Widget> actions;

  List<Widget> get _leading => [
    if (onBackTap case final onBackTap?)
      AppIconButton(
        icon: AppIcons.arrowLeft,
        onPressed: onBackTap,
        semanticsLabel: backLabel,
      ),
    if (onMenuTap case final onMenuTap?)
      AppIconButton(
        icon: AppIcons.menu,
        onPressed: onMenuTap,
        semanticsLabel: menuLabel,
      ),
  ];

  @override
  Widget build(BuildContext context) {
    final leading = _leading;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        const Positioned.fill(
          bottom: -_HeaderFade.extent,
          child: _HeaderFade(),
        ),
        SafeArea(
          bottom: false,
          child: SizedBox(
            height: height,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: Row(
                spacing: AppSpacing.sm,
                children: [
                  if (leading.isNotEmpty) AppCapsuleGroup(children: leading),
                  Expanded(
                    child: _RevealedTitle(
                      visible: !collapsible || AppScrollScope.of(context),
                      child: AppTitleIsland(title: title, subtitle: subtitle),
                    ),
                  ),
                  if (actions.isNotEmpty) AppCapsuleGroup(children: actions),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _HeaderFade extends StatelessWidget {
  const _HeaderFade();

  static const extent = AppSpacing.lg;

  @override
  Widget build(BuildContext context) {
    final paper = context.tokens.palette.paper;
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [paper, paper, paper.withValues(alpha: 0)],
            stops: const [0, 0.55, 1],
          ),
        ),
      ),
    );
  }
}

class _RevealedTitle extends StatelessWidget {
  const _RevealedTitle({required this.visible, required this.child});

  static const _hiddenOffset = Offset(0, -0.2);

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final duration = context.tokens.motion.quick;
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedSlide(
        offset: visible ? Offset.zero : _hiddenOffset,
        duration: duration,
        curve: AppMotion.curve,
        child: AnimatedOpacity(
          opacity: visible ? 1 : 0,
          duration: duration,
          child: child,
        ),
      ),
    );
  }
}

class AppLargeTitle extends StatelessWidget {
  const AppLargeTitle({required this.title, this.summary, super.key});

  final String title;
  final String? summary;

  @override
  Widget build(BuildContext context) {
    final summary = this.summary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 2,
        children: [
          Semantics(
            header: true,
            child: AppText(title, variant: AppTextVariant.display),
          ),
          if (summary != null) AppText(summary, variant: AppTextVariant.meta),
        ],
      ),
    );
  }
}
