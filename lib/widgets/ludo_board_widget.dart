import 'package:material_ui/material_ui.dart';

import '../controllers/game_controller.dart';
import '../models/board_geometry.dart';
import '../theme/ludo_palette.dart';
import 'ludo_board_painter.dart';
import 'token_widget.dart';

class _RenderToken {
  const _RenderToken({
    required this.playerIndex,
    required this.tokenIndex,
    required this.step,
    required this.pos,
    required this.scale,
    required this.isSelectable,
    required this.isHopping,
  });

  final int playerIndex;
  final int tokenIndex;
  final int step;
  final GridPos pos;
  final double scale;
  final bool isSelectable;
  final bool isHopping;
}

/// Square 15x15 interactive Ludo board with smooth step movement and cell stacking offsets.
class LudoBoardWidget extends StatefulWidget {
  const LudoBoardWidget({super.key, required this.controller});

  final GameController controller;

  @override
  State<LudoBoardWidget> createState() => _LudoBoardWidgetState();
}

class _LudoBoardWidgetState extends State<LudoBoardWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    widget.controller.addListener(_syncPulse);
    _syncPulse();
  }

  @override
  void didUpdateWidget(covariant LudoBoardWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_syncPulse);
      widget.controller.addListener(_syncPulse);
      _syncPulse();
    }
  }

  void _syncPulse() {
    final shouldPulse = widget.controller.selectableTokenIndices.isNotEmpty;
    if (shouldPulse && !_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    } else if (!shouldPulse && _pulseController.isAnimating) {
      _pulseController.stop();
      _pulseController.value = 0;
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_syncPulse);
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.controller.state;
    if (state == null) return const SizedBox.shrink();

    final selectable = widget.controller.selectableTokenIndices;
    final hopping = widget.controller.hoppingToken;

    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        decoration: BoxDecoration(
          color: LudoPalette.boardFrame,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: LudoPalette.borderSubtle, width: 2.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.48),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        padding: const EdgeInsets.all(5),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final boardPx = constraints.maxWidth;
              final cellPx = boardPx / BoardGeometry.boardSize;

              // Group shared-cell tokens to compute clean non-overlapping stack offsets.
              final occupancy = <String, List<(int, int)>>{};
              for (var pIdx = 0; pIdx < state.players.length; pIdx++) {
                final player = state.players[pIdx];
                if (!player.isActive) continue;
                for (var tIdx = 0; tIdx < player.tokenSteps.length; tIdx++) {
                  final key = BoardGeometry.occupancyKey(
                    player.color,
                    player.tokenSteps[tIdx],
                  );
                  if (key == null) continue;
                  occupancy.putIfAbsent(key, () => []).add((pIdx, tIdx));
                }
              }

              final renderTokens = <_RenderToken>[];
              for (var pIdx = 0; pIdx < state.players.length; pIdx++) {
                final player = state.players[pIdx];
                if (!player.isActive) continue;
                for (var tIdx = 0; tIdx < player.tokenSteps.length; tIdx++) {
                  final step = player.tokenSteps[tIdx];
                  var pos = BoardGeometry.tokenPosition(player.color, tIdx, step);
                  var scale = step == BoardGeometry.homeStep ? 0.62 : 1.0;

                  final key = BoardGeometry.occupancyKey(player.color, step);
                  if (key != null) {
                    final group = occupancy[key]!;
                    if (group.length > 1) {
                      final slotIdx = group.indexWhere(
                        (e) => e.$1 == pIdx && e.$2 == tIdx,
                      );
                      final slots = BoardGeometry.stackSlots(group.length);
                      final slot = slots[slotIdx % slots.length];
                      pos = pos.translate(slot.dx, slot.dy);
                      scale = slot.scale;
                    }
                  }

                  final isSelectable =
                      pIdx == state.currentPlayerIndex &&
                      selectable.contains(tIdx);
                  final isHopping =
                      hopping != null &&
                      hopping.$1 == pIdx &&
                      hopping.$2 == tIdx;

                  renderTokens.add(
                    _RenderToken(
                      playerIndex: pIdx,
                      tokenIndex: tIdx,
                      step: step,
                      pos: pos,
                      scale: scale,
                      isSelectable: isSelectable,
                      isHopping: isHopping,
                    ),
                  );
                }
              }

              // Keep selectable and hopping tokens cleanly on top in z-order.
              renderTokens.sort((a, b) {
                final rankA = a.isHopping ? 2 : (a.isSelectable ? 1 : 0);
                final rankB = b.isHopping ? 2 : (b.isSelectable ? 1 : 0);
                return rankA.compareTo(rankB);
              });

              return Stack(
                children: [
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: LudoBoardPainter(
                          activePlayerColor: state.currentPlayer.color,
                        ),
                      ),
                    ),
                  ),
                  AnimatedBuilder(
                    animation: _pulseController,
                    builder: (context, _) {
                      final pulse = Curves.easeInOut.transform(
                        _pulseController.value,
                      );
                      return Stack(
                        children: [
                          for (final token in renderTokens)
                            _buildTokenPositioned(
                              token: token,
                              cellPx: cellPx,
                              pulse: pulse,
                            ),
                        ],
                      );
                    },
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildTokenPositioned({
    required _RenderToken token,
    required double cellPx,
    required double pulse,
  }) {
    final visualSize = cellPx * 0.88 * token.scale;
    // Generous touch target around selectable tokens for thumb comfort.
    final hitSize = token.isSelectable ? cellPx * 1.18 : visualSize;
    final hopOffsetY = token.isHopping ? -cellPx * 0.28 : 0.0;
    final left = token.pos.x * cellPx - hitSize / 2;
    final top = token.pos.y * cellPx - hitSize / 2 + hopOffsetY;

    final color = widget.controller.state!.players[token.playerIndex].color;

    return AnimatedPositioned(
      key: ValueKey('tok_${token.playerIndex}_${token.tokenIndex}'),
      duration: token.isHopping
          ? const Duration(milliseconds: 125)
          : const Duration(milliseconds: 220),
      curve: token.isHopping ? Curves.easeOutCubic : Curves.easeInOutCubic,
      left: left,
      top: top,
      width: hitSize,
      height: hitSize,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: token.isSelectable
            ? () => widget.controller.selectToken(token.tokenIndex)
            : null,
        child: Center(
          child: TokenWidget(
            color: color,
            size: visualSize,
            isSelectable: token.isSelectable,
            pulseValue: pulse,
            isHopping: token.isHopping,
          ),
        ),
      ),
    );
  }
}
