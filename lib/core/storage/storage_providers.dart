import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_storage_store.dart';
import 'daily_repository.dart';
import 'game_save_repository.dart';
import 'progress_repository.dart';
import 'settings_repository.dart';

/// Must be overridden in `main.dart` with an initialized [SharedPreferences].
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden');
});

final appStorageStoreProvider = Provider<AppStorageStore>((ref) {
  return AppStorageStore(ref.watch(sharedPreferencesProvider));
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return PrefsSettingsRepository(ref.watch(appStorageStoreProvider));
});

final progressRepositoryProvider = Provider<ProgressRepository>((ref) {
  return PrefsProgressRepository(ref.watch(appStorageStoreProvider));
});

final gameSaveRepositoryProvider = Provider<GameSaveRepository>((ref) {
  return PrefsGameSaveRepository(ref.watch(appStorageStoreProvider));
});

final dailyRepositoryProvider = Provider<DailyRepository>((ref) {
  return PrefsDailyRepository(ref.watch(appStorageStoreProvider));
});

/// Injectable local clock for deterministic Daily Challenge & streak testing.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
