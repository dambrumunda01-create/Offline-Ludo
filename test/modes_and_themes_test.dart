import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_offline/controllers/game_controller.dart';
import 'package:ludo_offline/models/board_geometry.dart';
import 'package:ludo_offline/models/game_state.dart';
import 'package:ludo_offline/models/ludo_enums.dart';
import 'package:ludo_offline/services/storage_service.dart';
import 'package:ludo_offline/theme/ludo_palette.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late StorageService storage;
  late RecordingSoundService sound;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    storage = await StorageService.create();
    sound = RecordingSoundService();
  });

  GameController makeController(List<int> dice) {
    return GameController(
      storage: storage,
      sound: sound,
      random: SequenceRandom(dice),
      diceRollDuration: Duration.zero,
      stepHopDuration: Duration.zero,
      unlockDuration: Duration.zero,
      captureDuration: Duration.zero,
      aiThinkDuration: const Duration(milliseconds: 30),
      aiGraceDuration: const Duration(milliseconds: 220),
      noMoveNoticeDuration: Duration.zero,
    );
  }

  test('One Token Out starts every active seat with token 0 unlocked at start square', () {
    final s = GameState.newMatch(
      gameMode: GameMode.passAndPlay,
      gameRule: GameRule.classic,
      oneTokenOut: true,
      playerCount: 3,
    );
    expect(s.players[0].tokenSteps, [0, -1, -1, -1]);
    expect(s.players[1].tokenSteps, [0, -1, -1, -1]);
    expect(s.players[2].tokenSteps, [0, -1, -1, -1]);
    expect(s.players[3].isActive, isFalse);
  });

  test('2P diagonal color pair selector activates Red+Yellow when pairIndex is 1', () {
    final s = GameState.newMatch(
      gameMode: GameMode.passAndPlay,
      playerCount: 2,
      pairIndex: 1,
    );
    expect(s.players[0].isActive, isFalse);
    expect(s.players[1].isActive, isTrue);
    expect(s.players[2].isActive, isFalse);
    expect(s.players[3].isActive, isTrue);
    expect(s.currentPlayerIndex, 1);
  });

  test('Team Up 2v2 blocks friendly captures, supports partner-assist move & Undo', () async {
    var base = GameState.newMatch(
      gameMode: GameMode.passAndPlay,
      gameRule: GameRule.teamUp,
    );
    final players = List.of(base.players);
    // Put Green (2) on Blue's global 10 (Green relative step: (10-26+52)%52 = 36).
    players[0] = players[0].copyWith(tokenSteps: [6, 2, -1, -1]);
    players[2] = players[2].copyWith(tokenSteps: [36, -1, -1, -1]);
    base = base.copyWith(players: players);

    // Teammates CANNOT capture each other!
    expect(base.findCaptureTarget(0, 10), isNull);

    // Now test partner assist: Blue (0) finished all 4 tokens, Green (2) has 1 token left at 52.
    players[0] = players[0].copyWith(tokenSteps: [56, 56, 56, 56]);
    players[2] = players[2].copyWith(tokenSteps: [52, 56, 56, 56]);
    await storage.upsertSavedGame(base.copyWith(players: players, currentPlayerIndex: 0));

    final ctrl = makeController([4]);
    ctrl.resumeSavedMatch();

    expect(ctrl.state!.effectiveMoverIndex(0), 2);
    await ctrl.rollDice();
    expect(ctrl.selectableOwnerIndex, 2);
    expect(ctrl.selectableTokenIndices, {0});

    await ctrl.selectToken(0); // Moves Green's final token to 56 -> Team A wins!
    expect(ctrl.state!.turnPhase, TurnPhase.gameOver);
    expect(ctrl.state!.winningTeamId, 0);

    // Undo reverts the Team Up winning partner-assist move cleanly!
    expect(ctrl.canUndoNow, isTrue);
    ctrl.undoLastMove();
    expect(ctrl.state!.turnPhase, TurnPhase.awaitingMove);
    expect(ctrl.state!.winningTeamId, isNull);
    expect(ctrl.state!.players[2].tokenSteps[0], 52);
    expect(ctrl.state!.diceValue, 4);
    ctrl.dispose();
  });

  test('Quick mode wins on first 1 token reaching home and Undo reverts win cleanly', () async {
    var base = GameState.newMatch(
      gameMode: GameMode.passAndPlay,
      gameRule: GameRule.quick,
      oneTokenOut: true,
      playerCount: 2,
    );
    final players = List.of(base.players);
    players[0] = players[0].copyWith(tokenSteps: [53, -1, -1, -1]);
    await storage.upsertSavedGame(base.copyWith(players: players));

    final ctrl = makeController([3]);
    ctrl.resumeSavedMatch();
    await ctrl.rollDice();
    await ctrl.selectToken(0); // 53 -> 56 wins Quick immediately!

    expect(ctrl.state!.turnPhase, TurnPhase.gameOver);
    expect(ctrl.state!.winnerIndex, 0);
    expect(ctrl.canUndoNow, isTrue);

    ctrl.undoLastMove();
    expect(ctrl.state!.turnPhase, TurnPhase.awaitingMove);
    expect(ctrl.state!.players[0].tokenSteps[0], 53);
    expect(ctrl.state!.players[0].tokensInHomeCount, 0);
    expect(ctrl.state!.finishOrder, isEmpty);
    expect(ctrl.state!.diceValue, 3);
    ctrl.dispose();
  });

  test('skipAiGrace immediately cancels the grace delay and triggers AI roll', () async {
    var base = GameState.newMatch(gameMode: GameMode.vsAi, oneTokenOut: true);
    await storage.upsertSavedGame(base);

    final ctrl = makeController([2, 3]);
    ctrl.resumeSavedMatch();
    await ctrl.rollDice();
    await ctrl.selectToken(0);
    expect(ctrl.isAiGraceActive, isTrue);
    expect(ctrl.state!.currentPlayerIndex, 1);

    ctrl.skipAiGrace();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(ctrl.isAiGraceActive, isFalse);
    expect(ctrl.canUndoNow, isFalse);
    ctrl.dispose();
  });

  test('All 4 token skins and 3 offline board themes resolve cleanly', () {
    expect(TokenSkin.values.length, 4);
    expect(BoardThemeId.values.length, 3);
    for (final id in BoardThemeId.values) {
      final data = LudoPalette.of(id);
      expect(data.primary(PlayerColor.blue), isNotNull);
      expect(data.primary(PlayerColor.red), isNotNull);
      expect(data.primary(PlayerColor.green), isNotNull);
      expect(data.primary(PlayerColor.yellow), isNotNull);
    }
    expect(BoardGeometry.outerTrack.length, 52);
  });
}
