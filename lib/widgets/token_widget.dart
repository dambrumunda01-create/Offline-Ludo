import 'package:material_ui/material_ui.dart';

import '../models/ludo_enums.dart';
import '../theme/ludo_palette.dart';

/// Glossy vector Ludo token with elevation shadow and optional pulsing selectable ring.
class TokenWidget extends StatelessWidget {
  const TokenWidget({
    super.key,
    required this.color,
    required this.size,
    required this.isSelectable,
    required this.pulseValue,
    this.isHopping = false,
    this.stackCount,
  });

  final PlayerColor color;
  final double size;
  final bool isSelectable;
  final double pulseValue;
  final bool isHopping;
  final int? stackCount;

  @override
  Widget build(BuildContext context) {
    final fill = LudoPalette.primary(color);
    final rim = LudoPalette.dark(color);
    final scale = isHopping ? 1.18 : 1.0;

    return Transform.scale(
      scale: scale,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            if (isSelectable)
              Container(
                width: size * (1.12 + 0.16 * pulseValue),
                height: size * (1.12 + 0.16 * pulseValue),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.92),
                    width: size * 0.10,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: LudoPalette.accentGold.withValues(
                        alpha: 0.55 + 0.35 * pulseValue,
                      ),
                      blurRadius: 6 + 4 * pulseValue,
                      spreadRadius: 1,
                    ),
                  ],
                ),
              ),
            Container(
              width: size * 0.88,
              height: size * 0.88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  center: const Alignment(-0.32, -0.36),
                  radius: 0.88,
                  colors: [
                    Color.lerp(fill, Colors.white, 0.34)!,
                    fill,
                    rim,
                  ],
                ),
                border: Border.all(
                  color: Colors.white,
                  width: (size * 0.085).clamp(1.2, 2.8),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isHopping ? 0.42 : 0.32),
                    blurRadius: isHopping ? 6 : 2.5,
                    offset: Offset(0, isHopping ? 4 : 1.6),
                  ),
                ],
              ),
              child: Center(
                child: Container(
                  width: size * 0.42,
                  height: size * 0.42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.72),
                      width: 1.1,
                    ),
                    color: fill.withValues(alpha: 0.6),
                  ),
                  child: stackCount != null && stackCount! > 1
                      ? Center(
                          child: FittedBox(
                            child: Text(
                              '$stackCount',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 10,
                                height: 1,
                              ),
                            ),
                          ),
                        )
                      : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
