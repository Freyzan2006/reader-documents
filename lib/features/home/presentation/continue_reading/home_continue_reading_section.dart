import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/application/documents_providers.dart';
import 'package:reader_documents/features/documents/presentation/actions/continue_reading_tile_hint.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../home_section_error_banner.dart';
import 'home_continue_reading_card.dart';
import 'home_continue_reading_skeleton.dart';

/// The most-recently-opened document. Hides itself when nothing has ever
/// been opened.
class HomeContinueReadingSection extends ConsumerWidget {
  const HomeContinueReadingSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final tileHintVisible = ContinueReadingTileHint.visible(ref);

    return ref
        .watch(mostRecentDocumentProvider)
        .when(
          data: (file) => file == null
              ? const SizedBox.shrink()
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.sm,
                  children: [
                    HomeContinueReadingCard(file: file),
                    if (tileHintVisible) const ContinueReadingTileHint(),
                  ],
                ),
          loading: () => const HomeContinueReadingSkeleton(),
          error: (error, _) => HomeSectionErrorBanner(
            message: l10n.documentsLoadError,
            error: error,
          ),
        );
  }
}
