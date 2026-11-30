# Play Console — Data Safety form answer key

Fill this in yourself in Play Console → App content → Data safety (Google
doesn't expose this as an API, only a UI form). This is the answer key,
grounded in what was actually verified in this codebase — not guessed.

## Grounding: what was checked

- `android/app/src/main/AndroidManifest.xml` (the release manifest, not
  the debug/profile ones) declares exactly **one** permission:
  `android.permission.INTERNET`, used only by the Library tab.
- Every native dependency's own Android manifest was checked for
  permissions it might merge in: `pdfrx`, `syncfusion_flutter_pdf`,
  `share_plus`, `receive_sharing_intent`, `file_picker`,
  `url_launcher_android`, `path_provider_android` — none declare any
  permission either. `dio` (the HTTP client) is pure Dart and ships no
  Android manifest.
- The merged release manifest (`build/app/intermediates/merged_manifests/
  release/…`) adds one more entry, `<applicationId>.DYNAMIC_RECEIVER_NOT_
  EXPORTED_PERMISSION`, from `androidx.core`: a signature-level permission
  private to the app itself, not shown to users and not a data permission.
  The Quick Settings tile service is guarded by the system's
  `BIND_QUICK_SETTINGS_TILE`, which the app does not request.
- "Open selected text in…" actions (Google, Wikipedia, Google/Yandex
  Translate, ChatGPT, Claude — `lib/features/documents/presentation/viewer/
  common/*_providers.dart`) only launch the browser or that service's app
  with the text in the link, after the user taps the action. The app
  itself sends nothing; the user hands the text to a service they chose,
  which Play treats as user-initiated, not as collection or sharing. The
  privacy policy names these services.
- No analytics, crash-reporting, or ad SDK is a dependency (checked
  `pubspec.yaml`) — see the full dependency list there.
- Local storage the app does use (`SharedPreferences`, app-private
  filesystem directory via `path_provider`) never leaves the device.
- The only network code is the Library tab (`lib/features/library/`),
  behind `NetworkClient` (`DioNetworkClient` is the only file importing
  `dio`, enforced by `test/architecture/library_boundaries_test.dart`).
  What it sends, all over HTTPS, all to public key-less APIs:
  - the **search words the user types** and the chosen filters, to
    `archive.org` (Internet Archive) and `export.arxiv.org` (arXiv);
  - requests for book metadata, covers and the files the user chooses to
    download, to `archive.org` / `arxiv.org`.
  No account, cookie, API key, device id, document content, tag, note or
  profile field is sent; the User-Agent is a generic
  `MDocumentsManager (Flutter; book library)`. Search words are not
  stored by the app and never reach a developer server (there is none).
- DOCX files are converted to PDF locally by `docx_creator` (its
  file/bytes APIs only) and cached in the app-private support directory.
  No WebView, remote converter or document URL is used.
- DjVu files are decoded on the device by a bundled native library
  (`rust/`, built from the MIT-licensed `djvu-rs`). It reads only the file
  it is given and makes no network calls; it adds no permission.
- Android backup is limited by `res/xml/data_extraction_rules.xml` and
  `full_backup_content.xml`: Google's Auto Backup gets only the shared
  preferences (reading data and settings); a device-to-device transfer also
  moves the documents. Auto Backup is Android's own service, to the user's
  Google account, not a transfer to the developer, so Play does not count
  it as collection; no answer below changes because of it.

Per Play's own Data Safety definition, "collection" means data
**transmitted off the device**. Purely on-device storage (your
documents, tags, highlights, reading progress, optional profile
name/email in Settings) does not count as collection — Google's help
docs say so explicitly for locally-stored files/logs that never leave
the device.

The Library search is the one exception: the words a user types leave
the device (to the Internet Archive / arXiv). The conservative reading
of Play's definitions is to declare them as **In-app search history**,
processed ephemerally. That is what the answers below do.

## Answers

**"Does your app collect or share any of the required user data
types?"** → **Yes** (only because of Library search)

| Data type | Collected | Shared | Ephemeral | Required / optional | Purpose |
|---|---|---|---|---|---|
| App activity → **In-app search history** | Yes | No¹ | Yes — not stored by the app | Optional (only when the user searches the Library) | App functionality |

¹ The query goes to the Internet Archive / arXiv as a direct, user-initiated
request to the service the user is searching. Play exempts transfers a user
initiates and reasonably expects from "sharing".

Nothing else (location, contacts, files, identifiers, device ids…) is
collected. Downloaded books are stored on the device like imported files.

| Follow-up (wording may vary slightly by Play Console version) | Answer |
|---|---|
| Is all user data collected by your app encrypted in transit? | Yes — every request is HTTPS |
| Do you provide a way for users to request their data be deleted? | Nothing is retained off-device by the app; search words are not stored. Locally, users can delete any document/tag/highlight in-app or remove all data by uninstalling |
| Has your app had an independent security review? | No |

## Optional justification note (paste into the form's free-text field if offered)

> This app stores documents, tags, highlights, and preferences only in
> local on-device storage (SharedPreferences and the app's private
> filesystem directory). It has no backend, no account system, and no
> analytics/ads SDKs. DOCX-to-PDF conversion runs entirely on the device.
> The optional Library tab sends the user's search words over HTTPS to
> public book APIs (Internet Archive, arXiv) and downloads the files the
> user picks; no identifiers, account data or document contents are sent,
> and searches are not stored.

## Caveat

Google periodically reshuffles the Data Safety form's exact wording and
steps. Treat this as the answer key for the underlying questions, and
adjust to whatever labels the live form shows.
