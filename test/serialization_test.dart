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

  test('GameSettings JSON round-trip persists sound, haptics, theme, skin, and rules', () async {
    SharedPreferences.setMockInitialValues({});
    final storage = await StorageService.create();

    const custom = GameSettings(
      soundEnabled: false,
      hapticsEnabled: false,
      undoLimitMode: UndoLimitMode.perTurn,
      threeSixesForfeitEnabled: false,
      labelRotationEnabled: false,
      selectedTokenSkin: TokenSkin.crownPawn,
      selectedTheme: BoardThemeId.royalWood,
    );
    await storage.saveSettings(custom);
    final loaded = storage.loadSettings();

    expect(loaded.soundEnabled, isFalse);
    expect(loaded.hapticsEnabled, isFalse);
    expect(loaded.undoLimitMode, UndoLimitMode.perTurn);
    expect(loaded.threeSixesForfeitEnabled, isFalse);
    expect(loaded.labelRotationEnabled, isFalse);
    expect(loaded.selectedTokenSkin, TokenSkin.crownPawn);
    expect(loaded.selectedTheme, BoardThemeId.royalWood);
  });

  test('GameState + UndoSnapshot round-trip preserves Team Up/Quick/One Token Out and multi-saves', () async {
    SharedPreferences.setMockInitialValues({});
    final storage = await StorageService.create();

    var stateA = GameState.newMatch(
      saveId: 'save_a',
      gameMode: GameMode.passAndPlay,
      gameRule: GameRule.teamUp,
      oneTokenOut: true,
      tokenSkin: TokenSkin.starCoin,
      boardTheme: BoardThemeId.midnightDark,
      customNames: {0: 'Alice', 1: 'Bob', 2: 'Cara', 3: 'Dan'},
    );
    final players = List.of(stateA.players);
    players[0] = players[0].copyWith(
      tokenSteps: [14, -1, 52, 56],
      undoUsedInMatch: true,
    );
    stateA = stateA.copyWith(
      players: players,
      currentPlayerIndex: 1,
      diceValue: 5,
      consecutiveSixes: 1,
      lastUndoSnapshot: const UndoSnapshot(
        ownerPlayerIndex: 0,
        activeMoverIndex: 2,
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
        capturedPlayerIndex: 1,
        capturedTokenIndex: 0,
      ),
    );

    final decoded = GameState.fromJson(
      jsonDecode(jsonEncode(stateA.toJson())) as Map<String, dynamic>,
    );
    await storage.upsertSavedGame(decoded);

    final stateB = GameState.newMatch(
      saveId: 'save_b',
      gameMode: GameMode.vsAi,
      gameRule: GameRule.quick,
      playerCount: 2,
      pairIndex: 1,
    );
    await storage.upsertSavedGame(stateB);

    final list = storage.loadSavedGames();
    expect(list.length, 2);
    expect(list.first.id, 'save_b');

    final loadedA = list.firstWhere((e) => e.id == 'save_a').state;
    expect(loadedA.gameRule, GameRule.teamUp);
    expect(loadedA.oneTokenOut, isTrue);
    expect(loadedA.tokenSkin, TokenSkin.starCoin);
    expect(loadedA.boardTheme, BoardThemeId.midnightDark);
    expect(loadedA.players[0].name, 'Alice');
    expect(loadedA.lastUndoSnapshot?.activeMoverIndex, 2);

    await storage.deleteSavedGame('save_b');
    expect(storage.loadSavedGames().length, 1);
  });
}
