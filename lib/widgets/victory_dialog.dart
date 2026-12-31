import 'package:material_ui/material_ui.dart';

import '../controllers/game_controller.dart';
import '../models/ludo_enums.dart';
import '../theme/ludo_palette.dart';
import 'glossy_ui.dart';

/// Joyful glossy gold-bordered celebration overlay supporting Classic, Team Up (2v2), and Quick wins.
class VictoryOverlay extends StatelessWidget {
  const VictoryOverlay({super.key, required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    if (state == null) return const SizedBox.shrink();

    final activeCount = state.players.where((p) => p.isActive).length;
    final canContinue = state.gameRule == GameRule.classic &&
        state.finishOrder.length < activeCount - 1;
    final canUndoWin = controller.canUndoNow;

    return ColoredBox(
      color: const Color(0xB3021329),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: GlossyPanel(
            borderRadius: 26,
            borderColor: LudoPalette.goldBright,
            borderWidth: 3.5,
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 74,
                  height: 74,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFFFEE58), Color(0xFFFF9800)],
                    ),
                    border: Border.all(color: Colors.white, width: 3.5),
                    boxShadow: [
                      BoxShadow(
                        color: LudoPalette.goldBright.withValues(alpha: 0.65),
                        blurRadius: 22,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.emoji_events_rounded,
                    color: Colors.white,
                    size: 42,
                  ),
                ),
                const SizedBox(height: 12),
                GlossyHeading(
                  state.winnerHeadline,
                  fontSize: 24,
                  color: LudoPalette.goldBright,
                ),
                const SizedBox(height: 4),
                Text(
                  '${state.gameRule.shortLabel}${state.oneTokenOut ? ' • One Token Out' : ''}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (state.finishOrder.isNotEmpty &&
                    state.gameRule != GameRule.teamUp) ...[
                  const SizedBox(height: 12),
                  for (var i = 0; i < state.finishOrder.length; i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '#${i + 1}',
                            style: const TextStyle(
                              color: LudoPalette.goldBright,
                              fontWeight: FontWeight.w900,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            width: 11,
                            height: 11,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: LudoPalette.primary(
                                state.players[state.finishOrder[i]].color,
                              ),
                              border: Border.all(color: Colors.white, width: 1.4),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            state.players[state.finishOrder[i]].name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: GlossyButton(
                    style: GlossyButtonStyle.green,
                    borderRadius: 20,
                    onTap: controller.restartCurrentMatch,
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.replay_rounded, color: Colors.white),
                        SizedBox(width: 8),
                        GlossyHeading('Play Again', fontSize: 17, color: Colors.white),
                      ],
                    ),
                  ),
                ),
                if (canContinue) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: GlossyButton(
                      borderRadius: 20,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      onTap: controller.continueForRemainingRanks,
                      child: const Text(
                        'Continue for 2nd / 3rd',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
                if (canUndoWin) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: GlossyButton(
                      style: GlossyButtonStyle.orange,
                      borderRadius: 20,
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      onTap: controller.undoLastMove,
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.undo_rounded, color: Colors.white, size: 20),
                          SizedBox(width: 6),
                          Text(
                            'Undo Winning Move',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                TextButton(
                  onPressed: controller.returnToHomeMenu,
                  child: const Text(
                    'Main Menu',
                    style: TextStyle(
                      color: LudoPalette.goldBright,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
