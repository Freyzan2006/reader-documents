import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/application/documents_providers.dart';
import 'package:reader_documents/features/documents/presentation/actions/document_sharing.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

abstract final class StorageCommands {
  /// Hands every document to the system share sheet, where the reader picks
  /// where the copies go (Files, a cloud drive, a messenger…). The library
  /// lives only in app-private storage, so this is the way to keep it past
  /// an uninstall.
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
