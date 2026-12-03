import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/settings/settings_notifier.dart';

/// Wraps [HapticFeedback] while respecting the user's vibration setting.
class HapticsService {
  const HapticsService({
    required bool Function() isEnabled,
    Future<void> Function()? onLight,
    Future<void> Function()? onMedium,
    Future<void> Function()? onHeavy,
    Future<void> Function()? onSelection,
  }) : _isEnabled = isEnabled,
       _onLight = onLight ?? HapticFeedback.lightImpact,
       _onMedium = onMedium ?? HapticFeedback.mediumImpact,
       _onHeavy = onHeavy ?? HapticFeedback.heavyImpact,
       _onSelection = onSelection ?? HapticFeedback.selectionClick;

  final bool Function() _isEnabled;
  final Future<void> Function() _onLight;
  final Future<void> Function() _onMedium;
  final Future<void> Function() _onHeavy;
  final Future<void> Function() _onSelection;

  Future<void> light() async {
    if (!_isEnabled()) return;
    await _onLight();
  }

  Future<void> medium() async {
    if (!_isEnabled()) return;
    await _onMedium();
  }

  Future<void> heavy() async {
    if (!_isEnabled()) return;
    await _onHeavy();
  }

  Future<void> selection() async {
    if (!_isEnabled()) return;
    await _onSelection();
  }
}

final hapticsServiceProvider = Provider<HapticsService>((ref) {
  return HapticsService(
    isEnabled: () => ref.read(settingsNotifierProvider).vibration,
  );
});
