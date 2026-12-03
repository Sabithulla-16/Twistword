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

/// Manages sound effects and background music, respecting user settings and
/// failing gracefully if audio assets are unavailable or uninitialized.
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

  static const String musicAssetPath = 'audio/bgm.wav';

  Future<void> playSfx(SoundEffect effect) async {
    if (!_enabled || !_isSfxEnabled()) return;
    try {
      final player = _sfxPlayer ??= AudioPlayer();
      await player.stop();
      await player.play(AssetSource(effect.assetPath), volume: 0.7);
    } catch (e) {
      debugPrint('AudioService.playSfx(${effect.name}) skipped: $e');
    }
  }

  Future<void> startMusic() async {
    if (!_enabled || !_isMusicEnabled() || _musicPlaying) return;
    try {
      final player = _musicPlayer ??= AudioPlayer();
      await player.setReleaseMode(ReleaseMode.loop);
      await player.play(AssetSource(musicAssetPath), volume: 0.25);
      _musicPlaying = true;
    } catch (e) {
      debugPrint('AudioService.startMusic skipped: $e');
    }
  }

  Future<void> stopMusic() async {
    if (!_musicPlaying) return;
    _musicPlaying = false;
    try {
      await _musicPlayer?.stop();
    } catch (e) {
      debugPrint('AudioService.stopMusic skipped: $e');
    }
  }

  Future<void> setMusicDucked(bool ducked) async {
    if (!_enabled || !_musicPlaying) return;
    try {
      await _musicPlayer?.setVolume(ducked ? 0.08 : 0.25);
    } catch (e) {
      debugPrint('AudioService.setMusicDucked skipped: $e');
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
