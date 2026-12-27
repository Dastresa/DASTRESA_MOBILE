# ADR-003: Shared PdfDocumentLauncher & Responsive AppShell Alignment

## Status
Accepted

## Context
`HomeScreen` and `LibraryTab` duplicated identical PDF picking (`FilePicker`), missing-file checks, confirmation dialogs for removing recent documents, and navigation into `ReaderScreen`. Additionally, the `AppShell` redesign (compact bottom `NavigationBar`, `>= 600px` persistent sidebar + `AdaptiveContent`, and modal `NavigationDrawer`) drifted from `test/responsive_layout_test.dart`, and compact phones (`320px`–`360px`) suffered horizontal `RenderFlex` overflows in the header `Row`.

## Decision
1. Extract shared PDF selection, opening, and recent-removal confirmation into `PdfDocumentLauncher` (`lib/features/pdf_reader/pdf_document_launcher.dart`) used by both `HomeScreen` and `LibraryTab`.
2. Replace rigid horizontal `Row` headers in `HomeScreen` and `LibraryTab` with wrapping/flexible layouts so compact phones and `1.5x` accessibility text scaling render without horizontal overflow.
3. Separate the `TodaySolarDate` Flutter widget out of pure Dart `lib/core/utils/solar_date.dart` into `lib/core/widgets/today_solar_date.dart` to enforce inward-only core utility dependencies.
4. Update `test/responsive_layout_test.dart` to assert the real `AppShell` invariants (compact `NavigationBar`, `>= 600px` sidebar + `AdaptiveContent`, reachable `NavigationDrawer`, zero RenderFlex overflow at `320x720` with `1.5x` text scale).

## Consequences
### Gained
- Single consistent UX and validation path whenever a user opens or removes a PDF.
- Eliminates compact-phone horizontal overflow regressions under large font scaling.
- Clean pure-Dart boundary for `solar_date.dart` and reliable widget verification across breakpoints.

### Given Up
- Old `NavigationRail` / always-expanded `NavigationDrawer` test expectations from the pre-sidebar prototype are retired in favor of the active `AppShell` contract.
