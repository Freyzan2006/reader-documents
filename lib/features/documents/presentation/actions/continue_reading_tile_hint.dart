import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../../application/continue_reading_tile.dart';
import '../../application/documents_providers.dart';
import 'continue_reading_tile_commands.dart';
import 'continue_reading_tile_gate.dart';

/// One dismissible hint about the Quick Settings tile, shown on Home and in
/// Settings. [ContinueReadingTileCommands] marks it seen once the tile is
/// added.
class ContinueReadingTileHint extends ConsumerWidget {
  const ContinueReadingTileHint({super.key});

  static bool visible(WidgetRef ref) {
    final seen = ref.watch(continueReadingTileHintSeenProvider).value == true;
    return ContinueReadingTile.supported && !seen;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!visible(ref)) return const SizedBox.shrink();

    return ContinueReadingTileGate(
      builder: (context, availability) {
        final l10n = AppLocalizations.of(context)!;
        final manual = availability == ContinueReadingTileAvailability.manual;

        return AppHintCard(
          icon: AppIcons.bookOpen,
          text: manual
              ? l10n.continueReadingTileManualHint
              : l10n.continueReadingTileHomeHint,
          dismissLabel: l10n.cancel,
          onDismiss: () => ContinueReadingTileCommands.dismissHint(ref),
          action: manual
              ? null
              : AppRowAction(
                  label: l10n.addContinueReadingTile,
                  onPressed: () =>
                      ContinueReadingTileCommands.requestAdd(context, ref),
                ),
        );
      },
    );
  }
}
