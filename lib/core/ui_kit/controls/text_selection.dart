import 'package:flutter/widgets.dart';

import '../primitives/capsule_surface.dart';
import '../primitives/tappable.dart';
import '../theme/app_tokens.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';

enum AppSelectionHandleKind { start, end }

class AppSelectionHandle extends StatelessWidget {
  const AppSelectionHandle({
    required this.kind,
    required this.lineHeight,
    this.color,
    this.width = dotSize,
    super.key,
  });

  static const dotSize = 12.0;
  static const stemWidth = 2.0;
  static const _overlap = 1.5;

  static double heightFor(double lineHeight) => lineHeight + dotSize - _overlap;

  final AppSelectionHandleKind kind;
  final double lineHeight;
  final Color? color;
  final double width;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: heightFor(lineHeight),
    child: ColoredBox(
      color: const Color(0x00000000),
      child: CustomPaint(
        painter: _StemPainter(
          color: color ?? context.tokens.palette.ink,
          dotOnTop: kind == AppSelectionHandleKind.start,
        ),
      ),
    ),
  );
}

class _StemPainter extends CustomPainter {
  const _StemPainter({required this.color, required this.dotOnTop});

  final Color color;
  final bool dotOnTop;

  @override
  void paint(Canvas canvas, Size size) {
    const radius = AppSelectionHandle.dotSize / 2;
    final paint = Paint()..color = color;
    final center = size.width / 2;
    final dotY = dotOnTop ? radius : size.height - radius;
    canvas
      ..drawCircle(Offset(center, dotY), radius, paint)
      ..drawRect(
        Rect.fromLTRB(
          center - AppSelectionHandle.stemWidth / 2,
          dotOnTop ? radius : 0,
          center + AppSelectionHandle.stemWidth / 2,
          dotOnTop ? size.height : size.height - radius,
        ),
        paint,
      );
  }

  @override
  bool shouldRepaint(_StemPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.dotOnTop != dotOnTop;
}

class AppTextSelectionControls extends TextSelectionControls
    with TextSelectionHandleControls {
  static const _caretDot = 14.0;
  static const _caretGap = 2.0;

  @override
  Size getHandleSize(double textLineHeight) => Size(
    AppSelectionHandle.dotSize,
    AppSelectionHandle.heightFor(textLineHeight),
  );

  @override
  Offset getHandleAnchor(TextSelectionHandleType type, double textLineHeight) =>
      switch (type) {
        TextSelectionHandleType.left => Offset(
          AppSelectionHandle.dotSize / 2,
          AppSelectionHandle.heightFor(textLineHeight),
        ),
        TextSelectionHandleType.right => Offset(
          AppSelectionHandle.dotSize / 2,
          textLineHeight,
        ),
        TextSelectionHandleType.collapsed => const Offset(
          _caretDot / 2,
          -_caretGap,
        ),
      };

  @override
  Widget buildHandle(
    BuildContext context,
    TextSelectionHandleType type,
    double textLineHeight, [
    VoidCallback? onTap,
  ]) => switch (type) {
    TextSelectionHandleType.left => AppSelectionHandle(
      kind: AppSelectionHandleKind.start,
      lineHeight: textLineHeight,
    ),
    TextSelectionHandleType.right => AppSelectionHandle(
      kind: AppSelectionHandleKind.end,
      lineHeight: textLineHeight,
    ),
    TextSelectionHandleType.collapsed => SizedBox.square(
      dimension: _caretDot,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.tokens.palette.ink,
          shape: BoxShape.circle,
        ),
      ),
    ),
  };
}

class AppTextContextMenu extends StatelessWidget {
  const AppTextContextMenu({
    required this.anchors,
    required this.items,
    super.key,
  });

  static Widget builder(BuildContext context, EditableTextState state) =>
      AppTextContextMenu(
        anchors: state.contextMenuAnchors,
        items: state.contextMenuButtonItems,
      );

  static const _gap = 8.0;
  static const _itemHeight = 40.0;

  final TextSelectionToolbarAnchors anchors;
  final List<ContextMenuButtonItem> items;

  static String _label(WidgetsLocalizations l10n, ContextMenuButtonItem item) =>
      item.label ??
      switch (item.type) {
        ContextMenuButtonType.cut => l10n.cutButtonLabel,
        ContextMenuButtonType.copy => l10n.copyButtonLabel,
        ContextMenuButtonType.paste => l10n.pasteButtonLabel,
        ContextMenuButtonType.selectAll => l10n.selectAllButtonLabel,
        ContextMenuButtonType.lookUp => l10n.lookUpButtonLabel,
        ContextMenuButtonType.searchWeb => l10n.searchWebButtonLabel,
        ContextMenuButtonType.share => l10n.shareButtonLabel,
        ContextMenuButtonType.delete ||
        ContextMenuButtonType.liveTextInput ||
        ContextMenuButtonType.custom => '',
      };

  @override
  Widget build(BuildContext context) {
    final visible = [
      for (final item in items)
        if (_label(WidgetsLocalizations.of(context), item).isNotEmpty) item,
    ];
    if (visible.isEmpty) return const SizedBox.shrink();

    final tokens = context.tokens;
    final palette = tokens.palette;
    final l10n = WidgetsLocalizations.of(context);
    final padding = MediaQuery.paddingOf(context);
    final above = anchors.primaryAnchor;
    final below = anchors.secondaryAnchor ?? anchors.primaryAnchor;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.sm,
        padding.top + AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      child: CustomSingleChildLayout(
        delegate: TextSelectionToolbarLayoutDelegate(
          anchorAbove:
              above - Offset(AppSpacing.sm, padding.top + AppSpacing.sm + _gap),
          anchorBelow:
              below - Offset(AppSpacing.sm, padding.top + AppSpacing.sm - _gap),
        ),
        child: AppCapsuleSurface(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final item in visible)
                AppTappable(
                  onPressed: item.onPressed,
                  child: Container(
                    height: _itemHeight,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    child: Text(
                      _label(l10n, item),
                      style: AppTextStyles.label.copyWith(color: palette.ink),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
