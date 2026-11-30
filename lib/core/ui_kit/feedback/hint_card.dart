import 'package:flutter/widgets.dart';

import '../controls/icon_button.dart';
import '../data_display/card.dart';
import '../data_display/text.dart';
import '../theme/app_tokens.dart';
import '../tokens/app_icons.dart';
import '../tokens/app_spacing.dart';

class AppHintCard extends StatelessWidget {
  const AppHintCard({
    required this.icon,
    required this.text,
    required this.dismissLabel,
    required this.onDismiss,
    this.subtitle,
    this.action,
    super.key,
  });

  final IconData icon;
  final String text;
  final String? subtitle;
  final String dismissLabel;
  final VoidCallback onDismiss;
  final Widget? action;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.md,
      vertical: AppSpacing.sm,
    ),
    child: Row(
      spacing: AppSpacing.sm,
      children: [
        Icon(icon, size: 18, color: context.tokens.palette.ink3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.xs,
            children: [
              AppText(
                text,
                variant: subtitle == null
                    ? AppTextVariant.caption
                    : AppTextVariant.body,
              ),
              if (subtitle != null)
                AppText(subtitle!, variant: AppTextVariant.caption),
            ],
          ),
        ),
        if (action case final action?)
          action
        else
          AppIconButton(
            icon: AppIcons.x,
            onPressed: onDismiss,
            semanticsLabel: dismissLabel,
          ),
      ],
    ),
  );
}
