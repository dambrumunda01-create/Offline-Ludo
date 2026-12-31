import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/ludo_palette.dart';

/// Paints an expanding impact flash ring + radiant spark burst at a capture point.
class SparkBurstPainter extends CustomPainter {
  const SparkBurstPainter({
    required this.progress,
    required this.origin,
    required this.color,
  });

  final double progress;
  final Offset origin;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final fade = (1.0 - progress).clamp(0.0, 1.0);

    // Impact flash ring.
    final ringR = 12.0 + progress * 46.0;
    canvas.drawCircle(
      origin,
      ringR,
      Paint()
        ..color = Colors.white.withValues(alpha: fade * 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.0 * fade + 1.0,
    );
    canvas.drawCircle(
      origin,
      ringR * 0.65,
      Paint()
        ..color = color.withValues(alpha: fade * 0.45),
    );

    // 12 radial sparks flying outward.
    const count = 12;
    for (var i = 0; i < count; i++) {
      final angle = (i / count) * math.pi * 2 + 0.15;
      final dist = 8.0 + progress * (44.0 + (i % 3) * 14.0);
      final pt = origin + Offset(math.cos(angle) * dist, math.sin(angle) * dist);
      final r = (4.5 - progress * 3.0).clamp(1.2, 5.0);
      canvas.drawCircle(
        pt,
        r,
        Paint()
          ..color = (i.isEven ? LudoPalette.goldBright : Colors.white)
              .withValues(alpha: fade),
      );
    }
  }

  @override
  bool shouldRepaint(covariant SparkBurstPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.origin != origin;
}

/// Lightweight deterministic confetti particle overlay for Home entry and Win celebrations.
class ConfettiBurstPainter extends CustomPainter {
  const ConfettiBurstPainter({
    required this.progress,
    required this.origin,
    required this.isWin,
  });

  final double progress;
  final Offset origin;
  final bool isWin;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final rng = math.Random(isWin ? 77 : 19);
    final count = isWin ? 54 : 24;
    const colors = [
      LudoPalette.redPrimary,
      LudoPalette.greenPrimary,
      LudoPalette.yellowPrimary,
      LudoPalette.bluePrimary,
      Colors.white,
      LudoPalette.orangeGlow,
    ];
    final fade = (1.0 - math.pow(progress, 1.8)).toDouble().clamp(0.0, 1.0);

    for (var i = 0; i < count; i++) {
      final angle = rng.nextDouble() * math.pi * 2;
      final speed = (isWin ? 130.0 : 85.0) + rng.nextDouble() * (isWin ? 160.0 : 65.0);
      final gravity = isWin ? 220.0 : 120.0;
      final dx = math.cos(angle) * speed * progress;
      final dy = math.sin(angle) * speed * progress + 0.5 * gravity * progress * progress;
      final pos = origin + Offset(dx, dy);
      final rot = rng.nextDouble() * 6 + progress * (i.isEven ? 8 : -8);
      final w = isWin ? 8.5 : 6.0;
      final h = isWin ? 5.0 : 3.8;

      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(rot);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: w, height: h),
          const Radius.circular(1.5),
        ),
        Paint()..color = colors[i % colors.length].withValues(alpha: fade),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant ConfettiBurstPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.origin != origin;
}
