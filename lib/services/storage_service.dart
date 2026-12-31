import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/game_settings.dart';
import '../models/game_state.dart';
import '../models/saved_game_entry.dart';

/// Persists settings and up to 10 local Saved Games via SharedPreferences.
class StorageService {
  StorageService._(this._prefs);

  static const _settingsKey = 'ludo_game_settings_v1';
  static const _legacyMatchKey = 'ludo_active_match_v1';
  static const _savedGamesKey = 'ludo_saved_games_v2';
  static const _maxSaves = 10;

  final SharedPreferences _prefs;

  static Future<StorageService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return StorageService._(prefs);
  }

  factory StorageService.fromPrefs(SharedPreferences prefs) =>
      StorageService._(prefs);

  GameSettings loadSettings() {
    final raw = _prefs.getString(_settingsKey);
    if (raw == null || raw.isEmpty) return const GameSettings();
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return GameSettings.fromJson(map);
    } catch (e) {
      debugPrint('Failed to decode settings, using defaults: $e');
      return const GameSettings();
    }
  }

  Future<void> saveSettings(GameSettings settings) async {
    try {
      await _prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
    } catch (e) {
      debugPrint('Failed to save settings: $e');
    }
  }

  /// Loads all saved matches sorted newest-first, migrating legacy single-slot saves automatically.
  List<SavedGameEntry> loadSavedGames() {
    final list = <SavedGameEntry>[];
    final rawList = _prefs.getString(_savedGamesKey);
    if (rawList != null && rawList.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawList) as List<dynamic>;
        for (final item in decoded) {
          try {
            list.add(SavedGameEntry.fromJson(item as Map<String, dynamic>));
          } catch (_) {
            // Skip any corrupted individual save without dropping healthy saves.
          }
        }
      } catch (e) {
        debugPrint('Failed to decode saved games list: $e');
      }
    } else {
      final legacy = _loadLegacyMatch();
      if (legacy != null) {
        list.add(
          SavedGameEntry(
            id: legacy.saveId,
            updatedAtMs: DateTime.now().millisecondsSinceEpoch,
            state: legacy,
          ),
        );
      }
    }
    list.sort((a, b) => b.updatedAtMs.compareTo(a.updatedAtMs));
    return list;
  }

  GameState? _loadLegacyMatch() {
    final raw = _prefs.getString(_legacyMatchKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return GameState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> upsertSavedGame(GameState state) async {
    try {
      final list = loadSavedGames()
          .where((e) => e.id != state.saveId)
          .toList();
      list.insert(
        0,
        SavedGameEntry(
          id: state.saveId,
          updatedAtMs: DateTime.now().millisecondsSinceEpoch,
          state: state,
        ),
      );
      if (list.length > _maxSaves) {
        list.removeRange(_maxSaves, list.length);
      }
      await _prefs.setString(
        _savedGamesKey,
        jsonEncode(list.map((e) => e.toJson()).toList()),
      );
      await _prefs.setString(_legacyMatchKey, jsonEncode(state.toJson()));
    } catch (e) {
      debugPrint('Failed to upsert saved game: $e');
    }
  }

  Future<void> deleteSavedGame(String id) async {
    try {
      final list = loadSavedGames().where((e) => e.id != id).toList();
      await _prefs.setString(
        _savedGamesKey,
        jsonEncode(list.map((e) => e.toJson()).toList()),
      );
      final legacy = _loadLegacyMatch();
      if (legacy != null && legacy.saveId == id) {
        await _prefs.remove(_legacyMatchKey);
      }
    } catch (e) {
      debugPrint('Failed to delete saved game: $e');
    }
  }

  // Convenience helpers kept clean for single-match callers & tests.
  GameState? loadActiveMatch() {
    final list = loadSavedGames();
    return list.isEmpty ? null : list.first.state;
  }

  Future<void> saveActiveMatch(GameState state) => upsertSavedGame(state);

  Future<void> clearActiveMatch() async {
    await _prefs.remove(_legacyMatchKey);
    await _prefs.remove(_savedGamesKey);
  }
}
