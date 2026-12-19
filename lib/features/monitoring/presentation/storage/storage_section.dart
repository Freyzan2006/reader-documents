import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../../application/monitoring_providers.dart';
import '../../application/storage_usage.dart';
import 'space_used_group.dart';
import 'storage_usage_chart.dart';

class StorageSection extends ConsumerWidget {
  const StorageSection({super.key});

  static final _placeholder = StorageUsage.from([
    for (final (name, megabytes) in const [
      ('placeholder.pdf', 48),
      ('placeholder.docx', 24),
      ('placeholder.djvu', 16),
    ])
      DocumentFile(
        path: name,
        name: name,
        type: DocumentType.fromPath(name),
        sizeBytes: megabytes * 1024 * 1024,
        modifiedAt: DateTime(2026),
      ),
  ], cacheBytes: 12 * 1024 * 1024);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return ref
        .watch(storageUsageProvider)
        .when(
          data: (usage) => _StorageLayout(usage: usage),
          loading: () => _StorageLayout(usage: _placeholder, skeleton: true),
          error: (error, _) => AppAlert(
            title: Text(l10n.monitoringLoadError),
            variant: AppAlertVariant.destructive,
          ),
        );
  }
}

class _StorageLayout extends StatelessWidget {
  const _StorageLayout({required this.usage, this.skeleton = false});

  final StorageUsage usage;
  final bool skeleton;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.xl,
    children: [
      if (usage.isEmpty)
        AppEmptyState(
          icon: AppIcons.chartPie,
          message: AppLocalizations.of(context)!.monitoringEmpty,
        )
      else
        StorageUsageChart(usage: usage, skeleton: skeleton),
      SpaceUsedGroup(usage: usage, skeleton: skeleton),
    ],
  );
}
