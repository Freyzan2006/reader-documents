import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../../application/storage_usage.dart';

class FormatUsageText {
  const FormatUsageText(this.l10n);

  final AppLocalizations l10n;

  String label(FormatUsage format) => format.isFolded
      ? l10n.monitoringOtherFormats(
          format.types.map((type) => type.label).join(', '),
        )
      : format.types.single.label;

  String size(FormatUsage format) => DocumentFile.formatBytes(format.bytes);

  String share(double share) {
    final percent = share * 100;
    if (percent > 0 && percent < 1) return '<1%';
    return '${percent.round()}%';
  }
}
