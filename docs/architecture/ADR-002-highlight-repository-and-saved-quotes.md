# ADR-002: Dependency-Injected HighlightRepository and Unified SavedQuotes Read Model

## Status
Accepted

## Context
Previously, `HomeScreen` and `HighlightsTab` both independently called static `PdfHighlightStore.loadAll()` and `RegionQuoteStore.loadAll()` methods that internally invoked `SharedPreferences.getInstance()`, duplicated title-resolution against `recentDocuments`, duplicated alternating quote badge color mapping, and manually managed `ValueNotifier` listeners. Meanwhile, `ReaderScreen` and `RegionOcrScreen` bypassed injection and called static storage APIs directly.

## Decision
1. Define a framework-agnostic port in `lib/core/contracts/highlight_repository.dart` (`HighlightRepository` + `SavedQuoteEntry` read model).
2. Implement `SharedPrefsHighlightRepository` in `lib/features/highlight/saved_quote_repository.dart` using injected `SharedPreferences`, while keeping `PdfHighlightStore` and `RegionQuoteStore` methods accepting an optional `SharedPreferences? prefs` parameter for backward compatibility with legacy tests and direct geometry utilities.
3. Expose `highlightRepositoryProvider` and `savedQuotesProvider` (`SavedQuotesController`) in `lib/app/providers.dart` so `HomeScreen`, `HighlightsTab`, `ReaderScreen`, and `RegionOcrScreen` consume a single cached, reactive source of truth.

## Consequences
### Gained
- Eliminates duplicated highlight aggregation logic between `HomeScreen` and `HighlightsTab`.
- Removes duplicate JSON decoding across shared storage reads.
- Enables seamless future migration from `SharedPreferences` JSON to `sqflite` without touching presentation screens.

### Given Up
- Adds one small repository adapter class and a Riverpod notifier (`SavedQuotesController`).
- Existing geometry/unit tests calling static `PdfHighlightStore` APIs retain static access via optional `prefs` injection until migrated.
