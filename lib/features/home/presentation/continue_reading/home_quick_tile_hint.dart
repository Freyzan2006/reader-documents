import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/application/documents_providers.dart';
import 'package:reader_documents/features/documents/presentation/actions/continue_reading_tile_commands.dart';
import 'package:reader_documents/features/documents/presentation/actions/continue_reading_tile_gate.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

class HomeQuickTileHint extends ConsumerWidget {
  const HomeQuickTileHint({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final seen = ref.watch(continueReadingTileHintSeenProvider).value ?? true;
    if (seen) return const SizedBox.shrink();

    return ContinueReadingTileGate(
      builder: (context) {
        final l10n = AppLocalizations.of(context)!;
        return AppCard(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            spacing: AppSpacing.sm,
            children: [
              Icon(AppIcons.zap, size: 18, color: context.tokens.palette.ink3),
              Expanded(
                child: AppText(
                  l10n.continueReadingTileHomeHint,
                  variant: AppTextVariant.caption,
                ),
              ),
              AppRowAction(
                label: l10n.addContinueReadingTile,
                onPressed: () =>
                    ContinueReadingTileCommands.requestAdd(context, ref),
              ),
            ],
          ),
        );
      },
    );
  }
}
