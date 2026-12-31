import 'package:material_ui/material_ui.dart';

import '../models/ludo_enums.dart';

/// Complete visual palette for an offline board & background theme.
class BoardThemeData {
  const BoardThemeData({
    required this.id,
    required this.bgTop,
    required this.bgMid,
    required this.bgBottom,
    required this.bgGlow,
    required this.patternTint,
    required this.boardFrame,
    required this.boardFrameAccent,
    required this.tileLight,
    required this.tileBevel,
    required this.tileBorder,
    required this.yardPad,
    required this.red,
    required this.redDark,
    required this.green,
    required this.greenDark,
    required this.yellow,
    required this.yellowDark,
    required this.blue,
    required this.blueDark,
    required this.starStroke,
    required this.panelTop,
    required this.panelBottom,
  });

  final BoardThemeId id;
  final Color bgTop;
  final Color bgMid;
  final Color bgBottom;
  final Color bgGlow;
  final Color patternTint;
  final Color boardFrame;
  final Color boardFrameAccent;
  final Color tileLight;
  final Color tileBevel;
  final Color tileBorder;
  final Color yardPad;
  final Color red;
  final Color redDark;
  final Color green;
  final Color greenDark;
  final Color yellow;
  final Color yellowDark;
  final Color blue;
  final Color blueDark;
  final Color starStroke;
  final Color panelTop;
  final Color panelBottom;

  Color primary(PlayerColor c) => switch (c) {
    PlayerColor.blue => blue,
    PlayerColor.red => red,
    PlayerColor.green => green,
    PlayerColor.yellow => yellow,
  };

  Color dark(PlayerColor c) => switch (c) {
    PlayerColor.blue => blueDark,
    PlayerColor.red => redDark,
    PlayerColor.green => greenDark,
    PlayerColor.yellow => yellowDark,
  };
}

/// Vibrant Royal Blue & Gold classic board-game palette and 3 selectable offline themes.
class LudoPalette {
  LudoPalette._();

  // Signature Royal Blue & Gold UI chrome (used consistently across screens).
  static const Color royalTop = Color(0xFF0B4F9C);
  static const Color royalMid = Color(0xFF1270B8);
  static const Color royalBottom = Color(0xFF093C78);

  static const Color panelRoyalTop = Color(0xFF0B58B5);
  static const Color panelRoyalBottom = Color(0xFF062E68);

  static const Color goldBright = Color(0xFFFFD93B);
  static const Color goldMid = Color(0xFFFFB81C);
  static const Color orangeGlow = Color(0xFFFF8F00);
  static const Color orangeDeep = Color(0xFFC95A00);

  static const Color greenGlossTop = Color(0xFF28C745);
  static const Color greenGlossBottom = Color(0xFF0C7E26);

  static const Color redBadge = Color(0xFFE82323);
  static const Color whiteHighlight = Color(0xFFFFFFFF);
  static const Color trayBlushTop = Color(0xFFF3CECE);
  static const Color trayBlushBottom = Color(0xFFFCEEEE);

  // Bright Classic board colors.
  static const Color bluePrimary = Color(0xFF1192E8);
  static const Color redPrimary = Color(0xFFE52121);
  static const Color greenPrimary = Color(0xFF0A9E3C);
  static const Color yellowPrimary = Color(0xFFFFD11A);

  static const BoardThemeData classicBlue = BoardThemeData(
    id: BoardThemeId.classicBlue,
    bgTop: Color(0xFF0B4F9C),
    bgMid: Color(0xFF1270B8),
    bgBottom: Color(0xFF093C78),
    bgGlow: Color(0xFF33A3F5),
    patternTint: Color(0xFFFFFFFF),
    boardFrame: Color(0xFF0B3F82),
    boardFrameAccent: Color(0xFFFFD11A),
    tileLight: Color(0xFFFFFFFF),
    tileBevel: Color(0xFFE8EEF5),
    tileBorder: Color(0xFFC0CAD8),
    yardPad: Color(0xFFFFFFFF),
    red: Color(0xFFE52121),
    redDark: Color(0xFF9E0E0E),
    green: Color(0xFF0A9E3C),
    greenDark: Color(0xFF066725),
    yellow: Color(0xFFFFD11A),
    yellowDark: Color(0xFFC29000),
    blue: Color(0xFF1192E8),
    blueDark: Color(0xFF095BA0),
    starStroke: Color(0xFF5D6673),
    panelTop: Color(0xFF0B58B5),
    panelBottom: Color(0xFF062E68),
  );

  static const BoardThemeData royalWood = BoardThemeData(
    id: BoardThemeId.royalWood,
    bgTop: Color(0xFF603414),
    bgMid: Color(0xFF8C5324),
    bgBottom: Color(0xFF3F200B),
    bgGlow: Color(0xFFE1A14E),
    patternTint: Color(0xFFFFE5B8),
    boardFrame: Color(0xFF47250D),
    boardFrameAccent: Color(0xFFF5BD42),
    tileLight: Color(0xFFFDF3DC),
    tileBevel: Color(0xFFEAD7B0),
    tileBorder: Color(0xFFBA9763),
    yardPad: Color(0xFFFFF8E8),
    red: Color(0xFFD02824),
    redDark: Color(0xFF821412),
    green: Color(0xFF15803D),
    greenDark: Color(0xFF0B4E24),
    yellow: Color(0xFFF1B818),
    yellowDark: Color(0xFFA87600),
    blue: Color(0xFF1B72C2),
    blueDark: Color(0xFF0F457E),
    starStroke: Color(0xFF6B4E2A),
    panelTop: Color(0xFF6D3C18),
    panelBottom: Color(0xFF3D1E0A),
  );

  static const BoardThemeData midnightDark = BoardThemeData(
    id: BoardThemeId.midnightDark,
    bgTop: Color(0xFF1B1F42),
    bgMid: Color(0xFF283264),
    bgBottom: Color(0xFF10132C),
    bgGlow: Color(0xFF6376FF),
    patternTint: Color(0xFFC9D4FF),
    boardFrame: Color(0xFF202A54),
    boardFrameAccent: Color(0xFFFFC93C),
    tileLight: Color(0xFFE9EEF9),
    tileBevel: Color(0xFFC6D1E8),
    tileBorder: Color(0xFF8FA0C4),
    yardPad: Color(0xFFF2F5FC),
    red: Color(0xFFFF3A44),
    redDark: Color(0xFFAA121B),
    green: Color(0xFF16C15A),
    greenDark: Color(0xFF0A7A36),
    yellow: Color(0xFFFFD832),
    yellowDark: Color(0xFFB88700),
    blue: Color(0xFF249EFF),
    blueDark: Color(0xFF0C5CA8),
    starStroke: Color(0xFF3F4B6E),
    panelTop: Color(0xFF233066),
    panelBottom: Color(0xFF12183A),
  );

  static BoardThemeData of(BoardThemeId id) => switch (id) {
    BoardThemeId.classicBlue => classicBlue,
    BoardThemeId.royalWood => royalWood,
    BoardThemeId.midnightDark => midnightDark,
  };

  static Color primary(PlayerColor color) => classicBlue.primary(color);
  static Color dark(PlayerColor color) => classicBlue.dark(color);
}
