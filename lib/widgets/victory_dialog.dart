import 'package:material_ui/material_ui.dart';

import '../controllers/game_controller.dart';
import '../theme/ludo_palette.dart';

/// End-of-match overlay card with winner badge, Undo option for winning human move, and replay actions.
class VictoryOverlay extends StatelessWidget {
  const VictoryOverlay({super.key, required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    if (state == null || state.finishOrder.isEmpty) {
      return const SizedBox.shrink();
    }
    final winner = state.players[state.finishOrder.first];
    final activeCount = state.players.where((p) => p.isActive).length;
    final canContinue = state.finishOrder.length < activeCount - 1;
    final canUndoWin = controller.canUndoNow;

    return ColoredBox(
      color: Colors.black.withValues(alpha: 0.64),
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 28),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: LudoPalette.surfaceCard,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: LudoPalette.primary(winner.color),
              width: 2.5,
            ),
            boxShadow: [
              BoxShadow(
                color: LudoPalette.primary(winner.color).withValues(alpha: 0.4),
                blurRadius: 28,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: LudoPalette.primary(winner.color),
                  border: Border.all(color: Colors.white, width: 3),
                ),
                child: const Icon(
                  Icons.emoji_events_rounded,
                  color: LudoPalette.accentGold,
                  size: 38,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                '${winner.name} Wins!',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: LudoPalette.textPrimary,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < state.finishOrder.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '#${i + 1}',
                        style: const TextStyle(
                          color: LudoPalette.accentGold,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: LudoPalette.primary(
                            state.players[state.finishOrder[i]].color,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        state.players[state.finishOrder[i]].name,
                        style: const TextStyle(
                          color: LudoPalette.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: controller.restartCurrentMatch,
                  style: FilledButton.styleFrom(
                    backgroundColor: LudoPalette.primary(winner.color),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.replay_rounded),
                  label: const Text(
                    'Play Again',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              if (canContinue) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: controller.continueForRemainingRanks,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: LudoPalette.textPrimary,
                      side: const BorderSide(color: LudoPalette.borderSubtle),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text('Continue for 2nd / 3rd'),
                  ),
                ),
              ],
              if (canUndoWin) ...[
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: controller.undoLastMove,
                  icon: const Icon(
                    Icons.undo_rounded,
                    color: LudoPalette.accentGold,
                  ),
                  label: const Text(
                    'Undo Last Move',
                    style: TextStyle(color: LudoPalette.accentGold),
                  ),
                ),
              ],
              const SizedBox(height: 4),
              TextButton(
                onPressed: controller.returnToHomeMenu,
                child: const Text(
                  'Main Menu',
                  style: TextStyle(color: LudoPalette.textSecondary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
