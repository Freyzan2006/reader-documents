import 'package:flutter/widgets.dart';

import '../controls/icon_button.dart';
import '../data_display/text.dart';
import '../primitives/capsule_surface.dart';
import '../primitives/tappable.dart';
import '../tokens/app_spacing.dart';

class AppTitleIsland extends StatelessWidget {
  const AppTitleIsland({
    required this.title,
    this.subtitle,
    this.onPressed,
    this.semanticsHint,
    super.key,
  });

  final String title;
  final String? subtitle;
  final VoidCallback? onPressed;
  final String? semanticsHint;

  @override
  Widget build(BuildContext context) {
    final subtitle = this.subtitle;
    final content = SizedBox(
      height: AppIconButton.size,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: AppText(
              title,
              variant: AppTextVariant.item,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (subtitle != null)
            AppText(
              subtitle,
              variant: AppTextVariant.meta,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
    );
    final onPressed = this.onPressed;

    return AppCapsuleSurface(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppCapsuleSurface.inset,
      ),
      child: onPressed == null
          ? content
          : AppTappable(
              semanticsHint: semanticsHint,
              onPressed: onPressed,
              child: content,
            ),
    );
  }
}
