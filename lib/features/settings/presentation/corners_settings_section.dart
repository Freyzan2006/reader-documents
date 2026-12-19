import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

class CornersSettingsSection extends StatelessWidget {
  const CornersSettingsSection({
    required this.corners,
    required this.onChanged,
    super.key,
  });

  final AppCornerStyle corners;
  final ValueChanged<AppCornerStyle> onChanged;

  static String _label(AppLocalizations l10n, AppCornerStyle style) =>
      switch (style) {
        AppCornerStyle.rounded => l10n.cornersRounded,
        AppCornerStyle.sharp => l10n.cornersSharp,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Semantics(
      container: true,
      label: l10n.cornersSectionTitle,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            for (final style in AppCornerStyle.values)
              Expanded(
                child: AppPreviewChoiceCard(
                  label: _label(l10n, style),
                  preview: AppCornersPreview(style: style),
                  previewAspectRatio: AppPreviewChoiceCard.landscape,
                  selected: style == corners,
                  onPressed: () => onChanged(style),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
