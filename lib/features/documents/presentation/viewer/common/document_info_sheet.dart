import 'dart:io';

import 'package:flutter/material.dart' show MaterialLocalizations;
import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

abstract final class DocumentInfoSheet {
  static Future<void> show({
    required BuildContext context,
    required DocumentFile file,
    required String title,
    required String format,
  }) => AppSheet.showContent<void>(
    context: context,
    builder: (context, _) =>
        _DocumentInfoView(file: file, title: title, format: format),
  );
}

class _DocumentInfoView extends StatelessWidget {
  const _DocumentInfoView({
    required this.file,
    required this.title,
    required this.format,
  });

  final DocumentFile file;
  final String title;
  final String format;

  void _copy(BuildContext context, String text) => AppClipboard.copy(
    context,
    text,
    message: AppLocalizations.of(context)!.copiedToClipboard,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final palette = context.tokens.palette;
    final modified = MaterialLocalizations.of(context)
        .formatShortDate(file.modifiedAt);

    final folder = File(file.path).parent.path;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        MediaQuery.paddingOf(context).bottom + AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          AppText(l10n.documentInfoTitle, variant: AppTextVariant.meta),
          AppTappable(
            onPressed: () => _copy(context, title),
            child: Semantics(
              header: true,
              hint: l10n.documentInfoCopyHint,
              child: Text(
                title,
                key: const ValueKey('documentInfoTitle'),
                style: AppTextStyles.title.copyWith(color: palette.ink),
              ),
            ),
          ),
          AppListGroup(
            children: [
              if (title != file.name)
                AppListRow(
                  title: l10n.documentInfoFileName,
                  subtitle: file.name,
                  subtitleMaxLines: null,
                  leading: AppIcons.file,
                  trailing: Icon(AppIcons.copy, size: 16, color: palette.ink3),
                  onTap: () => _copy(context, file.name),
                ),
              AppListRow(
                title: l10n.documentInfoFormat,
                value: format,
                leading: AppIcons.fileText,
              ),
              AppListRow(
                title: l10n.documentInfoSize,
                value: DocumentFile.formatBytes(file.sizeBytes),
                leading: AppIcons.hardDrive,
              ),
              AppListRow(
                title: l10n.documentInfoModified,
                value: modified,
                leading: AppIcons.info,
              ),
              AppListRow(
                title: l10n.documentInfoLocation,
                subtitle: folder,
                subtitleMaxLines: null,
                leading: AppIcons.folder,
                trailing: Icon(AppIcons.copy, size: 16, color: palette.ink3),
                onTap: () => _copy(context, folder),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
