# ADR-001: Pragmatic Feature-Layered Modular Monolith with Ports & Adapters

## Status
Accepted

## Context
Dastresa Mobile has a focused offline-first domain (reading PDFs, TTS narration, OCR quote capture, accessibility profiles, and local settings). Most persistence is local JSON/key-value state, while external complexity lives at unstable edges (RTL PDF glyph streams, Gradio SSE TTS, Android platform channels, and hardware OCR). Full Enterprise DDD (aggregates, domain event buses, multi-package micro-frontends) would introduce unnecessary ceremony, while raw direct framework/storage calls from UI widgets create tight coupling and duplicate business flows.

## Decision
Organize the codebase as a **pragmatic modular monolith**:
- Keep domain models, utility rules (`persian_text`, `text_chunker`, `solar_date`), and port interfaces (`SpeechEngine`, `SummaryProvider`, `HighlightRepository`) dependency-free under `lib/core/`.
- Keep external I/O implementations behind Riverpod-wired adapters in `lib/features/*` and `lib/core/settings/`.
- Compose dependencies strictly at the composition root (`lib/app/providers.dart` and `lib/main.dart`).

## Consequences
### Gained
- Low cognitive overhead and fast iteration for a mobile team.
- Isolated external volatility (TTS fallback, RTL text repair, storage swapping) without rewriting UI screens.
- High unit-testability of pure domain logic without device plugins.

### Given Up
- Compile-time package isolation between feature directories (mitigated by strict import conventions and clean repository boundaries).
- Does not use formal event sourcing or CQRS command buses unless future sync/multi-device collaboration requires them.
