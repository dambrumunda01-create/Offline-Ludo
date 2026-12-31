import 'package:material_ui/material_ui.dart';

import '../models/player_state.dart';
import '../theme/ludo_palette.dart';

/// Compact horizontal pair of player cards flanking the top or bottom of the board.
class PlayerHudStrip extends StatelessWidget {
  const PlayerHudStrip({
    super.key,
    required this.leftPlayer,
    required this.rightPlayer,
    required this.leftIndex,
    required this.rightIndex,
    required this.activePlayerIndex,
    required this.finishOrder,
    required this.isTop,
  });

  final PlayerState leftPlayer;
  final PlayerState rightPlayer;
  final int leftIndex;
  final int rightIndex;
  final int activePlayerIndex;
  final List<int> finishOrder;
  final bool isTop;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _PlayerCard(
            player: leftPlayer,
            isActiveTurn: leftIndex == activePlayerIndex,
            rank: _rankFor(leftIndex),
            alignRight: false,
            isTop: isTop,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _PlayerCard(
            player: rightPlayer,
            isActiveTurn: rightIndex == activePlayerIndex,
            rank: _rankFor(rightIndex),
            alignRight: true,
            isTop: isTop,
          ),
        ),
      ],
    );
  }

  int? _rankFor(int playerIdx) {
    final idx = finishOrder.indexOf(playerIdx);
    return idx == -1 ? null : idx + 1;
  }
}

class _PlayerCard extends StatelessWidget {
  const _PlayerCard({
    required this.player,
    required this.isActiveTurn,
    required this.rank,
    required this.alignRight,
    required this.isTop,
  });

  final PlayerState player;
  final bool isActiveTurn;
  final int? rank;
  final bool alignRight;
  final bool isTop;

  @override
  Widget build(BuildContext context) {
    if (!player.isActive) {
      return Container(
        height: 46,
        decoration: BoxDecoration(
          color: LudoPalette.surfaceCard.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: LudoPalette.borderSubtle.withValues(alpha: 0.35),
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          '—',
          style: TextStyle(
            color: LudoPalette.textSecondary.withValues(alpha: 0.4),
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }

    final color = LudoPalette.primary(player.color);
    final arrowIcon = isTop
        ? Icons.arrow_drop_down_rounded
        : Icons.arrow_drop_up_rounded;

    final badge = Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 1.6),
      ),
      child: Icon(
        player.isAi ? Icons.smart_toy_rounded : Icons.person_rounded,
        size: 16,
        color: Colors.white,
      ),
    );

    final info = Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment:
            alignRight ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isActiveTurn && !alignRight)
                Icon(arrowIcon, color: LudoPalette.accentGold, size: 22),
              Flexible(
                child: Text(
                  player.name,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isActiveTurn
                        ? LudoPalette.textPrimary
                        : LudoPalette.textSecondary,
                    fontSize: 13,
                    fontWeight: isActiveTurn ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ),
              if (isActiveTurn && alignRight)
                Icon(arrowIcon, color: LudoPalette.accentGold, size: 22),
            ],
          ),
          const SizedBox(height: 3),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < 4; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i < player.tokensInHomeCount
                          ? LudoPalette.accentGold
                          : color.withValues(alpha: 0.35),
                      border: Border.all(
                        color: i < player.tokensInHomeCount
                            ? Colors.white
                            : color.withValues(alpha: 0.7),
                        width: 0.8,
                      ),
                    ),
                  ),
                ),
              if (rank != null) ...[
                const SizedBox(width: 6),
                Text(
                  '#$rank',
                  style: const TextStyle(
                    color: LudoPalette.accentGold,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: isActiveTurn
            ? LudoPalette.surfaceElevated
            : LudoPalette.surfaceCard.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: isActiveTurn ? color : LudoPalette.borderSubtle,
          width: isActiveTurn ? 2.2 : 1.0,
        ),
        boxShadow: isActiveTurn
            ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.36),
                  blurRadius: 10,
                  spreadRadius: 0.5,
                ),
              ]
            : null,
      ),
      child: Row(
        children: alignRight
            ? [info, const SizedBox(width: 8), badge]
            : [badge, const SizedBox(width: 8), info],
      ),
    );
  }
}
