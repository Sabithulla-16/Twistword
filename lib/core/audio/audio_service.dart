import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/settings/settings_notifier.dart';

enum SoundEffect {
  tap('audio/tap.wav'),
  select('audio/select.wav'),
  valid('audio/valid.wav'),
  invalid('audio/invalid.wav'),
  clear('audio/clear.wav'),
  levelComplete('audio/level_complete.wav'),
  levelFail('audio/level_fail.wav'),
  button('audio/button.wav');

  const SoundEffect(this.assetPath);
  final String assetPath;
}

/// Manages sound effects and background music with dedicated players, Android
/// audio focus configuration, lifecycle pause/resume, and Pause/TTS ducking.
class AudioService {
  AudioService({
    required bool Function() isSfxEnabled,
    required bool Function() isMusicEnabled,
    AudioPlayer? sfxPlayer,
    AudioPlayer? musicPlayer,
    bool enabled = true,
  }) : _isSfxEnabled = isSfxEnabled,
       _isMusicEnabled = isMusicEnabled,
       _sfxPlayer = sfxPlayer,
       _musicPlayer = musicPlayer,
       _enabled = enabled;

  final bool Function() _isSfxEnabled;
  final bool Function() _isMusicEnabled;
  AudioPlayer? _sfxPlayer;
  AudioPlayer? _musicPlayer;
  final bool _enabled;

  bool _musicPlaying = false;
  bool _musicPaused = false;
  bool _audioContextConfigured = false;
  final Set<String> _duckReasons = {};
  final List<String> _debugLog = [];

  static const String musicAssetPath = 'audio/bgm.wav';
  static const double musicVolume = 0.40;
  static const double duckedMusicVolume = 0.12;
  static const double sfxVolume = 0.72;

  bool get isMusicPlaying => _musicPlaying;
  bool get isMusicPaused => _musicPaused;
  bool get isMusicDucked => _duckReasons.isNotEmpty;
  List<String> get debugLog => List.unmodifiable(_debugLog);

  void _log(String msg) {
    final entry = '${DateTime.now().toIso8601String()} $msg';
    if (_debugLog.length >= 100) {
      _debugLog.removeAt(0);
    }
    _debugLog.add(entry);
    debugPrint('[AudioService] $msg');
  }

  Future<AudioPlayer> _ensureMusicPlayer() async {
    final player = _musicPlayer ??= AudioPlayer(playerId: 'twistword_bgm');
    if (!_audioContextConfigured) {
      _audioContextConfigured = true;
      try {
        await player.setAudioContext(
          AudioContext(
            android: const AudioContextAndroid(
              isSpeakerphoneOn: false,
              stayAwake: false,
              contentType: AndroidContentType.music,
              usageType: AndroidUsageType.game,
              audioFocus: AndroidAudioFocus.gain,
            ),
            iOS: AudioContextIOS(
              category: AVAudioSessionCategory.ambient,
              options: const {AVAudioSessionOptions.mixWithOthers},
            ),
          ),
        );
      } catch (e) {
        _log('music setAudioContext skipped: $e');
      }
    }
    return player;
  }

  Future<AudioPlayer> _ensureSfxPlayer() async {
    final existed = _sfxPlayer != null;
    final player = _sfxPlayer ??= AudioPlayer(playerId: 'twistword_sfx');
    if (!existed) {
      try {
        await player.setAudioContext(
          AudioContext(
            android: const AudioContextAndroid(
              isSpeakerphoneOn: false,
              stayAwake: false,
              contentType: AndroidContentType.sonification,
              usageType: AndroidUsageType.game,
              audioFocus: AndroidAudioFocus.none,
            ),
            iOS: AudioContextIOS(
              category: AVAudioSessionCategory.ambient,
              options: const {AVAudioSessionOptions.mixWithOthers},
            ),
          ),
        );
      } catch (e) {
        _log('sfx setAudioContext skipped: $e');
      }
    }
    return player;
  }

  double get _targetMusicVolume =>
      _duckReasons.isNotEmpty ? duckedMusicVolume : musicVolume;

  Future<void> playSfx(SoundEffect effect) async {
    if (!_enabled || !_isSfxEnabled()) return;
    try {
      final player = await _ensureSfxPlayer();
      await player.stop();
      await player.play(AssetSource(effect.assetPath), volume: sfxVolume);
    } catch (e) {
      _log('playSfx(${effect.name}) error: $e');
    }
  }

  Future<void> startMusic() async {
    if (!_enabled || !_isMusicEnabled()) return;
    if (_musicPlaying && !_musicPaused) return;
    try {
      final player = await _ensureMusicPlayer();
      if (_musicPaused) {
        await player.setVolume(_targetMusicVolume);
        await player.resume();
        _musicPaused = false;
        _musicPlaying = true;
        _log('BGM resumed');
        return;
      }
      await player.setReleaseMode(ReleaseMode.loop);
      await player.setVolume(_targetMusicVolume);
      await player.play(
        AssetSource(musicAssetPath),
        volume: _targetMusicVolume,
      );
      _musicPlaying = true;
      _musicPaused = false;
      _log('BGM started ($musicAssetPath @ $_targetMusicVolume)');
    } catch (e) {
      _log('startMusic error: $e');
    }
  }

  Future<void> pauseMusic() async {
    if (!_enabled || !_musicPlaying || _musicPaused) return;
    try {
      await _musicPlayer?.pause();
      _musicPaused = true;
      _log('BGM paused (lifecycle)');
    } catch (e) {
      _log('pauseMusic error: $e');
    }
  }

  Future<void> resumeMusic() async {
    if (!_enabled || !_isMusicEnabled() || !_musicPaused) return;
    await startMusic();
  }

  Future<void> stopMusic() async {
    if (!_musicPlaying && !_musicPaused) return;
    _musicPlaying = false;
    _musicPaused = false;
    try {
      await _musicPlayer?.stop();
      _log('BGM stopped');
    } catch (e) {
      _log('stopMusic error: $e');
    }
  }

  Future<void> setMusicDucked(bool ducked, {String reason = 'pause'}) async {
    if (ducked) {
      _duckReasons.add(reason);
    } else {
      _duckReasons.remove(reason);
    }
    if (!_enabled || !_musicPlaying) return;
    try {
      await _musicPlayer?.setVolume(_targetMusicVolume);
      _log('BGM volume=$_targetMusicVolume (ducked=$_duckReasons)');
    } catch (e) {
      _log('setMusicDucked error: $e');
    }
  }

  Future<void> syncWithSettings() async {
    if (_isMusicEnabled()) {
      await startMusic();
    } else {
      await stopMusic();
    }
  }

  Future<void> dispose() async {
    try {
      await _sfxPlayer?.dispose();
      await _musicPlayer?.dispose();
    } catch (_) {}
  }
}

final audioServiceProvider = Provider<AudioService>((ref) {
  final service = AudioService(
    isSfxEnabled: () => ref.read(settingsNotifierProvider).sfx,
    isMusicEnabled: () => ref.read(settingsNotifierProvider).music,
  );

  ref.listen<bool>(settingsNotifierProvider.select((s) => s.music), (
    prev,
    next,
  ) {
    service.syncWithSettings();
  });

  ref.onDispose(() {
    service.dispose();
  });

  return service;
});
