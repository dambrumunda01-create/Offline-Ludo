import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/ludo_enums.dart';
import '../theme/ludo_palette.dart';
import 'token_widget.dart';

/// Attached corner dice pod matching the bright glossy 4-corner board layout:
/// royal-blue bevelled frame with gold border, colored pin badge, recessed blush-white
/// tray, 3D white die shown ONLY on the active turn, and bouncing orange-yellow arrow.
class CornerDicePod extends StatefulWidget {
  const CornerDicePod({
    super.key,
    required this.color,
    required this.isActiveSeat,
    required this.isCurrentTurn,
    required this.diceValue,
    required this.isRolling,
    required this.canRoll,
    required this.tokensHomeCount,
    required this.isLeftSide,
    required this.themeId,
    required this.skin,
    required this.onRoll,
    this.isAi = false,
  });

  final PlayerColor color;
  final bool isActiveSeat;
  final bool isCurrentTurn;
  final int diceValue;
  final bool isRolling;
  final bool canRoll;
  final int tokensHomeCount;
  final bool isLeftSide;
  final BoardThemeId themeId;
  final TokenSkin skin;
  final VoidCallback onRoll;
  final bool isAi;

  @override
  State<CornerDicePod> createState() => _CornerDicePodState();
}

class _CornerDicePodState extends State<CornerDicePod>
    with TickerProviderStateMixin {
  late final AnimationController _tumbleController;
  late final AnimationController _arrowController;

  @override
  void initState() {
    super.initState();
    _tumbleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _arrowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    );
    if (widget.isRolling) _tumbleController.repeat();
    if (widget.canRoll) _arrowController.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant CornerDicePod oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isRolling && !oldWidget.isRolling) {
      _tumbleController.repeat();
    } else if (!widget.isRolling && oldWidget.isRolling) {
      _tumbleController.stop();
      _tumbleController.value = 0;
    }

    if (widget.canRoll && !oldWidget.canRoll) {
      _arrowController.repeat(reverse: true);
    } else if (!widget.canRoll && oldWidget.canRoll) {
      _arrowController.stop();
      _arrowController.value = 0;
    }
  }

  @override
  void dispose() {
    _tumbleController.dispose();
    _arrowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isActiveSeat) {
      return const SizedBox(width: 126, height: 68);
    }

    final theme = LudoPalette.of(widget.themeId);
    final playerTint = theme.primary(widget.color);

    final badge = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            TokenWidget(
              color: widget.color,
              size: 32,
              isSelectable: false,
              pulseValue: 0,
              skin: widget.skin,
              themeId: widget.themeId,
            ),
            if (widget.isAi)
              Positioned(
                bottom: -2,
                right: -4,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0A326B),
                    shape: BoxShape.circle,
                    border: Border.all(color: LudoPalette.goldBright, width: 1),
                  ),
                  child: const Icon(
                    Icons.smart_toy_rounded,
                    size: 10,
                    color: LudoPalette.goldBright,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 4; i++)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 1.4),
                width: 5.5,
                height: 5.5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i < widget.tokensHomeCount
                      ? LudoPalette.goldBright
                      : playerTint.withValues(alpha: 0.32),
                  border: Border.all(
                    color: i < widget.tokensHomeCount
                        ? Colors.white
                        : playerTint.withValues(alpha: 0.72),
                    width: 0.8,
                  ),
                ),
              ),
          ],
        ),
      ],
    );

    final tray = GestureDetector(
      key: widget.isCurrentTurn ? const Key('dice_roll_button') : null,
      behavior: HitTestBehavior.opaque,
      onTap: widget.canRoll ? widget.onRoll : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 62,
        height: 58,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(11),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [LudoPalette.trayBlushTop, LudoPalette.trayBlushBottom],
          ),
          border: Border.all(
            color: widget.isCurrentTurn
                ? LudoPalette.goldBright
                : const Color(0xFFD6A84E),
            width: widget.isCurrentTurn ? 2.8 : 2.0,
          ),
          boxShadow: [
            if (widget.canRoll)
              BoxShadow(
                color: LudoPalette.goldBright.withValues(alpha: 0.65),
                blurRadius: 12,
                spreadRadius: 1,
              ),
            const BoxShadow(
              color: Color(0x33000000),
              offset: Offset(0, 2),
              blurRadius: 3,
            ),
          ],
        ),
        alignment: Alignment.center,
        child: widget.isCurrentTurn
            ? AnimatedBuilder(
                animation: _tumbleController,
                builder: (context, child) {
                  final angle = widget.isRolling
                      ? math.sin(_tumbleController.value * math.pi * 4) * 0.36
                      : 0.0;
                  final scale = widget.isRolling
                      ? 1.0 + math.sin(_tumbleController.value * math.pi * 2) * 0.14
                      : (widget.canRoll ? 1.0 : 0.94);
                  final bounceY = widget.isRolling
                      ? -math.sin(_tumbleController.value * math.pi * 2).abs() * 5
                      : 0.0;
                  return Transform.translate(
                    offset: Offset(0, bounceY),
                    child: Transform.rotate(
                      angle: angle,
                      child: Transform.scale(scale: scale, child: child),
                    ),
                  );
                },
                child: _Glossy3DDie(
                  value: widget.diceValue.clamp(1, 6),
                  highlightColor: playerTint,
                ),
              )
            : const SizedBox.shrink(),
      ),
    );

    final pod = AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: widget.isCurrentTurn
              ? [const Color(0xFF1986EE), const Color(0xFF06429A)]
              : [theme.panelTop, theme.panelBottom],
        ),
        border: Border.all(
          color: widget.isCurrentTurn
              ? LudoPalette.goldBright
              : LudoPalette.goldMid.withValues(alpha: 0.85),
          width: widget.isCurrentTurn ? 3.0 : 2.2,
        ),
        boxShadow: [
          if (widget.isCurrentTurn)
            BoxShadow(
              color: LudoPalette.goldBright.withValues(alpha: 0.55),
              blurRadius: 14,
              spreadRadius: 1,
            ),
          const BoxShadow(
            color: Color(0x6602142B),
            offset: Offset(0, 4),
            blurRadius: 6,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: widget.isLeftSide
            ? [badge, const SizedBox(width: 6), tray]
            : [tray, const SizedBox(width: 6), badge],
      ),
    );

    final arrow = widget.canRoll
        ? AnimatedBuilder(
            animation: _arrowController,
            builder: (context, _) {
              final shift = _arrowController.value * 7.0;
              return Transform.translate(
                offset: Offset(widget.isLeftSide ? shift : -shift, 0),
                child: CustomPaint(
                  size: const Size(30, 30),
                  painter: _PointingArrowPainter(pointLeft: widget.isLeftSide),
                ),
              );
            },
          )
        : const SizedBox(width: 30, height: 30);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: widget.isLeftSide
          ? [pod, const SizedBox(width: 4), arrow]
          : [arrow, const SizedBox(width: 4), pod],
    );
  }
}

class _Glossy3DDie extends StatelessWidget {
  const _Glossy3DDie({required this.value, required this.highlightColor});

  final int value;
  final Color highlightColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(11),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFFFFF), Color(0xFFECEFF4), Color(0xFFD2DAE5)],
          stops: [0.0, 0.65, 1.0],
        ),
        border: Border.all(
          color: value == 6 ? highlightColor : Colors.white,
          width: value == 6 ? 2.2 : 1.6,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x4A000000),
            offset: Offset(0, 3),
            blurRadius: 4,
          ),
        ],
      ),
      child: CustomPaint(
        painter: _DieFacePainter(
          value: value,
          pipColor: value == 6 ? highlightColor : const Color(0xFF141B26),
        ),
      ),
    );
  }
}

class _DieFacePainter extends CustomPainter {
  const _DieFacePainter({required this.value, required this.pipColor});

  final int value;
  final Color pipColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final r = value == 1 ? w * 0.14 : w * 0.105;

    final tl = Offset(w * 0.25, h * 0.25);
    final tr = Offset(w * 0.75, h * 0.25);
    final ml = Offset(w * 0.25, h * 0.50);
    final mc = Offset(w * 0.50, h * 0.50);
    final mr = Offset(w * 0.75, h * 0.50);
    final bl = Offset(w * 0.25, h * 0.75);
    final br = Offset(w * 0.75, h * 0.75);

    final pips = switch (value) {
      1 => [mc],
      2 => [tl, br],
      3 => [tl, mc, br],
      4 => [tl, tr, bl, br],
      5 => [tl, tr, mc, bl, br],
      _ => [tl, tr, ml, mr, bl, br],
    };

    final p = Paint()..color = pipColor;
    for (final pt in pips) {
      canvas.drawCircle(pt, r, p);
    }
  }

  @override
  bool shouldRepaint(covariant _DieFacePainter oldDelegate) =>
      oldDelegate.value != value || oldDelegate.pipColor != pipColor;
}

class _PointingArrowPainter extends CustomPainter {
  const _PointingArrowPainter({required this.pointLeft});

  final bool pointLeft;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    if (!pointLeft) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * 0.06, h * 0.50)
      ..lineTo(w * 0.56, h * 0.10)
      ..lineTo(w * 0.56, h * 0.34)
      ..lineTo(w * 0.94, h * 0.34)
      ..lineTo(w * 0.94, h * 0.66)
      ..lineTo(w * 0.56, h * 0.66)
      ..lineTo(w * 0.56, h * 0.90)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF7D2E00)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.6
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFEA4F), Color(0xFFFF8800)],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PointingArrowPainter oldDelegate) =>
      oldDelegate.pointLeft != pointLeft;
}
