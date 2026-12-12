const String _persianDigits = '۰۱۲۳۴۵۶۷۸۹';

/// Replaces Latin digits with Persian ones for a native reading experience.
String toPersianDigits(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    final char = String.fromCharCode(rune);
    final index = int.tryParse(char);
    buffer.write(index == null ? char : _persianDigits[index]);
  }
  return buffer.toString();
}

/// True when the text is predominantly Arabic-script, used to choose a
/// suitable text direction for mixed content.
bool isMostlyRtl(String text) {
  var rtl = 0;
  var ltr = 0;
  for (final rune in text.runes) {
    if ((rune >= 0x0600 && rune <= 0x06FF) ||
        (rune >= 0x0750 && rune <= 0x077F) ||
        (rune >= 0xFB50 && rune <= 0xFDFF) ||
        (rune >= 0xFE70 && rune <= 0xFEFF)) {
      rtl++;
    } else if ((rune >= 0x41 && rune <= 0x5A) ||
        (rune >= 0x61 && rune <= 0x7A)) {
      ltr++;
    }
  }
  return rtl >= ltr;
}

/// Normalizes Arabic/Persian letter variants before synthesis while
/// preserving offsets used for paragraph highlighting.
String normalizeForSpeech(String input) {
  return input
      .replaceAll('\u064A', '\u06CC') // Arabic yeh -> Persian yeh
      .replaceAll('\u0643', '\u06A9') // Arabic kaf -> Persian kaf
      .replaceAll(RegExp(r'[\u200D\uFEFF]'), '')
      .replaceAll(RegExp(r'\r\n'), '\n')
      .trim();
}
