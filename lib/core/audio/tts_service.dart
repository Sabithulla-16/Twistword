import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../../features/settings/settings_notifier.dart';
import '../storage/storage_models.dart';
import 'audio_service.dart';

/// Platform-agnostic TTS driver interface for testability.
abstract class TtsDriver {
  Future<void> init({
    required VoidCallback onComplete,
    required VoidCallback onError,
  });
  Future<void> setLanguage(String lang);
  Future<void> setSpeechRate(double rate);
  Future<void> speak(String text);
  Future<void> stop();
}

class FlutterTtsDriver implements TtsDriver {
  FlutterTtsDriver([FlutterTts? tts]) : _tts = tts ?? FlutterTts();

  final FlutterTts _tts;

  @override
  Future<void> init({
    required VoidCallback onComplete,
    required VoidCallback onError,
  }) async {
    _tts.setCompletionHandler(onComplete);
    _tts.setCancelHandler(onComplete);
    _tts.setErrorHandler((_) => onError());
  }

  @override
  Future<void> setLanguage(String lang) => _tts.setLanguage(lang);

  @override
  Future<void> setSpeechRate(double rate) => _tts.setSpeechRate(rate);

  @override
  Future<void> speak(String text) => _tts.speak(text);

  @override
  Future<void> stop() => _tts.stop();
}

/// Offline text-to-speech service that reads words and meanings aloud,
/// interrupts previous utterances, ducks BGM, and falls back gracefully.
class TtsService {
  TtsService({
    required AudioService audioService,
    required AppSettings Function() getSettings,
    TtsDriver? driver,
    bool enabled = true,
  }) : _audio = audioService,
       _getSettings = getSettings,
       _driver = driver,
       _enabled = enabled;

  final AudioService _audio;
  final AppSettings Function() _getSettings;
  TtsDriver? _driver;
  final bool _enabled;

  bool _initialized = false;
  bool _available = true;
  bool _isSpeaking = false;

  bool get isAvailable => _available;
  bool get isSpeaking => _isSpeaking;

  static double rateForPreset(SpeechRatePreset preset) => switch (preset) {
    SpeechRatePreset.slow => 0.36,
    SpeechRatePreset.normal => 0.50,
    SpeechRatePreset.fast => 0.65,
  };

  Future<bool> _ensureInit() async {
    if (!_enabled || !_available) return false;
    if (_initialized) return true;
    try {
      final driver = _driver ??= FlutterTtsDriver();
      await driver.init(onComplete: _onFinish, onError: _onFinish);
      await driver.setLanguage('en-US');
      _initialized = true;
      return true;
    } catch (e) {
      _available = false;
      debugPrint('[TtsService] unavailable: $e');
      return false;
    }
  }

  void _onFinish() {
    _isSpeaking = false;
    _audio.setMusicDucked(false, reason: 'tts');
  }

  Future<void> speakWordAndMeaning(
    String word, {
    String? meaning,
    bool force = false,
  }) async {
    final settings = _getSettings();
    if (!force && !settings.readWordsAloud) return;
    if (!await _ensureInit()) return;

    await stop();

    final includeMeaning =
        (force || settings.readMeaning) &&
        meaning != null &&
        meaning.trim().isNotEmpty;
    final text = includeMeaning ? '$word. $meaning' : word;

    try {
      _isSpeaking = true;
      await _audio.setMusicDucked(true, reason: 'tts');
      await _driver!.setSpeechRate(rateForPreset(settings.speechRate));
      await _driver!.speak(text);
    } catch (e) {
      _isSpeaking = false;
      _available = false;
      await _audio.setMusicDucked(false, reason: 'tts');
      debugPrint('[TtsService] speak error: $e');
    }
  }

  Future<void> stop() async {
    if (!_isSpeaking) {
      await _audio.setMusicDucked(false, reason: 'tts');
      return;
    }
    _isSpeaking = false;
    try {
      await _driver?.stop();
    } catch (e) {
      debugPrint('[TtsService] stop error: $e');
    } finally {
      await _audio.setMusicDucked(false, reason: 'tts');
    }
  }
}

final ttsServiceProvider = Provider<TtsService>((ref) {
  final service = TtsService(
    audioService: ref.read(audioServiceProvider),
    getSettings: () => ref.read(settingsNotifierProvider),
  );

  ref.listen<bool>(settingsNotifierProvider.select((s) => s.readWordsAloud), (
    prev,
    next,
  ) {
    if (!next) {
      service.stop();
    }
  });

  ref.onDispose(() {
    service.stop();
  });

  return service;
});
