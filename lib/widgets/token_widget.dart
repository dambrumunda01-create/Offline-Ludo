import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/ludo_enums.dart';
import '../theme/ludo_palette.dart';

/// Big chunky glossy token supporting 4 free unlocked skins via [CustomPainter].
class TokenWidget extends StatelessWidget {
  const TokenWidget({
    super.key,
    required this.color,
    required this.size,
    required this.isSelectable,
    required this.pulseValue,
    this.skin = TokenSkin.classicPin,
    this.themeId = BoardThemeId.classicBlue,
    this.isHopping = false,
    this.squashX = 1.0,
    this.squashY = 1.0,
  });

  final PlayerColor color;
  final double size;
  final bool isSelectable;
  final double pulseValue;
  final TokenSkin skin;
  final BoardThemeId themeId;
  final bool isHopping;
  final double squashX;
  final double squashY;

  @override
  Widget build(BuildContext context) {
    final theme = LudoPalette.of(themeId);
    final fill = theme.primary(color);
    final dark = theme.dark(color);
    final bobOffset = isSelectable && !isHopping ? -pulseValue * size * 0.10 : 0.0;
    final hopScale = isHopping ? 1.18 : 1.0;

    return Transform.translate(
      offset: Offset(0, bobOffset),
      child: Transform(
        alignment: Alignment.bottomCenter,
        transform: Matrix4.diagonal3Values(
          hopScale * squashX,
          hopScale * squashY,
          1.0,
        ),
        child: SizedBox(
          width: size,
          height: size * 1.18,
          child: Stack(
            alignment: Alignment.bottomCenter,
            clipBehavior: Clip.none,
            children: [
              // Glowing pulse ring under movable tokens.
              if (isSelectable)
                Positioned(
                  bottom: size * 0.04,
                  child: Container(
                    width: size * (0.98 + 0.24 * pulseValue),
                    height: size * (0.48 + 0.12 * pulseValue),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(size),
                      border: Border.all(
                        color: LudoPalette.goldBright.withValues(
                          alpha: 0.72 + 0.28 * pulseValue,
                        ),
                        width: math.max(2.0, size * 0.09),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: LudoPalette.goldBright.withValues(
                            alpha: 0.50 + 0.35 * pulseValue,
                          ),
                          blurRadius: 8 + 5 * pulseValue,
                          spreadRadius: 1.0,
                        ),
                      ],
                    ),
                  ),
                ),

              // Grounding soft elliptical shadow.
              Positioned(
                bottom: size * 0.02,
                child: Container(
                  width: size * (isHopping ? 0.56 : 0.70),
                  height: size * (isHopping ? 0.18 : 0.24),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(size),
                    color: Colors.black.withValues(alpha: isHopping ? 0.22 : 0.34),
                  ),
                ),
              ),

              // Actual vector skin artwork.
              Positioned.fill(
                bottom: size * 0.06,
                child: CustomPaint(
                  painter: _TokenSkinPainter(
                    skin: skin,
                    fill: fill,
                    dark: dark,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TokenSkinPainter extends CustomPainter {
  const _TokenSkinPainter({
    required this.skin,
    required this.fill,
    required this.dark,
  });

  final TokenSkin skin;
  final Color fill;
  final Color dark;

  @override
  void paint(Canvas canvas, Size size) {
    switch (skin) {
      case TokenSkin.classicPin:
        _paintTeardropPin(canvas, size);
      case TokenSkin.starCoin:
        _paintStarCoin(canvas, size);
      case TokenSkin.crownPawn:
        _paintCrownPawn(canvas, size);
      case TokenSkin.gemDrop:
        _paintGemDrop(canvas, size);
    }
  }

  /// Chunky white-rimmed teardrop map-pin pawn matching classic bright Ludo tokens.
  void _paintTeardropPin(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;
    final headCy = h * 0.36;
    final headR = w * 0.38;
    final tipY = h * 0.96;

    // Colored base pedestal halo visible beneath the pin tip.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, tipY - h * 0.04),
        width: w * 0.62,
        height: h * 0.22,
      ),
      Paint()..color = dark.withValues(alpha: 0.45),
    );

    // Outer thick glossy white pin silhouette.
    final pinPath = Path()
      ..moveTo(cx, tipY)
      ..quadraticBezierTo(cx - headR * 0.95, h * 0.66, cx - headR, headCy)
      ..arcTo(
        Rect.fromCircle(center: Offset(cx, headCy), radius: headR),
        math.pi,
        math.pi,
        false,
      )
      ..quadraticBezierTo(cx + headR * 0.95, h * 0.66, cx, tipY)
      ..close();

    // Subtle dark outer stroke for crisp contrast over both white and colored cells.
    canvas.drawPath(
      pinPath,
      Paint()
        ..color = const Color(0xFF1A2533).withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.8, w * 0.09)
        ..strokeJoin = StrokeJoin.round,
    );

    // Pearl-white beveled shell.
    canvas.drawPath(
      pinPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFFFFF), Color(0xFFE7ECF2), Color(0xFFC4CFDC)],
          stops: [0.0, 0.58, 1.0],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    // Inner colored core sphere with specular gloss.
    final coreR = headR * 0.64;
    final coreCenter = Offset(cx, headCy);
    canvas.drawCircle(
      coreCenter,
      coreR + w * 0.025,
      Paint()..color = dark,
    );
    canvas.drawCircle(
      coreCenter,
      coreR,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.32, -0.38),
          radius: 0.95,
          colors: [
            Color.lerp(fill, Colors.white, 0.42)!,
            fill,
            dark,
          ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(Rect.fromCircle(center: coreCenter, radius: coreR)),
    );

    // Bright curved specular shine highlight on the colored core.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx - coreR * 0.30, headCy - coreR * 0.32),
        width: coreR * 0.52,
        height: coreR * 0.30,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );
  }

  /// Glossy metallic beveled coin disc with embossed star.
  void _paintStarCoin(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w * 0.5, h * 0.56);
    final r = w * 0.42;

    // 3D coin thickness lip.
    canvas.drawCircle(
      center.translate(0, h * 0.07),
      r,
      Paint()..color = dark,
    );
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFDDE5EF)],
        ).createShader(Rect.fromCircle(center: center, radius: r)),
    );
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = const Color(0xFF1A2533).withValues(alpha: 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.4, w * 0.06),
    );
    final innerR = r * 0.78;
    canvas.drawCircle(
      center,
      innerR,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.35),
          colors: [Color.lerp(fill, Colors.white, 0.38)!, fill, dark],
        ).createShader(Rect.fromCircle(center: center, radius: innerR)),
    );
    _drawStar(canvas, center, innerR * 0.62, innerR * 0.28, Colors.white);
  }

  /// Royal glossy pawn topped with a bright golden 3-point crown.
  void _paintCrownPawn(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;
    final body = Path()
      ..moveTo(cx - w * 0.36, h * 0.88)
      ..quadraticBezierTo(cx - w * 0.30, h * 0.52, cx - w * 0.16, h * 0.46)
      ..lineTo(cx + w * 0.16, h * 0.46)
      ..quadraticBezierTo(cx + w * 0.30, h * 0.52, cx + w * 0.36, h * 0.88)
      ..close();

    canvas.drawPath(
      body,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(2.0, w * 0.11)
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(fill, Colors.white, 0.32)!, fill, dark],
        ).createShader(Rect.fromLTWH(0, h * 0.42, w, h * 0.5)),
    );

    final headR = w * 0.26;
    final headC = Offset(cx, h * 0.38);
    canvas.drawCircle(
      headC,
      headR + w * 0.055,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      headC,
      headR,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.35),
          colors: [Color.lerp(fill, Colors.white, 0.4)!, fill, dark],
        ).createShader(Rect.fromCircle(center: headC, radius: headR)),
    );

    // Golden crown perched on top.
    final crown = Path()
      ..moveTo(cx - w * 0.22, h * 0.24)
      ..lineTo(cx - w * 0.25, h * 0.06)
      ..lineTo(cx - w * 0.10, h * 0.16)
      ..lineTo(cx, h * 0.02)
      ..lineTo(cx + w * 0.10, h * 0.16)
      ..lineTo(cx + w * 0.25, h * 0.06)
      ..lineTo(cx + w * 0.22, h * 0.24)
      ..close();
    canvas.drawPath(
      crown,
      Paint()
        ..color = const Color(0xFF7D4B00)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.2, w * 0.045),
    );
    canvas.drawPath(
      crown,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFEE70), LudoPalette.goldMid],
        ).createShader(Rect.fromLTWH(0, 0, w, h * 0.25)),
    );
  }

  /// Faceted glossy crystal gem drop pawn.
  void _paintGemDrop(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;
    final outer = Path()
      ..moveTo(cx, h * 0.06)
      ..lineTo(cx + w * 0.36, h * 0.40)
      ..lineTo(cx + w * 0.22, h * 0.90)
      ..lineTo(cx, h * 0.98)
      ..lineTo(cx - w * 0.22, h * 0.90)
      ..lineTo(cx - w * 0.36, h * 0.40)
      ..close();

    canvas.drawPath(
      outer,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(2.0, w * 0.10)
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      outer,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(fill, Colors.white, 0.45)!, fill, dark],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    // Bright center diamond facet.
    final facet = Path()
      ..moveTo(cx, h * 0.22)
      ..lineTo(cx + w * 0.18, h * 0.42)
      ..lineTo(cx, h * 0.72)
      ..lineTo(cx - w * 0.18, h * 0.42)
      ..close();
    canvas.drawPath(
      facet,
      Paint()..color = Colors.white.withValues(alpha: 0.46),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx - w * 0.11, h * 0.32),
        width: w * 0.14,
        height: h * 0.09,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );
  }

  void _drawStar(Canvas canvas, Offset center, double outerR, double innerR, Color c) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? outerR : innerR;
      final a = -math.pi / 2 + i * math.pi / 5;
      final pt = Offset(center.dx + math.cos(a) * r, center.dy + math.sin(a) * r);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = c);
  }

  @override
  bool shouldRepaint(covariant _TokenSkinPainter oldDelegate) =>
      oldDelegate.skin != skin ||
      oldDelegate.fill != fill ||
      oldDelegate.dark != dark;
}
