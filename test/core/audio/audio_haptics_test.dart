import 'package:flutter_test/flutter_test.dart';
import 'package:twistword/core/audio/audio_service.dart';
import 'package:twistword/core/haptics/haptics_service.dart';

void main() {
  test('HapticsService respects enabled flag', () async {
    var enabled = true;
    var lightCount = 0;
    var selectionCount = 0;

    final haptics = HapticsService(
      isEnabled: () => enabled,
      onLight: () async => lightCount++,
      onSelection: () async => selectionCount++,
    );

    await haptics.light();
    await haptics.selection();
    expect(lightCount, 1);
    expect(selectionCount, 1);

    enabled = false;
    await haptics.light();
    await haptics.selection();
    expect(lightCount, 1);
    expect(selectionCount, 1);
  });

  test('AudioService no-ops safely when disabled or assets missing', () async {
    final audio = AudioService(
      isSfxEnabled: () => true,
      isMusicEnabled: () => true,
      enabled: false,
    );

    await audio.playSfx(SoundEffect.tap);
    await audio.startMusic();
    await audio.pauseMusic();
    await audio.resumeMusic();
    await audio.setMusicDucked(true, reason: 'pause');
    await audio.setMusicDucked(true, reason: 'tts');
    expect(audio.isMusicDucked, isTrue);
    await audio.setMusicDucked(false, reason: 'pause');
    expect(audio.isMusicDucked, isTrue);
    await audio.setMusicDucked(false, reason: 'tts');
    expect(audio.isMusicDucked, isFalse);
    await audio.stopMusic();
    await audio.dispose();
  });

  test('AudioService syncWithSettings respects music setting', () async {
    var musicOn = false;
    final audio = AudioService(
      isSfxEnabled: () => true,
      isMusicEnabled: () => musicOn,
      enabled: false,
    );
    await audio.syncWithSettings();
    expect(audio.isMusicPlaying, isFalse);
  });
}
