import 'dart:io';

import 'package:flutter/foundation.dart';

class PdfFileValidationResult {
  const PdfFileValidationResult._({
    required this.isValid,
    required this.sanitizedTitle,
  });

  const PdfFileValidationResult.valid(String title)
      : this._(isValid: true, sanitizedTitle: title);

  const PdfFileValidationResult.invalid([String title = 'document.pdf'])
      : this._(isValid: false, sanitizedTitle: title);

  final bool isValid;
  final String sanitizedTitle;
}

/// Validates untrusted PDF file paths received from external share intents or
/// pickers before handing them to the native PDFium parser.
class PdfFileGuard {
  PdfFileGuard._();

  static const int maxPdfFileBytes = 250 * 1024 * 1024;
  static final RegExp _unsafeTitleChars = RegExp(
    r'[\x00-\x1F\x7F\u200E\u200F\u202A-\u202E\u2066-\u2069]',
  );

  static const List<String> _restrictedPathSegments = [
    '/shared_prefs/',
    '/databases/',
    '/tts_cache/',
    '/no_backup/',
  ];

  static const List<String> _restrictedExtensions = [
    '.jks',
    '.keystore',
    '.xml',
    '.db',
    '.sqlite',
    '.properties',
  ];

  /// Removes terminal control and Unicode directional override characters
  /// (e.g. RTLO U+202E spoofing) from document titles.
  static String sanitizeDisplayTitle(String rawPathOrTitle) {
    final base = rawPathOrTitle.split(RegExp(r'[/\\]')).last;
    final cleaned = base.replaceAll(_unsafeTitleChars, '').trim();
    return cleaned.isEmpty ? 'document.pdf' : cleaned;
  }

  /// Checks whether [path] points into private app config/secret storage or has
  /// a restricted non-document extension.
  static bool isRestrictedInternalPath(String path) {
    final normalized = path.replaceAll('\\', '/').toLowerCase();
    for (final segment in _restrictedPathSegments) {
      if (normalized.contains(segment)) return true;
    }
    for (final ext in _restrictedExtensions) {
      if (normalized.endsWith(ext)) return true;
    }
    return false;
  }

  /// Verifies the first 1024 bytes contain the `%PDF-` magic header.
  static Future<bool> hasValidPdfHeader(File file) async {
    try {
      final raf = await file.open();
      try {
        final headerBytes = await raf.read(1024);
        if (headerBytes.length < 5) return false;
        // Match `%PDF-` (0x25, 0x50, 0x44, 0x46, 0x2D).
        for (var i = 0; i <= headerBytes.length - 5; i++) {
          if (headerBytes[i] == 0x25 &&
              headerBytes[i + 1] == 0x50 &&
              headerBytes[i + 2] == 0x44 &&
              headerBytes[i + 3] == 0x46 &&
              headerBytes[i + 4] == 0x2D) {
            return true;
          }
        }
        return false;
      } finally {
        await raf.close();
      }
    } catch (_) {
      return false;
    }
  }

  /// Validates a candidate PDF path at the trust boundary before parsing.
  static Future<PdfFileValidationResult> validateLocalFile(String path) async {
    if (path.isEmpty || path.contains('\x00')) {
      return const PdfFileValidationResult.invalid();
    }
    final title = sanitizeDisplayTitle(path);
    if (kIsWeb) {
      return PdfFileValidationResult.valid(title);
    }

    if (isRestrictedInternalPath(path)) {
      return PdfFileValidationResult.invalid(title);
    }

    try {
      final entityType = await FileSystemEntity.type(path, followLinks: false);
      if (entityType == FileSystemEntityType.notFound) {
        return PdfFileValidationResult.invalid(title);
      }

      final file = File(path);
      final resolvedPath = await file.resolveSymbolicLinks();
      if (isRestrictedInternalPath(resolvedPath)) {
        return PdfFileValidationResult.invalid(title);
      }

      final resolvedFile = File(resolvedPath);
      final stat = await resolvedFile.stat();
      if (stat.type != FileSystemEntityType.file ||
          stat.size <= 8 ||
          stat.size > maxPdfFileBytes) {
        return PdfFileValidationResult.invalid(title);
      }

      if (!await hasValidPdfHeader(resolvedFile)) {
        return PdfFileValidationResult.invalid(title);
      }
      return PdfFileValidationResult.valid(title);
    } catch (_) {
      return PdfFileValidationResult.invalid(title);
    }
  }
}
