# reader_documents

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## DOCX rendering

DOCX files are converted to PDF on the device with `docx_creator` and displayed
by the same `pdfrx` viewer used for PDFs. Nothing is uploaded, no WebView or
server is involved. Generated PDFs are cached in the app's support directory
under a signature of the source file, so editing the DOCX invalidates the
cache and the copies never show up in the document library.

The converter uses `docx_creator`'s document model, not a page-perfect Word
layout engine. Unmodelled OOXML, recalculated TOC fields and floating-object
wrap may differ from Word. The read-only PDF is a projection: future editing
will operate on the document model and refresh that projection.

Word fonts are replaced with free, metric-compatible ones bundled in
`assets/docx_fonts/`: Liberation Serif/Sans/Mono for Times New Roman, Arial
and Courier New, Carlito for Calibri (SIL OFL, licences next to the files).
Unknown families fall back to Liberation Sans. Fonts embedded in the DOCX
take precedence.

The app depends only on the interfaces in
`lib/features/documents/data/conversion/` (`PdfConverter`,
`ConvertedPdfCache`, `PdfProjection`, `FontLibrary`). `docx_creator` lives in
`conversion/docx_creator/`, and the implementations are wired in
`docxPdfProjectionProvider`. Swapping the converter means writing another
`PdfConverter` and changing that provider; its `id` is part of the cache key,
so PDFs from the old converter are not reused.
`test/architecture/library_boundaries_test.dart` fails if `docx_creator`,
`pdfrx` or `syncfusion_flutter_pdf` is imported outside its adapters.

Synthetic OOXML fixtures live in `test/fixtures/docx`. Regenerate them with:

```sh
dart run tool/generate_docx_fixtures.dart
```

## Library (online books)

The Library tab searches free, legal books and downloads them into
Documents. There is no backend, no account and no API key. Every source is a
public API:

| API | Content | Formats |
|---|---|---|
| [Internet Archive](https://archive.org/developers/) (`advancedsearch.php`, `metadata/{id}`) | public-domain / openly licensed texts, many in Russian | PDF, DjVu, DOCX |
| [arXiv](https://info.arxiv.org/help/api/) (`export.arxiv.org/api/query`) | open-access papers | PDF |

Lending-only Internet Archive items (`access-restricted-item`) are excluded.
arXiv requests are spaced 3 s apart, as arXiv asks.

The layers depend on abstractions only:

- `NetworkClient` (`data/network/`) is the transport. `DioNetworkClient` is
  the only implementation and the only file that imports `dio`.
- `LibraryApi` (`data/api/`) is one source of books, for example
  `InternetArchiveLibraryApi` or `ArxivLibraryApi`. Sources talk to
  `NetworkClient` only.
- `LibraryRepository` (`data/repositories/`) is the single entry point the
  app uses. `AggregatedLibraryRepository` fans a query out to every matching
  API, interleaves the results, tolerates a failing API, and downloads and
  verifies files by their magic bytes.

- `CachedLibraryRepository` decorates it with an in-memory TTL cache
  (`TtlMemoryCache`, `core/storage/memory_cache.dart`): search pages for
  10 min and file lists for 30 min. Least recently used entries are evicted
  first, identical requests in flight share one call, and partial results
  and errors are never cached. Settings → Clear cache empties it as well
  (`memoryCachesProvider`).

Concrete classes are chosen only in `application/library_providers.dart`.
To add a source, write a `LibraryApi` and append it to
`libraryApisProvider`. `library_boundaries_test.dart` keeps the layers
honest.

Downloads run in the background in `LibraryDownloadsNotifier`, which lives
app-wide. The shell header shows a progress ring on every tab, the Library
tab gets a counter badge, and toasts report start, completion (with Open)
and failure (with Retry). Files are downloaded to the temporary directory,
checked, then imported under the book's title. An existing document with the
same name is kept and the new one becomes `name (2).ext`. Covers follow the
Appearance → Document previews and Graphics settings; when previews are off,
covers are not fetched.

## DjVu rendering

DjVu pages are decoded natively, one page at a time, by
[`djvu-rs`](https://github.com/matyushkin/djvu-rs) (MIT, written from the
public DjVu v3 specification, no DjVuLibre/GPL code). The thin C ABI in
`rust/src/lib.rs` is compiled by `hook/build.dart` (via
`native_toolchain_rust`) and bound in
`lib/features/documents/data/djvu/djvu_bindings.dart`. Decoding runs on
background isolates (`DjvuWorkers`): one for the open document, one for list
thumbnails. Nothing is converted or cached on disk.

Building the app therefore needs [rustup](https://rustup.rs); the Rust
version is pinned in `rust/rust-toolchain.toml` and installed automatically on
the first build. Android builds also need the NDK that Flutter already uses.
`djvu-rs` is pinned to an exact version because 1.0 is in release candidates
with breaking API changes.

Changes under `rust/` or `hook/` need a full rebuild: hot reload and hot
restart never rebuild native libraries. A checkout whose `.dart_tool` cache
predates `hook/build.dart` may keep bundling a stale native-assets manifest
(the app then reports `No asset with id …djvu_bindings.dart`); run
`flutter clean` once to fix it.

The DjVu viewer does not support text selection, search or highlights yet.
Rust unit tests run with `make check-rust`; the test fixture
`test/fixtures/djvu/sample.djvu` is regenerated with
`cd rust && cargo run --example make_test_fixture -- ../test/fixtures/djvu/sample.djvu`.

## Development checks

Git hooks are managed by [lefthook](https://lefthook.dev/) through the
`lefthook_dart` dev dependency. The tracked `.githooks/pre-commit` script
delegates to lefthook, so no global `lefthook` binary is needed. It formats
staged Dart files, regenerates
localizations when ARB sources change, then runs `flutter analyze` and
`flutter test`.

Install the hooks once after cloning:

```sh
flutter pub get
make hooks-install
```

Run the hook manually with `make hooks-run`, or run the CI-style checks with
`make check` (it fails on unformatted code instead of restaging fixes).
Use `LEFTHOOK=0 git commit ...` to bypass the hook when needed.

## License

Source-available under the [PolyForm Noncommercial License 1.0.0](LICENSE) — free to read, fork, modify, and use for any noncommercial purpose. Commercial use requires the copyright holder's permission.
