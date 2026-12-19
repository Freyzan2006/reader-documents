import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';

class DocumentContextMenu extends StatelessWidget {
  const DocumentContextMenu({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: AppCapsuleGroup(children: children),
  );
}

class DocumentContextMenuDivider extends StatelessWidget {
  const DocumentContextMenuDivider({super.key});

  static const _height = 22.0;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
    child: SizedBox(
      width: 1,
      height: _height,
      child: ColoredBox(color: context.tokens.palette.rule),
    ),
  );
}

class DocumentContextMenuButton extends StatelessWidget {
  const DocumentContextMenuButton({
    required this.icon,
    required this.onPressed,
    this.label,
    this.semanticsLabel,
    this.onLongPress,
    this.showLabel = false,
    this.width = size,
    super.key,
  }) : assert(label != null || semanticsLabel != null);

  static const size = 40.0;
  static const swatchWidth = 36.0;

  final Widget icon;
  final String? label;
  final String? semanticsLabel;
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final bool showLabel;
  final double width;

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;
    final label = this.label;
    final onLongPress = this.onLongPress;
    final labelled = showLabel && label != null;

    return AppTappable(
      onPressed: onPressed == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              onPressed!();
            },
      onLongPress: onLongPress == null
          ? null
          : () {
              HapticFeedback.mediumImpact();
              onLongPress();
            },
      semanticsLabel: semanticsLabel ?? label,
      excludeChildSemantics: true,
      child: SizedBox(
        height: size,
        width: labelled ? null : width,
        child: labelled
            ? Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: AppSpacing.sm,
                  children: [
                    icon,
                    Text(
                      label,
                      maxLines: 1,
                      style: AppTextStyles.label.copyWith(color: palette.ink),
                    ),
                  ],
                ),
              )
            : Center(child: icon),
      ),
    );
  }
}

class DocumentHighlightSwatch extends StatelessWidget {
  const DocumentHighlightSwatch({
    required this.color,
    this.selected = false,
    this.size = 22,
    super.key,
  });

  final Color color;
  final bool selected;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;

    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? palette.ink : palette.rule,
            width: selected ? 2 : 1,
          ),
        ),
        child: selected
            ? Icon(
                AppIcons.check,
                size: size * 0.6,
                color: AppContrast.on(color),
              )
            : null,
      ),
    );
  }
}
