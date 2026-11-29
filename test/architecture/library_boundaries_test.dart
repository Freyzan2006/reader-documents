import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _pdfAdapters = [
  'lib/features/documents/presentation/viewer/pdf/',
  'lib/features/documents/presentation/list/thumbnail/pdf_document_thumbnail_engine.dart',
];

/// Rendering libraries must stay behind their adapters so they can be swapped.
/// Values are allowed files or directory prefixes.
const _boundaries = {
  'package:docx_creator/': [
    'lib/features/documents/data/conversion/docx_creator/',
  ],
  'package:pdfrx/': _pdfAdapters,
  'package:syncfusion_flutter_pdf/': _pdfAdapters,
  // Network transport stays behind NetworkClient.
  'package:dio/': ['lib/features/library/data/network/dio/'],
  'package:http/': <String>[],
};

/// Library APIs and the repository must depend on abstractions only.
const _abstractionOnly = {
  'lib/features/library/data/api/': ['dio/', 'dio_network_client.dart'],
  'lib/features/library/data/repositories/': [
    'dio/',
    'dio_network_client.dart',
    'internet_archive',
    'arxiv',
  ],
  'lib/features/library/application/library_search_notifier.dart': [
    'aggregated_library_repository.dart',
    '/api/',
    '/network/dio/',
  ],
  'lib/features/library/presentation/': [
    'aggregated_library_repository.dart',
    '/api/',
    '/network/dio/',
  ],
};

void main() {
  final sources = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'))
      .toList();

  for (final MapEntry(key: library, value: allowed) in _boundaries.entries) {
    test('$library is imported only by its adapters', () {
      final violations = [
        for (final file in sources)
          if (file.readAsStringSync().contains("import '$library") &&
              !allowed.any(file.path.startsWith))
            file.path,
      ];
      expect(violations, isEmpty);
    });
  }

  for (final MapEntry(key: scope, value: forbidden)
      in _abstractionOnly.entries) {
    test('$scope does not import concrete implementations', () {
      final violations = [
        for (final file in sources)
          if (file.path.startsWith(scope))
            for (final line in file.readAsLinesSync())
              if (line.startsWith('import ') && forbidden.any(line.contains))
                '${file.path}: $line',
      ];
      expect(violations, isEmpty);
    });
  }
}
