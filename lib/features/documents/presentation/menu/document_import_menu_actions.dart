import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

class DocumentImportMenuActions extends StatelessWidget {
  const DocumentImportMenuActions({
    required this.onPressed,
    required this.onShowAllFiles,
    super.key,
  });

  final VoidCallback onPressed;
  final VoidCallback onShowAllFiles;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xs,
      children: [
        AppButton(
          onPressed: onPressed,
          prefix: const Icon(AppIcons.upload),
          flexibleChild: true,
          child: Text(
            l10n.importDocument,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        AppButton(
          variant: AppButtonVariant.ghost,
          size: AppButtonSize.sm,
          onPressed: onShowAllFiles,
          child: Text(l10n.showAllFiles),
        ),
      ],
    );
  }
}
