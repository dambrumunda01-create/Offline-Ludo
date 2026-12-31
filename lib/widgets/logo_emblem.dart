import 'package:material_ui/material_ui.dart';

import '../models/ludo_enums.dart';
import '../theme/ludo_palette.dart';
import 'glossy_ui.dart';
import 'ludo_board_painter.dart';
import 'token_widget.dart';

/// Original chunky glossy "OFFLINE LUDO" hero emblem featuring a tilted mini board,
/// 3D die, and 4 glossy teardrop pawns. Zero third-party branding.
class OfflineLudoEmblem extends StatelessWidget {
  const OfflineLudoEmblem({super.key, this.themeId = BoardThemeId.classicBlue});

  final BoardThemeId themeId;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 196,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          // Soft bright glow halo behind board + title.
          Container(
            width: 220,
            height: 140,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: LudoPalette.goldBright.withValues(alpha: 0.28),
                  blurRadius: 56,
                  spreadRadius: 16,
                ),
              ],
            ),
          ),

          // Tilted mini 3D board pedestal.
          Positioned(
            bottom: 8,
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0028)
                ..rotateX(-0.92),
              child: Container(
                width: 170,
                height: 170,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: LudoPalette.goldBright, width: 3.5),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x99021633),
                      offset: Offset(0, 14),
                      blurRadius: 18,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: CustomPaint(
                    painter: LudoBoardPainter(
                      themeId: themeId,
                      isPreview: true,
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Four glossy pawns flanking the tilted board.
          Positioned(
            left: 36,
            bottom: 34,
            child: Transform.rotate(
              angle: -0.14,
              child: TokenWidget(
                color: PlayerColor.blue,
                size: 46,
                isSelectable: false,
                pulseValue: 0,
                themeId: themeId,
              ),
            ),
          ),
          Positioned(
            left: 82,
            bottom: 66,
            child: Transform.rotate(
              angle: -0.08,
              child: TokenWidget(
                color: PlayerColor.red,
                size: 32,
                isSelectable: false,
                pulseValue: 0,
                themeId: themeId,
              ),
            ),
          ),
          Positioned(
            right: 82,
            bottom: 66,
            child: Transform.rotate(
              angle: 0.08,
              child: TokenWidget(
                color: PlayerColor.green,
                size: 32,
                isSelectable: false,
                pulseValue: 0,
                themeId: themeId,
              ),
            ),
          ),
          Positioned(
            right: 36,
            bottom: 34,
            child: Transform.rotate(
              angle: 0.14,
              child: TokenWidget(
                color: PlayerColor.yellow,
                size: 46,
                isSelectable: false,
                pulseValue: 0,
                themeId: themeId,
              ),
            ),
          ),

          // Glossy 3D die resting in center of mini board.
          Positioned(
            bottom: 38,
            child: Transform.rotate(
              angle: -0.18,
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(11),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Colors.white, Color(0xFFE3EAF2)],
                  ),
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x88021633),
                      offset: Offset(2, 5),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: const CustomPaint(painter: _MiniDieFivePainter()),
              ),
            ),
          ),

          // Layered "OFFLINE" ribbon above colorful rounded "LUDO" tiles.
          Positioned(
            top: 0,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: const LinearGradient(
                      colors: [LudoPalette.goldBright, LudoPalette.orangeGlow],
                    ),
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x70021633),
                        offset: Offset(0, 3),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                  child: const GlossyHeading(
                    'OFFLINE',
                    fontSize: 15,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 5),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    _LogoLetterBall(letter: 'L', color: LudoPalette.bluePrimary),
                    SizedBox(width: 5),
                    _LogoLetterBall(letter: 'U', color: LudoPalette.redPrimary),
                    SizedBox(width: 5),
                    _LogoLetterBall(letter: 'D', color: LudoPalette.greenPrimary),
                    SizedBox(width: 5),
                    _LogoLetterBall(letter: 'O', color: LudoPalette.yellowPrimary),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LogoLetterBall extends StatelessWidget {
  const _LogoLetterBall({required this.letter, required this.color});

  final String letter;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-0.28, -0.35),
          colors: [Colors.white, Color.lerp(Colors.white, color, 0.22)!],
        ),
        border: Border.all(color: color, width: 4),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.45),
            blurRadius: 10,
          ),
          const BoxShadow(
            color: Color(0x88021633),
            offset: Offset(0, 4),
            blurRadius: 6,
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        letter,
        style: TextStyle(
          color: color,
          fontSize: 27,
          fontWeight: FontWeight.w900,
          height: 1,
          shadows: const [
            Shadow(
              color: Color(0x33000000),
              offset: Offset(0, 1.5),
              blurRadius: 2,
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniDieFivePainter extends CustomPainter {
  const _MiniDieFivePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = const Color(0xFF1A2533);
    final r = size.width * 0.095;
    for (final pt in [
      Offset(size.width * 0.25, size.height * 0.25),
      Offset(size.width * 0.75, size.height * 0.25),
      Offset(size.width * 0.50, size.height * 0.50),
      Offset(size.width * 0.25, size.height * 0.75),
      Offset(size.width * 0.75, size.height * 0.75),
    ]) {
      canvas.drawCircle(pt, r, p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
