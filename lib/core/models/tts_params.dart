import '../config/app_config.dart';

/// Positional parameters for the private Gradio `synthesize` endpoint:
/// `[text, speakerRef(null), temperature, eosThreshold, maxTokens,
///   voiceSec, joinSec, pauseSec]`.
class TtsParams {
  const TtsParams({
    this.temperature = AppConfig.ttsTemperature,
    this.eosThreshold = AppConfig.ttsEosThreshold,
    this.maxTokens = AppConfig.ttsMaxTokens,
    this.voiceSeconds = AppConfig.ttsVoiceSeconds,
    this.joinSeconds = AppConfig.ttsJoinSeconds,
    this.pauseSeconds = AppConfig.ttsPauseSeconds,
  });

  final double temperature;
  final double eosThreshold;
  final int maxTokens;
  final double voiceSeconds;
  final double joinSeconds;
  final double pauseSeconds;

  List<Object?> toApiData(String text) => [
        text,
        null,
        temperature,
        eosThreshold,
        maxTokens,
        voiceSeconds,
        joinSeconds,
        pauseSeconds,
      ];

  /// Deterministic representation used for SHA-256 cache keys.
  String get cacheKeyPart =>
      '$temperature|$eosThreshold|$maxTokens|$voiceSeconds|$joinSeconds|$pauseSeconds';
}
