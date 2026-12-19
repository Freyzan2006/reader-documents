import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/presentation/viewer/common/document_reading_filter.dart';

Future<Color> _pixel(WidgetTester tester) async {
  return (await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byType(RepaintBoundary).first,
    );
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    image.dispose();
    return Color.fromARGB(
      bytes!.getUint8(3),
      bytes.getUint8(0),
      bytes.getUint8(1),
      bytes.getUint8(2),
    );
  }))!;
}

void main() {
  testWidgets('warm tint multiplies the page color without blocking taps', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      Center(
        child: RepaintBoundary(
          child: DocumentReadingFilter(
            enabled: true,
            child: RepaintBoundary(
              child: GestureDetector(
                onTap: () => taps++,
                child: const SizedBox(
                  width: 1,
                  height: 1,
                  child: ColoredBox(color: Colors.white),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    expect(await _pixel(tester), const Color(0xFFFFD9A0));
    expect(find.byType(ColorFiltered), findsNothing);
    await tester.tap(find.byType(GestureDetector));
    expect(taps, 1);
  });

  testWidgets('disabled filter leaves page colors untouched', (tester) async {
    await tester.pumpWidget(
      const Center(
        child: RepaintBoundary(
          child: DocumentReadingFilter(
            enabled: false,
            child: SizedBox(
              width: 1,
              height: 1,
              child: ColoredBox(color: Colors.white),
            ),
          ),
        ),
      ),
    );

    expect(await _pixel(tester), Colors.white);
  });
}
