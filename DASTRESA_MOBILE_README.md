# Dastresa Mobile

**Make mobile spaces calm, readable, and independent — and read PDFs with deep focus.**

Dastresa Mobile is an **independent, standalone Flutter application** (Android & iOS) by **Najino Group** ([dastresa.ir](https://dastresa.ir/)).  
It shares the **core accessibility philosophy** of Dastresa (calm UI, privacy-first, offline-first visual tools, Persian Neural TTS, and optional AI summarization), **without** being a port of or coupled to the Dastresa Browser Extension.

---

## 1. Product Vision & Target Audience

Dastresa Mobile is designed for:
- **Older adults (سالمندان):** People overwhelmed by cluttered mobile interfaces, tiny fonts, and complex menus.
- **Low-vision users (کم‌بینایان):** People who need high-contrast themes, large typography, text reflow (no pinch-to-zoom/horizontal scrolling in PDFs), and a reading ruler.
- **Focus-oriented readers:** Users who want distraction-free PDF reading with line focus and audio playback.
- **Blind users (نابینایان):** While Dastresa is **not** a replacement for OS screen readers (TalkBack / VoiceOver), every screen and control must be 100% accessible via native `Semantics`, and the app bridges a critical gap by reading Persian PDFs with natural **Persian Neural TTS**.

> **Important Note on Onboarding:** Often, family members (children/caregivers) install and configure the app for older adults. The onboarding flow must allow quick 30-second setup (profile selection + optional settings lock) with large, clear controls.

---

## 2. Core Principles & Non-Goals

### Principles
- **Privacy-first & Offline-first:** No accounts, no analytics, no ad trackers, no telemetry. Visual reading tools, themes, PDF reflow, and device TTS work 100% offline.
- **Network features are strictly opt-in & functional:**
  - **Persian Neural TTS:** Sends only the text chunk being read (with optional lookahead buffering) to synthesize audio, then caches audio locally on-device using a SHA-256 key `(text + TTS params)`. Falls back to offline OS TTS anytime.
  - **Document/Page Summary:** Sends text only when the user explicitly taps **Summarize** (connects to the standalone `Dastresa-Summary-API` or user-provided API key).
- **Accessibility by Design:**
  - Minimum touch target size: `48×48dp` (prefer `56dp+` for primary actions).
  - Full RTL (Persian) and LTR (English) support.
  - Strict `Semantics` annotations on all custom widgets for TalkBack / VoiceOver.
  - Safe, calm defaults; no sudden flashes or cluttered modals.

### Explicit Non-Goals
- **Not a web browser** (do not build an in-app web browser or port browser-extension DOM scripts).
- **Not coupled to `Dastresa-Extension`** (do not mirror extension-specific features that do not fit mobile).
- **Not a screen reader replacement** (coexist cleanly with TalkBack and VoiceOver).

---

## 3. Core Product Pillars

### Pillar A: Simplified Mobile Hub (فضای ساده موبایل)
A calm, high-contrast, clutter-free home dashboard inside the app:
- **Quick Profiles:** One-tap presets (*Elderly / سالمند*, *Low Vision / کم‌بینا*, *Focus Reader / مطالعه متمرکز*).
- **Quick Contacts (تماس سریع):** Large photo + name tiles for calling key family members with one tap.
- **Magnifier (ذره‌بین دیجیتال):** Uses the device camera with zoom, flashlight toggle, and high-contrast/inverted color filters for reading real-world labels, medicine boxes, and bills.
- **Recent PDFs & Quick Open:** Large cards to resume recent documents or pick a new PDF from device storage / OS Share Sheet.
- **Optional Android Launcher Mode:** On Android, allow the user to optionally set Dastresa Mobile as their default Home Screen (`HOME` / `DEFAULT` intent filter in `AndroidManifest.xml`).
- **Caregiver Lock (قفل تنظیمات):** Optional PIN/long-press lock so elderly users do not accidentally reset their accessibility profile.

### Pillar B: Focused PDF Reader (PDFخوان متمرکز)
A dedicated reading environment built around comfort and focus:
1. **Dual View Modes:**
   - **Original View:** Renders PDF pages as-is with optional dark/high-contrast color inversion filters.
   - **Focus / Reflow Mode (حالت متن روان):** Extracts text per page and reflows it into a clean, single-column reading view with customizable typography—eliminating horizontal scrolling and pinch-to-zoom.
2. **Typography & Theme Customization:**
   - Readable Persian/Latin fonts (e.g., **Vazirmatn** bundled locally).
   - Adjustable font size, line height, paragraph spacing, and margins.
   - Calm & High-Contrast Themes: Light, Warm Paper (Sepia), Dark, High-Contrast (Yellow on Black / White on Black).
3. **Reading Focus Tools:**
   - **Reading Ruler (خط‌کش مطالعه):** A movable/scrollable highlight band that keeps active lines clear while gently dimming surrounding text.
   - **Distraction-Free Mode:** Auto-hiding toolbars with a single tap to toggle.
   - **Table of Contents / Page Jump:** Simple large-button page navigation.
4. **Persian Neural TTS & Audio Playback:**
   - Read current page or continuous document playback.
   - Active line/paragraph highlighting synchronized with audio.
   - Background audio playback + lock-screen media controls.
   - Local file-system audio cache (SHA-256 keyed) + offline OS TTS fallback.
5. **One-Tap Summary (خلاصه‌سازی هوشمند):**
   - Summarize current page or selected section via `Dastresa-Summary-API` (or user-configured LLM key).

---

## 4. Tech Stack & Architecture Guidelines

- **Framework:** Flutter (latest stable, Dart with null-safety)
- **Architecture:** Feature-first Clean Architecture (Ports & Adapters pattern; domain logic independent of UI and platform packages).
- **Suggested Packages:**
  - **State Management:** `flutter_riverpod` (or `bloc`)
  - **PDF Engine:** `pdfrx` (PDFium-based rendering + text extraction)
  - **Audio / TTS:** `just_audio` + `audio_service` (background playback) + `flutter_tts` (offline fallback)
  - **Local Storage & Cache:** `shared_preferences` / `hive_ce` + `flutter_secure_storage` (for optional API keys) + `path_provider` + `crypto` (SHA-256 cache keys)
  - **Camera / Magnifier:** `camera`
  - **Share / File Picker:** `file_picker` + `receive_sharing_intent`
  - **Networking:** `dio` + `dio_cookie_manager` + `cookie_jar`

### Suggested Directory Structure
```text
lib/
├── main.dart
├── app/                      # App bootstrap, theme, router, localization (fa/en)
├── core/
│   ├── contracts/            # Abstract ports (Storage, SpeechEngine, SummaryProvider, PdfEngine)
│   ├── settings/             # Accessibility profiles, theme/font models, persistence
│   ├── theme/                # High-contrast, dark, warm paper, light themes & Vazirmatn font
│   └── utils/                # SHA-256 helpers, text chunking, RTL helpers
└── features/
    ├── onboarding/           # 3-step setup + caregiver profile selector
    ├── mobile_hub/           # Simplified home dashboard, quick contacts, Android launcher integration
    ├── magnifier/            # Camera zoom + contrast filters + flashlight
    ├── pdf_reader/           # Library, Original View, Reflow Mode, Reading Ruler, TOC
    ├── tts/                  # Persian Neural TTS client, lookahead buffer, local cache, OS fallback
    └── summary/              # Opt-in page/document summarization client
```

---

## 5. Implementation Roadmap

### Phase 1 — Foundation & Focused PDF Reader (MVP)
- Set up Flutter project structure, localization (`fa` RTL default + `en`), Vazirmatn font, and high-contrast themes.
- Implement Accessibility Profiles (`Elderly`, `Low Vision`, `Focus`, `Custom`) and local settings persistence.
- Build the **PDF Reader**: file picker, Original View (with contrast filter), and **Reflow Mode** (text extraction + font/spacing controls + Reading Ruler).
- Ensure every screen passes TalkBack / VoiceOver `Semantics` checks.

### Phase 2 — Audio & Intelligence
- Implement **Persian Neural TTS** service (chunking, lookahead buffer, SHA-256 disk cache, background playback with `just_audio`, and `flutter_tts` offline fallback).
- Add active paragraph/line highlighting during TTS playback.
- Integrate opt-in **Summary** feature (`Dastresa-Summary-API` + optional user key).

### Phase 3 — Simplified Mobile Hub & OS Integration
- Build the **Mobile Hub** dashboard (Quick Contacts, Recent PDFs, Digital Magnifier).
- Add **Share Sheet** support (open PDFs shared from Telegram, WhatsApp, Files, etc.).
- Add optional **Android Launcher** mode (`HOME` intent) and **Caregiver Settings Lock**.

### Phase 4 — Future Enhancements
- On-device / optional OCR for scanned Persian PDFs and camera-captured paper documents.
- Voice commands for hands-free navigation.

---

## 6. Agent Instructions (Start Here)

When starting design and implementation:
1. **Design UI/UX wireframes or screen specs first** focusing on visual clarity, ≥48dp tap targets, and high contrast.
2. **Keep domain contracts clean** under `lib/core/contracts/` so TTS, PDF, and Storage implementations remain swappable.
3. **Do not** copy browser-specific concepts or invent backend endpoints—use the exact API contracts in Section 7 and keep credentials configurable via environment/settings.
4. Start with **Phase 1 (MVP)** and verify RTL layout, font scaling, and `Semantics` labels on every interactive widget.

---

## 7. Backend API Contracts (Reference)

> **Security:** Never hardcode credentials or API keys in source code. Load `TTS_BASE_URL`, `TTS_USERNAME`, and `TTS_PASSWORD` via `--dart-define` / `.env`, or allow user-configured keys in `flutter_secure_storage`.

### A. Persian Neural TTS API (Private Gradio Service)

Uses cookie-based session auth + Gradio SSE (Server-Sent Events) two-step synthesis.  
In Flutter (`dio`), use `dio_cookie_manager` (with `PersistCookieJar` or in-memory `CookieJar`) so session cookies are sent on every request. Request timeout: **25s**.

1. **Login (Form URL-Encoded)**
   - **Endpoint:** `POST {TTS_BASE_URL}/login`
   - **Headers:** `Content-Type: application/x-www-form-urlencoded`
   - **Body:** `username={TTS_USERNAME}&password={TTS_PASSWORD}`
   - **Session:** Cache login timestamp for ~25 minutes; re-authenticate automatically if any call returns `401` or `403`.

2. **Start Synthesis Job**
   - **Endpoint:** `POST {TTS_BASE_URL}/gradio_api/call/synthesize`
   - **Headers:** `Content-Type: application/json`
   - **Body:**
     ```json
     {
       "data": [
         "<trimmed_text>",
         null,
         0.3,
         -2.0,
         18,
         5.0,
         0.08,
         0.12
       ]
     }
     ```
     *(Positional parameters: `[text, speakerRef(null), temperature(0.3), eosThreshold(-2.0), maxTokens(18), voiceSec(5.0), joinSec(0.08), pauseSec(0.12)]`)*
   - **Response:** `{ "event_id": "<string>" }`

3. **Stream/Poll SSE Result**
   - **Endpoint:** `GET {TTS_BASE_URL}/gradio_api/call/synthesize/{event_id}`
   - **Response format:** Server-Sent Events (`\n\n`-delimited blocks). Look for the block containing `event: complete` and a `data: [...]` line.
   - **Parsed JSON array:** `data[0]` is `{ "url": "<audio_file_url>" }`, `data[1]` is optional `meta` string.

4. **Download Audio**
   - **Endpoint:** `GET {audio_file_url}` (with session cookie)
   - **Output:** Binary `audio/wav` bytes → save directly to local file cache keyed by `SHA-256(text + ttsParams)` for offline replay and `just_audio` playback.

---

### B. Dastresa Summary API (`dastresa-summary-api`)

Free-tier summarization backend (default rate limit: **5 requests/IP/day**). Users may also optionally supply their own **Gemini** or **Luma** API key in Settings to bypass the free quota.

- **Base URL:** `https://api.dastresa.najino.com`

1. **Health Check**
   - **Endpoint:** `GET /health`

2. **Summarize Text / Document**
   - **Endpoint:** `POST /api/summarize`
   - **Headers:** `Content-Type: application/json`
   - **Request Body:**
     ```json
     {
       "title": "Document or section title",
       "text": "Extracted text to summarize",
       "locale": "fa"
     }
     ```
     *(Allowed `locale`: `"fa"` | `"en"`)*
   - **Success Response (`200 OK`):**
     ```json
     {
       "ok": true,
       "summary": "..."
     }
     ```
   - **Known Error Codes:**
     - `invalid_json`
     - `text_too_short`
     - `rate_limited`
     - `server_misconfigured`
     - `summary_failed`
