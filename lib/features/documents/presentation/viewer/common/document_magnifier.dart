import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';

class DocumentMagnifier extends StatelessWidget {
  const DocumentMagnifier({
    required this.content,
    required this.contentSize,
    super.key,
  });

  static const _targetSize = 72.0;
  static const _paper = Color(0xFFFFFFFF);

  final Widget content;
  final Size contentSize;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final scale = _targetSize / math.min(contentSize.width, contentSize.height);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: _paper,
        borderRadius: context.tokens.radii.pill,
        border: Border.all(color: tokens.palette.rule),
        boxShadow: tokens.elevation.pop,
      ),
      child: ClipRRect(
        borderRadius: context.tokens.radii.pill,
        child: SizedBox(
          width: contentSize.width * scale,
          height: contentSize.height * scale,
          child: content,
        ),
      ),
    );
  }
}
