class TtsCredentials {
  const TtsCredentials({
    required this.baseUrl,
    required this.username,
    required this.password,
  });

  final String baseUrl;
  final String username;
  final String password;

  bool get isConfigured =>
      baseUrl.trim().isNotEmpty &&
      username.trim().isNotEmpty &&
      password.isNotEmpty;
}

class AppSecrets {
  const AppSecrets({
    this.ttsCredentials = const TtsCredentials(
      baseUrl: '',
      username: '',
      password: '',
    ),
    this.summaryBaseUrl = '',
    this.summaryApiKey = '',
    this.settingsPinHash = '',
  });

  final TtsCredentials ttsCredentials;

  /// Optional override for the summary backend; empty means app default.
  final String summaryBaseUrl;

  /// Optional personal key (sent only to the selected backend).
  final String summaryApiKey;

  /// SHA-256 of the caregiver PIN; empty means no lock.
  final String settingsPinHash;

  bool get hasPin => settingsPinHash.isNotEmpty;
}
