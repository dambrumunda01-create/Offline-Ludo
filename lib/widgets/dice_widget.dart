import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/ludo_enums.dart';
import '../theme/ludo_palette.dart';

/// Tactile animated die displaying exact rolled face `1..6` and active player tint.
class DiceWidget extends StatefulWidget {
  const DiceWidget({
    super.key,
    required this.value,
    required this.activeColor,
    required this.isRolling,
    required this.canRoll,
    required this.onTap,
  });

  final int value;
  final PlayerColor activeColor;
  final bool isRolling;
  final bool canRoll;
  final VoidCallback onTap;

  @override
  State<DiceWidget> createState() => _DiceWidgetState();
}

class _DiceWidgetState extends State<DiceWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _tumbleController;

  @override
  void initState() {
    super.initState();
    _tumbleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
  }

  @override
  void didUpdateWidget(covariant DiceWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isRolling && !oldWidget.isRolling) {
      _tumbleController.repeat();
    } else if (!widget.isRolling && oldWidget.isRolling) {
      _tumbleController.stop();
      _tumbleController.value = 0;
    }
  }

  @override
  void dispose() {
    _tumbleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tint = LudoPalette.primary(widget.activeColor);

    return GestureDetector(
      key: const Key('dice_roll_button'),
      onTap: widget.canRoll ? widget.onTap : null,
      child: AnimatedBuilder(
        animation: _tumbleController,
        builder: (context, child) {
          final angle = widget.isRolling
              ? math.sin(_tumbleController.value * math.pi * 4) * 0.28
              : 0.0;
          final scale = widget.isRolling
              ? 1.0 + math.sin(_tumbleController.value * math.pi * 2) * 0.08
              : (widget.canRoll ? 1.0 : 0.96);
          return Transform.rotate(
            angle: angle,
            child: Transform.scale(scale: scale, child: child),
          );
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 68,
          height: 68,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: widget.canRoll ? LudoPalette.boardSurface : const Color(0xFFE7ECF2),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: widget.canRoll ? tint : tint.withValues(alpha: 0.45),
              width: widget.canRoll ? 3.5 : 2.2,
            ),
            boxShadow: [
              BoxShadow(
                color: widget.canRoll
                    ? tint.withValues(alpha: 0.5)
                    : Colors.black.withValues(alpha: 0.25),
                blurRadius: widget.canRoll ? 16 : 6,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: CustomPaint(
            painter: _DicePipsPainter(
              value: widget.value.clamp(1, 6),
              pipColor: widget.value == 6 ? tint : const Color(0xFF1E293B),
            ),
          ),
        ),
      ),
    );
  }
}

class _DicePipsPainter extends CustomPainter {
  const _DicePipsPainter({required this.value, required this.pipColor});

  final int value;
  final Color pipColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final r = w * 0.115;

    final tl = Offset(w * 0.24, h * 0.24);
    final tr = Offset(w * 0.76, h * 0.24);
    final ml = Offset(w * 0.24, h * 0.50);
    final mc = Offset(w * 0.50, h * 0.50);
    final mr = Offset(w * 0.76, h * 0.50);
    final bl = Offset(w * 0.24, h * 0.76);
    final br = Offset(w * 0.76, h * 0.76);

    final pips = switch (value) {
      1 => [mc],
      2 => [tl, br],
      3 => [tl, mc, br],
      4 => [tl, tr, bl, br],
      5 => [tl, tr, mc, bl, br],
      _ => [tl, tr, ml, mr, bl, br],
    };

    final paint = Paint()..color = pipColor;
    for (final pt in pips) {
      canvas.drawCircle(pt, r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DicePipsPainter oldDelegate) =>
      oldDelegate.value != value || oldDelegate.pipColor != pipColor;
}
