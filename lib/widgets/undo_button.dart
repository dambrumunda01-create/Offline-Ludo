import 'package:material_ui/material_ui.dart';

import '../theme/ludo_palette.dart';

/// Circular arrow Undo button with remaining charge badge and optional AI grace countdown ring.
class UndoButton extends StatelessWidget {
  const UndoButton({
    super.key,
    required this.enabled,
    required this.remainingCount,
    required this.isGraceActive,
    required this.graceProgress,
    required this.onTap,
  });

  final bool enabled;
  final int remainingCount;
  final bool isGraceActive;
  final double graceProgress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bgColor = enabled
        ? LudoPalette.accentGold
        : LudoPalette.surfaceCard.withValues(alpha: 0.7);
    final iconColor = enabled
        ? const Color(0xFF1A1F29)
        : LudoPalette.textSecondary.withValues(alpha: 0.45);

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        if (isGraceActive && enabled)
          SizedBox(
            width: 66,
            height: 66,
            child: CircularProgressIndicator(
              value: graceProgress,
              strokeWidth: 3.5,
              backgroundColor: Colors.white.withValues(alpha: 0.14),
              valueColor: const AlwaysStoppedAnimation<Color>(
                LudoPalette.accentGold,
              ),
            ),
          ),
        SizedBox(
          width: 54,
          height: 54,
          child: Material(
            color: bgColor,
            shape: CircleBorder(
              side: BorderSide(
                color: enabled
                    ? Colors.white.withValues(alpha: 0.9)
                    : LudoPalette.borderSubtle,
                width: enabled ? 2.0 : 1.2,
              ),
            ),
            elevation: enabled ? 6 : 0,
            child: InkWell(
              key: const Key('undo_button'),
              customBorder: const CircleBorder(),
              onTap: enabled ? onTap : null,
              child: Icon(
                Icons.undo_rounded,
                color: iconColor,
                size: 28,
              ),
            ),
          ),
        ),
        Positioned(
          right: -2,
          top: -2,
          child: Container(
            key: const Key('undo_badge'),
            constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
            padding: const EdgeInsets.symmetric(horizontal: 5),
            decoration: BoxDecoration(
              color: remainingCount > 0
                  ? LudoPalette.bluePrimary
                  : const Color(0xFF475569),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: Colors.white, width: 1.5),
            ),
            alignment: Alignment.center,
            child: Text(
              '$remainingCount',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                height: 1,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
