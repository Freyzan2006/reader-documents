import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/application/documents_providers.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import 'document_sharing.dart';

abstract final class LibraryExport {
  static Future<void> exportAll(BuildContext context, WidgetRef ref) async {
    final documents = await ref.read(documentsProvider.future);
    if (!context.mounted) return;
    if (documents.isEmpty) {
      AppToast.show(
        context: context,
        title: Text(AppLocalizations.of(context)!.exportAllEmptyToast),
      );
      return;
    }
    await DocumentSharing.shareMany(documents);
  }
}
