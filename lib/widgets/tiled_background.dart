import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/ludo_enums.dart';
import '../theme/ludo_palette.dart';

/// Vibrant Royal Blue (or themed) gradient backdrop with diagonal tiled translucent
/// Ludo-board pattern (~-24°) and soft center radial glow, wrapped in [RepaintBoundary].
class TiledLudoBackground extends StatelessWidget {
  const TiledLudoBackground({
    super.key,
    required this.child,
    this.themeId = BoardThemeId.classicBlue,
  });

  final Widget child;
  final BoardThemeId themeId;

  @override
  Widget build(BuildContext context) {
    final theme = LudoPalette.of(themeId);
    return Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [theme.bgTop, theme.bgMid, theme.bgBottom],
                ),
              ),
              child: CustomPaint(
                painter: _TiledPatternPainter(
                  tint: theme.patternTint,
                  glow: theme.bgGlow,
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _TiledPatternPainter extends CustomPainter {
  const _TiledPatternPainter({required this.tint, required this.glow});

  final Color tint;
  final Color glow;

  @override
  void paint(Canvas canvas, Size size) {
    // Soft center radial glow behind hero emblem / board.
    final center = Offset(size.width * 0.5, size.height * 0.45);
    final radius = math.max(size.width, size.height) * 0.62;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = RadialGradient(
          colors: [
            glow.withValues(alpha: 0.34),
            glow.withValues(alpha: 0.10),
            Colors.transparent,
          ],
          stops: const [0.0, 0.52, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );

    // Rotated diagonal Ludo tile motif (~-24 degrees).
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(-24 * math.pi / 180);

    final diag = math.sqrt(size.width * size.width + size.height * size.height);
    const tile = 132.0;
    final fillPaint = Paint()..color = tint.withValues(alpha: 0.055);
    final softFill = Paint()..color = tint.withValues(alpha: 0.035);
    final strokePaint = Paint()
      ..color = tint.withValues(alpha: 0.085)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final start = -diag * 0.65;
    final end = diag * 0.65;
    var row = 0;
    for (var y = start; y < end; y += tile) {
      var col = 0;
      for (var x = start; x < end; x += tile) {
        final origin = Offset(x, y);
        final rect = Rect.fromLTWH(origin.dx + 10, origin.dy + 10, tile - 20, tile - 20);
        if ((row + col).isEven) {
          // Mini translucent Ludo yard with 4 circle pips.
          final rr = RRect.fromRectAndRadius(rect, const Radius.circular(14));
          canvas.drawRRect(rr, softFill);
          canvas.drawRRect(rr, strokePaint);
          final inner = rect.deflate(18);
          canvas.drawRRect(
            RRect.fromRectAndRadius(inner, const Radius.circular(8)),
            fillPaint,
          );
          for (final dx in [-14.0, 14.0]) {
            for (final dy in [-14.0, 14.0]) {
              canvas.drawCircle(
                rect.center + Offset(dx, dy),
                8.5,
                fillPaint,
              );
            }
          }
        } else {
          // Mini track strip + star / arrow motif.
          final strip = RRect.fromRectAndRadius(
            Rect.fromCenter(center: rect.center, width: tile - 26, height: 34),
            const Radius.circular(6),
          );
          canvas.drawRRect(strip, softFill);
          canvas.drawRRect(strip, strokePaint);
          canvas.drawLine(
            Offset(strip.left + 28, strip.top),
            Offset(strip.left + 28, strip.bottom),
            strokePaint,
          );
          canvas.drawLine(
            Offset(strip.right - 28, strip.top),
            Offset(strip.right - 28, strip.bottom),
            strokePaint,
          );
          _drawTinyStar(canvas, rect.center + const Offset(0, -34), 10, fillPaint);
          _drawTinyArrow(canvas, rect.center + const Offset(0, 34), 11, strokePaint);
        }
        col++;
      }
      row++;
    }

    canvas.restore();
  }

  void _drawTinyStar(Canvas canvas, Offset center, double r, Paint paint) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final rad = i.isEven ? r : r * 0.45;
      final a = -math.pi / 2 + i * math.pi / 5;
      final pt = Offset(center.dx + math.cos(a) * rad, center.dy + math.sin(a) * rad);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  void _drawTinyArrow(Canvas canvas, Offset center, double r, Paint paint) {
    final path = Path()
      ..moveTo(center.dx - r, center.dy)
      ..lineTo(center.dx + r * 0.6, center.dy)
      ..moveTo(center.dx + r * 0.1, center.dy - r * 0.5)
      ..lineTo(center.dx + r * 0.7, center.dy)
      ..lineTo(center.dx + r * 0.1, center.dy + r * 0.5);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _TiledPatternPainter oldDelegate) =>
      oldDelegate.tint != tint || oldDelegate.glow != glow;
}
