/// Core enums for Offline Ludo game rules, players, and UI flow.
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
}

enum GameMode { vsAi, passAndPlay }

enum TurnPhase { awaitingRoll, rolling, awaitingMove, animating, gameOver }

enum UndoLimitMode { perMatch, perTurn }

extension UndoLimitModeX on UndoLimitMode {
  String get label => switch (this) {
    UndoLimitMode.perMatch => '1 per match',
    UndoLimitMode.perTurn => '1 per turn',
  };
}
