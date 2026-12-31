import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../controllers/game_controller.dart';
import '../models/board_geometry.dart';
import '../models/ludo_enums.dart';
import '../theme/ludo_palette.dart';
import 'ludo_board_painter.dart';
import 'token_widget.dart';
import 'vfx_overlay.dart';

class _RenderToken {
  const _RenderToken({
    required this.playerIndex,
    required this.tokenIndex,
    required this.step,
    required this.pos,
    required this.scale,
    required this.isSelectable,
    required this.isHopping,
    required this.isReturning,
    required this.isUnlocking,
    required this.isSquashing,
  });

  final int playerIndex;
  final int tokenIndex;
  final int step;
  final GridPos pos;
  final double scale;
  final bool isSelectable;
  final bool isHopping;
  final bool isReturning;
  final bool isUnlocking;
  final bool isSquashing;
}

/// Full-width bright glossy 15x15 Ludo board with parabolic step hops, big teardrop tokens,
/// smart cell stacking, micro screen shake + spark burst on capture, and confetti bursts.
class LudoBoardWidget extends StatefulWidget {
  const LudoBoardWidget({super.key, required this.controller});

  final GameController controller;

  @override
  State<LudoBoardWidget> createState() => _LudoBoardWidgetState();
}

class _LudoBoardWidgetState extends State<LudoBoardWidget>
    with TickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final AnimationController _captureVfxController;
  late final AnimationController _confettiController;
  int _lastCaptureTick = 0;
  int _lastConfettiTick = 0;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
    _captureVfxController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _confettiController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    );
    _lastCaptureTick = widget.controller.captureVfxTick;
    _lastConfettiTick = widget.controller.confettiTick;
    widget.controller.addListener(_onControllerUpdate);
    _syncPulse();
  }

  @override
  void didUpdateWidget(covariant LudoBoardWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerUpdate);
      widget.controller.addListener(_onControllerUpdate);
      _syncPulse();
    }
  }

  void _onControllerUpdate() {
    _syncPulse();
    if (widget.controller.captureVfxTick != _lastCaptureTick) {
      _lastCaptureTick = widget.controller.captureVfxTick;
      _captureVfxController.forward(from: 0);
    }
    if (widget.controller.confettiTick != _lastConfettiTick) {
      _lastConfettiTick = widget.controller.confettiTick;
      _confettiController.duration = Duration(
        milliseconds: widget.controller.confettiIsWin ? 1700 : 900,
      );
      _confettiController.forward(from: 0);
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
    widget.controller.removeListener(_onControllerUpdate);
    _pulseController.dispose();
    _captureVfxController.dispose();
    _confettiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.controller.state;
    if (state == null) return const SizedBox.shrink();

    final theme = LudoPalette.of(state.boardTheme);
    final selectable = widget.controller.selectableTokenIndices;
    final selectableOwner = widget.controller.selectableOwnerIndex;
    final hopping = widget.controller.hoppingToken;
    final returning = widget.controller.returningToken;

    final labels = {
      for (final p in state.players)
        if (p.isActive) p.color: p.name,
    };

    return AnimatedBuilder(
      animation: _captureVfxController,
      builder: (context, boardChild) {
        final shakeT = _captureVfxController.isAnimating
            ? _captureVfxController.value
            : 0.0;
        final shakeAmp = shakeT > 0 && shakeT < 0.6
            ? (1.0 - shakeT / 0.6) * 5.5
            : 0.0;
        final dx = math.sin(shakeT * math.pi * 14) * shakeAmp;
        final dy = math.cos(shakeT * math.pi * 10) * shakeAmp * 0.55;
        return Transform.translate(offset: Offset(dx, dy), child: boardChild);
      },
      child: AspectRatio(
        aspectRatio: 1,
        child: Container(
          decoration: BoxDecoration(
            color: theme.boardFrame,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: theme.boardFrameAccent, width: 2.2),
            boxShadow: const [
              BoxShadow(
                color: Color(0x8802142B),
                blurRadius: 16,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final boardPx = constraints.maxWidth;
                final cellPx = boardPx / BoardGeometry.boardSize;

                // Group tokens occupying the same board cell for clean fan/stack offsets.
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
                    var scale = step == BoardGeometry.homeStep
                        ? 0.64
                        : (step == BoardGeometry.yardStep ? 1.18 : 1.04);

                    final key = BoardGeometry.occupancyKey(player.color, step);
                    if (key != null) {
                      final group = occupancy[key]!;
                      if (group.length > 1) {
                        final slotIdx = group.indexWhere(
                          (e) => e.$1 == pIdx && e.$2 == tIdx,
                        );
                        final slots = BoardGeometry.stackSlots(group.length);
                        final slot = slots[slotIdx % slots.length];
                        pos = pos.translate(slot.dx * 1.12, slot.dy * 1.05);
                        scale = slot.scale * 1.06;
                      }
                    }

                    final isSelectable =
                        pIdx == selectableOwner && selectable.contains(tIdx);
                    final isHopping =
                        hopping != null &&
                        hopping.$1 == pIdx &&
                        hopping.$2 == tIdx;
                    final isReturning =
                        returning != null &&
                        returning.$1 == pIdx &&
                        returning.$2 == tIdx;

                    renderTokens.add(
                      _RenderToken(
                        playerIndex: pIdx,
                        tokenIndex: tIdx,
                        step: step,
                        pos: pos,
                        scale: scale,
                        isSelectable: isSelectable,
                        isHopping: isHopping,
                        isReturning: isReturning,
                        isUnlocking: isHopping && widget.controller.hopIsUnlock,
                        isSquashing: widget.controller.isSquashLanding &&
                            step != BoardGeometry.yardStep &&
                            step != BoardGeometry.homeStep &&
                            isSelectable == false &&
                            pIdx == state.currentPlayerIndex,
                      ),
                    );
                  }
                }

                // Draw lower-priority tokens first so selectable/hopping/returning sit on top.
                renderTokens.sort((a, b) {
                  final rankA = a.isHopping || a.isReturning
                      ? 3
                      : (a.isSelectable ? 2 : (a.step == BoardGeometry.yardStep ? 0 : 1));
                  final rankB = b.isHopping || b.isReturning
                      ? 3
                      : (b.isSelectable ? 2 : (b.step == BoardGeometry.yardStep ? 0 : 1));
                  return rankA.compareTo(rankB);
                });

                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Static board layer cached in RepaintBoundary for crisp 60fps performance.
                    Positioned.fill(
                      child: RepaintBoundary(
                        child: CustomPaint(
                          painter: LudoBoardPainter(
                            themeId: state.boardTheme,
                            activePlayerColor: state.currentPlayer.color,
                            playerLabels: labels,
                            rotateLabels: widget.controller.settings.labelRotationEnabled,
                          ),
                        ),
                      ),
                    ),

                    // Glossy animated tokens layer.
                    AnimatedBuilder(
                      animation: _pulseController,
                      builder: (context, _) {
                        final pulse = Curves.easeInOut.transform(
                          _pulseController.value,
                        );
                        return Stack(
                          clipBehavior: Clip.none,
                          children: [
                            for (final token in renderTokens)
                              _buildTokenPositioned(
                                token: token,
                                cellPx: cellPx,
                                pulse: pulse,
                                skin: state.tokenSkin,
                                themeId: state.boardTheme,
                              ),
                          ],
                        );
                      },
                    ),

                    // Capture spark burst + flash ring overlay.
                    AnimatedBuilder(
                      animation: _captureVfxController,
                      builder: (context, _) {
                        final vfxPos = widget.controller.captureVfxPos;
                        final vfxColor = widget.controller.captureVfxColor;
                        if (!_captureVfxController.isAnimating ||
                            vfxPos == null ||
                            vfxColor == null) {
                          return const SizedBox.shrink();
                        }
                        return IgnorePointer(
                          child: CustomPaint(
                            size: Size(boardPx, boardPx),
                            painter: SparkBurstPainter(
                              progress: _captureVfxController.value,
                              origin: Offset(vfxPos.x * cellPx, vfxPos.y * cellPx),
                              color: theme.primary(vfxColor),
                            ),
                          ),
                        );
                      },
                    ),

                    // Home entry & Match Win confetti burst overlay.
                    AnimatedBuilder(
                      animation: _confettiController,
                      builder: (context, _) {
                        final origin = widget.controller.confettiOrigin;
                        if (!_confettiController.isAnimating || origin == null) {
                          return const SizedBox.shrink();
                        }
                        return IgnorePointer(
                          child: CustomPaint(
                            size: Size(boardPx, boardPx),
                            painter: ConfettiBurstPainter(
                              progress: _confettiController.value,
                              origin: Offset(origin.x * cellPx, origin.y * cellPx),
                              isWin: widget.controller.confettiIsWin,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTokenPositioned({
    required _RenderToken token,
    required double cellPx,
    required double pulse,
    required TokenSkin skin,
    required BoardThemeId themeId,
  }) {
    final tokenW = cellPx * 1.02 * token.scale;
    final tokenH = tokenW * 1.18;
    final hitW = token.isSelectable ? math.max(tokenW, cellPx * 1.28) : tokenW;
    final hitH = token.isSelectable ? math.max(tokenH, cellPx * 1.38) : tokenH;

    // Anchor pin tip neatly at cell center so tokens stand proud on their square.
    final hopLift = token.isHopping
        ? -cellPx * (token.isUnlocking ? 0.50 : 0.36)
        : (token.isReturning ? -cellPx * 0.42 : 0.0);
    final left = token.pos.x * cellPx - hitW / 2;
    final top = token.pos.y * cellPx - hitH * 0.72 + hopLift;

    final color = widget.controller.state!.players[token.playerIndex].color;

    final squashX = token.isSquashing
        ? 1.16
        : (token.isUnlocking ? 1.10 : 1.0);
    final squashY = token.isSquashing
        ? 0.84
        : (token.isUnlocking ? 1.10 : 1.0);

    return AnimatedPositioned(
      key: ValueKey('tok_${token.playerIndex}_${token.tokenIndex}'),
      duration: token.isReturning
          ? const Duration(milliseconds: 320)
          : (token.isUnlocking
                ? const Duration(milliseconds: 240)
                : (token.isHopping
                      ? const Duration(milliseconds: 125)
                      : const Duration(milliseconds: 210))),
      curve: token.isReturning
          ? Curves.easeInOutCubic
          : (token.isUnlocking
                ? Curves.elasticOut
                : (token.isHopping ? Curves.easeOutCubic : Curves.easeInOutCubic)),
      left: left,
      top: top,
      width: hitW,
      height: hitH,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: token.isSelectable
            ? () => widget.controller.selectToken(token.tokenIndex)
            : null,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: TokenWidget(
            color: color,
            size: tokenW,
            isSelectable: token.isSelectable,
            pulseValue: pulse,
            skin: skin,
            themeId: themeId,
            isHopping: token.isHopping || token.isReturning,
            squashX: squashX,
            squashY: squashY,
          ),
        ),
      ),
    );
  }
}
