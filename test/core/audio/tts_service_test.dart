import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twistword/core/audio/audio_service.dart';
import 'package:twistword/core/audio/tts_service.dart';
import 'package:twistword/core/storage/storage_models.dart';

class _FakeTtsDriver implements TtsDriver {
  final List<String> spoken = [];
  int stopCount = 0;
  double? lastRate;
  VoidCallback? onComplete;

  @override
  Future<void> init({
    required VoidCallback onComplete,
    required VoidCallback onError,
  }) async {
    this.onComplete = onComplete;
  }

  @override
  Future<void> setLanguage(String lang) async {}

  @override
  Future<void> setSpeechRate(double rate) async {
    lastRate = rate;
  }

  @override
  Future<void> speak(String text) async {
    spoken.add(text);
  }

  @override
  Future<void> stop() async {
    stopCount++;
  }
}

void main() {
  test(
    'TtsService respects settings, interrupts previous, and ducks BGM',
    () async {
      var settings = const AppSettings(
        readWordsAloud: false,
        readMeaning: true,
        speechRate: SpeechRatePreset.normal,
      );
      final audio = AudioService(
        isSfxEnabled: () => false,
        isMusicEnabled: () => false,
        enabled: false,
      );
      final driver = _FakeTtsDriver();
      final tts = TtsService(
        audioService: audio,
        getSettings: () => settings,
        driver: driver,
      );

      // Disabled by default -> no-op unless forced
      await tts.speakWordAndMeaning('STAR', meaning: 'A bright star.');
      expect(driver.spoken, isEmpty);

      // Force speak (speaker icon tap) works and ducks BGM
      await tts.speakWordAndMeaning(
        'STAR',
        meaning: 'A bright star.',
        force: true,
      );
      expect(driver.spoken, ['STAR. A bright star.']);
      expect(
        driver.lastRate,
        TtsService.rateForPreset(SpeechRatePreset.normal),
      );
      expect(audio.isMusicDucked, isTrue);

      // Completion restores BGM
      driver.onComplete?.call();
      expect(audio.isMusicDucked, isFalse);

      // Enabled + readMeaning=false speaks only the word and uses fast rate
      settings = settings.copyWith(
        readWordsAloud: true,
        readMeaning: false,
        speechRate: SpeechRatePreset.fast,
      );
      await tts.speakWordAndMeaning('STONE', meaning: 'A hard rock.');
      expect(driver.spoken.last, 'STONE');
      expect(driver.lastRate, TtsService.rateForPreset(SpeechRatePreset.fast));

      // Second speak interrupts previous
      await tts.speakWordAndMeaning('WIND', meaning: 'Moving air.');
      expect(driver.stopCount, greaterThanOrEqualTo(1));

      await tts.stop();
      expect(tts.isSpeaking, isFalse);
      expect(audio.isMusicDucked, isFalse);
    },
  );
}
