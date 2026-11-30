import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/core/ui_kit/overlay/sheet_surface.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';

import '../helpers/test_app.dart';

Finder get _handle => find.byWidgetPredicate(
  (widget) => widget is SizedBox && widget.width == 36 && widget.height == 4,
);

Future<void> _openSheet(WidgetTester tester, {required bool draggable}) async {
  await pumpTestApp(
    tester,
    Scaffold(
      body: Center(
        child: Builder(
          builder: (context) => AppButton(
            onPressed: () {
              if (draggable) {
                AppSheet.show<void>(
                  context: context,
                  builder: (context, scrollController) => ListView.builder(
                    controller: scrollController,
                    itemCount: 1,
                    itemBuilder: (context, index) => const Padding(
                      padding: EdgeInsets.all(AppSpacing.lg),
                      child: AppText('Tall sheet'),
                    ),
                  ),
                );
              } else {
                AppSheet.showContent<void>(
                  context: context,
                  builder: (context, scrollController) => const Padding(
                    padding: EdgeInsets.all(AppSpacing.lg),
                    child: AppText('Tiny sheet'),
                  ),
                );
              }
            },
            child: const Text('Open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

Future<void> _dragHandle(WidgetTester tester, Offset offset) async {
  await tester.timedDragFrom(
    tester.getCenter(_handle),
    offset,
    const Duration(milliseconds: 250),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('content sheet collapses on a slow drag and expands back', (
    tester,
  ) async {
    await _openSheet(tester, draggable: false);
    final sheet = find.byType(SheetSurface);
    final expandedHeight = tester.getSize(sheet).height;

    await _dragHandle(tester, const Offset(0, 14));

    expect(sheet, findsOneWidget);
    final collapsedHeight = tester.getSize(sheet).height;
    expect(collapsedHeight, lessThan(expandedHeight));
    expect(collapsedHeight, closeTo(20, 2));

    await _dragHandle(tester, const Offset(0, -14));

    expect(tester.getSize(sheet).height, closeTo(expandedHeight, 2));
  });

  testWidgets('draggable sheet collapses to the handle and restores its size', (
    tester,
  ) async {
    await _openSheet(tester, draggable: true);
    final sheet = find.byType(SheetSurface);
    final expandedHeight = tester.getSize(sheet).height;
    expect(expandedHeight, greaterThan(100));

    await _dragHandle(tester, const Offset(0, 14));

    expect(sheet, findsOneWidget);
    final collapsedHeight = tester.getSize(sheet).height;
    expect(collapsedHeight, closeTo(20, 2));

    await _dragHandle(tester, const Offset(0, -14));

    expect(tester.getSize(sheet).height, closeTo(expandedHeight, 2));
  });

  testWidgets('tapping the handle toggles a content sheet', (tester) async {
    await _openSheet(tester, draggable: false);
    final sheet = find.byType(SheetSurface);
    final expandedHeight = tester.getSize(sheet).height;

    await tester.tapAt(tester.getCenter(_handle));
    await tester.pumpAndSettle();
    expect(tester.getSize(sheet).height, closeTo(20, 2));

    await tester.tapAt(tester.getCenter(_handle));
    await tester.pumpAndSettle();
    expect(tester.getSize(sheet).height, closeTo(expandedHeight, 2));
  });
}
