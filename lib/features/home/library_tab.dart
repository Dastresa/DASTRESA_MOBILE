import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/localization/app_strings.dart';
import '../../app/providers.dart';
import '../../core/models/app_settings.dart';
import '../../core/utils/persian_text.dart';
import '../pdf_reader/pdf_document_launcher.dart';

class LibraryTab extends ConsumerStatefulWidget {
  const LibraryTab({super.key, this.onOpenMenu});

  final VoidCallback? onOpenMenu;

  @override
  ConsumerState<LibraryTab> createState() => _LibraryTabState();
}

class _LibraryTabState extends ConsumerState<LibraryTab> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  bool _picking = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openPdf() async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      await PdfDocumentLauncher.pickAndOpenPdf(context);
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _openDocument(String path, {int initialPage = 1}) =>
      PdfDocumentLauncher.openDocument(
        context,
        path: path,
        initialPage: initialPage,
      );

  Future<void> _removeRecent(RecentDocument doc) =>
      PdfDocumentLauncher.confirmAndRemoveRecent(context, ref, doc);

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final settings = ref.watch(settingsControllerProvider);
    final fa = settings.language == AppLanguage.fa;
    final theme = Theme.of(context);
    final allDocs = settings.recentDocuments;
    final q = _query.trim().toLowerCase();
    final docs = q.isEmpty
        ? allDocs
        : allDocs.where((d) => d.title.toLowerCase().contains(q)).toList();

    return Scaffold(
      body: SafeArea(
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 32),
          itemCount: (allDocs.isEmpty || docs.isEmpty) ? 2 : docs.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final textScale = MediaQuery.textScalerOf(context).scale(1);
                      final stackActions =
                          constraints.maxWidth < 430 || textScale > 1.25;

                      final headerRow = Row(
                        children: [
                          if (widget.onOpenMenu != null) ...[
                            IconButton.filledTonal(
                              tooltip: strings['reader_menu'],
                              onPressed: widget.onOpenMenu,
                              icon: const Icon(Icons.menu_rounded),
                            ),
                            const SizedBox(width: 10),
                          ],
                          Expanded(
                            child: Text(
                              strings['library_tab'],
                              style: theme.textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      );

                      final openButton = OutlinedButton.icon(
                        onPressed: _picking ? null : _openPdf,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: theme.colorScheme.onSurface,
                          side: BorderSide(
                            color: theme.colorScheme.primary,
                            width: 1.8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: Icon(
                          Icons.note_add_outlined,
                          color: theme.colorScheme.primary,
                        ),
                        label: Text(strings['home_open_pdf']),
                      );

                      if (stackActions) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            headerRow,
                            const SizedBox(height: 12),
                            openButton,
                          ],
                        );
                      }

                      return Row(
                        children: [
                          Expanded(child: headerRow),
                          const SizedBox(width: 12),
                          openButton,
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _searchController,
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: strings['home_search_hint'],
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: strings['home_search_clear'],
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _query = '');
                              },
                              icon: const Icon(Icons.close_rounded),
                            ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              );
            }

            if (allDocs.isEmpty) {
              return Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: theme.dividerColor),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.menu_book_outlined,
                      size: 44,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      strings['home_no_recent'],
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _openPdf,
                      icon: const Icon(Icons.folder_open_rounded),
                      label: Text(strings['home_open_first_pdf']),
                    ),
                  ],
                ),
              );
            }

            if (docs.isEmpty) {
              return Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  strings['home_search_empty'],
                  textAlign: TextAlign.center,
                ),
              );
            }

            final doc = docs[index - 1];
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  leading: Container(
                    width: 46,
                    height: 52,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: theme.dividerColor),
                    ),
                    child: Icon(
                      Icons.menu_book_outlined,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  title: Text(
                    doc.title.replaceAll(
                      RegExp(r'\.pdf$', caseSensitive: false),
                      '',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    '${strings['home_last_read']}: ${fa ? toPersianDigits('${doc.lastPage}') : '${doc.lastPage}'}',
                  ),
                  trailing: IconButton(
                    tooltip: strings['home_remove'],
                    onPressed: () => _removeRecent(doc),
                    icon: const Icon(Icons.delete_outline_rounded),
                  ),
                  onTap: () => _openDocument(doc.path, initialPage: doc.lastPage),
                ),
                Divider(height: 1, color: theme.dividerColor),
              ],
            );
          },
        ),
      ),
    );
  }
}
