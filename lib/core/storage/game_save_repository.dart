import 'app_storage_store.dart';
import 'storage_models.dart';

abstract interface class GameSaveRepository {
  ActiveGameSave? loadActiveSave();
  Future<void> saveActiveGame(ActiveGameSave save);
  Future<void> clearActiveSave();
}

class PrefsGameSaveRepository implements GameSaveRepository {
  PrefsGameSaveRepository(this._store);

  final AppStorageStore _store;

  @override
  ActiveGameSave? loadActiveSave() => _store.readActiveSave();

  @override
  Future<void> saveActiveGame(ActiveGameSave save) =>
      _store.writeActiveSave(save);

  @override
  Future<void> clearActiveSave() => _store.clearActiveSave();
}
