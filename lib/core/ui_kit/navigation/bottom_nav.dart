import 'package:flutter/widgets.dart';

import '../layout/scaffold.dart';
import '../primitives/capsule_surface.dart';
import '../primitives/tappable.dart';
import '../theme/app_tokens.dart';
import '../theme/graphics_mode.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';

class AppBottomNavItem {
  const AppBottomNavItem({
    required this.icon,
    required this.label,
    this.badgeCount,
  });

  static const _badgeLimit = 9;

  final IconData icon;
  final String label;
  final int? badgeCount;

  bool get hasBadge => (badgeCount ?? 0) > 0;

  String get badgeText =>
      badgeCount! > _badgeLimit ? '$_badgeLimit+' : '$badgeCount';

  String get semanticsLabel => hasBadge ? '$label, $badgeCount' : label;
}

class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    required this.items,
    required this.currentIndex,
    required this.onChanged,
    super.key,
  });

  static const double barHeight = 56;
  static const double gap = AppSpacing.md;
  static const double height = barHeight + gap;
  static const double _maxWidth = 480;

  static double bottomInset(BuildContext context) =>
      MediaQuery.paddingOf(context).bottom + height;

  final List<AppBottomNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, gap),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: _maxWidth,
            minHeight: barHeight,
            maxHeight: barHeight,
          ),
          child: _Capsule(
            items: items,
            currentIndex: currentIndex,
            compact: AppFooterScope.compactOf(context),
            onChanged: onChanged,
          ),
        ),
      ),
    ),
  );
}

class _Capsule extends StatefulWidget {
  const _Capsule({
    required this.items,
    required this.currentIndex,
    required this.compact,
    required this.onChanged,
  });

  final List<AppBottomNavItem> items;
  final int currentIndex;
  final bool compact;
  final ValueChanged<int> onChanged;

  @override
  State<_Capsule> createState() => _CapsuleState();
}

class _CapsuleState extends State<_Capsule>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    value: 1,
  );
  late final Animation<double> _slide = CurvedAnimation(
    parent: _controller,
    curve: AppMotion.curve,
  );
  late int _previousIndex = widget.currentIndex;

  @override
  void didUpdateWidget(_Capsule oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex == widget.currentIndex) return;
    _previousIndex = oldWidget.currentIndex;
    _controller
      ..duration = context.tokens.motion.emphasis
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final palette = tokens.palette;
    final current = widget.currentIndex;

    return AppCapsuleSurface(
      child: CustomMultiChildLayout(
        delegate: _CapsuleLayout(
          count: widget.items.length,
          from: _previousIndex,
          to: current,
          slide: _slide,
        ),
        children: [
          LayoutId(
            id: _CapsuleLayout.indicator,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: palette.ink,
                borderRadius: context.tokens.radii.pill,
              ),
            ),
          ),
          for (final (index, item) in widget.items.indexed)
            LayoutId(
              id: index,
              child: _Tab(
                item: item,
                selected: index == current,
                labelled: index == current && !widget.compact,
                onPress: () => widget.onChanged(index),
              ),
            ),
        ],
      ),
    );
  }
}

class _CapsuleLayout extends MultiChildLayoutDelegate {
  _CapsuleLayout({
    required this.count,
    required this.from,
    required this.to,
    required this.slide,
  }) : super(relayout: slide);

  static const indicator = Object();

  final int count;
  final int from;
  final int to;
  final Animation<double> slide;

  @override
  void performLayout(Size size) {
    final tabs = _placeTabs(size, _measureTabs(size));
    final pill = Rect.lerp(tabs[from], tabs[to], slide.value)!;
    layoutChild(indicator, BoxConstraints.tight(pill.size));
    positionChild(indicator, pill.topLeft);
  }

  List<double> _measureTabs(Size size) {
    final widths = List<double>.filled(count, 0);
    final resting = BoxConstraints.loose(size).tighten(height: size.height);
    for (var index = 0; index < count; index++) {
      if (index != to) widths[index] = layoutChild(index, resting).width;
    }
    final rest = size.width - widths.fold(0.0, (sum, width) => sum + width);
    widths[to] = layoutChild(
      to,
      resting.copyWith(maxWidth: rest.clamp(0, size.width)),
    ).width;
    return widths;
  }

  List<Rect> _placeTabs(Size size, List<double> widths) {
    final free = size.width - widths.fold(0.0, (sum, width) => sum + width);
    final spacing = count > 1 ? free / (count - 1) : 0.0;
    final rects = <Rect>[];
    var left = 0.0;
    for (final (index, width) in widths.indexed) {
      positionChild(index, Offset(left, 0));
      rects.add(Rect.fromLTWH(left, 0, width, size.height));
      left += width + spacing;
    }
    return rects;
  }

  @override
  bool shouldRelayout(_CapsuleLayout oldDelegate) =>
      count != oldDelegate.count ||
      from != oldDelegate.from ||
      to != oldDelegate.to ||
      slide != oldDelegate.slide;
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.item,
    required this.selected,
    required this.labelled,
    required this.onPress,
  });

  static const _minWidth = 44.0;

  final AppBottomNavItem item;
  final bool selected;
  final bool labelled;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final palette = tokens.palette;
    final duration = tokens.motion.emphasis;

    return AppTappable(
      onPressed: onPress,
      selected: selected,
      semanticsLabel: item.semanticsLabel,
      excludeChildSemantics: true,
      pressedOpacity: 1,
      pressedScale: 0.96,
      child: TweenAnimationBuilder<Color?>(
        tween: ColorTween(end: selected ? palette.onInk : palette.ink2),
        duration: duration,
        curve: AppMotion.curve,
        builder: (context, color, _) => AnimatedContainer(
          duration: duration,
          curve: AppMotion.curve,
          constraints: const BoxConstraints(minWidth: _minWidth),
          padding: EdgeInsets.symmetric(
            horizontal: labelled ? AppSpacing.md : 0,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _TabIcon(item: item, color: color, inverted: selected),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: labelled ? 1 : 0, end: labelled ? 1 : 0),
                duration: duration,
                curve: AppMotion.curve,
                builder: (context, progress, child) => progress == 0
                    ? const SizedBox.shrink()
                    : ClipRect(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          widthFactor: progress,
                          child: Opacity(opacity: progress, child: child),
                        ),
                      ),
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: AppSpacing.sm - 2,
                  ),
                  child: _TabLabel(text: item.label, color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabIcon extends StatelessWidget {
  const _TabIcon({
    required this.item,
    required this.color,
    required this.inverted,
  });

  static const _size = 20.0;
  static const _badgeOverlap = 6.0;

  final AppBottomNavItem item;
  final Color? color;
  final bool inverted;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      Icon(item.icon, size: _size, color: color),
      if (item.hasBadge)
        Positioned(
          top: -_badgeOverlap,
          left: _size - _badgeOverlap,
          child: _Badge(text: item.badgeText, inverted: inverted),
        ),
    ],
  );
}

class _TabLabel extends StatelessWidget {
  const _TabLabel({required this.text, required this.color});

  static final _style = AppTextStyles.caption.copyWith(
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w600,
  );

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: _style.copyWith(color: color),
  );
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text, required this.inverted});

  static const _size = 16.0;
  static final _style = AppTextStyles.caption.copyWith(
    fontSize: 10,
    height: 1,
    fontWeight: FontWeight.w600,
  );

  final String text;
  final bool inverted;

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;
    final fill = inverted ? palette.onInk : palette.ink;
    final ink = inverted ? palette.ink : palette.onInk;

    return Container(
      constraints: const BoxConstraints(minWidth: _size, minHeight: _size),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: context.tokens.radii.pill,
        border: Border.all(
          color: inverted ? palette.ink : palette.sheet,
          width: 1.5,
        ),
      ),
      child: Text(text, style: _style.copyWith(color: ink)),
    );
  }
}
