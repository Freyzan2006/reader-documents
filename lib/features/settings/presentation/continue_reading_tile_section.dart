import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/presentation/actions/continue_reading_tile_commands.dart';
import 'package:reader_documents/features/documents/presentation/actions/continue_reading_tile_gate.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

class ContinueReadingTileSection extends ConsumerWidget {
  const ContinueReadingTileSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ContinueReadingTileGate(
    builder: (context) {
      final l10n = AppLocalizations.of(context)!;
      return AppListGroup(
        label: l10n.quickTileSectionTitle,
        children: [
          AppListRow(
            title: l10n.continueReadingTileTitle,
            subtitle: l10n.continueReadingTileHint,
            leading: AppIcons.bookOpen,
            onTap: () => ContinueReadingTileCommands.requestAdd(context, ref),
            trailing: AppRowAction(
              label: l10n.addContinueReadingTile,
              onPressed: () =>
                  ContinueReadingTileCommands.requestAdd(context, ref),
            ),
          ),
        ],
      );
    },
  );
}
