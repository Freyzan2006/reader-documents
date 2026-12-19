import 'package:reader_documents/core/storage/json_document_store.dart';

import '../models/document_origin.dart';

class DocumentOriginsRepository extends JsonDocumentStore<DocumentOrigin> {
  const DocumentOriginsRepository();

  @override
  String get keyPrefix => 'document_origin.';

  @override
  Object? encode(DocumentOrigin value) => value.toJson();

  @override
  DocumentOrigin decode(Object? json) => DocumentOrigin.fromJson(json);

  Future<DocumentOrigin> originOf(String documentPath) async =>
      await load(documentPath) ?? const DocumentOrigin.unknown();

  Future<DocumentOriginChange> record(
    String documentPath,
    DocumentOrigin origin,
  ) async {
    final previous = await load(documentPath);
    final kept = origin.replacing(previous);
    await save(documentPath, kept);
    return DocumentOriginChange(
      kept: kept,
      dropped: [previous, origin].nonNulls.where((it) => it != kept),
    );
  }
}

class DocumentOriginChange {
  DocumentOriginChange({
    required this.kept,
    required Iterable<DocumentOrigin> dropped,
  }) : dropped = List.unmodifiable(dropped);

  final DocumentOrigin kept;
  final List<DocumentOrigin> dropped;

  Iterable<String> get releasedUris => dropped
      .map((origin) => origin.originalUri)
      .nonNulls
      .where((uri) => uri != kept.originalUri);
}
