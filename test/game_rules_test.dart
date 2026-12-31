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

  test('unlocking from yard requires rolling a 6', () {
    final state = GameState.newMatch(gameMode: GameMode.passAndPlay, playerCount: 4);
    expect(state.validTokenIndices(0, 1), isEmpty);
    expect(state.validTokenIndices(0, 5), isEmpty);
    expect(state.validTokenIndices(0, 6), [0, 1, 2, 3]);
    expect(state.targetStepForMove(0, 0, 6), 0);
  });

  test('exact roll required to enter home center (step 56)', () {
    var state = GameState.newMatch(gameMode: GameMode.passAndPlay, playerCount: 2);
    final players = List.of(state.players);
    players[0] = players[0].copyWith(tokenSteps: [54, -1, -1, -1]);
    state = state.copyWith(players: players);

    expect(state.isValidMove(0, 0, 1), isTrue);
    expect(state.targetStepForMove(0, 0, 2), BoardGeometry.homeStep);
    expect(state.isValidMove(0, 0, 3), isFalse);
    expect(state.validTokenIndices(0, 4), isEmpty);
  });

  test('safe star and colored start squares prevent capture', () {
    var state = GameState.newMatch(gameMode: GameMode.passAndPlay, playerCount: 4);
    final players = List.of(state.players);
    // Red token on Blue's star square global index 8 -> Red relative step (8-13+52)%52 = 47.
    players[1] = players[1].copyWith(tokenSteps: [47, -1, -1, -1]);
    // Green token on Red's start square global index 13 -> Green relative step (13-26+52)%52 = 39.
    players[2] = players[2].copyWith(tokenSteps: [39, -1, -1, -1]);
    state = state.copyWith(players: players);

    expect(state.findCaptureTarget(0, 8), isNull); // star square is safe
    expect(state.findCaptureTarget(0, 13), isNull); // start square is safe
    // Non-safe cell: Blue step 10 (global 10). Put Red at relative step 49 (global 10).
    players[1] = players[1].copyWith(tokenSteps: [49, -1, -1, -1]);
    state = state.copyWith(players: players);
    expect(state.findCaptureTarget(0, 10), (1, 0));
  });

  test('3-consecutive-6s forfeit rule forfeits when ON and allows rolling when OFF', () async {
    final rngOn = SequenceRandom([6, 6, 6]);
    final ctrlOn = GameController(
      storage: storage,
      sound: sound,
      random: rngOn,
      diceRollDuration: Duration.zero,
      stepHopDuration: Duration.zero,
      unlockDuration: Duration.zero,
      captureDuration: Duration.zero,
      noMoveNoticeDuration: Duration.zero,
    );
    ctrlOn.startNewMatch(gameMode: GameMode.passAndPlay, playerCount: 2);

    // 1st six -> unlock token 0 -> bonus turn stays on Blue (0)
    await ctrlOn.rollDice();
    await ctrlOn.selectToken(0);
    expect(ctrlOn.state!.currentPlayerIndex, 0);
    expect(ctrlOn.state!.consecutiveSixes, 1);

    // 2nd six -> advance token 0 -> bonus turn stays on Blue (0)
    await ctrlOn.rollDice();
    await ctrlOn.selectToken(0);
    expect(ctrlOn.state!.currentPlayerIndex, 0);
    expect(ctrlOn.state!.consecutiveSixes, 2);

    // 3rd six -> forfeited immediately, turn passes to Green (index 2 in 2P mode)
    await ctrlOn.rollDice();
    expect(ctrlOn.state!.currentPlayerIndex, 2);
    expect(ctrlOn.state!.consecutiveSixes, 0);
    expect(ctrlOn.canUndoNow, isFalse);
    ctrlOn.dispose();

    // Now test with rule toggled OFF.
    final rngOff = SequenceRandom([6, 6, 6]);
    final ctrlOff = GameController(
      storage: storage,
      sound: sound,
      random: rngOff,
      diceRollDuration: Duration.zero,
      stepHopDuration: Duration.zero,
      unlockDuration: Duration.zero,
      captureDuration: Duration.zero,
      noMoveNoticeDuration: Duration.zero,
    );
    ctrlOff.toggleThreeSixesRule(); // OFF
    ctrlOff.startNewMatch(gameMode: GameMode.passAndPlay, playerCount: 2);

    await ctrlOff.rollDice();
    await ctrlOff.selectToken(0);
    await ctrlOff.rollDice();
    await ctrlOff.selectToken(0);
    await ctrlOff.rollDice();
    expect(ctrlOff.state!.currentPlayerIndex, 0);
    expect(ctrlOff.state!.turnPhase, TurnPhase.awaitingMove);
    expect(ctrlOff.state!.diceValue, 6);
    ctrlOff.dispose();
  });

  test('2-player Pass & Play skips inactive Red & Yellow seats', () async {
    final ctrl = GameController(
      storage: storage,
      sound: sound,
      random: SequenceRandom([3, 4]),
      diceRollDuration: Duration.zero,
      noMoveNoticeDuration: Duration.zero,
    );
    ctrl.startNewMatch(gameMode: GameMode.passAndPlay, playerCount: 2);

    expect(ctrl.state!.currentPlayerIndex, 0); // Blue
    await ctrl.rollDice(); // 3, no moves -> passes to Green (2)
    expect(ctrl.state!.currentPlayerIndex, 2);
    await ctrl.rollDice(); // 4, no moves -> wraps back to Blue (0)
    expect(ctrl.state!.currentPlayerIndex, 0);
    ctrl.dispose();
  });
}
