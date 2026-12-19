import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/documents/presentation/actions/library_export.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../../application/cache_commands.dart';
import '../../application/storage_usage.dart';

class SpaceUsedGroup extends ConsumerWidget {
  const SpaceUsedGroup({required this.usage, this.skeleton = false, super.key});

  final StorageUsage usage;
  final bool skeleton;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    void export() => LibraryExport.exportAll(context, ref);
    void clearCache() => CacheCommands.clear(context, ref);

    return AppListGroup(
      label: l10n.monitoringTotalSection,
      children: [
        AppListRow(
          title: l10n.monitoringDocumentsRow,
          subtitle:
              '${l10n.menuDocumentsCount(usage.documentCount)} · '
              '${DocumentFile.formatBytes(usage.documentsBytes)}',
          leading: AppIcons.files,
          skeleton: skeleton,
          onTap: export,
          trailing: AppRowAction(
            label: l10n.exportAllAction,
            onPressed: export,
          ),
        ),
        AppListRow(
          title: l10n.monitoringCacheRow,
          subtitle:
              '${l10n.clearCacheHint} · '
              '${DocumentFile.formatBytes(usage.cacheBytes)}',
          leading: AppIcons.trash2,
          skeleton: skeleton,
          onTap: clearCache,
          trailing: AppRowAction(
            label: l10n.clearCacheAction,
            onPressed: clearCache,
          ),
        ),
        AppListRow(
          title: l10n.monitoringTotalRow,
          leading: AppIcons.hardDrive,
          skeleton: skeleton,
          value: DocumentFile.formatBytes(usage.totalBytes),
        ),
      ],
    );
  }
}
