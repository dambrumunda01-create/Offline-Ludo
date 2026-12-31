import 'package:material_ui/material_ui.dart';

import '../models/ludo_enums.dart';

/// High-contrast classic Ludo palette on a clean matte slate backdrop.
class LudoPalette {
  LudoPalette._();

  static const Color bgTop = Color(0xFF101926);
  static const Color bgBottom = Color(0xFF1B2838);
  static const Color surfaceCard = Color(0xFF213144);
  static const Color surfaceElevated = Color(0xFF2A3E55);
  static const Color borderSubtle = Color(0xFF39506A);

  static const Color boardFrame = Color(0xFF0E1621);
  static const Color boardSurface = Color(0xFFFCF9F2);
  static const Color gridLine = Color(0xFFC5CDD8);
  static const Color textPrimary = Color(0xFFF4F7FB);
  static const Color textSecondary = Color(0xFFB1C0D2);
  static const Color accentGold = Color(0xFFF6C445);

  static const Color bluePrimary = Color(0xFF1D6CE5);
  static const Color blueDark = Color(0xFF0F3F8E);
  static const Color blueLight = Color(0xFFD6E6FD);

  static const Color redPrimary = Color(0xFFDE3B3B);
  static const Color redDark = Color(0xFF8C1D1D);
  static const Color redLight = Color(0xFFFCDADA);

  static const Color greenPrimary = Color(0xFF1D9E52);
  static const Color greenDark = Color(0xFF106131);
  static const Color greenLight = Color(0xFFD3F3DF);

  static const Color yellowPrimary = Color(0xFFE7AF0A);
  static const Color yellowDark = Color(0xFF966900);
  static const Color yellowLight = Color(0xFFFDF2C4);

  static Color primary(PlayerColor color) => switch (color) {
    PlayerColor.blue => bluePrimary,
    PlayerColor.red => redPrimary,
    PlayerColor.green => greenPrimary,
    PlayerColor.yellow => yellowPrimary,
  };

  static Color dark(PlayerColor color) => switch (color) {
    PlayerColor.blue => blueDark,
    PlayerColor.red => redDark,
    PlayerColor.green => greenDark,
    PlayerColor.yellow => yellowDark,
  };

  static Color light(PlayerColor color) => switch (color) {
    PlayerColor.blue => blueLight,
    PlayerColor.red => redLight,
    PlayerColor.green => greenLight,
    PlayerColor.yellow => yellowLight,
  };
}
