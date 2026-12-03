import 'app_storage_store.dart';
import 'storage_models.dart';

abstract interface class SettingsRepository {
  AppSettings loadSettings();
  Future<void> saveSettings(AppSettings settings);
  bool isOnboardingDone();
  Future<void> setOnboardingDone(bool done);
}

class PrefsSettingsRepository implements SettingsRepository {
  PrefsSettingsRepository(this._store);

  final AppStorageStore _store;

  @override
  AppSettings loadSettings() => _store.readData().settings;

  @override
  Future<void> saveSettings(AppSettings settings) async {
    final current = _store.readData();
    await _store.writeData(current.copyWith(settings: settings));
  }

  @override
  bool isOnboardingDone() => _store.readData().onboardingDone;

  @override
  Future<void> setOnboardingDone(bool done) async {
    final current = _store.readData();
    await _store.writeData(current.copyWith(onboardingDone: done));
  }
}
