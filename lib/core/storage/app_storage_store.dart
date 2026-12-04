import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'storage_models.dart';

/// Low-level corruption-safe JSON store over [SharedPreferences].
class AppStorageStore {
  AppStorageStore(this._prefs);

  static const String dataKey = 'twistword_data_v1';
  static const String activeSaveKey = 'twistword_active_save_v1';
  static const String activeDailyKey = 'twistword_active_daily_v1';

  final SharedPreferences _prefs;

  AppSaveData readData() {
    final raw = _prefs.getString(dataKey);
    if (raw == null || raw.isEmpty) {
      return const AppSaveData();
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return AppSaveData.fromJson(decoded);
      }
    } catch (e, st) {
      debugPrint('Failed to parse saved TwistWord data: $e\n$st');
    }
    return const AppSaveData();
  }

  Future<void> writeData(AppSaveData data) async {
    try {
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
        return ActiveGameSave.fromJson(decoded);
      }
    } catch (e, st) {
      debugPrint('Failed to parse active game save: $e\n$st');
    }
    return null;
  }

  Future<void> writeActiveSave(ActiveGameSave save) async {
    try {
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
        return ActiveDailySave.fromJson(decoded);
      }
    } catch (e, st) {
      debugPrint('Failed to parse active daily save: $e\n$st');
    }
    return null;
  }

  Future<void> writeActiveDailySave(ActiveDailySave save) async {
    try {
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
