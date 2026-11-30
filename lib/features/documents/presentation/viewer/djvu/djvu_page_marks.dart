import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/models/document_highlight.dart';
import 'package:reader_documents/features/documents/data/models/document_rect.dart';

import '../common/page_text_selection.dart';
import '../common/text_search_session.dart';

/// Everything drawn over one page's image: saved highlights, the text
/// selection and search matches, in that order.
class DjvuPageMarks extends StatelessWidget {
  const DjvuPageMarks({
    required this.pageNumber,
    required this.sourceSize,
    required this.highlights,
    required this.selection,
    required this.search,
    super.key,
  });

  final int pageNumber;

  /// The page's size in its own units, which the marks' rects use.
  final (int, int) sourceSize;

  final ValueListenable<List<DocumentHighlight>> highlights;
  final PageTextSelectionController selection;
  final TextSearchSession search;

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;
    return ListenableBuilder(
      listenable: Listenable.merge([highlights, selection, search]),
      builder: (context, _) {
        final selected = selection.value;
        final marks = <(DocumentRect, Color)>[
          for (final highlight in highlights.value)
            if (highlight.pageNumber == pageNumber)
              for (final rect in highlight.rects)
                (rect, highlight.color.value.withValues(alpha: 0.4)),
          if (selected != null && selected.page.pageNumber == pageNumber)
            for (final rect in selected.page.rectsForRange(
              selected.start,
              selected.end,
            ))
              (rect, palette.mark.withValues(alpha: 0.6)),
          for (final match in search.highlightsOn(pageNumber))
            (
              match.rect,
              match.active ? palette.ink.withValues(alpha: 0.35) : palette.mark,
            ),
        ];
        if (marks.isEmpty) return const SizedBox.shrink();
        return IgnorePointer(
          child: CustomPaint(
            painter: _MarksPainter(marks: marks, sourceSize: sourceSize),
          ),
        );
      },
    );
  }
}

class _MarksPainter extends CustomPainter {
  _MarksPainter({required this.marks, required this.sourceSize});

  final List<(DocumentRect, Color)> marks;
  final (int, int) sourceSize;

  @override
  void paint(Canvas canvas, Size size) {
    final (sourceWidth, sourceHeight) = sourceSize;
    final scale = size.width / sourceWidth;
    for (final (rect, color) in marks) {
      canvas.drawRect(
        Rect.fromLTRB(
          rect.left * scale,
          (sourceHeight - rect.top) * scale,
          rect.right * scale,
          (sourceHeight - rect.bottom) * scale,
        ),
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_MarksPainter old) =>
      !listEquals(old.marks, marks) || old.sourceSize != sourceSize;
}
