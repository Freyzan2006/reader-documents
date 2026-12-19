class DocumentRemoval {
  DocumentRemoval(Iterable<String> paths, {this.deleteOriginals = false})
    : paths = List.unmodifiable(paths.toSet());

  final List<String> paths;
  final bool deleteOriginals;
}

class DocumentRemovalResult {
  const DocumentRemovalResult({this.keptOriginals = 0});

  final int keptOriginals;

  bool get failedToDeleteOriginals => keptOriginals > 0;
}
