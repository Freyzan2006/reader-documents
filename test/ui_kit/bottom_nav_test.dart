import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';

import '../helpers/test_app.dart';

const _items = [
  AppBottomNavItem(icon: AppIcons.house, label: 'Home'),
  AppBottomNavItem(icon: AppIcons.fileText, label: 'Documents'),
  AppBottomNavItem(icon: AppIcons.settings, label: 'Settings'),
];

final _indicator = find.byWidgetPredicate(
  (widget) => widget is LayoutId && widget.child is DecoratedBox,
);

Future<void> _pumpNav(
  WidgetTester tester, {
  GraphicsMode graphics = GraphicsMode.quality,
}) => pumpTestApp(
  tester,
  graphics: graphics,
  StatefulBuilder(
    builder: (context, _) {
      var current = 0;
      return StatefulBuilder(
        builder: (context, update) => AppScaffold(
          footer: AppBottomNav(
            items: _items,
            currentIndex: current,
            onChanged: (next) => update(() => current = next),
          ),
          child: ListView(
            children: [
              for (var i = 0; i < 60; i++)
                SizedBox(height: 48, child: Text('row $i')),
            ],
          ),
        ),
      );
    },
  ),
);

void main() {
  testWidgets('active label fades while the bar compacts', (tester) async {
    await _pumpNav(tester);
    final labelFade = find.ancestor(
      of: find.text('Home'),
      matching: find.byWidgetPredicate(
        (widget) => widget is Opacity && widget.child is Padding,
      ),
    );

    await tester.drag(find.text('row 5'), const Offset(0, -300));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));

    final opacity = tester.widget<Opacity>(labelFade).opacity;
    expect(opacity, inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsNothing);
  });

  testWidgets(
    'scrolling down folds the active label, scrolling up restores it',
    (tester) async {
      await _pumpNav(tester);
      expect(find.text('Home'), findsOneWidget);

      await tester.drag(find.text('row 5'), const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(find.text('Home'), findsNothing);
      expect(find.byType(AppBottomNav), findsOneWidget);

      await tester.drag(find.byType(ListView), const Offset(0, 120));
      await tester.pumpAndSettle();
      expect(find.text('Home'), findsOneWidget);
    },
  );

  testWidgets('the pill slides between tabs only in quality mode', (
    tester,
  ) async {
    for (final graphics in GraphicsMode.values) {
      await tester.pumpWidget(const SizedBox());
      await _pumpNav(tester, graphics: graphics);
      await tester.pumpAndSettle();
      final start = tester.getTopLeft(_indicator).dx;

      await tester.tap(find.byIcon(AppIcons.settings));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final midway = tester.getTopLeft(_indicator).dx;
      await tester.pumpAndSettle();
      final end = tester.getTopLeft(_indicator).dx;

      expect(end, greaterThan(start));
      if (graphics == GraphicsMode.quality) {
        expect(midway, inExclusiveRange(start, end));
      } else {
        expect(midway, end);
      }
    }
  });
}
