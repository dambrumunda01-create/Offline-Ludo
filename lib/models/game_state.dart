import 'board_geometry.dart';
import 'ludo_enums.dart';
import 'player_state.dart';
import 'undo_snapshot.dart';

/// Complete immutable snapshot of an active Ludo match supporting Classic, Team Up (2v2), Quick, and One Token Out.
class GameState {
  const GameState({
    required this.gameMode,
    required this.playerCount,
    required this.players,
    required this.currentPlayerIndex,
    required this.turnPhase,
    this.saveId = 'default',
    this.gameRule = GameRule.classic,
    this.oneTokenOut = false,
    this.pairIndex = 0,
    this.tokenSkin = TokenSkin.classicPin,
    this.boardTheme = BoardThemeId.classicBlue,
    this.diceValue,
    this.consecutiveSixes = 0,
    this.finishOrder = const [],
    this.continueAfterFirstWin = false,
    this.lastUndoSnapshot,
    this.statusMessage,
  });

  final String saveId;
  final GameMode gameMode;
  final GameRule gameRule;
  final bool oneTokenOut;
  final int pairIndex; // 0 = Blue+Green, 1 = Red+Yellow (for 2P)
  final TokenSkin tokenSkin;
  final BoardThemeId boardTheme;
  final int playerCount;
  final List<PlayerState> players;
  final int currentPlayerIndex;
  final TurnPhase turnPhase;
  final int? diceValue;
  final int consecutiveSixes;
  final List<int> finishOrder;
  final bool continueAfterFirstWin;
  final UndoSnapshot? lastUndoSnapshot;
  final String? statusMessage;

  PlayerState get currentPlayer => players[currentPlayerIndex];

  int? get winnerIndex => finishOrder.isEmpty ? null : finishOrder.first;

  /// Team index: `0` for Blue (0) & Green (2), `1` for Red (1) & Yellow (3).
  static int teamId(int playerIndex) => playerIndex % 2;

  /// Diagonal partner seat index in 2v2 Team Up.
  static int partnerIndex(int playerIndex) => (playerIndex + 2) % 4;

  /// True when both players belong to the same team (cannot capture each other in Team Up).
  bool isFriendly(int a, int b) {
    if (a == b) return true;
    return gameRule == GameRule.teamUp && teamId(a) == teamId(b);
  }

  /// In Team Up, once a player finishes all 4 tokens, they roll & move their partner's tokens.
  int effectiveMoverIndex(int turnPlayerIndex) {
    if (gameRule == GameRule.teamUp && players[turnPlayerIndex].hasAllTokensHome) {
      final partner = partnerIndex(turnPlayerIndex);
      if (players[partner].isActive && !players[partner].hasAllTokensHome) {
        return partner;
      }
    }
    return turnPlayerIndex;
  }

  /// Returns `0` (Blue & Green) or `1` (Red & Yellow) when a team has all 8 tokens home.
  int? get winningTeamId {
    if (gameRule != GameRule.teamUp) return null;
    if (players[0].hasAllTokensHome && players[2].hasAllTokensHome) return 0;
    if (players[1].hasAllTokensHome && players[3].hasAllTokensHome) return 1;
    return null;
  }

  bool get isMatchComplete {
    if (gameRule == GameRule.quick) {
      return players.any((p) => p.isActive && p.tokensInHomeCount >= 1);
    }
    if (gameRule == GameRule.teamUp) {
      return winningTeamId != null;
    }
    final activeCount = players.where((p) => p.isActive).length;
    if (!continueAfterFirstWin && finishOrder.isNotEmpty) return true;
    return finishOrder.length >= activeCount - 1;
  }

  String get winnerHeadline {
    if (gameRule == GameRule.teamUp) {
      final team = winningTeamId;
      if (team == 0) {
        return '${players[0].name} & ${players[2].name} Win!';
      }
      if (team == 1) {
        return '${players[1].name} & ${players[3].name} Win!';
      }
    }
    if (winnerIndex != null) {
      return '${players[winnerIndex!].name} Wins!';
    }
    return 'Match Complete!';
  }

  /// Creates a fresh match for AI mode or Pass & Play across Classic, Team Up (2v2), Quick, and One Token Out.
  factory GameState.newMatch({
    required GameMode gameMode,
    GameRule gameRule = GameRule.classic,
    bool oneTokenOut = false,
    int playerCount = 4,
    int pairIndex = 0,
    Map<int, String>? customNames,
    TokenSkin tokenSkin = TokenSkin.classicPin,
    BoardThemeId boardTheme = BoardThemeId.classicBlue,
    String? saveId,
  }) {
    final effectiveCount =
        (gameRule == GameRule.teamUp) ? 4 : playerCount.clamp(2, 4);
    final clampedPair = pairIndex.clamp(0, 1);

    final activeIndices = switch (effectiveCount) {
      2 => clampedPair == 0 ? const {0, 2} : const {1, 3},
      3 => const {0, 1, 2},
      _ => const {0, 1, 2, 3},
    };

    final humanSeat =
        effectiveCount == 2 && clampedPair == 1 ? 1 : 0;

    final initialSteps = oneTokenOut
        ? const [0, -1, -1, -1]
        : const [-1, -1, -1, -1];

    final players = List<PlayerState>.generate(4, (idx) {
      final color = PlayerColor.values[idx];
      final isActive = activeIndices.contains(idx);
      final isAi = gameMode == GameMode.vsAi && idx != humanSeat;
      final custom = customNames?[idx]?.trim();
      final defaultName = switch (gameMode) {
        GameMode.vsAi => idx == humanSeat ? 'You' : '${color.displayName} Bot',
        GameMode.passAndPlay => 'Player ${idx + 1}',
      };
      return PlayerState(
        color: color,
        name: (custom != null && custom.isNotEmpty) ? custom : defaultName,
        isAi: isAi,
        isActive: isActive,
        tokenSteps: initialSteps,
      );
    });

    final startIdx = effectiveCount == 2 && clampedPair == 1 ? 1 : 0;
    return GameState(
      saveId: saveId ?? 'match_${DateTime.now().millisecondsSinceEpoch}',
      gameMode: gameMode,
      gameRule: gameRule,
      oneTokenOut: oneTokenOut,
      pairIndex: clampedPair,
      tokenSkin: tokenSkin,
      boardTheme: boardTheme,
      playerCount: effectiveCount,
      players: List<PlayerState>.unmodifiable(players),
      currentPlayerIndex: startIdx,
      turnPhase: TurnPhase.awaitingRoll,
      statusMessage: null,
    );
  }

  /// Returns destination step if moving `tokenIndex` of `moverPlayerIndex` by `dice` is legal, else `null`.
  int? targetStepForMove(int moverPlayerIndex, int tokenIndex, int dice) {
    final player = players[moverPlayerIndex];
    if (!player.isActive || player.hasAllTokensHome) return null;
    final current = player.tokenSteps[tokenIndex];
    if (current == BoardGeometry.homeStep) return null;
    if (current == BoardGeometry.yardStep) {
      return dice == 6 ? 0 : null;
    }
    final next = current + dice;
    if (next > BoardGeometry.homeStep) return null;
    return next;
  }

  bool isValidMove(int moverPlayerIndex, int tokenIndex, int dice) =>
      targetStepForMove(moverPlayerIndex, tokenIndex, dice) != null;

  List<int> validTokenIndices(int moverPlayerIndex, int dice) {
    final result = <int>[];
    for (var i = 0; i < BoardGeometry.tokensPerPlayer; i++) {
      if (isValidMove(moverPlayerIndex, i, dice)) {
        result.add(i);
      }
    }
    return result;
  }

  /// Returns `(capturedPlayerIndex, capturedTokenIndex)` if landing on `targetStep`
  /// captures a non-friendly opponent token on a non-safe shared track square.
  (int, int)? findCaptureTarget(int movingPlayerIndex, int targetStep) {
    final movingColor = players[movingPlayerIndex].color;
    final targetGlobal = BoardGeometry.toGlobalTrackIndex(
      movingColor,
      targetStep,
    );
    if (targetGlobal == null || BoardGeometry.isSafeGlobalIndex(targetGlobal)) {
      return null;
    }
    for (var pIdx = 0; pIdx < players.length; pIdx++) {
      if (isFriendly(movingPlayerIndex, pIdx)) continue;
      final opponent = players[pIdx];
      if (!opponent.isActive) continue;
      for (var tIdx = 0; tIdx < opponent.tokenSteps.length; tIdx++) {
        final oppGlobal = BoardGeometry.toGlobalTrackIndex(
          opponent.color,
          opponent.tokenSteps[tIdx],
        );
        if (oppGlobal == targetGlobal) {
          return (pIdx, tIdx);
        }
      }
    }
    return null;
  }

  /// Finds the next active player who still has a turn to play.
  int nextActivePlayerIndex(int fromIndex) {
    for (var offset = 1; offset <= players.length; offset++) {
      final candidate = (fromIndex + offset) % players.length;
      final p = players[candidate];
      if (!p.isActive) continue;
      if (gameRule == GameRule.teamUp) {
        final partner = partnerIndex(candidate);
        if (!p.hasAllTokensHome || !players[partner].hasAllTokensHome) {
          return candidate;
        }
      } else if (!p.hasAllTokensHome) {
        return candidate;
      }
    }
    return fromIndex;
  }

  int get undoBadgePlayerIndex {
    final snap = lastUndoSnapshot;
    if (snap != null && !players[snap.ownerPlayerIndex].isAi) {
      return snap.ownerPlayerIndex;
    }
    if (!currentPlayer.isAi) return currentPlayerIndex;
    final firstHuman = players.indexWhere((p) => p.isActive && !p.isAi);
    return firstHuman >= 0 ? firstHuman : 0;
  }

  int undoChargesForDisplay(UndoLimitMode mode) =>
      players[undoBadgePlayerIndex].remainingUndoCharges(mode);

  bool canUndo(UndoLimitMode mode) {
    final snap = lastUndoSnapshot;
    if (snap == null) return false;
    if (turnPhase == TurnPhase.rolling || turnPhase == TurnPhase.animating) {
      return false;
    }
    final owner = players[snap.ownerPlayerIndex];
    if (owner.isAi) return false;
    return owner.remainingUndoCharges(mode) > 0;
  }

  GameState copyWith({
    String? saveId,
    GameRule? gameRule,
    bool? oneTokenOut,
    int? pairIndex,
    TokenSkin? tokenSkin,
    BoardThemeId? boardTheme,
    List<PlayerState>? players,
    int? currentPlayerIndex,
    TurnPhase? turnPhase,
    int? diceValue,
    bool clearDiceValue = false,
    int? consecutiveSixes,
    List<int>? finishOrder,
    bool? continueAfterFirstWin,
    UndoSnapshot? lastUndoSnapshot,
    bool clearUndoSnapshot = false,
    String? statusMessage,
    bool clearStatusMessage = false,
  }) {
    return GameState(
      saveId: saveId ?? this.saveId,
      gameMode: gameMode,
      gameRule: gameRule ?? this.gameRule,
      oneTokenOut: oneTokenOut ?? this.oneTokenOut,
      pairIndex: pairIndex ?? this.pairIndex,
      tokenSkin: tokenSkin ?? this.tokenSkin,
      boardTheme: boardTheme ?? this.boardTheme,
      playerCount: playerCount,
      players: players != null
          ? List<PlayerState>.unmodifiable(players)
          : this.players,
      currentPlayerIndex: currentPlayerIndex ?? this.currentPlayerIndex,
      turnPhase: turnPhase ?? this.turnPhase,
      diceValue: clearDiceValue ? null : (diceValue ?? this.diceValue),
      consecutiveSixes: consecutiveSixes ?? this.consecutiveSixes,
      finishOrder: finishOrder != null
          ? List<int>.unmodifiable(finishOrder)
          : this.finishOrder,
      continueAfterFirstWin:
          continueAfterFirstWin ?? this.continueAfterFirstWin,
      lastUndoSnapshot: clearUndoSnapshot
          ? null
          : (lastUndoSnapshot ?? this.lastUndoSnapshot),
      statusMessage: clearStatusMessage
          ? null
          : (statusMessage ?? this.statusMessage),
    );
  }

  Map<String, dynamic> toJson() => {
    'saveId': saveId,
    'gameMode': gameMode.name,
    'gameRule': gameRule.name,
    'oneTokenOut': oneTokenOut,
    'pairIndex': pairIndex,
    'tokenSkin': tokenSkin.name,
    'boardTheme': boardTheme.name,
    'playerCount': playerCount,
    'players': players.map((p) => p.toJson()).toList(),
    'currentPlayerIndex': currentPlayerIndex,
    'turnPhase': turnPhase.name,
    'diceValue': diceValue,
    'consecutiveSixes': consecutiveSixes,
    'finishOrder': finishOrder,
    'continueAfterFirstWin': continueAfterFirstWin,
    'lastUndoSnapshot': lastUndoSnapshot?.toJson(),
    'statusMessage': statusMessage,
  };

  factory GameState.fromJson(Map<String, dynamic> json) {
    final modeName = json['gameMode'] as String?;
    final ruleName = json['gameRule'] as String?;
    final skinName = json['tokenSkin'] as String?;
    final themeName = json['boardTheme'] as String?;
    final phaseName = json['turnPhase'] as String?;
    final rawPlayers = (json['players'] as List<dynamic>)
        .map((p) => PlayerState.fromJson(p as Map<String, dynamic>))
        .toList();
    if (rawPlayers.length != 4) {
      throw const FormatException('Saved Ludo match must contain 4 players.');
    }
    var phase = TurnPhase.values.firstWhere(
      (t) => t.name == phaseName,
      orElse: () => TurnPhase.awaitingRoll,
    );
    if (phase == TurnPhase.rolling || phase == TurnPhase.animating) {
      phase = TurnPhase.awaitingRoll;
    }

    final snapJson = json['lastUndoSnapshot'] as Map<String, dynamic>?;
    final finish = (json['finishOrder'] as List<dynamic>?)
        ?.map((v) => (v as num).toInt())
        .toList();

    return GameState(
      saveId: json['saveId'] as String? ?? 'legacy',
      gameMode: GameMode.values.firstWhere(
        (m) => m.name == modeName,
        orElse: () => GameMode.vsAi,
      ),
      gameRule: GameRule.values.firstWhere(
        (r) => r.name == ruleName,
        orElse: () => GameRule.classic,
      ),
      oneTokenOut: json['oneTokenOut'] as bool? ?? false,
      pairIndex: (json['pairIndex'] as num?)?.toInt() ?? 0,
      tokenSkin: TokenSkin.values.firstWhere(
        (s) => s.name == skinName,
        orElse: () => TokenSkin.classicPin,
      ),
      boardTheme: BoardThemeId.values.firstWhere(
        (t) => t.name == themeName,
        orElse: () => BoardThemeId.classicBlue,
      ),
      playerCount: (json['playerCount'] as num?)?.toInt() ?? 4,
      players: List<PlayerState>.unmodifiable(rawPlayers),
      currentPlayerIndex: ((json['currentPlayerIndex'] as num?)?.toInt() ?? 0)
          .clamp(0, 3),
      turnPhase: phase,
      diceValue: (json['diceValue'] as num?)?.toInt(),
      consecutiveSixes: (json['consecutiveSixes'] as num?)?.toInt() ?? 0,
      finishOrder: List<int>.unmodifiable(finish ?? const []),
      continueAfterFirstWin: json['continueAfterFirstWin'] as bool? ?? false,
      lastUndoSnapshot:
          snapJson != null ? UndoSnapshot.fromJson(snapJson) : null,
      statusMessage: json['statusMessage'] as String?,
    );
  }
}
