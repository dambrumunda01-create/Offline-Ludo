import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_offline/models/game_state.dart';
import 'package:ludo_offline/models/ludo_enums.dart';
import 'package:ludo_offline/services/ai_engine.dart';

void main() {
  group('AiEngine priority order', () {
    test('priority 1: capture opponent beats reach home, safe star, open on 6, furthest', () {
      var state = GameState.newMatch(gameMode: GameMode.vsAi);
      final players = List.of(state.players);
      // Red AI (index 1, start=13):
      // - Token 0 at step 1 -> +6 = step 7 (global 20) captures Blue at global 20!
      // - Token 1 at step 50 -> +6 = step 56 (reaches home!)
      // - Token 2 at step 2 -> +6 = step 8 (star global 21)
      // - Token 3 in yard (-1) -> can open on 6
      players[1] = players[1].copyWith(tokenSteps: [1, 50, 2, -1]);
      players[0] = players[0].copyWith(tokenSteps: [20, -1, -1, -1]);
      state = state.copyWith(players: players, currentPlayerIndex: 1);

      expect(AiEngine.chooseMove(state, 1, 6), 0);
    });

    test('priority 2: reach home beats safe star, open on 6, furthest', () {
      var state = GameState.newMatch(gameMode: GameMode.vsAi);
      final players = List.of(state.players);
      // Red AI: token 1 reaches home (50+6=56), token 2 lands on star (2+6=8), token 3 in yard.
      players[1] = players[1].copyWith(tokenSteps: [30, 50, 2, -1]);
      state = state.copyWith(players: players, currentPlayerIndex: 1);

      expect(AiEngine.chooseMove(state, 1, 6), 1);
    });

    test('priority 3: land on safe star beats open token on 6 and furthest', () {
      var state = GameState.newMatch(gameMode: GameMode.vsAi);
      final players = List.of(state.players);
      // Red AI: token 2 lands on star step 8 (2+6=8), token 0 is furthest (30), token 3 in yard (-1).
      players[1] = players[1].copyWith(tokenSteps: [30, 10, 2, -1]);
      state = state.copyWith(players: players, currentPlayerIndex: 1);

      expect(AiEngine.chooseMove(state, 1, 6), 2);
    });

    test('priority 4: open token on 6 beats advancing furthest token', () {
      var state = GameState.newMatch(gameMode: GameMode.vsAi);
      final players = List.of(state.players);
      // Red AI: none can capture/home/star; token 3 opens from yard on 6.
      players[1] = players[1].copyWith(tokenSteps: [30, 10, 12, -1]);
      state = state.copyWith(players: players, currentPlayerIndex: 1);

      expect(AiEngine.chooseMove(state, 1, 6), 3);
    });

    test('priority 5: advance furthest token when no higher priority applies', () {
      var state = GameState.newMatch(gameMode: GameMode.vsAi);
      final players = List.of(state.players);
      players[1] = players[1].copyWith(tokenSteps: [12, 34, 22, -1]);
      state = state.copyWith(players: players, currentPlayerIndex: 1);

      expect(AiEngine.chooseMove(state, 1, 3), 1);
    });
  });
}
