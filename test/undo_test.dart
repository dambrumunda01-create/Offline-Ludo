import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_offline/controllers/game_controller.dart';
import 'package:ludo_offline/models/board_geometry.dart';
import 'package:ludo_offline/models/game_state.dart';
import 'package:ludo_offline/models/ludo_enums.dart';
import 'package:ludo_offline/services/storage_service.dart';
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

  GameController makeController(List<int> dice, {Duration grace = const Duration(milliseconds: 2200)}) {
    return GameController(
      storage: storage,
      sound: sound,
      random: SequenceRandom(dice),
      diceRollDuration: Duration.zero,
      stepHopDuration: Duration.zero,
      unlockDuration: Duration.zero,
      captureDuration: Duration.zero,
      aiThinkDuration: const Duration(milliseconds: 40),
      aiGraceDuration: grace,
      noMoveNoticeDuration: Duration.zero,
    );
  }

  Future<void> seedMatchState(GameState state) async {
    await storage.saveActiveMatch(state);
  }

  test('normal move revert restores token and keeps exact dice value (no re-roll)', () async {
    final base = GameState.newMatch(gameMode: GameMode.passAndPlay, playerCount: 2);
    final players = List.of(base.players);
    players[0] = players[0].copyWith(tokenSteps: [5, 10, -1, -1]);
    await seedMatchState(base.copyWith(players: players));

    final ctrl = makeController([4]);
    ctrl.resumeSavedMatch();

    await ctrl.rollDice();
    expect(ctrl.state!.diceValue, 4);
    await ctrl.selectToken(0); // token 0: 5 -> 9, turn moves to Green (2)

    expect(ctrl.state!.players[0].tokenSteps[0], 9);
    expect(ctrl.state!.currentPlayerIndex, 2);
    expect(ctrl.canUndoNow, isTrue);
    expect(ctrl.undoBadgeCount, 1);

    ctrl.undoLastMove();
    expect(ctrl.state!.currentPlayerIndex, 0);
    expect(ctrl.state!.turnPhase, TurnPhase.awaitingMove);
    expect(ctrl.state!.diceValue, 4); // exact same roll preserved!
    expect(ctrl.state!.players[0].tokenSteps[0], 5);
    expect(ctrl.canUndoNow, isFalse); // no chaining allowed
    expect(ctrl.undoBadgeCount, 0);
    expect(sound.events, contains('undo'));

    // Player picks a different valid token using the exact same dice roll (4).
    await ctrl.selectToken(1);
    expect(ctrl.state!.players[0].tokenSteps[0], 5);
    expect(ctrl.state!.players[0].tokenSteps[1], 14);
    ctrl.dispose();
  });

  test('capture revert restores opponent token to prior square and cancels bonus turn', () async {
    final base = GameState.newMatch(gameMode: GameMode.passAndPlay, playerCount: 2);
    final players = List.of(base.players);
    // Blue at step 6 (global 6), Green at relative step 36 (global (26+36)%52 = 10 -> non-safe).
    players[0] = players[0].copyWith(tokenSteps: [6, 2, -1, -1]);
    players[2] = players[2].copyWith(tokenSteps: [36, -1, -1, -1]);
    await seedMatchState(base.copyWith(players: players));

    final ctrl = makeController([4]);
    ctrl.resumeSavedMatch();

    await ctrl.rollDice();
    await ctrl.selectToken(0); // captures Green token 0 and grants Blue a bonus turn!

    expect(ctrl.state!.players[0].tokenSteps[0], 10);
    expect(ctrl.state!.players[2].tokenSteps[0], BoardGeometry.yardStep);
    expect(ctrl.state!.currentPlayerIndex, 0); // bonus turn
    expect(ctrl.state!.turnPhase, TurnPhase.awaitingRoll);
    expect(ctrl.canUndoNow, isTrue);

    ctrl.undoLastMove();
    expect(ctrl.state!.players[0].tokenSteps[0], 6);
    expect(ctrl.state!.players[2].tokenSteps[0], 36); // opponent restored!
    expect(ctrl.state!.turnPhase, TurnPhase.awaitingMove); // bonus roll cancelled
    expect(ctrl.state!.diceValue, 4);

    // Choose token 1 instead; Green stays alive and turn advances cleanly to Green (2).
    await ctrl.selectToken(1);
    expect(ctrl.state!.players[2].tokenSteps[0], 36);
    expect(ctrl.state!.currentPlayerIndex, 2);
    ctrl.dispose();
  });

  test('yard-unlock revert puts token back in yard while keeping rolled 6', () async {
    final base = GameState.newMatch(gameMode: GameMode.passAndPlay, playerCount: 2);
    final players = List.of(base.players);
    players[0] = players[0].copyWith(tokenSteps: [-1, 12, -1, -1]);
    await seedMatchState(base.copyWith(players: players));

    final ctrl = makeController([6]);
    ctrl.resumeSavedMatch();

    await ctrl.rollDice();
    await ctrl.selectToken(0); // unlock token 0: -1 -> 0
    expect(ctrl.state!.players[0].tokenSteps[0], 0);
    expect(ctrl.state!.turnPhase, TurnPhase.awaitingRoll);

    ctrl.undoLastMove();
    expect(ctrl.state!.players[0].tokenSteps[0], BoardGeometry.yardStep);
    expect(ctrl.state!.diceValue, 6);
    expect(ctrl.state!.turnPhase, TurnPhase.awaitingMove);

    // Now move token 1 by 6 instead.
    await ctrl.selectToken(1);
    expect(ctrl.state!.players[0].tokenSteps[0], BoardGeometry.yardStep);
    expect(ctrl.state!.players[0].tokenSteps[1], 18);
    ctrl.dispose();
  });

  test('home-entry and winning move revert restores score, finishOrder, and clears gameOver', () async {
    final base = GameState.newMatch(gameMode: GameMode.passAndPlay, playerCount: 2);
    final players = List.of(base.players);
    players[0] = players[0].copyWith(tokenSteps: [56, 56, 56, 54]);
    await seedMatchState(base.copyWith(players: players));

    final ctrl = makeController([2]);
    ctrl.resumeSavedMatch();

    await ctrl.rollDice();
    await ctrl.selectToken(3); // Blue wins!
    expect(ctrl.state!.turnPhase, TurnPhase.gameOver);
    expect(ctrl.state!.finishOrder, [0]);
    expect(ctrl.state!.players[0].tokensInHomeCount, 4);
    expect(ctrl.canUndoNow, isTrue);

    ctrl.undoLastMove();
    expect(ctrl.state!.turnPhase, TurnPhase.awaitingMove);
    expect(ctrl.state!.finishOrder, isEmpty);
    expect(ctrl.state!.players[0].tokensInHomeCount, 3);
    expect(ctrl.state!.players[0].tokenSteps[3], 54);
    expect(ctrl.state!.diceValue, 2);
    ctrl.dispose();
  });

  test('Undo is disabled after next player rolls and supports per-match vs per-turn limits', () async {
    final base = GameState.newMatch(gameMode: GameMode.passAndPlay, playerCount: 2);
    final players = List.of(base.players);
    players[0] = players[0].copyWith(tokenSteps: [2, -1, -1, -1]);
    players[2] = players[2].copyWith(tokenSteps: [2, -1, -1, -1]);
    await seedMatchState(base.copyWith(players: players));

    final ctrl = makeController([2, 3, 1, 2]);
    ctrl.resumeSavedMatch();

    // Blue moves; Green hasn't rolled yet -> Undo enabled.
    await ctrl.rollDice();
    await ctrl.selectToken(0);
    expect(ctrl.canUndoNow, isTrue);

    // Green rolls -> Blue's Undo is disabled immediately!
    await ctrl.rollDice();
    expect(ctrl.canUndoNow, isFalse);

    // Switch to 1 per turn: Green moves & undoes -> allowed once this turn.
    ctrl.setUndoLimitMode(UndoLimitMode.perTurn);
    await ctrl.selectToken(0);
    expect(ctrl.canUndoNow, isTrue);
    ctrl.undoLastMove();
    expect(ctrl.canUndoNow, isFalse);

    // Re-commit Green's move and finish Blue's next turn; Green gets fresh charge on next turn.
    await ctrl.selectToken(0);
    expect(ctrl.state!.currentPlayerIndex, 0);
    await ctrl.rollDice(); // 1
    await ctrl.selectToken(0);
    expect(ctrl.state!.currentPlayerIndex, 2);
    expect(ctrl.undoBadgeCount, 1); // Green's new turn reset charge in perTurn mode!

    // Switching back to perMatch remembers Green already used undo this match.
    ctrl.setUndoLimitMode(UndoLimitMode.perMatch);
    expect(ctrl.state!.players[2].remainingUndoCharges(UndoLimitMode.perMatch), 0);
    ctrl.dispose();
  });

  test('AI mode grace delay keeps Undo available and cancels AI roll when tapped', () async {
    final base = GameState.newMatch(gameMode: GameMode.vsAi);
    final players = List.of(base.players);
    players[0] = players[0].copyWith(tokenSteps: [3, 8, -1, -1]);
    await seedMatchState(base.copyWith(players: players));

    final ctrl = makeController([2, 4], grace: const Duration(milliseconds: 220));
    ctrl.resumeSavedMatch();

    await ctrl.rollDice();
    await ctrl.selectToken(0);

    expect(ctrl.state!.currentPlayerIndex, 1); // Red AI pending
    expect(ctrl.isAiGraceActive, isTrue);
    expect(ctrl.canUndoNow, isTrue);

    await Future<void>.delayed(const Duration(milliseconds: 80));
    ctrl.undoLastMove();
    expect(ctrl.isAiGraceActive, isFalse);
    expect(ctrl.state!.currentPlayerIndex, 0);
    expect(ctrl.state!.diceValue, 2);
    expect(ctrl.state!.players[0].tokenSteps[0], 3);

    // Wait beyond the original grace period — AI must NOT roll since timer was cancelled!
    await Future<void>.delayed(const Duration(milliseconds: 220));
    expect(ctrl.state!.currentPlayerIndex, 0);
    expect(ctrl.state!.turnPhase, TurnPhase.awaitingMove);
    ctrl.dispose();
  });
}
