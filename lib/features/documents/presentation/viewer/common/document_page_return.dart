import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/application/controllers/document_page_trail.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

class DocumentPageReturn extends StatelessWidget {
  const DocumentPageReturn({
    required this.trail,
    required this.onReturn,
    super.key,
  });

  final DocumentPageTrail trail;
  final VoidCallback onReturn;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: trail,
    builder: (context, _) {
      final page = trail.returnPage;
      return AppResize(
        duration: context.tokens.motion.emphasis,
        child: SizedBox(
          width: double.infinity,
          child: page == null
              ? null
              : Center(
                  child: _ReturnPill(
                    page: page,
                    onReturn: onReturn,
                    onDismiss: trail.dismiss,
                  ),
                ),
        ),
      );
    },
  );
}

class _ReturnPill extends StatelessWidget {
  const _ReturnPill({
    required this.page,
    required this.onReturn,
    required this.onDismiss,
  });

  static const _height = 44.0;
  static const _iconSize = 16.0;

  final int page;
  final VoidCallback onReturn;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final palette = context.tokens.palette;
    final label = l10n.pageReturnAction(page);

    return Container(
      height: _height,
      decoration: BoxDecoration(
        color: palette.ink,
        borderRadius: context.tokens.radii.pill,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppTappable(
            onPressed: onReturn,
            semanticsLabel: label,
            excludeChildSemantics: true,
            child: Padding(
              padding: const EdgeInsets.only(left: AppSpacing.lg),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpacing.sm,
                children: [
                  Icon(AppIcons.undo, size: _iconSize, color: palette.onInk),
                  Text(
                    label,
                    style: AppTextStyles.label.copyWith(
                      fontWeight: FontWeight.w600,
                      color: palette.onInk,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AppTappable(
            onPressed: onDismiss,
            semanticsLabel: l10n.pageReturnDismiss,
            child: SizedBox.square(
              dimension: _height,
              child: Icon(
                AppIcons.x,
                size: _iconSize,
                color: palette.onInk.withValues(alpha: 0.6),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
