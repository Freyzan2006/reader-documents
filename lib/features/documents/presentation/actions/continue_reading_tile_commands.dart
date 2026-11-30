import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../../application/continue_reading_tile.dart';
import '../../application/documents_providers.dart';

abstract final class ContinueReadingTileCommands {
  static Future<void> dismissHint(WidgetRef ref) =>
      ref.read(continueReadingTileHintSeenProvider.notifier).markSeen();

  static Future<void> requestAdd(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final result = await ContinueReadingTile.requestAdd(
      l10n.continueReadingTileShortLabel,
    );
    if (!context.mounted) return;

    final (message, icon, destructive, markSeen) = switch (result) {
      ContinueReadingTileAddResult.added => (
        l10n.continueReadingTileAddedToast,
        AppIcons.check,
        false,
        true,
      ),
      ContinueReadingTileAddResult.alreadyAdded => (
        l10n.continueReadingTileAlreadyAddedToast,
        AppIcons.check,
        false,
        true,
      ),
      ContinueReadingTileAddResult.notAdded => (
        l10n.continueReadingTileNotAddedToast,
        AppIcons.info,
        false,
        false,
      ),
      ContinueReadingTileAddResult.error => (
        l10n.continueReadingTileErrorToast,
        AppIcons.info,
        true,
        false,
      ),
    };

    if (markSeen) {
      await ref.read(continueReadingTileHintSeenProvider.notifier).markSeen();
      if (!context.mounted) return;
    }

    AppToast.show(
      context: context,
      icon: icon,
      variant: destructive
          ? AppToastVariant.destructive
          : AppToastVariant.primary,
      title: Text(message),
    );
  }
}
