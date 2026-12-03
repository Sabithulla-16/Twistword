import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/settings_repository.dart';
import '../../core/storage/storage_models.dart';
import '../../core/storage/storage_providers.dart';

/// Manages persisted [AppSettings] and notifies listeners (e.g. ThemeMode).
class SettingsNotifier extends Notifier<AppSettings> {
  late SettingsRepository _repo;

  @override
  AppSettings build() {
    _repo = ref.watch(settingsRepositoryProvider);
    return _repo.loadSettings();
  }

  Future<void> setSfx(bool enabled) async {
    state = state.copyWith(sfx: enabled);
    await _repo.saveSettings(state);
  }

  Future<void> setMusic(bool enabled) async {
    state = state.copyWith(music: enabled);
    await _repo.saveSettings(state);
  }

  Future<void> setVibration(bool enabled) async {
    state = state.copyWith(vibration: enabled);
    await _repo.saveSettings(state);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await _repo.saveSettings(state);
  }

  Future<void> setShowDefinitions(bool enabled) async {
    state = state.copyWith(showDefinitions: enabled);
    await _repo.saveSettings(state);
  }

  Future<void> setConfirmRestart(bool enabled) async {
    state = state.copyWith(confirmRestart: enabled);
    await _repo.saveSettings(state);
  }

  Future<void> setReadWordsAloud(bool enabled) async {
    state = state.copyWith(readWordsAloud: enabled);
    await _repo.saveSettings(state);
  }

  Future<void> setReadMeaning(bool enabled) async {
    state = state.copyWith(readMeaning: enabled);
    await _repo.saveSettings(state);
  }

  Future<void> setSpeechRate(SpeechRatePreset rate) async {
    state = state.copyWith(speechRate: rate);
    await _repo.saveSettings(state);
  }
}

final settingsNotifierProvider =
    NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);
