import 'package:material_ui/material_ui.dart';

import '../controllers/game_controller.dart';
import '../models/ludo_enums.dart';
import '../theme/ludo_palette.dart';
import '../widgets/dice_widget.dart';
import '../widgets/ludo_board_widget.dart';
import '../widgets/menu_sheet.dart';
import '../widgets/player_hud_strip.dart';
import '../widgets/undo_button.dart';
import '../widgets/victory_dialog.dart';

/// Full-screen portrait Ludo match view with bottom-left Menu, animated Dice, and Undo button.
class GameScreen extends StatelessWidget {
  const GameScreen({super.key, required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    if (state == null) return const SizedBox.shrink();

    final statusText = state.statusMessage ?? '';
    final activeColor = LudoPalette.primary(state.currentPlayer.color);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [LudoPalette.bgTop, LudoPalette.bgBottom],
          ),
        ),
        child: Stack(
          children: [
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
                child: Column(
                  children: [
                    // Top player cards: Red (top-left) and Green (top-right).
                    PlayerHudStrip(
                      leftPlayer: state.players[1],
                      rightPlayer: state.players[2],
                      leftIndex: 1,
                      rightIndex: 2,
                      activePlayerIndex: state.currentPlayerIndex,
                      finishOrder: state.finishOrder,
                      isTop: true,
                    ),
                    const SizedBox(height: 10),

                    // Subtle status pill showing current turn prompt / events.
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: LudoPalette.surfaceCard,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: activeColor.withValues(alpha: 0.6),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: activeColor,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              statusText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: LudoPalette.textPrimary,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Maximally centered 15x15 classic board.
                    Expanded(
                      child: Center(
                        child: LudoBoardWidget(controller: controller),
                      ),
                    ),

                    // Bottom player cards: Blue / You (bottom-left) and Yellow (bottom-right).
                    PlayerHudStrip(
                      leftPlayer: state.players[0],
                      rightPlayer: state.players[3],
                      leftIndex: 0,
                      rightIndex: 3,
                      activePlayerIndex: state.currentPlayerIndex,
                      finishOrder: state.finishOrder,
                      isTop: false,
                    ),
                    const SizedBox(height: 14),

                    // Bottom dock: Menu (left) | Dice + Turn Arrow (center) | Undo + Badge (right).
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Bottom-left Menu button.
                          SizedBox(
                            width: 54,
                            height: 54,
                            child: Material(
                              color: LudoPalette.surfaceElevated,
                              shape: CircleBorder(
                                side: BorderSide(
                                  color: LudoPalette.borderSubtle,
                                  width: 1.5,
                                ),
                              ),
                              child: InkWell(
                                key: const Key('bottom_left_menu_button'),
                                customBorder: const CircleBorder(),
                                onTap: () => showGameMenuSheet(
                                  context,
                                  controller: controller,
                                ),
                                child: const Icon(
                                  Icons.menu_rounded,
                                  color: LudoPalette.textPrimary,
                                  size: 27,
                                ),
                              ),
                            ),
                          ),

                          // Center Dice with active turn arrow pointer.
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AnimatedOpacity(
                                opacity: controller.canHumanRollDice ? 1 : 0.2,
                                duration: const Duration(milliseconds: 180),
                                child: const Icon(
                                  Icons.arrow_right_rounded,
                                  color: LudoPalette.accentGold,
                                  size: 32,
                                ),
                              ),
                              DiceWidget(
                                value: controller.displayedDiceValue,
                                activeColor: state.currentPlayer.color,
                                isRolling: controller.isDiceRolling,
                                canRoll: controller.canHumanRollDice,
                                onTap: () => controller.rollDice(),
                              ),
                              AnimatedOpacity(
                                opacity: controller.canHumanRollDice ? 1 : 0.2,
                                duration: const Duration(milliseconds: 180),
                                child: const Icon(
                                  Icons.arrow_left_rounded,
                                  color: LudoPalette.accentGold,
                                  size: 32,
                                ),
                              ),
                            ],
                          ),

                          // Bottom-right Undo circular arrow button with remaining count badge.
                          UndoButton(
                            enabled: controller.canUndoNow,
                            remainingCount: controller.undoBadgeCount,
                            isGraceActive: controller.isAiGraceActive,
                            graceProgress: controller.aiGraceProgress,
                            onTap: controller.undoLastMove,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (state.turnPhase == TurnPhase.gameOver)
              VictoryOverlay(controller: controller),
          ],
        ),
      ),
    );
  }
}
