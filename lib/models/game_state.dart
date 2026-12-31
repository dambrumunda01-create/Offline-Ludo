import 'board_geometry.dart';
import 'ludo_enums.dart';
import 'player_state.dart';
import 'undo_snapshot.dart';

/// Complete immutable snapshot of an active Ludo match.
class GameState {
  const GameState({
    required this.gameMode,
    required this.playerCount,
    required this.players,
    required this.currentPlayerIndex,
    required this.turnPhase,
    this.diceValue,
    this.consecutiveSixes = 0,
    this.finishOrder = const [],
    this.continueAfterFirstWin = false,
    this.lastUndoSnapshot,
    this.statusMessage,
  });

  final GameMode gameMode;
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

  bool get isMatchComplete {
    final activeCount = players.where((p) => p.isActive).length;
    if (!continueAfterFirstWin && finishOrder.isNotEmpty) return true;
    return finishOrder.length >= activeCount - 1;
  }

  /// Creates a fresh match for either AI mode (You vs 3 bots) or Pass & Play (2-4 players).
  factory GameState.newMatch({
    required GameMode gameMode,
    int playerCount = 4,
  }) {
    final clampedCount = gameMode == GameMode.vsAi
        ? 4
        : playerCount.clamp(2, 4);
    final activeIndices = switch (clampedCount) {
      // Opposite corners for balanced 2-player matches.
      2 => const {0, 2},
      3 => const {0, 1, 2},
      _ => const {0, 1, 2, 3},
    };

    final players = List<PlayerState>.generate(4, (idx) {
      final color = PlayerColor.values[idx];
      final isActive = activeIndices.contains(idx);
      final isAi = gameMode == GameMode.vsAi && idx != 0;
      final name = switch (gameMode) {
        GameMode.vsAi => idx == 0 ? 'You' : '${color.displayName} AI',
        GameMode.passAndPlay => '${color.displayName} (P${idx + 1})',
      };
      return PlayerState(
        color: color,
        name: name,
        isAi: isAi,
        isActive: isActive,
        tokenSteps: const [-1, -1, -1, -1],
      );
    });

    return GameState(
      gameMode: gameMode,
      playerCount: clampedCount,
      players: List<PlayerState>.unmodifiable(players),
      currentPlayerIndex: 0,
      turnPhase: TurnPhase.awaitingRoll,
      statusMessage: gameMode == GameMode.vsAi
          ? 'Tap dice to roll'
          : 'Blue (P1) — Tap dice to roll',
    );
  }

  /// Returns destination step if moving `tokenIndex` by `dice` is legal, else `null`.
  int? targetStepForMove(int playerIndex, int tokenIndex, int dice) {
    final player = players[playerIndex];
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

  bool isValidMove(int playerIndex, int tokenIndex, int dice) =>
      targetStepForMove(playerIndex, tokenIndex, dice) != null;

  List<int> validTokenIndices(int playerIndex, int dice) {
    final result = <int>[];
    for (var i = 0; i < BoardGeometry.tokensPerPlayer; i++) {
      if (isValidMove(playerIndex, i, dice)) {
        result.add(i);
      }
    }
    return result;
  }

  /// Returns `(capturedPlayerIndex, capturedTokenIndex)` if landing on `targetStep`
  /// captures an opponent token on a non-safe shared track square.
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
      if (pIdx == movingPlayerIndex) continue;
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

  /// Finds the next active player who has not yet finished all 4 tokens.
  int nextActivePlayerIndex(int fromIndex) {
    for (var offset = 1; offset <= players.length; offset++) {
      final candidate = (fromIndex + offset) % players.length;
      final p = players[candidate];
      if (p.isActive && !p.hasAllTokensHome) {
        return candidate;
      }
    }
    return fromIndex;
  }

  /// Player index whose Undo charge badge is currently shown on the Undo button.
  int get undoBadgePlayerIndex {
    final snap = lastUndoSnapshot;
    if (snap != null && !players[snap.ownerPlayerIndex].isAi) {
      return snap.ownerPlayerIndex;
    }
    if (!currentPlayer.isAi) return currentPlayerIndex;
    return 0;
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
      gameMode: gameMode,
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
    'gameMode': gameMode.name,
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
    // Transient animation/rolling phases normalize cleanly on app relaunch.
    if (phase == TurnPhase.rolling) phase = TurnPhase.awaitingRoll;
    if (phase == TurnPhase.animating) phase = TurnPhase.awaitingRoll;

    final snapJson = json['lastUndoSnapshot'] as Map<String, dynamic>?;
    final finish = (json['finishOrder'] as List<dynamic>?)
        ?.map((v) => (v as num).toInt())
        .toList();

    return GameState(
      gameMode: GameMode.values.firstWhere(
        (m) => m.name == modeName,
        orElse: () => GameMode.vsAi,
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
