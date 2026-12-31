/// Core enums for Offline Ludo game rules, players, skins, themes, and UI flow.
library;

enum PlayerColor {
  blue, // Player 1 / You (bottom-left yard)
  red, // Player 2 (top-left yard)
  green, // Player 3 (top-right yard)
  yellow, // Player 4 (bottom-right yard)
}

extension PlayerColorX on PlayerColor {
  String get displayName => switch (this) {
    PlayerColor.blue => 'Blue',
    PlayerColor.red => 'Red',
    PlayerColor.green => 'Green',
    PlayerColor.yellow => 'Yellow',
  };

  int get playerNumber => index + 1;

  /// Diagonal teammate color in 2v2 Team Up mode.
  PlayerColor get teammate => PlayerColor.values[(index + 2) % 4];
}

enum GameMode { vsAi, passAndPlay }

enum GameRule {
  classic, // First player with all 4 tokens home wins
  teamUp, // 2v2 diagonal partners (Blue+Green vs Red+Yellow)
  quick, // First 1 token reaching home center wins
}

extension GameRuleX on GameRule {
  String get displayName => switch (this) {
    GameRule.classic => 'Classic',
    GameRule.teamUp => 'Classic Team Up',
    GameRule.quick => 'QUICK',
  };

  String get shortLabel => switch (this) {
    GameRule.classic => 'Classic',
    GameRule.teamUp => 'Team Up 2v2',
    GameRule.quick => 'Quick',
  };
}

enum TokenSkin {
  classicPin,
  starCoin,
  crownPawn,
  gemDrop,
}

extension TokenSkinX on TokenSkin {
  String get displayName => switch (this) {
    TokenSkin.classicPin => 'Classic Pin',
    TokenSkin.starCoin => 'Star Coin',
    TokenSkin.crownPawn => 'Crown Pawn',
    TokenSkin.gemDrop => 'Gem Drop',
  };
}

enum BoardThemeId {
  classicBlue,
  royalWood,
  midnightDark,
}

extension BoardThemeIdX on BoardThemeId {
  String get displayName => switch (this) {
    BoardThemeId.classicBlue => 'CLASSIC BLUE',
    BoardThemeId.royalWood => 'ROYAL WOOD',
    BoardThemeId.midnightDark => 'MIDNIGHT DARK',
  };

  String get subtitle => switch (this) {
    BoardThemeId.classicBlue => 'Play with Classic Blue',
    BoardThemeId.royalWood => 'Play with Royal Wood',
    BoardThemeId.midnightDark => 'Play with Midnight Dark',
  };
}

enum TurnPhase { awaitingRoll, rolling, awaitingMove, animating, gameOver }

enum UndoLimitMode { perMatch, perTurn }

extension UndoLimitModeX on UndoLimitMode {
  String get label => switch (this) {
    UndoLimitMode.perMatch => '1 per match',
    UndoLimitMode.perTurn => '1 per turn',
  };
}
