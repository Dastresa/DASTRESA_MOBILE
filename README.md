# Dastresa Mobile — Implementation

A standalone Flutter app (Android & iOS) for calm, accessible PDF reading with
Persian Neural TTS. The product brief lives in
[`DASTRESA_MOBILE_README.md`](DASTRESA_MOBILE_README.md) (and the extract in
section 7 defines the backend contracts).

## What is inside

| Pillar | Status |
| --- | --- |
| Onboarding (language, accessibility profile, optional settings PIN) | Done |
| Calm hub (large actions, quick profiles, quick contacts, recent PDFs) | Done |
| Focused PDF reader (original view + reflow text, page jump, typography) | Done |
| Reading ruler, invert / high-contrast PDF filters, distraction-free chrome | Done |
| Persian Neural TTS (Gradio login, SSE synthesis, SHA-256 disk cache, prefetch) | Done |
| Offline OS TTS fallback + pause/resume/stop | Done |
| Active-paragraph highlighting during TTS | Done (reflow mode) |
| One-tap summary (free API + optional personal key) | Done |
| Digital magnifier (zoom, torch, invert, high contrast) | Done |
| Caregiver settings lock (4-digit PIN in secure storage) | Done |
| Android home-launcher mode, share-sheet intake | Done |
| Lock-screen media controls (`audio_service`) | Done |

The app is Persian-first (RTL) with English localization. Every interactive
control uses a `Semantics` label and at least a 48 dp target.

## Requirements

- Flutter 3.50+ / Dart 3.14+ (the Material and Cupertino libraries are
  imported from `material_ui` / `cupertino_ui`)
- Android SDK / Xcode for device builds
- No accounts, analytics, or ads

## Run

```sh
flutter pub get
flutter run
```

Credentials are compiled in only when explicitly provided:

```sh
flutter run \
  --dart-define=TTS_BASE_URL=https://your-private-tts.example \
  --dart-define=TTS_USERNAME=reader \
  --dart-define=TTS_PASSWORD=secret
```

They can also be entered at runtime in **Settings › Natural Persian voice** and
are stored with `flutter_secure_storage`; runtime values win over dart-defines.
`SUMMARY_BASE_URL` defaults to `https://api.dastresa.najino.com`.

> Never commit real credentials. `.env*`, keystores, and
> `google-services.json` are ignored by git.

## Architecture

```
lib/
├── app/            # bootstrap, theme, localization, Riverpod providers
├── core/
│   ├── config/     # compile-time configuration (no secrets in source)
│   ├── contracts/  # SpeechEngine, SummaryProvider ports
│   ├── models/     # settings, profiles, contacts, TTS parameters
│   ├── network/    # Dio + persistent cookie jar
│   ├── settings/   # SharedPreferences repository, secure credential store
│   └── utils/      # SHA-256, Persian text normalization, sentence chunking
└── features/
    ├── onboarding/ home/ magnifier/
    ├── pdf_reader/ # reader, reflow view, ruler, controls
    ├── tts/        # Gradio client, SSE parser, cache, neural speech engine
    ├── summary/    # API client + summary sheet
    └── settings/   # preferences, credentials, PIN lock
```

Domain ports keep TTS and summarization swappable; UI code never calls Dio
directly.

## Backend integration notes

### Neural TTS

1. `POST /login` (form-urlencoded) with a persistent `PersistCookieJar`.
2. Login timestamp is cached for **25 minutes**; any `401`/`403` triggers one
   forced re-login and retry.
3. `POST /gradio_api/call/synthesize` with the exact positional payload:
   `[text, null, 0.3, -2.0, 18, 5.0, 0.08, 0.12]`.
4. `GET /gradio_api/call/synthesize/{event_id}` is parsed as SSE; only the
   `event: complete` block is used.
5. The WAV at `data[0].url` is downloaded with the session cookie and stored in
   `<app-support>/tts_cache/<SHA-256(text + params)>.wav`.
6. Requests time out after 25 s. Text is chunked at sentence boundaries
   (≤180 chars), the next chunk is prefetched while the current one plays, and
   any failure falls back to `flutter_tts`.

### Summary

`POST {SUMMARY_BASE_URL}/api/summarize` with `{title, text, locale}`. The
optional personal key is sent as `X-Api-Key` only when configured. Errors map
to the documented codes (`rate_limited`, `text_too_short`, …). Text is only
collected and sent after the user taps a summarize action.

## Privacy

- No accounts, analytics, ads, or telemetry.
- PDFs and settings stay local; cached audio is keyed by content and can be
  cleared in Settings.
- Network features are opt-in and only send the text being read/summarized.
- Secrets live in `flutter_secure_storage`, never in SharedPreferences or git.

## Tests

```sh
flutter analyze
flutter test
```

Unit tests cover the Gradio SSE parser and the sentence chunker. Widget tests
require a device/emulator for camera and PDF gestures.

`flutter analyze` is clean on Flutter 3.50.3. `flutter test` runs the pure-Dart
unit tests. On Windows, `pdfrx` pulls `pdfium_dart`, whose build hook compiles a
small native gate even for unit tests; that requires the Visual Studio
**Desktop development with C++** workload (or an equivalent MSVC toolchain). The
tests themselves do not load PDFium, so on a Windows host without MSVC use:

```powershell
powershell -ExecutionPolicy Bypass -File tool/run_tests_windows.ps1 `
  -Flutter "C:\path\to\flutter\bin\flutter.bat"
```

The script creates a git-ignored `pubspec_overrides.yaml` and a local
`.pdfium_dart_local` copy whose Windows-only branch skips the native gate, runs
`flutter pub get` + `flutter test`, and leaves Android/iOS builds untouched. Delete `pubspec_overrides.yaml` (and re-run `flutter pub get`) to
return to the unmodified package; `flutter test` on Linux/macOS/CI needs none of
this.

Platform configuration is in place: Android `INTERNET` + `CAMERA` permissions,
dialer queries for quick contacts, and iOS `NSCameraUsageDescription` plus
`UIBackgroundModes: audio` for background neural playback.

## Known limitations / next steps

- Reflow currently renders the current page; continuous virtualized reflow for
  very large documents is a Phase 4 optimization.
- Scanned PDFs need OCR (Phase 4); the reader explains when no text layer
  exists.
- With the offline OS voice, pause stops the current utterance and resume
  continues from the last reported word (platform TTS engines do not expose a
  reliable pause/resume pair on every OS version).
