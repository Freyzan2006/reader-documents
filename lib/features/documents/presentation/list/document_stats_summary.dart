import 'package:reader_documents/features/documents/application/documents_providers.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

extension DocumentStatsSummary on DocumentStats {
  String summary(AppLocalizations l10n) =>
      '${l10n.menuDocumentsCount(count)} · ${DocumentFile.formatBytes(totalBytes)}';
}
