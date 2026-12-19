import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';

class AppScrollScope extends InheritedWidget {
  const AppScrollScope({
    required this.scrolled,
    required super.child,
    super.key,
  });

  final bool scrolled;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScrollScope>()?.scrolled ??
      false;

  @override
  bool updateShouldNotify(AppScrollScope oldWidget) =>
      scrolled != oldWidget.scrolled;
}

class AppFooterScope extends InheritedWidget {
  const AppFooterScope({
    required this.compact,
    required super.child,
    super.key,
  });

  final bool compact;

  static bool compactOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppFooterScope>()?.compact ??
      false;

  @override
  bool updateShouldNotify(AppFooterScope oldWidget) =>
      compact != oldWidget.compact;
}

class _FooterCompaction {
  static const _distance = 24.0;

  double _travelled = 0;
  bool compact = false;

  bool follow(ScrollMetrics metrics, double delta, {required double edge}) {
    final before = compact;
    final atEdge =
        metrics.pixels <= edge || metrics.pixels >= metrics.maxScrollExtent - 1;
    if (atEdge) {
      reset();
    } else {
      if (delta.sign != _travelled.sign) _travelled = 0;
      _travelled += delta;
      if (_travelled.abs() > _distance) compact = _travelled > 0;
    }
    return compact != before;
  }

  void reset() {
    _travelled = 0;
    compact = false;
  }
}

class AppScaffold extends StatefulWidget {
  const AppScaffold({
    required this.child,
    this.header,
    this.sidebar,
    this.footer,
    this.scrolledThreshold = 8,
    this.contentKey,
    super.key,
  });

  final Widget child;
  final Widget? header;
  final Widget? sidebar;
  final Widget? footer;
  final double scrolledThreshold;
  final Object? contentKey;

  @override
  State<AppScaffold> createState() => _AppScaffoldState();
}

class _AppScaffoldState extends State<AppScaffold> {
  final _FooterCompaction _footer = _FooterCompaction();
  bool _scrolled = false;

  @override
  void didUpdateWidget(AppScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.contentKey != widget.contentKey) {
      _scrolled = false;
      _footer.reset();
    }
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0 || notification.metrics.axis != Axis.vertical) {
      return false;
    }
    final metrics = notification.metrics;
    final scrolled = metrics.pixels > widget.scrolledThreshold;
    final footerMoved =
        notification is ScrollUpdateNotification &&
        _footer.follow(
          metrics,
          notification.scrollDelta ?? 0,
          edge: widget.scrolledThreshold,
        );
    if (scrolled != _scrolled || footerMoved) {
      setState(() => _scrolled = scrolled);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final header = widget.header;
    final footer = widget.footer;
    final sidebar = widget.sidebar;
    final body = NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: widget.child,
    );

    final content = AppScrollScope(
      scrolled: _scrolled,
      child: AppFooterScope(
        compact: _footer.compact,
        child: Stack(
          children: [
            Positioned.fill(child: body),
            if (header != null)
              Positioned(top: 0, left: 0, right: 0, child: header),
            if (footer != null)
              Positioned(bottom: 0, left: 0, right: 0, child: footer),
          ],
        ),
      ),
    );

    return ColoredBox(
      color: context.tokens.palette.paper,
      child: sidebar == null
          ? content
          : Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                sidebar,
                Expanded(child: content),
              ],
            ),
    );
  }
}
