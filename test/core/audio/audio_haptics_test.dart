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
    await audio.setMusicDucked(true);
    await audio.stopMusic();
    await audio.dispose();
  });
}
