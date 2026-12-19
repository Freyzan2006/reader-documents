import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';

import '../contract/document_viewer_controller.dart';
import 'document_reading_progress.dart';

class DocumentReadingStrip extends StatelessWidget {
  const DocumentReadingStrip({
    required this.controller,
    required this.visible,
    required this.onTap,
    super.key,
  });

  static const _lineHeight = 3.0;

  final DocumentViewerController controller;
  final bool visible;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;

    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: IgnorePointer(
        ignoring: !visible,
        child: AppFade(
          visible: visible,
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              final progress = DocumentReadingProgress.of(controller);
              if (progress == null) return const SizedBox.shrink();
              return GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: onTap,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.sm,
                        AppSpacing.md,
                        AppSpacing.sm,
                      ),
                      child: DecoratedBox(
                        key: const ValueKey('documentReadingStripLabel'),
                        decoration: BoxDecoration(
                          color: palette.glass,
                          borderRadius: context.tokens.radii.pill,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: 2,
                          ),
                          child: Text(
                            progress.label,
                            style: AppTextStyles.meta.copyWith(
                              color: palette.ink2,
                            ),
                          ),
                        ),
                      ),
                    ),
                    SafeArea(
                      top: false,
                      child: SizedBox(
                        height: _lineHeight,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            ColoredBox(color: palette.shadeStrong),
                            FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: progress.fraction,
                              child: ColoredBox(color: palette.ink),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
