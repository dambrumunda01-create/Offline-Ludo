import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/board_geometry.dart';
import '../models/ludo_enums.dart';
import '../theme/ludo_palette.dart';

/// Paints the bright, glossy classic 15x15 Ludo board matching the chosen offline theme.
class LudoBoardPainter extends CustomPainter {
  const LudoBoardPainter({
    this.themeId = BoardThemeId.classicBlue,
    this.activePlayerColor,
    this.playerLabels,
    this.rotateLabels = true,
    this.isPreview = false,
  });

  final BoardThemeId themeId;
  final PlayerColor? activePlayerColor;
  final Map<PlayerColor, String>? playerLabels;
  final bool rotateLabels;
  final bool isPreview;

  @override
  void paint(Canvas canvas, Size size) {
    final theme = LudoPalette.of(themeId);
    final cell = size.width / BoardGeometry.boardSize;

    // Crisp bright base surface.
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = theme.tileLight,
    );

    final borderPaint = Paint()
      ..color = theme.tileBorder
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.7, cell * 0.036);

    // 1. Track cells with crisp beveled white gloss.
    for (final gc in BoardGeometry.outerTrack) {
      final rect = _cellRect(gc, cell);
      canvas.drawRect(rect, Paint()..color = theme.tileBevel);
      final inner = rect.deflate(cell * 0.06);
      canvas.drawRRect(
        RRect.fromRectAndRadius(inner, Radius.circular(cell * 0.12)),
        Paint()..color = theme.tileLight,
      );
      canvas.drawRect(rect, borderPaint);
    }

    // 2. Bright glossy 5-cell home lanes.
    for (final entry in BoardGeometry.homeLanes.entries) {
      final color = entry.key;
      final fill = theme.primary(color);
      final dark = theme.dark(color);
      for (final gc in entry.value) {
        final rect = _cellRect(gc, cell);
        canvas.drawRect(
          rect,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color.lerp(fill, Colors.white, 0.18)!, fill, dark],
              stops: const [0.0, 0.58, 1.0],
            ).createShader(rect),
        );
        canvas.drawRect(rect, borderPaint);
      }
    }

    // 3. Colored start squares on the shared ring.
    for (final entry in BoardGeometry.startIndices.entries) {
      final color = entry.key;
      final fill = theme.primary(color);
      final dark = theme.dark(color);
      final rect = _cellRect(BoardGeometry.outerTrack[entry.value], cell);
      canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color.lerp(fill, Colors.white, 0.16)!, fill, dark],
          ).createShader(rect),
      );
      canvas.drawRect(rect, borderPaint);
    }

    // 4. Four bold outlined safe star squares.
    for (final idx in BoardGeometry.starIndices) {
      final rect = _cellRect(BoardGeometry.outerTrack[idx], cell);
      canvas.drawRect(rect, Paint()..color = theme.tileLight);
      canvas.drawRect(rect, borderPaint);
      _drawOutlinedStar(
        canvas,
        rect.center,
        cell * 0.37,
        cell * 0.17,
        theme.starStroke,
      );
    }

    // 5. Inward directional home-lane entry arrows.
    for (final entry in BoardGeometry.entryArrowIndices.entries) {
      final color = entry.key;
      final rect = _cellRect(BoardGeometry.outerTrack[entry.value], cell);
      final angle = switch (color) {
        PlayerColor.blue => -math.pi / 2,
        PlayerColor.red => 0.0,
        PlayerColor.green => math.pi / 2,
        PlayerColor.yellow => math.pi,
      };
      _drawEntryArrow(canvas, rect.center, cell * 0.30, angle, theme.primary(color));
    }

    // 6. Four bright glossy 6x6 yards with white inner pads and 4 recessed sockets.
    _drawYard(canvas, theme, PlayerColor.blue, 0, 9, cell);
    _drawYard(canvas, theme, PlayerColor.red, 0, 0, cell);
    _drawYard(canvas, theme, PlayerColor.green, 9, 0, cell);
    _drawYard(canvas, theme, PlayerColor.yellow, 9, 9, cell);

    // 7. Glossy center 3x3 Home triangles.
    _drawCenterHome(canvas, theme, cell);

    // 8. Optional yard-edge player labels (matching classic reference layout).
    if (!isPreview && playerLabels != null) {
      _drawYardLabels(canvas, cell);
    }
  }

  Rect _cellRect(GridCell gc, double cell) =>
      Rect.fromLTWH(gc.col * cell, gc.row * cell, cell, cell);

  void _drawYard(
    Canvas canvas,
    BoardThemeData theme,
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
    final fill = theme.primary(color);
    final dark = theme.dark(color);

    canvas.drawRect(
      outer,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(fill, Colors.white, 0.14)!, fill, dark],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(outer),
    );

    if (!isPreview && activePlayerColor == color) {
      canvas.drawRect(
        outer.deflate(cell * 0.08),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.90)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.8, cell * 0.10),
      );
    }

    // Crisp white inner yard box with subtle drop shadow.
    final pad = outer.deflate(cell * 1.02);
    final rrect = RRect.fromRectAndRadius(pad, Radius.circular(cell * 0.16));
    canvas.drawRRect(
      rrect.shift(Offset(0, cell * 0.07)),
      Paint()..color = Colors.black.withValues(alpha: 0.16),
    );
    canvas.drawRRect(rrect, Paint()..color = theme.yardPad);

    // 4 recessed colored sockets matching token positions.
    for (final slot in BoardGeometry.yardSlots[color]!) {
      final center = Offset(slot.x * cell, slot.y * cell);
      final r = cell * 0.52;
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(0.18, 0.22),
            colors: [fill, dark],
          ).createShader(Rect.fromCircle(center: center, radius: r)),
      );
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..color = dark.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.0, cell * 0.06),
      );
    }
  }

  void _drawCenterHome(Canvas canvas, BoardThemeData theme, double cell) {
    final left = 6 * cell;
    final top = 6 * cell;
    final right = 9 * cell;
    final bottom = 9 * cell;
    final center = Offset(7.5 * cell, 7.5 * cell);

    void drawTri(Offset a, Offset b, PlayerColor color) {
      final fill = theme.primary(color);
      final dark = theme.dark(color);
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy)
        ..lineTo(center.dx, center.dy)
        ..close();
      final bounds = path.getBounds();
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color.lerp(fill, Colors.white, 0.20)!, fill, dark],
          ).createShader(bounds),
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.58)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.8, cell * 0.045),
      );
    }

    drawTri(Offset(left, bottom), Offset(right, bottom), PlayerColor.blue);
    drawTri(Offset(left, top), Offset(left, bottom), PlayerColor.red);
    drawTri(Offset(left, top), Offset(right, top), PlayerColor.green);
    drawTri(Offset(right, top), Offset(right, bottom), PlayerColor.yellow);
  }

  void _drawOutlinedStar(
    Canvas canvas,
    Offset center,
    double outerR,
    double innerR,
    Color strokeColor,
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
    canvas.drawPath(path, Paint()..color = Colors.white);
    canvas.drawPath(
      path,
      Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.2, outerR * 0.16)
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _drawEntryArrow(
    Canvas canvas,
    Offset center,
    double radius,
    double angle,
    Color color,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    final path = Path()
      ..moveTo(-radius * 0.90, -radius * 0.14)
      ..lineTo(radius * 0.28, -radius * 0.14)
      ..lineTo(radius * 0.28, -radius * 0.52)
      ..lineTo(radius * 0.92, 0)
      ..lineTo(radius * 0.28, radius * 0.52)
      ..lineTo(radius * 0.28, radius * 0.14)
      ..lineTo(-radius * 0.90, radius * 0.14)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
    canvas.restore();
  }

  void _drawYardLabels(Canvas canvas, double cell) {
    void paintLabel(
      String text,
      Offset pos,
      double angle,
    ) {
      if (text.isEmpty) return;
      final trimmed = text.length > 12 ? '${text.substring(0, 11)}…' : text;
      final fontSize = (cell * 0.56).clamp(9.0, 15.0);
      final strokePainter = TextPainter(
        text: TextSpan(
          text: trimmed,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.6
              ..color = Colors.black.withValues(alpha: 0.72),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final fillPainter = TextPainter(
        text: TextSpan(
          text: trimmed,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(angle);
      final offset = Offset(-fillPainter.width / 2, -fillPainter.height / 2);
      strokePainter.paint(canvas, offset);
      fillPainter.paint(canvas, offset);
      canvas.restore();
    }

    // Blue (bottom-left edge, upright)
    paintLabel(
      playerLabels![PlayerColor.blue] ?? '',
      Offset(3.0 * cell, 14.52 * cell),
      0,
    );
    // Red (top-left edge, rotated along left border when enabled)
    paintLabel(
      playerLabels![PlayerColor.red] ?? '',
      rotateLabels ? Offset(0.50 * cell, 3.0 * cell) : Offset(3.0 * cell, 0.50 * cell),
      rotateLabels ? math.pi / 2 : 0,
    );
    // Green (top-right edge, inverted when enabled)
    paintLabel(
      playerLabels![PlayerColor.green] ?? '',
      Offset(12.0 * cell, 0.50 * cell),
      rotateLabels ? math.pi : 0,
    );
    // Yellow (bottom-right edge, rotated along right border when enabled)
    paintLabel(
      playerLabels![PlayerColor.yellow] ?? '',
      rotateLabels ? Offset(14.50 * cell, 12.0 * cell) : Offset(12.0 * cell, 14.52 * cell),
      rotateLabels ? -math.pi / 2 : 0,
    );
  }

  @override
  bool shouldRepaint(covariant LudoBoardPainter oldDelegate) =>
      oldDelegate.themeId != themeId ||
      oldDelegate.activePlayerColor != activePlayerColor ||
      oldDelegate.rotateLabels != rotateLabels ||
      oldDelegate.isPreview != isPreview ||
      oldDelegate.playerLabels != playerLabels;
}
