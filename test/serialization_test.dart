import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_offline/models/game_settings.dart';
import 'package:ludo_offline/models/game_state.dart';
import 'package:ludo_offline/models/ludo_enums.dart';
import 'package:ludo_offline/models/undo_snapshot.dart';
import 'package:ludo_offline/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('GameSettings JSON round-trip and SharedPreferences persistence', () async {
    SharedPreferences.setMockInitialValues({});
    final storage = await StorageService.create();

    const custom = GameSettings(
      soundEnabled: false,
      undoLimitMode: UndoLimitMode.perTurn,
      threeSixesForfeitEnabled: false,
    );
    await storage.saveSettings(custom);
    final loaded = storage.loadSettings();

    expect(loaded.soundEnabled, isFalse);
    expect(loaded.undoLimitMode, UndoLimitMode.perTurn);
    expect(loaded.threeSixesForfeitEnabled, isFalse);
  });

  test('GameState + UndoSnapshot round-trip preserves exact positions and undo counts', () async {
    SharedPreferences.setMockInitialValues({});
    final storage = await StorageService.create();

    var state = GameState.newMatch(gameMode: GameMode.passAndPlay, playerCount: 3);
    final players = List.of(state.players);
    players[0] = players[0].copyWith(
      tokenSteps: [14, -1, 52, 56],
      undoUsedInMatch: true,
      undoUsedInTurn: false,
    );
    state = state.copyWith(
      players: players,
      currentPlayerIndex: 1,
      turnPhase: TurnPhase.awaitingRoll,
      diceValue: 5,
      consecutiveSixes: 1,
      finishOrder: const [],
      lastUndoSnapshot: const UndoSnapshot(
        ownerPlayerIndex: 0,
        diceValue: 5,
        consecutiveSixes: 1,
        playerTokenSteps: [
          [9, -1, 52, 56],
          [-1, -1, -1, -1],
          [20, -1, -1, -1],
          [-1, -1, -1, -1],
        ],
        finishOrder: [],
        movedTokenIndex: 0,
        fromStep: 9,
        toStep: 14,
        capturedPlayerIndex: 2,
        capturedTokenIndex: 0,
      ),
    );

    // Confirm raw JSON round-trip too.
    final decoded = GameState.fromJson(
      jsonDecode(jsonEncode(state.toJson())) as Map<String, dynamic>,
    );
    await storage.saveActiveMatch(decoded);
    final loaded = storage.loadActiveMatch()!;

    expect(loaded.gameMode, GameMode.passAndPlay);
    expect(loaded.playerCount, 3);
    expect(loaded.currentPlayerIndex, 1);
    expect(loaded.diceValue, 5);
    expect(loaded.players[0].tokenSteps, [14, -1, 52, 56]);
    expect(loaded.players[0].undoUsedInMatch, isTrue);
    expect(loaded.lastUndoSnapshot?.capturedPlayerIndex, 2);
    expect(loaded.lastUndoSnapshot?.playerTokenSteps[0], [9, -1, 52, 56]);
  });
}
