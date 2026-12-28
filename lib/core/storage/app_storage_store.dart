import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'storage_models.dart';

/// Low-level corruption-safe JSON store over [SharedPreferences].
///
/// Whenever a stored JSON payload fails to parse, its raw string is preserved
/// in a companion `*_backup` key before any subsequent write can replace it.
/// An existing non-empty backup is never overwritten by a later bad payload.
class AppStorageStore {
  AppStorageStore(this._prefs);

  static const String dataKey = 'twistword_data_v1';
  static const String dataBackupKey = 'twistword_data_v1_backup';
  static const String activeSaveKey = 'twistword_active_save_v1';
  static const String activeSaveBackupKey = 'twistword_active_save_v1_backup';
  static const String activeDailyKey = 'twistword_active_daily_v1';
  static const String activeDailyBackupKey = 'twistword_active_daily_v1_backup';

  final SharedPreferences _prefs;
  final Map<String, Future<bool>> _pendingBackups = {};

  /// Returns the raw backed-up string for [backupKey], if one exists.
  String? readBackup(String backupKey) => _prefs.getString(backupKey);

  bool _isValidJsonMap(String raw) {
    try {
      return jsonDecode(raw) is Map<String, dynamic>;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _backupRawIfNeeded(String backupKey, String raw) async {
    final pending = _pendingBackups[backupKey];
    if (pending != null) {
      final pendingOk = await pending;
      if (!pendingOk) return false;
    }
    if (raw.isEmpty) return true;
    final existing = _prefs.getString(backupKey);
    if (existing != null && existing.isNotEmpty) {
      // Never overwrite an already-preserved backup with worse/later data.
      return true;
    }
    try {
      return await _prefs.setString(backupKey, raw);
    } catch (e, st) {
      debugPrint('Failed to write backup $backupKey: $e\n$st');
      return false;
    }
  }

  void _backupRawSync(String backupKey, String raw) {
    if (raw.isEmpty || _pendingBackups.containsKey(backupKey)) return;
    final existing = _prefs.getString(backupKey);
    if (existing != null && existing.isNotEmpty) {
      return;
    }
    final future = _prefs.setString(backupKey, raw).catchError((
      Object e,
      StackTrace st,
    ) {
      debugPrint('Failed to write backup $backupKey: $e\n$st');
      return false;
    });
    _pendingBackups[backupKey] = future;
    future.whenComplete(() {
      if (identical(_pendingBackups[backupKey], future)) {
        _pendingBackups.remove(backupKey);
      }
    });
  }

  AppSaveData readData() {
    final raw = _prefs.getString(dataKey);
    if (raw == null || raw.isEmpty) {
      return const AppSaveData();
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final ver = (decoded['version'] as num?)?.toInt();
        if (ver != null && ver >= 1 && ver <= AppSaveData.currentVersion) {
          return AppSaveData.fromJson(decoded);
        }
      }
      _backupRawSync(dataBackupKey, raw);
    } catch (e, st) {
      debugPrint('Failed to parse saved TwistWord data: $e\n$st');
      _backupRawSync(dataBackupKey, raw);
    }
    return const AppSaveData();
  }

  Future<void> writeData(AppSaveData data) async {
    try {
      final currentRaw = _prefs.getString(dataKey);
      if (currentRaw != null &&
          currentRaw.isNotEmpty &&
          !_isValidJsonMap(currentRaw)) {
        final backedUp = await _backupRawIfNeeded(dataBackupKey, currentRaw);
        if (!backedUp) {
          debugPrint('Aborting writeData because corrupt backup failed.');
          return;
        }
      }
      await _prefs.setString(dataKey, jsonEncode(data.toJson()));
    } catch (e, st) {
      debugPrint('Failed to write TwistWord data: $e\n$st');
    }
  }

  ActiveGameSave? readActiveSave() {
    final raw = _prefs.getString(activeSaveKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final parsed = ActiveGameSave.fromJson(decoded);
        if (parsed != null) return parsed;
      }
      _backupRawSync(activeSaveBackupKey, raw);
    } catch (e, st) {
      debugPrint('Failed to parse active game save: $e\n$st');
      _backupRawSync(activeSaveBackupKey, raw);
    }
    return null;
  }

  Future<void> writeActiveSave(ActiveGameSave save) async {
    try {
      final currentRaw = _prefs.getString(activeSaveKey);
      if (currentRaw != null &&
          currentRaw.isNotEmpty &&
          !_isValidJsonMap(currentRaw)) {
        final backedUp = await _backupRawIfNeeded(
          activeSaveBackupKey,
          currentRaw,
        );
        if (!backedUp) {
          debugPrint('Aborting writeActiveSave because corrupt backup failed.');
          return;
        }
      }
      await _prefs.setString(activeSaveKey, jsonEncode(save.toJson()));
    } catch (e, st) {
      debugPrint('Failed to write active game save: $e\n$st');
    }
  }

  Future<void> clearActiveSave() async {
    try {
      await _prefs.remove(activeSaveKey);
    } catch (e, st) {
      debugPrint('Failed to clear active game save: $e\n$st');
    }
  }

  ActiveDailySave? readActiveDailySave() {
    final raw = _prefs.getString(activeDailyKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final parsed = ActiveDailySave.fromJson(decoded);
        if (parsed != null) return parsed;
      }
      _backupRawSync(activeDailyBackupKey, raw);
    } catch (e, st) {
      debugPrint('Failed to parse active daily save: $e\n$st');
      _backupRawSync(activeDailyBackupKey, raw);
    }
    return null;
  }

  Future<void> writeActiveDailySave(ActiveDailySave save) async {
    try {
      final currentRaw = _prefs.getString(activeDailyKey);
      if (currentRaw != null &&
          currentRaw.isNotEmpty &&
          !_isValidJsonMap(currentRaw)) {
        final backedUp = await _backupRawIfNeeded(
          activeDailyBackupKey,
          currentRaw,
        );
        if (!backedUp) {
          debugPrint(
            'Aborting writeActiveDailySave because corrupt backup failed.',
          );
          return;
        }
      }
      await _prefs.setString(activeDailyKey, jsonEncode(save.toJson()));
    } catch (e, st) {
      debugPrint('Failed to write active daily save: $e\n$st');
    }
  }

  Future<void> clearActiveDailySave() async {
    try {
      await _prefs.remove(activeDailyKey);
    } catch (e, st) {
      debugPrint('Failed to clear active daily save: $e\n$st');
    }
  }
}
