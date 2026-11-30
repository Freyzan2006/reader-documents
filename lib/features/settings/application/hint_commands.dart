import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import 'hint_registry.dart';

abstract final class HintCommands {
  static Future<void> resetAll(BuildContext context, WidgetRef ref) async {
    await Future.wait(hintResets.map((reset) => reset(ref)));
    if (!context.mounted) return;
    AppToast.show(
      context: context,
      title: Text(AppLocalizations.of(context)!.hintsResetToast),
    );
  }
}
