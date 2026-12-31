import 'package:material_ui/material_ui.dart';

import '../controllers/game_controller.dart';
import '../models/ludo_enums.dart';
import '../theme/ludo_palette.dart';
import '../widgets/corner_dice_pod.dart';
import '../widgets/glossy_ui.dart';
import '../widgets/ludo_board_widget.dart';
import '../widgets/menu_sheet.dart';
import '../widgets/tiled_background.dart';
import '../widgets/undo_button.dart';
import '../widgets/victory_dialog.dart';

/// Tightly packed full-width vibrant game screen:
/// 2 attached corner dice pods flush above the 15x15 board,
/// 2 attached corner dice pods flush below the board,
/// glossy Menu button (bottom-left), and prominent orange-gold Undo button (bottom-right).
class GameScreen extends StatelessWidget {
  const GameScreen({super.key, required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    if (state == null) return const SizedBox.shrink();

    final currentIdx = state.currentPlayerIndex;
    final canHumanRoll = controller.canHumanRollDice;
    final statusMsg = state.statusMessage;
    final showEventBanner = statusMsg != null && statusMsg.isNotEmpty;

    CornerDicePod buildPod(int seatIdx, {required bool isLeftSide}) {
      final p = state.players[seatIdx];
      final isTurn = seatIdx == currentIdx;
      return CornerDicePod(
        color: p.color,
        isActiveSeat: p.isActive,
        isCurrentTurn: isTurn,
        diceValue: controller.displayedDiceValue,
        isRolling: isTurn && controller.isDiceRolling,
        canRoll: isTurn && canHumanRoll,
        tokensHomeCount: p.tokensInHomeCount,
        isLeftSide: isLeftSide,
        themeId: state.boardTheme,
        skin: state.tokenSkin,
        isAi: p.isAi,
        onRoll: () => controller.rollDice(),
      );
    }

    return Scaffold(
      body: TiledLudoBackground(
        themeId: state.boardTheme,
        child: Stack(
          children: [
            SafeArea(
              child: Column(
                children: [
                  // Tightly vertically centered board + 4 attached corner dice pods (no dead gaps).
                  Expanded(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Top corner dice pods: Red (left) & Green (right) flush against board.
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  buildPod(1, isLeftSide: true),
                                  buildPod(2, isLeftSide: false),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),

                            // Bright full-width 15x15 glossy board with brief transient banner overlay if needed.
                            Stack(
                              alignment: Alignment.topCenter,
                              children: [
                                LudoBoardWidget(controller: controller),
                                if (showEventBanner)
                                  Positioned(
                                    top: 8,
                                    child: IgnorePointer(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            colors: [
                                              Color(0xFFFFD638),
                                              Color(0xFFFF8F00),
                                            ],
                                          ),
                                          borderRadius: BorderRadius.circular(16),
                                          border: Border.all(
                                            color: Colors.white,
                                            width: 2,
                                          ),
                                          boxShadow: const [
                                            BoxShadow(
                                              color: Color(0x88000000),
                                              offset: Offset(0, 3),
                                              blurRadius: 6,
                                            ),
                                          ],
                                        ),
                                        child: GlossyHeading(
                                          statusMsg,
                                          fontSize: 13.5,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 6),

                            // Bottom corner dice pods: Blue (left) & Yellow (right) flush against board.
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  buildPod(0, isLeftSide: true),
                                  buildPod(3, isLeftSide: false),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Bottom action bar: Glossy Menu (left) | Skip Grace pill (optional) | Prominent Undo (right).
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        GlossyCircleButton(
                          key: const Key('bottom_left_menu_button'),
                          icon: Icons.list_rounded,
                          size: 58,
                          borderWidth: 3.2,
                          onTap: () => showGameMenuSheet(
                            context,
                            controller: controller,
                            inMatch: true,
                          ),
                        ),

                        // Tap-to-skip pill shown only during the ~2.0s AI grace countdown.
                        if (controller.isAiGraceActive && controller.canUndoNow)
                          GlossyButton(
                            key: const Key('skip_grace_button'),
                            style: GlossyButtonStyle.royalBlue,
                            borderRadius: 20,
                            borderWidth: 2.2,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            onTap: controller.skipAiGrace,
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Skip Wait',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                SizedBox(width: 4),
                                Icon(
                                  Icons.fast_forward_rounded,
                                  color: LudoPalette.goldBright,
                                  size: 16,
                                ),
                              ],
                            ),
                          )
                        else
                          const SizedBox.shrink(),

                        // Prominent chunky orange-gold 1-Step Undo button with red charge badge & countdown ring.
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

            if (state.turnPhase == TurnPhase.gameOver)
              VictoryOverlay(controller: controller),
          ],
        ),
      ),
    );
  }
}
