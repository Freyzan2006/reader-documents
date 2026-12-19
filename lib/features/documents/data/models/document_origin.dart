enum DocumentSource { device, app, unknown }

class DocumentOrigin {
  const DocumentOrigin.device({this.originalUri})
    : source = DocumentSource.device;

  const DocumentOrigin.app() : source = DocumentSource.app, originalUri = null;

  const DocumentOrigin.unknown()
    : source = DocumentSource.unknown,
      originalUri = null;

  factory DocumentOrigin.fromJson(Object? json) {
    if (json is! Map) return const DocumentOrigin.unknown();
    return switch (json['source']) {
      'device' => DocumentOrigin.device(
        originalUri: json['originalUri'] as String?,
      ),
      'app' => const DocumentOrigin.app(),
      _ => const DocumentOrigin.unknown(),
    };
  }

  final DocumentSource source;
  final String? originalUri;

  bool get canDeleteOriginal => originalUri != null;

  bool get onlyInApp => source == DocumentSource.app;

  DocumentOrigin replacing(DocumentOrigin? previous) {
    if (previous == null) return this;
    if (previous.canDeleteOriginal && !canDeleteOriginal) return previous;
    if (previous.source == DocumentSource.device &&
        source != DocumentSource.device) {
      return previous;
    }
    return this;
  }

  Map<String, Object?> toJson() => {
    'source': source.name,
    if (originalUri != null) 'originalUri': originalUri,
  };

  @override
  bool operator ==(Object other) =>
      other is DocumentOrigin &&
      other.source == source &&
      other.originalUri == originalUri;

  @override
  int get hashCode => Object.hash(source, originalUri);
}
