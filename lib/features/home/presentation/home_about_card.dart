import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/config/app_brand.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/settings/presentation/about_screen.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

class HomeAboutCard extends StatelessWidget {
  const HomeAboutCard({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return AppTappable(
      semanticsLabel: l10n.aboutSectionTitle,
      onPressed: () =>
          Navigator.of(context)
              .push(AppPageRoute<void>(builder: (_) => const AboutScreen())),
      child: AppCard(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          spacing: AppSpacing.md,
          children: [
            Icon(AppIcons.info, size: 20, color: context.tokens.palette.ink2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppText(AppBrand.name, variant: AppTextVariant.item),
                  AppText(
                    l10n.homeAboutSummary,
                    variant: AppTextVariant.caption,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Icon(
              AppIcons.chevronRight,
              size: 18,
              color: context.tokens.palette.ink3,
            ),
          ],
        ),
      ),
    );
  }
}
