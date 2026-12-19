import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/navigation/app_nav_tab.dart';
import 'package:reader_documents/core/navigation/navigation_providers.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/presentation/actions/document_commands.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

class HomeWelcomeState extends ConsumerWidget {
  const HomeWelcomeState({this.hasDocuments = false, super.key});

  final bool hasDocuments;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.xs,
        AppSpacing.xl,
        AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ExcludeSemantics(child: _WelcomeArtwork()),
          const SizedBox(height: AppSpacing.lg),
          AppText(
            hasDocuments ? l10n.homeWelcomeOpenTitle : l10n.homeWelcomeTitle,
            variant: AppTextVariant.display,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.sm),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 290),
            child: AppText(
              hasDocuments
                  ? l10n.homeWelcomeOpenDescription
                  : l10n.homeWelcomeDescription,
              variant: AppTextVariant.body,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 280),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.xs,
              children: [
                AppButton(
                  size: AppButtonSize.lg,
                  flexibleChild: true,
                  prefix: Icon(
                    hasDocuments ? AppIcons.fileText : AppIcons.plus,
                  ),
                  onPressed: hasDocuments
                      ? () =>
                            ref
                                .read(currentNavDestinationProvider.notifier)
                                .state = AppNavDestination
                                .documents
                      : () => DocumentCommands.importAndOpen(context, ref),
                  child: Text(
                    hasDocuments
                        ? l10n.homeWelcomeOpenDocuments
                        : l10n.homeWelcomeImport,
                  ),
                ),
                AppButton(
                  variant: AppButtonVariant.ghost,
                  onPressed: () =>
                      ref.read(currentNavDestinationProvider.notifier).state =
                          AppNavDestination.library,
                  child: Text(l10n.homeWelcomeLibrary),
                ),
              ],
            ),
          ),
          if (!hasDocuments) ...[
            const SizedBox(height: AppSpacing.xs),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 280),
              child: AppText(
                l10n.homeWelcomeShareHint,
                variant: AppTextVariant.caption,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _WelcomeArtwork extends StatelessWidget {
  const _WelcomeArtwork();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final palette = tokens.palette;
    final quality = tokens.graphics == GraphicsMode.quality;

    Widget paper({required Color color, required bool front}) => Container(
      width: front ? 94 : 82,
      height: front ? 112 : 98,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: color,
        borderRadius: context.tokens.radii.sm,
        border: Border.all(color: palette.ruleStrong),
        boxShadow: front && quality ? tokens.elevation.pop : null,
      ),
      child: front
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppBrandMark(size: 46),
                const Spacer(),
                _PaperLine(width: 56, color: palette.shadeStrong),
                const SizedBox(height: AppSpacing.xs),
                _PaperLine(width: 42, color: palette.shadeStrong),
              ],
            )
          : null,
    );

    return SizedBox(
      width: 236,
      height: 120,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (quality)
            Positioned.fill(
              child: DecoratedBox(
                key: const ValueKey('welcome-glow'),
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [
                      palette.shadeStrong.withValues(alpha: 0.7),
                      palette.paper.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          Positioned(
            left: 32,
            top: 16,
            child: Transform.rotate(
              angle: -11 * math.pi / 180,
              child: paper(color: palette.shade, front: false),
            ),
          ),
          Positioned(
            right: 32,
            top: 16,
            child: Transform.rotate(
              angle: 11 * math.pi / 180,
              child: paper(color: palette.shadeStrong, front: false),
            ),
          ),
          Positioned(top: 4, child: paper(color: palette.sheet, front: true)),
        ],
      ),
    );
  }
}

class _PaperLine extends StatelessWidget {
  const _PaperLine({required this.width, required this.color});

  final double width;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: 4,
    decoration: BoxDecoration(
      color: color,
      borderRadius: context.tokens.radii.pill,
    ),
  );
}
