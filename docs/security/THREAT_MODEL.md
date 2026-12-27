# Threat Model: Dastresa Mobile (STRIDE)

## System Overview
**Description**: Offline-first Persian/English accessible PDF reader, OCR quote extractor, camera magnifier, on-device/neural TTS narrator, and optional caregiver-locked settings.
**Data Classification**:
- **Restricted**: TTS server password, Summary API key, caregiver PIN digest/salt, lockout state.
- **Confidential**: Opened PDF paths/titles, saved highlights & OCR quotes, quick-call contact names/phone numbers/photos.
- **Internal / Public**: UI preferences (theme, font scale, language), cached WAV audio keyed by SHA-256.
**Compliance / Standard Baseline**: OWASP MASVS v2 (Storage, Crypto, Auth, Network, Platform, Code Quality), OWASP ASVS concepts adapted for mobile.

## Trust Boundaries
1. **External Android Apps -> Dastresa Intents (`ReceiveSharingIntent` / `ACTION_VIEW` / `ACTION_SEND`)**: Untrusted file paths, MIME types, and display filenames entering `HomeScreen._handleSharedFiles`, `PdfDocumentLauncher`, and `ReaderScreen` (`PDFium` native parser).
2. **Untrusted PDF Content -> Text Normalization & UI (`persian_text`, `HighlightCardSheet`)**: Maliciously crafted PDF text objects, pathological parenthetical strings (ReDoS), Bidi override characters.
3. **Caregiver / Physical Device User -> Protected Settings (`UnlockSettingsGate`, `OnboardingScreen`)**: Local physical attacker / non-caregiver attempting brute-force, concurrent race submission, or screen capture during PIN setup/entry.
4. **Dastresa Mobile <-> Remote HTTPS Services (`GradioTtsClient`, `DastresaSummaryClient`)**: Untrusted user-entered endpoint URLs, compromised server redirects, oversized SSE streams, SSRF/credential URLs (`user@host`, metadata endpoints), non-audio MIME payloads.
5. **Local Storage & Backup (`SharedPreferences`, `FlutterSecureStorage`, App Temp Cache, Android Backup)**: OS backups, sibling temp files (`share_plus` / OCR bitmaps), plaintext exports.

## Assets

| Asset | Classification | Storage / Transit | Control |
|---|---|---|---|
| TTS & Summary Credentials | Restricted | `FlutterSecureStorage` (Android Keystore) | Encrypted at rest; `FLAG_SECURE` when visible; HTTPS-only transit with no redirects |
| Caregiver 4-Digit PIN | Restricted | `FlutterSecureStorage` (`salt` + 5000x SHA-256) | Salted iterated digest, constant-time verify, serialized exponential lockout |
| Study Highlights & Recents | Confidential | `SharedPreferences` + PDF SHA-256 key | `allowBackup="false"`, `fullBackupContent="false"`, no debug exports |
| App Code & Binary Integrity | Internal | Signed Android Release APK/AAB | Dedicated RSA-4096 PKCS12 keystore, R8 minification, `--obfuscate --split-debug-info` |

## STRIDE Analysis

### Spoofing (Authentication & Input Identity)
| Threat | Component | Risk | Mitigation |
|---|---|---|---|
| Brute-force of 4-digit PIN (10k keyspace) | `_PinGateDialog`, `SecureConfigStore` | High | Serialized failed-attempt tracking, exponential lockout backoff (30s → 600s), constant-time verification |
| Concurrent PIN submission race bypassing attempts counter | `_PinGateDialogState._verify`, `SecureConfigStore` | High | `_checking` re-entrancy guard in UI + async lock queue in `SecureConfigStore` + lockout check inside `verifySettingsPin` |
| File extension / MIME spoofing via `ACTION_SEND` (`fake.pdf`) | `HomeScreen._handleSharedFiles`, `PdfDocumentLauncher` | High | Validate regular file, deny internal app-data directories, verify `%PDF-` header magic bytes before `PDFium` |
| Unicode RTLO / control-character spoofing in file titles | `PdfDocumentLauncher`, `RecentDocument` | Medium | Strip C0/DEL control chars and Bidi override/isolate runes from display titles |

### Tampering (Integrity)
| Threat | Component | Risk | Mitigation |
|---|---|---|---|
| Cross-origin or MITM audio payload injection | `GradioTtsClient` | High | Strict HTTPS + same-origin port/host verification via `UrlValidator`, `followRedirects: false`, magic-byte WAV/MP3/OGG/FLAC validation |
| Malicious base URL with `userInfo`, query, or metadata IP | `SettingsScreen`, `DastresaSummaryClient`, `GradioTtsClient` | Medium | Shared `UrlValidator.parseSafeHttpsBaseUrl` rejecting `userInfo`, queries/fragments, non-HTTPS, and cloud metadata IPs |

### Repudiation (Audit / Accountability)
| Threat | Component | Risk | Mitigation |
|---|---|---|---|
| Silent failure or reset of lockout state | `SecureConfigStore` | Medium | Persistent lockout tier + timestamp stored in encrypted storage, cleared only after valid PIN verification |

### Information Disclosure (Confidentiality)
| Threat | Component | Risk | Mitigation |
|---|---|---|---|
| Screenshot / recent-apps thumbnail capture during PIN creation/entry | `OnboardingScreen._LockPage`, `SettingsScreen` | High | `ScreenSecurityService` (`FLAG_SECURE`) acquired on both `SettingsScreen`, `_PinGateDialog`, and `OnboardingScreen` PIN step with state-synced release |
| Error messages exposing internal URLs, headers, or stack traces | `DastresaSummaryClient`, `main.dart`, `gradio_sse.dart` | Medium | Sanitized exception messages (`error.type.name`), `kDebugMode`-guarded stack details |
| Disk cookie persistence / redirect token leak | `NetworkFactory` | High | `CookieJar()` in-memory only; `followRedirects: false, maxRedirects: 0` on BOTH `ttsDio` and `plainDio` |
| Unused plaintext settings/contacts JSON exporter | `SettingsRepository` | Medium | Dead `exportJson()` method removed |

### Denial of Service (Availability)
| Threat | Component | Risk | Mitigation |
|---|---|---|---|
| ReDoS via crafted unclosed Latin parenthesis sequence in PDF text | `persian_text.dart` (`repairExtractedPersianText`) | Medium | Line-scoped matching (`[ \t]` instead of `\s`), length guard, and bounded processing |
| Oversized SSE response or audio file exhausting heap | `gradio_sse.dart`, `gradio_tts_client.dart` | Medium | 2 MB SSE cap, 50 MB audio download cap, 50k char summary cap |
| Pathological / huge (>250 MB) file via external share intent | `PdfFileGuard` | Medium | File size ceiling enforced before reading/hashing/opening |

### Elevation of Privilege (Authorization)
| Threat | Component | Risk | Mitigation |
|---|---|---|---|
| Intent pointing into private `shared_prefs` / `databases` / `tts_cache` | `PdfFileGuard`, `ReaderScreen` | High | Resolve symlinks and block private internal app-storage subdirectories plus `%PDF-` header enforcement |
| Unauthorized background `SettingsScreen` retention | `AppShell` | Medium | `SettingsScreen` unmounted immediately on tab change; opening tab 3 always invokes `unlockSettingsGate` |

## Testable Security Requirements
1. [x] Shared `UrlValidator` rejects `http://`, `file://`, `user:pass@host`, query/fragment base URLs, and metadata endpoints.
2. [x] Shared `NetworkFactory` sets `followRedirects: false` and `maxRedirects: 0` on both `ttsDio` and `plainDio`.
3. [x] `PdfFileGuard` enforces `%PDF-` magic header, non-internal path, size bound, and title Bidi sanitization at both launcher and `ReaderScreen` entrypoints.
4. [x] `SecureConfigStore` enforces serialized attempt counting, lockout check inside `verifySettingsPin`, and exponential backoff cleared only on valid verification.
5. [x] `ScreenSecurityService` enforces `FLAG_SECURE` on `OnboardingScreen` PIN page, `_PinGateDialog`, and `SettingsScreen` without lock-drop races.
6. [x] Automated security regression tests (`test/security_controls_test.dart`) and policy scanner (`tool/security_check.ps1`) enforce these controls continuously.
