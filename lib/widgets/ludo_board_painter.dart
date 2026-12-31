import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/board_geometry.dart';
import '../models/ludo_enums.dart';
import '../theme/ludo_palette.dart';

/// Paints the classic 15x15 Ludo board: yards, track grid, start squares,
/// 4 safe star squares, directional entry arrows, colored home lanes, and center home triangles.
class LudoBoardPainter extends CustomPainter {
  const LudoBoardPainter({this.activePlayerColor});

  final PlayerColor? activePlayerColor;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / BoardGeometry.boardSize;

    // Warm ivory base surface.
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = LudoPalette.boardSurface,
    );

    // 1. Track grid cells.
    final cellBorderPaint = Paint()
      ..color = LudoPalette.gridLine
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.8, cell * 0.035);

    for (final gc in BoardGeometry.outerTrack) {
      final rect = _cellRect(gc, cell);
      canvas.drawRect(rect, Paint()..color = LudoPalette.boardSurface);
      canvas.drawRect(rect, cellBorderPaint);
    }

    // 2. Colored 5-cell home lanes.
    for (final entry in BoardGeometry.homeLanes.entries) {
      final color = entry.key;
      final fillPaint = Paint()..color = LudoPalette.primary(color);
      final innerTint = Paint()
        ..color = Colors.white.withValues(alpha: 0.14);
      for (final gc in entry.value) {
        final rect = _cellRect(gc, cell);
        canvas.drawRect(rect, fillPaint);
        canvas.drawRect(rect.deflate(cell * 0.1), innerTint);
        canvas.drawRect(rect, cellBorderPaint);
      }
    }

    // 3. Colored start squares on the shared ring.
    for (final entry in BoardGeometry.startIndices.entries) {
      final color = entry.key;
      final rect = _cellRect(BoardGeometry.outerTrack[entry.value], cell);
      canvas.drawRect(rect, Paint()..color = LudoPalette.primary(color));
      canvas.drawRect(rect, cellBorderPaint);
      // Crisp white safety ring marker inside each colored start cell.
      canvas.drawCircle(
        rect.center,
        cell * 0.28,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.2, cell * 0.06),
      );
    }

    // 4. Four safe star squares.
    for (final idx in BoardGeometry.starIndices) {
      final rect = _cellRect(BoardGeometry.outerTrack[idx], cell);
      canvas.drawRect(rect, Paint()..color = const Color(0xFFF3EFE6));
      canvas.drawRect(rect, cellBorderPaint);
      _drawStar(
        canvas,
        rect.center,
        cell * 0.34,
        cell * 0.16,
        const Color(0xFF4B5563),
      );
    }

    // 5. Directional home-lane entry arrows.
    for (final entry in BoardGeometry.entryArrowIndices.entries) {
      final color = entry.key;
      final rect = _cellRect(BoardGeometry.outerTrack[entry.value], cell);
      final angle = switch (color) {
        PlayerColor.blue => -math.pi / 2, // pointing UP
        PlayerColor.red => 0.0, // pointing RIGHT
        PlayerColor.green => math.pi / 2, // pointing DOWN
        PlayerColor.yellow => math.pi, // pointing LEFT
      };
      _drawEntryArrow(canvas, rect.center, cell * 0.31, angle, color);
    }

    // 6. Four 6x6 starting yards.
    _drawYard(canvas, PlayerColor.blue, 0, 9, cell);
    _drawYard(canvas, PlayerColor.red, 0, 0, cell);
    _drawYard(canvas, PlayerColor.green, 9, 0, cell);
    _drawYard(canvas, PlayerColor.yellow, 9, 9, cell);

    // 7. Center 3x3 Home triangles.
    _drawCenterHome(canvas, cell);
  }

  Rect _cellRect(GridCell gc, double cell) =>
      Rect.fromLTWH(gc.col * cell, gc.row * cell, cell, cell);

  void _drawYard(
    Canvas canvas,
    PlayerColor color,
    int startCol,
    int startRow,
    double cell,
  ) {
    final outer = Rect.fromLTWH(
      startCol * cell,
      startRow * cell,
      6 * cell,
      6 * cell,
    );
    final isActive = activePlayerColor == color;
    canvas.drawRect(outer, Paint()..color = LudoPalette.primary(color));

    if (isActive) {
      canvas.drawRect(
        outer.deflate(cell * 0.14),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.92)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(2.0, cell * 0.12),
      );
    }

    // Inner rounded white pad holding the 4 token slots.
    final pad = outer.deflate(cell * 0.95);
    final rrect = RRect.fromRectAndRadius(pad, Radius.circular(cell * 0.48));
    canvas.drawRRect(
      rrect.shift(Offset(0, cell * 0.08)),
      Paint()..color = Colors.black.withValues(alpha: 0.14),
    );
    canvas.drawRRect(rrect, Paint()..color = LudoPalette.boardSurface);
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = LudoPalette.dark(color).withValues(alpha: 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.0, cell * 0.05),
    );

    // Four colored circle wells.
    for (final slot in BoardGeometry.yardSlots[color]!) {
      final center = Offset(slot.x * cell, slot.y * cell);
      canvas.drawCircle(
        center,
        cell * 0.56,
        Paint()..color = LudoPalette.light(color),
      );
      canvas.drawCircle(
        center,
        cell * 0.56,
        Paint()
          ..color = LudoPalette.primary(color)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.5, cell * 0.09),
      );
    }
  }

  void _drawCenterHome(Canvas canvas, double cell) {
    final left = 6 * cell;
    final top = 6 * cell;
    final right = 9 * cell;
    final bottom = 9 * cell;
    final center = Offset(7.5 * cell, 7.5 * cell);

    void drawTri(Offset a, Offset b, PlayerColor color) {
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy)
        ..lineTo(center.dx, center.dy)
        ..close();
      canvas.drawPath(path, Paint()..color = LudoPalette.primary(color));
      canvas.drawPath(
        path,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.2, cell * 0.055),
      );
    }

    drawTri(Offset(left, bottom), Offset(right, bottom), PlayerColor.blue);
    drawTri(Offset(left, top), Offset(left, bottom), PlayerColor.red);
    drawTri(Offset(left, top), Offset(right, top), PlayerColor.green);
    drawTri(Offset(right, top), Offset(right, bottom), PlayerColor.yellow);

    // Outer frame for center 3x3 box.
    canvas.drawRect(
      Rect.fromLTRB(left, top, right, bottom),
      Paint()
        ..color = LudoPalette.dark(PlayerColor.blue).withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.2, cell * 0.06),
    );

    // Subtle crisp emblem dot at exact center apex.
    canvas.drawCircle(center, cell * 0.22, Paint()..color = Colors.white);
    _drawStar(canvas, center, cell * 0.16, cell * 0.07, LudoPalette.accentGold);
  }

  void _drawStar(
    Canvas canvas,
    Offset center,
    double outerR,
    double innerR,
    Color color,
  ) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? outerR : innerR;
      final angle = -math.pi / 2 + i * (math.pi / 5);
      final pt = Offset(
        center.dx + math.cos(angle) * r,
        center.dy + math.sin(angle) * r,
      );
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _drawEntryArrow(
    Canvas canvas,
    Offset center,
    double radius,
    double angle,
    PlayerColor color,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    final path = Path()
      ..moveTo(-radius * 0.85, -radius * 0.34)
      ..lineTo(radius * 0.08, -radius * 0.34)
      ..lineTo(radius * 0.08, -radius * 0.72)
      ..lineTo(radius * 0.92, 0)
      ..lineTo(radius * 0.08, radius * 0.72)
      ..lineTo(radius * 0.08, radius * 0.34)
      ..lineTo(-radius * 0.85, radius * 0.34)
      ..close();
    canvas.drawPath(path, Paint()..color = LudoPalette.primary(color));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant LudoBoardPainter oldDelegate) =>
      oldDelegate.activePlayerColor != activePlayerColor;
}
