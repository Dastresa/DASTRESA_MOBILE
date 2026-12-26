/// Centralized URL & origin validation to prevent scheme downgrades,
/// credential/userinfo smuggling, and cloud metadata SSRF.
class UrlValidator {
  UrlValidator._();

  static final RegExp _unsafeWhitespaceOrCtrl = RegExp(r'[\x00-\x1F\x7F\s]');
  static final RegExp _controlChars = RegExp(r'[\x00-\x1F\x7F]');

  static const Set<String> _blockedMetadataHosts = {
    '169.254.169.254',
    'metadata.google.internal',
    'metadata.goog',
    '100.100.100.200',
  };

  /// Validates and parses an HTTPS base URL entered for backend APIs.
  /// Rejects control chars, whitespace, userinfo (`user:pass@host`),
  /// queries, fragments, non-HTTPS schemes, and cloud metadata endpoints.
  static Uri? parseSafeHttpsBaseUrl(String raw) {
    final trimmed = raw.trim().replaceAll(RegExp(r'/+$'), '');
    if (trimmed.isEmpty || _unsafeWhitespaceOrCtrl.hasMatch(trimmed)) {
      return null;
    }
    final uri = Uri.tryParse(trimmed);
    if (uri == null ||
        uri.scheme.toLowerCase() != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment) {
      return null;
    }
    if (_blockedMetadataHosts.contains(uri.host.toLowerCase())) {
      return null;
    }
    return uri;
  }

  /// Resolves [untrustedRef] against [baseUri] and verifies the result stays
  /// strictly HTTPS on the exact same host and port with no userinfo.
  static Uri? resolveSameOriginHttpsAsset(
    Uri baseUri,
    String untrustedRef,
  ) {
    final trimmed = untrustedRef.trim();
    if (trimmed.isEmpty || _controlChars.hasMatch(trimmed)) {
      return null;
    }
    final Uri resolved;
    try {
      resolved = baseUri.resolve(trimmed);
    } catch (_) {
      return null;
    }
    if (resolved.scheme.toLowerCase() != 'https' ||
        resolved.host.isEmpty ||
        resolved.userInfo.isNotEmpty ||
        resolved.host.toLowerCase() != baseUri.host.toLowerCase() ||
        resolved.port != baseUri.port) {
      return null;
    }
    if (_blockedMetadataHosts.contains(resolved.host.toLowerCase())) {
      return null;
    }
    return resolved;
  }
}
