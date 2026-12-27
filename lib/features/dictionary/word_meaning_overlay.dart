import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/localization/app_strings.dart';
import '../../app/theme/app_theme.dart';
import '../../core/contracts/word_meaning_provider.dart';
import '../../core/platform/screen_security_service.dart';
import '../../core/settings/secure_config_store.dart';
import '../../core/utils/persian_text.dart';

/// Extracts a short surrounding context window (~220 chars) containing [word]
/// from [pageText] so ambiguous terms get accurate in-context definitions.
String extractContextSnippet(String? pageText, String word) {
  if (pageText == null || pageText.trim().isEmpty) return '';
  final normalized = pageText.replaceAll(RegExp(r'\s+'), ' ').trim();
  final query = word.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (query.isEmpty) return '';
  final index = normalized.toLowerCase().indexOf(query.toLowerCase());
  if (index < 0) return '';
  final start = math.max(0, index - 90);
  final end = math.min(normalized.length, index + query.length + 120);
  return normalized.substring(start, end).trim();
}

/// Anchored floating popup shown directly above (or below near top edge) a
/// selected word inside [ReaderScreen].
class WordMeaningOverlay extends StatelessWidget {
  const WordMeaningOverlay({
    super.key,
    required this.word,
    required this.anchor,
    required this.palette,
    required this.loading,
    this.meaning,
    this.errorCode,
    this.usingSharedKey = false,
    required this.onClose,
    required this.onRetry,
    this.onConfigureKey,
  });

  final String word;
  final Offset anchor;
  final ReaderPalette palette;
  final bool loading;
  final String? meaning;
  final String? errorCode;
  final bool usingSharedKey;
  final VoidCallback onClose;
  final VoidCallback onRetry;
  final VoidCallback? onConfigureKey;

  String _errorMessage(AppStrings strings, String code) {
    return switch (code) {
      'not_configured' => strings['word_meaning_missing_key'],
      'invalid_key' => strings['word_meaning_invalid_key'],
      'rate_limited' => strings['word_meaning_rate_limited'],
      'network' => strings['word_meaning_network'],
      'too_long' => strings['word_meaning_too_long'],
      _ => strings['word_meaning_failed'],
    };
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final wordRtl = isMostlyRtl(word);
    final meaningText = meaning?.trim() ?? '';
    final meaningRtl =
        meaningText.isEmpty ? wordRtl : isMostlyRtl(meaningText);

    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final motionDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 180);

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        final maxHeight = constraints.maxHeight;
        final double cardWidth = math.min(
          340.0,
          math.max(220.0, maxWidth - 24.0),
        );
        final double left = (anchor.dx - (cardWidth / 2))
            .clamp(12.0, math.max(12.0, maxWidth - cardWidth - 12.0))
            .toDouble();
        final placeBelow = anchor.dy < 210.0 && maxHeight > 320.0;

        final card = Material(
          elevation: 12,
          shadowColor: Colors.black54,
          color: palette.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(
              color: palette.accent.withValues(alpha: 0.55),
              width: 1.4,
            ),
          ),
          child: Container(
            width: cardWidth,
            constraints: BoxConstraints(
              maxHeight: math.min(280.0, math.max(150.0, maxHeight * 0.45)),
            ),
            padding: const EdgeInsets.fromLTRB(14, 10, 10, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 18,
                      color: palette.accent,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        word,
                        textDirection:
                            wordRtl ? TextDirection.rtl : TextDirection.ltr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: palette.text,
                        ),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: strings['close'],
                      onPressed: onClose,
                      icon: Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: palette.mutedText,
                      ),
                    ),
                  ],
                ),
                Divider(height: 10, color: palette.divider),
                Flexible(
                  child: SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(
                        end: 4,
                        top: 4,
                      ),
                      child: AnimatedSwitcher(
                        duration: motionDuration,
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        child: loading
                            ? Row(
                                key: const ValueKey('loading'),
                                children: [
                                  SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: palette.accent,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      strings['word_meaning_loading'],
                                      style: TextStyle(
                                        fontFamily: 'Vazirmatn',
                                        fontSize: 14,
                                        color: palette.mutedText,
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : errorCode != null
                                ? Column(
                                    key: ValueKey('error:$errorCode'),
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Text(
                                        _errorMessage(strings, errorCode!),
                                        style: TextStyle(
                                          fontFamily: 'Vazirmatn',
                                          fontSize: 14,
                                          height: 1.55,
                                          color: errorCode == 'not_configured'
                                              ? palette.text
                                              : theme.colorScheme.error,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 6,
                                        children: [
                                          if ((errorCode == 'not_configured' ||
                                                  errorCode == 'invalid_key' ||
                                                  errorCode == 'rate_limited') &&
                                              onConfigureKey != null)
                                            FilledButton.icon(
                                              onPressed: onConfigureKey,
                                              icon: const Icon(
                                                Icons.vpn_key_rounded,
                                                size: 16,
                                              ),
                                              label: Text(
                                                strings['word_meaning_set_key'],
                                              ),
                                              style: FilledButton.styleFrom(
                                                visualDensity:
                                                    VisualDensity.compact,
                                              ),
                                            ),
                                          if (errorCode != 'too_long' &&
                                              errorCode != 'not_configured' &&
                                              errorCode != 'invalid_key')
                                            OutlinedButton.icon(
                                              onPressed: onRetry,
                                              icon: const Icon(
                                                Icons.refresh_rounded,
                                                size: 16,
                                              ),
                                              label: Text(strings['retry']),
                                              style: OutlinedButton.styleFrom(
                                                visualDensity:
                                                    VisualDensity.compact,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  )
                                : Column(
                                    key: ValueKey('result:$word'),
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Directionality(
                                        textDirection: meaningRtl
                                            ? TextDirection.rtl
                                            : TextDirection.ltr,
                                        child: SelectableText(
                                          meaningText,
                                          style: TextStyle(
                                            fontFamily: 'Vazirmatn',
                                            fontSize: 15,
                                            height: 1.7,
                                            color: palette.text,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        strings['word_meaning_title'],
                                        style: TextStyle(
                                          fontFamily: 'Vazirmatn',
                                          fontSize: 11,
                                          color: palette.mutedText,
                                        ),
                                      ),
                                      if (usingSharedKey &&
                                          onConfigureKey != null) ...[
                                        const SizedBox(height: 4),
                                        InkWell(
                                          onTap: onConfigureKey,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 3,
                                            ),
                                            child: Text(
                                              strings[
                                                  'word_meaning_shared_badge'],
                                              style: TextStyle(
                                                fontFamily: 'Vazirmatn',
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w600,
                                                color: palette.accent,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );

        final animatedCard = TweenAnimationBuilder<double>(
          duration: motionDuration,
          curve: Curves.easeOutCubic,
          tween: Tween(begin: reduceMotion ? 1.0 : 0.0, end: 1.0),
          builder: (context, t, child) => Opacity(
            opacity: t,
            child: Transform.scale(
              scale: 0.96 + (0.04 * t),
              alignment:
                  placeBelow ? Alignment.topCenter : Alignment.bottomCenter,
              child: child,
            ),
          ),
          child: card,
        );

        return Stack(
          children: [
            if (placeBelow)
              Positioned(
                left: left,
                top: (anchor.dy + 16.0)
                    .clamp(12.0, math.max(12.0, maxHeight - 160.0))
                    .toDouble(),
                child: animatedCard,
              )
            else
              Positioned(
                left: left,
                bottom: (maxHeight - anchor.dy + 14.0)
                    .clamp(12.0, math.max(12.0, maxHeight - 90.0))
                    .toDouble(),
                child: animatedCard,
              ),
          ],
        );
      },
    );
  }
}

/// Opens a FLAG_SECURE-protected dialog so any user can save or replace their
/// personal Gemini API key directly from the reader.
Future<bool> showGeminiApiKeyDialog(
  BuildContext context, {
  required SecureConfigStore store,
}) async {
  final existing = await store.loadUserGeminiApiKey();
  if (!context.mounted) return false;
  final saved = await showDialog<bool>(
    context: context,
    builder: (_) => _GeminiKeyDialog(store: store, initialKey: existing),
  );
  return saved == true;
}

enum FreeDictionaryNoticeChoice { usePersonalKey, continueFree, cancel }

/// Explains free-tier quota limits before the first translation/word lookup
/// when no personal API key has been saved yet.
Future<FreeDictionaryNoticeChoice> showFreeDictionaryNoticeDialog(
  BuildContext context, {
  required bool hasSharedKey,
}) async {
  final strings = context.strings;
  final choice = await showDialog<FreeDictionaryNoticeChoice>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      icon: const Icon(Icons.key_rounded),
      title: Text(strings['word_meaning_notice_title']),
      content: Text(
        hasSharedKey
            ? strings['word_meaning_notice_body']
            : strings['word_meaning_notice_no_key_body'],
        style: Theme.of(dialogContext).textTheme.bodyMedium?.copyWith(
          height: 1.65,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(
            dialogContext,
            hasSharedKey
                ? FreeDictionaryNoticeChoice.continueFree
                : FreeDictionaryNoticeChoice.cancel,
          ),
          child: Text(
            hasSharedKey
                ? strings['word_meaning_notice_continue']
                : strings['cancel'],
          ),
        ),
        FilledButton.icon(
          onPressed: () => Navigator.pop(
            dialogContext,
            FreeDictionaryNoticeChoice.usePersonalKey,
          ),
          icon: const Icon(Icons.vpn_key_outlined),
          label: Text(strings['word_meaning_notice_set_key']),
        ),
      ],
    ),
  );
  return choice ?? FreeDictionaryNoticeChoice.cancel;
}

class _GeminiKeyDialog extends StatefulWidget {
  const _GeminiKeyDialog({
    required this.store,
    required this.initialKey,
  });

  final SecureConfigStore store;
  final String initialKey;

  @override
  State<_GeminiKeyDialog> createState() => _GeminiKeyDialogState();
}

class _GeminiKeyDialogState extends State<_GeminiKeyDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialKey,
  );
  bool _obscure = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    ScreenSecurityService.acquire();
  }

  @override
  void dispose() {
    ScreenSecurityService.release();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final key = _controller.text.trim();
    if (key.isNotEmpty && RegExp(r'[\x00-\x1F\x7F\s]').hasMatch(key)) {
      setState(() => _error = context.strings['settings_gemini_key_invalid']);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.store.saveGeminiApiKey(key);
      if (mounted) Navigator.pop(context, true);
    } on FormatException {
      if (mounted) {
        setState(() => _error = context.strings['settings_gemini_key_invalid']);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return AlertDialog(
      title: Text(strings['settings_dictionary']),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              strings['settings_dictionary_desc'],
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _controller,
              obscureText: _obscure,
              autofocus: true,
              enableSuggestions: false,
              autocorrect: false,
              enableIMEPersonalizedLearning: false,
              textDirection: TextDirection.ltr,
              decoration: InputDecoration(
                labelText: strings['settings_gemini_key'],
                hintText: 'AIza... / AQ....',
                errorText: _error,
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _obscure = !_obscure),
                  tooltip: _obscure
                      ? strings['settings_show_password']
                      : strings['settings_hide_password'],
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_rounded
                        : Icons.visibility_off_rounded,
                  ),
                ),
              ),
              onSubmitted: (_) => _save(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: Text(strings['cancel']),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2.2),
                )
              : Text(strings['save']),
        ),
      ],
    );
  }
}

/// Converts a raw [WordMeaningException] to its canonical string code.
String wordMeaningErrorCode(Object error) {
  if (error is WordMeaningException) return error.code;
  return 'failed';
}
