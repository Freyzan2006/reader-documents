import 'package:flutter/painting.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';

import '../../application/storage_usage.dart';

class FormatPalette {
  const FormatPalette(this.palette);

  final AppPalette palette;

  static const _slots = [
    (light: Color(0xFFEC4647), dark: Color(0xFFEB6263)),
    (light: Color(0xFF257DE0), dark: Color(0xFF338CED)),
    (light: Color(0xFFF47230), dark: Color(0xFFE76624)),
    (light: Color(0xFF6A4CE2), dark: Color(0xFF9887EF)),
    (light: Color(0xFFF2A600), dark: Color(0xFFD28E05)),
    (light: Color(0xFF00B894), dark: Color(0xFF00A888)),
    (light: Color(0xFFEE7FAC), dark: Color(0xFFE24D8B)),
    (light: Color(0xFF008A17), dark: Color(0xFF0AAC23)),
  ];

  Color of(FormatUsage format) =>
      format.isFolded ? palette.ink3 : ofType(format.types.single);

  Color ofType(DocumentType type) {
    final slot = DocumentType.supported.indexOf(type);
    if (slot < 0 || slot >= _slots.length) return palette.ink3;
    final colors = _slots[slot];
    return palette.isDark ? colors.dark : colors.light;
  }
}
