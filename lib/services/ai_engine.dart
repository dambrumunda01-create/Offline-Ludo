import '../models/board_geometry.dart';
import '../models/game_state.dart';

/// Deterministic AI move selector enforcing the exact priority order:
/// 1. Capture opponent
/// 2. Reach home center
/// 3. Land on safe star square (fallback: colored safe start square)
/// 4. Open token from yard on 6
/// 5. Advance furthest token
class AiEngine {
  AiEngine._();

  static int? chooseMove(GameState state, int playerIndex, int dice) {
    final valid = state.validTokenIndices(playerIndex, dice);
    if (valid.isEmpty) return null;
    if (valid.length == 1) return valid.first;

    final player = state.players[playerIndex];

    int? bestToken;
    int bestPriority = -1;
    int bestTieBreak = -999;

    for (final tokenIdx in valid) {
      final fromStep = player.tokenSteps[tokenIdx];
      final targetStep = state.targetStepForMove(playerIndex, tokenIdx, dice)!;

      final captureTarget = state.findCaptureTarget(playerIndex, targetStep);
      final reachesHome = targetStep == BoardGeometry.homeStep;
      final landsOnStar = BoardGeometry.isStarStep(player.color, targetStep);
      final landsOnStartSafe =
          fromStep != BoardGeometry.yardStep &&
          BoardGeometry.isSafeStep(player.color, targetStep) &&
          !landsOnStar;
      final opensFromYard = fromStep == BoardGeometry.yardStep && dice == 6;

      final int priority;
      final int tieBreak;

      if (captureTarget != null) {
        // Priority 1: Capture opponent (prefer capturing the furthest opponent token).
        priority = 500;
        final oppStep =
            state.players[captureTarget.$1].tokenSteps[captureTarget.$2];
        tieBreak = oppStep * 10 + fromStep;
      } else if (reachesHome) {
        // Priority 2: Reach home center.
        priority = 400;
        tieBreak = fromStep;
      } else if (landsOnStar) {
        // Priority 3: Land on a safe star square.
        priority = 300;
        tieBreak = fromStep;
      } else if (opensFromYard) {
        // Priority 4: Open a token from the yard on rolling 6.
        priority = 200;
        tieBreak = -tokenIdx;
      } else if (landsOnStartSafe) {
        // Mild tie-break bonus inside Priority 5 when stepping onto a safe start cell.
        priority = 100;
        tieBreak = fromStep + 1;
      } else {
        // Priority 5: Advance the furthest token along the path.
        priority = 100;
        tieBreak = fromStep;
      }

      if (priority > bestPriority ||
          (priority == bestPriority && tieBreak > bestTieBreak)) {
        bestPriority = priority;
        bestTieBreak = tieBreak;
        bestToken = tokenIdx;
      }
    }

    return bestToken ?? valid.first;
  }
}
