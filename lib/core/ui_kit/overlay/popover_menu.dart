import 'dart:ui' show lerpDouble;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../primitives/capsule_surface.dart';
import '../primitives/tappable.dart';
import '../theme/app_tokens.dart';
import '../theme/graphics_mode.dart';
import '../tokens/app_icons.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';
import 'command_palette.dart' show AppCommandItem;

class AppPopoverMenuFooter {
  const AppPopoverMenuFooter({
    required this.caption,
    required this.action,
    required this.onSelect,
  });

  final String caption;
  final String action;
  final VoidCallback onSelect;

  AppCommandItem toItem() =>
      AppCommandItem(label: action, subtitle: caption, onSelect: onSelect);
}

class AppPopoverMenu extends StatefulWidget {
  const AppPopoverMenu({
    required this.items,
    this.tiles = const [],
    this.footer,
    this.child,
    this.builder,
    this.semanticsLabel,
    this.onOpenChanged,
    super.key,
  }) : assert(child != null || builder != null);

  final List<AppCommandItem> items;
  final List<AppCommandItem> tiles;
  final AppPopoverMenuFooter? footer;
  final Widget? child;
  final Widget Function(BuildContext context, bool open)? builder;
  final String? semanticsLabel;
  final ValueChanged<bool>? onOpenChanged;

  @override
  State<AppPopoverMenu> createState() => _AppPopoverMenuState();
}

class _AppPopoverMenuState extends State<AppPopoverMenu>
    with SingleTickerProviderStateMixin {
  static const _gap = 6.0;
  static const _radius = 22.0;

  final _portal = OverlayPortalController();
  final _link = LayerLink();
  final _region = Object();
  late final _morph = AnimationController(vsync: this);
  bool _open = false;

  @override
  void dispose() {
    _morph.dispose();
    super.dispose();
  }

  void _setOpen(bool open) {
    if (_open == open) return;
    setState(() => _open = open);
    widget.onOpenChanged?.call(open);
  }

  Future<void> _hide() async {
    if (!_open) return;
    _setOpen(false);
    await _morph.reverse();
    if (!_open && _portal.isShowing) _portal.hide();
  }

  void _show() {
    _morph.duration = context.tokens.motion.emphasis;
    _portal.show();
    _setOpen(true);
    _morph.forward();
  }

  void _toggle() => _open ? _hide() : _show();

  void _select(VoidCallback onSelect) {
    _hide();
    onSelect();
  }

  Widget _menu(BuildContext context) => CallbackShortcuts(
    bindings: {const SingleActivator(LogicalKeyboardKey.escape): _hide},
    child: CompositedTransformFollower(
      link: _link,
      targetAnchor: Alignment.bottomRight,
      followerAnchor: Alignment.topRight,
      offset: const Offset(0, _gap),
      child: Align(
        alignment: Alignment.topRight,
        child: TapRegion(
          groupId: _region,
          onTapOutside: (_) => _hide(),
          child: AppCapsuleSurface(
            borderRadius: context.tokens.radii.circular(_radius),
            padding: EdgeInsets.zero,
            child: _MorphReveal(
              animation: _morph,
              child: FocusScope(
                autofocus: true,
                child: _MenuPanel(
                  tiles: widget.tiles,
                  items: widget.items,
                  footer: widget.footer,
                  onSelect: _select,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => CompositedTransformTarget(
    link: _link,
    child: OverlayPortal(
      controller: _portal,
      overlayChildBuilder: _menu,
      child: TapRegion(
        groupId: _region,
        child: AppTappable(
          onPressed: _toggle,
          semanticsLabel: widget.semanticsLabel,
          child: widget.builder?.call(context, _open) ?? widget.child!,
        ),
      ),
    ),
  );
}

class _MorphReveal extends StatefulWidget {
  const _MorphReveal({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  State<_MorphReveal> createState() => _MorphRevealState();
}

class _MorphRevealState extends State<_MorphReveal> {
  static const _collapsedWidth = 0.4;
  static const _collapsedHeight = 0.12;
  static const _contentFrom = 0.45;

  late final _shape = CurvedAnimation(
    parent: widget.animation,
    curve: AppMotion.curve,
  );
  late final _content = CurvedAnimation(
    parent: widget.animation,
    curve: const Interval(_contentFrom, 1, curve: AppMotion.curve),
  );

  @override
  void dispose() {
    _shape.dispose();
    _content.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.animation,
    builder: (context, child) => ClipRect(
      child: Align(
        alignment: Alignment.topRight,
        widthFactor: lerpDouble(_collapsedWidth, 1, _shape.value),
        heightFactor: lerpDouble(_collapsedHeight, 1, _shape.value),
        child: Opacity(opacity: _content.value, child: child),
      ),
    ),
    child: widget.child,
  );
}

class _MenuPanel extends StatelessWidget {
  const _MenuPanel({
    required this.tiles,
    required this.items,
    required this.footer,
    required this.onSelect,
  });

  static const _width = 264.0;
  static const _inset = 6.0;

  final List<AppCommandItem> tiles;
  final List<AppCommandItem> items;
  final AppPopoverMenuFooter? footer;
  final ValueChanged<VoidCallback> onSelect;

  @override
  Widget build(BuildContext context) {
    final footer = this.footer;
    return SizedBox(
      width: _width,
      child: Padding(
        padding: const EdgeInsets.all(_inset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (tiles.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: _inset),
                child: Row(
                  spacing: _inset,
                  children: [
                    for (final tile in tiles)
                      Expanded(
                        child: _MenuTile(
                          item: tile,
                          onPressed: () => onSelect(tile.onSelect),
                        ),
                      ),
                  ],
                ),
              ),
            for (final item in items)
              _MenuRow(item: item, onPressed: () => onSelect(item.onSelect)),
            if (footer != null) ...[
              const _MenuDivider(),
              _MenuFooter(
                footer: footer,
                onPressed: () => onSelect(footer.onSelect),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MenuDivider extends StatelessWidget {
  const _MenuDivider();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.md,
      vertical: AppSpacing.xs,
    ),
    child: SizedBox(
      height: 1,
      child: ColoredBox(color: context.tokens.palette.rule),
    ),
  );
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({required this.item, required this.onPressed});

  static const _height = 64.0;
  static const _gap = 6.0;
  static const _labelSize = 11.0;
  static const _labelHeight = 13.0;
  static const _radius = 14.0;

  final AppCommandItem item;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;
    final foreground = item.selected ? palette.onInk : palette.ink;
    return Semantics(
      button: true,
      toggled: item.selected ? true : null,
      child: AppTappable(
        onPressed: onPressed,
        child: Container(
          height: _height,
          decoration: BoxDecoration(
            color: item.selected ? palette.ink : palette.shade,
            borderRadius: context.tokens.radii.circular(_radius),
          ),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: _gap,
            children: [
              Icon(item.icon, size: 18, color: foreground),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.caption.copyWith(
                  fontSize: _labelSize,
                  height: _labelHeight / _labelSize,
                  fontWeight: FontWeight.w500,
                  color: foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({required this.item, required this.onPressed});

  static const _minHeight = 48.0;
  static const _radius = 12.0;

  final AppCommandItem item;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;
    final subtitle = item.subtitle;
    return AppTappable.builder(
      onPressed: onPressed,
      builder: (context, state) => Container(
        constraints: const BoxConstraints(minHeight: _minHeight),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: state.pressed ? palette.shade : null,
          borderRadius: context.tokens.radii.circular(_radius),
        ),
        child: Row(
          spacing: AppSpacing.md,
          children: [
            if (item.icon != null)
              Icon(item.icon, size: 18, color: palette.ink2)
            else
              ?item.leading,
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.label,
                    style: AppTextStyles.label.copyWith(color: palette.ink),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption.copyWith(
                        color: palette.ink3,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuFooter extends StatelessWidget {
  const _MenuFooter({required this.footer, required this.onPressed});

  final AppPopoverMenuFooter footer;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;
    return AppTappable(
      onPressed: onPressed,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          spacing: AppSpacing.sm,
          children: [
            Expanded(
              child: Text(
                footer.caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.meta.copyWith(color: palette.ink3),
              ),
            ),
            Text(
              footer.action,
              style: AppTextStyles.caption.copyWith(color: palette.ink2),
            ),
            Icon(AppIcons.chevronRight, size: 14, color: palette.ink3),
          ],
        ),
      ),
    );
  }
}
