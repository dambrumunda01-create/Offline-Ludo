import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/game_settings.dart';
import '../models/game_state.dart';

/// Persists ongoing match state, undo snapshot, rule toggles, and sound setting locally.
class StorageService {
  StorageService._(this._prefs);

  static const _settingsKey = 'ludo_game_settings_v1';
  static const _matchKey = 'ludo_active_match_v1';

  final SharedPreferences _prefs;

  static Future<StorageService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return StorageService._(prefs);
  }

  /// Creates a wrapper around an injected [SharedPreferences] instance (useful in tests).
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

  GameState? loadActiveMatch() {
    final raw = _prefs.getString(_matchKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return GameState.fromJson(map);
    } catch (e) {
      debugPrint('Failed to decode saved match, clearing corrupt entry: $e');
      _prefs.remove(_matchKey);
      return null;
    }
  }

  Future<void> saveActiveMatch(GameState state) async {
    try {
      await _prefs.setString(_matchKey, jsonEncode(state.toJson()));
    } catch (e) {
      debugPrint('Failed to save active match: $e');
    }
  }

  Future<void> clearActiveMatch() async {
    try {
      await _prefs.remove(_matchKey);
    } catch (e) {
      debugPrint('Failed to clear saved match: $e');
    }
  }
}
