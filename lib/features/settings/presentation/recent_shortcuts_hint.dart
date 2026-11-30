import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/application/document_shortcuts.dart';
import 'package:reader_documents/features/documents/application/providers/recent_shortcuts_hint.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

class RecentShortcutsHint extends ConsumerWidget {
  const RecentShortcutsHint({super.key});

  static bool visible(WidgetRef ref) {
    final seen = ref.watch(recentShortcutsHintSeenProvider).value == true;
    return DocumentShortcuts.supported && !seen;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!visible(ref)) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context)!;
    return AppHintCard(
      icon: AppIcons.star,
      text: l10n.recentShortcutsHint,
      dismissLabel: l10n.cancel,
      onDismiss: () =>
          ref.read(recentShortcutsHintSeenProvider.notifier).markSeen(),
    );
  }
}
