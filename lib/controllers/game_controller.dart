import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/board_geometry.dart';
import '../models/game_settings.dart';
import '../models/game_state.dart';
import '../models/ludo_enums.dart';
import '../models/player_state.dart';
import '../models/undo_snapshot.dart';
import '../services/ai_engine.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';

/// Orchestrates turns, animations, AI bots, the ~2.2s Undo grace window, SFX, and local saves.
class GameController extends ChangeNotifier {
  GameController({
    required this._storage,
    required this._sound,
    Random? random,
    this.diceRollDuration = const Duration(milliseconds: 460),
    this.stepHopDuration = const Duration(milliseconds: 145),
    this.unlockDuration = const Duration(milliseconds: 240),
    this.captureDuration = const Duration(milliseconds: 300),
    this.aiThinkDuration = const Duration(milliseconds: 520),
    this.aiGraceDuration = const Duration(milliseconds: 2200),
    this.noMoveNoticeDuration = const Duration(milliseconds: 950),
  }) : _random = random ?? Random.secure(),
       _settings = _storage.loadSettings() {
    _sound.setEnabled(_settings.soundEnabled);
    _savedMatch = _storage.loadActiveMatch();
  }

  final StorageService _storage;
  final SoundService _sound;
  final Random _random;

  final Duration diceRollDuration;
  final Duration stepHopDuration;
  final Duration unlockDuration;
  final Duration captureDuration;
  final Duration aiThinkDuration;
  final Duration aiGraceDuration;
  final Duration noMoveNoticeDuration;

  GameSettings _settings;
  GameState? _state;
  GameState? _savedMatch;

  int _rollingDisplayFace = 1;
  bool _isDiceRolling = false;
  bool _isAiGraceActive = false;
  double _aiGraceProgress = 0.0; // 1.0 -> 0.0 countdown
  bool _disposed = false;

  /// Incremented on undo/restart/dispose so stale async animation loops abort safely.
  int _actionEpoch = 0;

  /// Transient visual override for a single token currently hopping or returning to yard.
  (int playerIndex, int tokenIndex)? _hoppingToken;
  double _hopLift = 0.0;
  bool _hopIsUnlock = false;

  Timer? _aiTimer;
  Timer? _graceTickTimer;
  Timer? _diceTicker;

  GameSettings get settings => _settings;
  GameState? get state => _state;
  GameState? get savedMatch => _savedMatch;
  bool get hasSavedMatch => _savedMatch != null;

  bool get isDiceRolling => _isDiceRolling;
  int get displayedDiceValue =>
      _isDiceRolling ? _rollingDisplayFace : (_state?.diceValue ?? 1);

  bool get isAiGraceActive => _isAiGraceActive;
  double get aiGraceProgress => _aiGraceProgress;

  (int playerIndex, int tokenIndex)? get hoppingToken => _hoppingToken;
  double get hopLift => _hopLift;
  bool get hopIsUnlock => _hopIsUnlock;

  bool get canHumanRollDice {
    final s = _state;
    if (s == null) return false;
    return s.turnPhase == TurnPhase.awaitingRoll && !s.currentPlayer.isAi;
  }

  bool get canUndoNow {
    final s = _state;
    if (s == null) return false;
    return s.canUndo(_settings.undoLimitMode);
  }

  int get undoBadgeCount {
    final s = _state;
    if (s == null) return 0;
    return s.undoChargesForDisplay(_settings.undoLimitMode);
  }

  Set<int> get selectableTokenIndices {
    final s = _state;
    if (s == null) return const {};
    if (s.turnPhase != TurnPhase.awaitingMove || s.currentPlayer.isAi) {
      return const {};
    }
    final dice = s.diceValue;
    if (dice == null) return const {};
    return s.validTokenIndices(s.currentPlayerIndex, dice).toSet();
  }

  // ---------------------------------------------------------------------------
  // Match Lifecycle
  // ---------------------------------------------------------------------------

  void startNewMatch({required GameMode gameMode, int playerCount = 4}) {
    _cancelTimers();
    _actionEpoch++;
    _hoppingToken = null;
    _hopLift = 0.0;
    _hopIsUnlock = false;
    _isDiceRolling = false;
    _isAiGraceActive = false;
    _aiGraceProgress = 0.0;

    final fresh = GameState.newMatch(
      gameMode: gameMode,
      playerCount: playerCount,
    );
    _state = fresh;
    _savedMatch = fresh;
    unawaited(_storage.saveActiveMatch(fresh));
    unawaited(_sound.playButtonTap());
    notifyListeners();
  }

  void resumeSavedMatch() {
    final match = _savedMatch ?? _storage.loadActiveMatch();
    if (match == null) return;
    _cancelTimers();
    _actionEpoch++;
    _state = match;
    _savedMatch = match;
    _isDiceRolling = false;
    _hoppingToken = null;
    unawaited(_sound.playButtonTap());
    notifyListeners();
    _scheduleAiIfNeededAfterRestore();
  }

  void restartCurrentMatch() {
    final s = _state;
    if (s == null) return;
    startNewMatch(gameMode: s.gameMode, playerCount: s.playerCount);
  }

  void returnToHomeMenu() {
    final s = _state;
    _cancelTimers();
    _actionEpoch++;
    if (s != null) {
      _savedMatch = s;
      unawaited(_storage.saveActiveMatch(s));
    }
    _state = null;
    _isDiceRolling = false;
    _isAiGraceActive = false;
    _aiGraceProgress = 0.0;
    unawaited(_sound.playButtonTap());
    notifyListeners();
  }

  void continueForRemainingRanks() {
    final s = _state;
    if (s == null || s.turnPhase != TurnPhase.gameOver) return;
    final nextIdx = s.nextActivePlayerIndex(s.currentPlayerIndex);
    final updatedPlayers = List<PlayerState>.from(s.players);
    updatedPlayers[nextIdx] = updatedPlayers[nextIdx].copyWith(
      undoUsedInTurn: false,
    );
    final nextState = s.copyWith(
      players: updatedPlayers,
      currentPlayerIndex: nextIdx,
      turnPhase: TurnPhase.awaitingRoll,
      consecutiveSixes: 0,
      continueAfterFirstWin: true,
      clearUndoSnapshot: true,
      statusMessage: '${updatedPlayers[nextIdx].name} — Tap dice to roll',
    );
    _commitState(nextState);
    if (nextState.currentPlayer.isAi) {
      _scheduleAiRoll(delay: aiThinkDuration, showGraceRing: false);
    }
  }

  /// Called by WidgetsBindingObserver when app moves to background.
  void onAppPaused() {
    _cancelTimers();
    final s = _state;
    if (s != null) {
      _savedMatch = s;
      unawaited(_storage.saveActiveMatch(s));
    }
  }

  /// Called by WidgetsBindingObserver when app resumes foreground.
  void onAppResumed() {
    _scheduleAiIfNeededAfterRestore();
  }

  void _scheduleAiIfNeededAfterRestore() {
    final s = _state;
    if (s == null) return;
    if (s.turnPhase == TurnPhase.awaitingRoll && s.currentPlayer.isAi) {
      // Preserve the human's ~2.2s Undo window if a revertible snapshot survived restart.
      final hasUndo = s.canUndo(_settings.undoLimitMode);
      _scheduleAiRoll(
        delay: hasUndo ? aiGraceDuration : aiThinkDuration,
        showGraceRing: hasUndo,
      );
    } else if (s.turnPhase == TurnPhase.awaitingMove && s.currentPlayer.isAi) {
      final epoch = _actionEpoch;
      _aiTimer = Timer(aiThinkDuration, () {
        if (_disposed || epoch != _actionEpoch) return;
        _performAiMove();
      });
    }
  }

  // ---------------------------------------------------------------------------
  // Settings (persisted immediately)
  // ---------------------------------------------------------------------------

  void toggleSound() {
    final next = _settings.copyWith(soundEnabled: !_settings.soundEnabled);
    _settings = next;
    _sound.setEnabled(next.soundEnabled);
    if (next.soundEnabled) {
      unawaited(_sound.playButtonTap());
    }
    unawaited(_storage.saveSettings(next));
    notifyListeners();
  }

  void setUndoLimitMode(UndoLimitMode mode) {
    if (_settings.undoLimitMode == mode) return;
    final next = _settings.copyWith(undoLimitMode: mode);
    _settings = next;
    unawaited(_storage.saveSettings(next));
    unawaited(_sound.playButtonTap());
    notifyListeners();
  }

  void toggleThreeSixesRule() {
    final next = _settings.copyWith(
      threeSixesForfeitEnabled: !_settings.threeSixesForfeitEnabled,
    );
    _settings = next;
    unawaited(_storage.saveSettings(next));
    unawaited(_sound.playButtonTap());
    notifyListeners();
  }

  Future<void> saveBeforeExit() async {
    _cancelTimers();
    await _storage.saveSettings(_settings);
    final s = _state ?? _savedMatch;
    if (s != null) {
      await _storage.saveActiveMatch(s);
    }
  }

  // ---------------------------------------------------------------------------
  // Core Gameplay Actions
  // ---------------------------------------------------------------------------

  /// Triggered by tapping the dice (human) or internally by an AI turn timer.
  Future<void> rollDice({bool fromAi = false}) async {
    final s = _state;
    if (s == null || s.turnPhase != TurnPhase.awaitingRoll) return;
    if (!fromAi && s.currentPlayer.isAi) return;

    _cancelTimers();
    final epoch = ++_actionEpoch;

    // Rolling immediately invalidates any prior Undo snapshot.
    final rollingState = s.copyWith(
      turnPhase: TurnPhase.rolling,
      clearUndoSnapshot: true,
      statusMessage: '${s.currentPlayer.name} rolling...',
    );
    _state = rollingState;
    _isDiceRolling = true;
    _isAiGraceActive = false;
    _aiGraceProgress = 0.0;
    notifyListeners();

    unawaited(_sound.playDiceRoll());

    if (diceRollDuration > Duration.zero) {
      _diceTicker = Timer.periodic(const Duration(milliseconds: 65), (_) {
        if (_disposed || epoch != _actionEpoch) return;
        _rollingDisplayFace = _random.nextInt(6) + 1;
        notifyListeners();
      });
      await Future<void>.delayed(diceRollDuration);
    }

    if (_disposed || epoch != _actionEpoch) return;
    _diceTicker?.cancel();
    _diceTicker = null;
    _isDiceRolling = false;

    final rolled = _random.nextInt(6) + 1;
    final nextSixes = rolled == 6 ? rollingState.consecutiveSixes + 1 : 0;

    // Optional 3-consecutive-6s forfeit rule.
    if (_settings.threeSixesForfeitEnabled && nextSixes >= 3) {
      final forfeited = rollingState.copyWith(
        diceValue: rolled,
        consecutiveSixes: 0,
        turnPhase: TurnPhase.animating,
        clearUndoSnapshot: true,
        statusMessage: '3 sixes! Turn forfeited',
      );
      _commitState(forfeited);
      unawaited(_sound.playInvalidMove());

      await Future<void>.delayed(noMoveNoticeDuration);
      if (_disposed || epoch != _actionEpoch) return;
      _advanceTurnAfterNoMove(forfeited);
      return;
    }

    final validMoves = rollingState.validTokenIndices(
      rollingState.currentPlayerIndex,
      rolled,
    );

    if (validMoves.isEmpty) {
      final noMoveState = rollingState.copyWith(
        diceValue: rolled,
        consecutiveSixes: 0,
        turnPhase: TurnPhase.animating,
        clearUndoSnapshot: true,
        statusMessage: 'No valid moves',
      );
      _commitState(noMoveState);
      unawaited(_sound.playInvalidMove());

      await Future<void>.delayed(noMoveNoticeDuration);
      if (_disposed || epoch != _actionEpoch) return;
      _advanceTurnAfterNoMove(noMoveState);
      return;
    }

    final awaitingMoveState = rollingState.copyWith(
      diceValue: rolled,
      consecutiveSixes: nextSixes,
      turnPhase: TurnPhase.awaitingMove,
      statusMessage: rollingState.currentPlayer.isAi
          ? '${rollingState.currentPlayer.name} rolled $rolled'
          : 'Tap a highlighted token ($rolled)',
    );
    _commitState(awaitingMoveState);

    if (awaitingMoveState.currentPlayer.isAi) {
      _aiTimer = Timer(aiThinkDuration, () {
        if (_disposed || epoch != _actionEpoch) return;
        _performAiMove();
      });
    }
  }

  void _performAiMove() {
    final s = _state;
    if (s == null ||
        s.turnPhase != TurnPhase.awaitingMove ||
        !s.currentPlayer.isAi ||
        s.diceValue == null) {
      return;
    }
    final chosen = AiEngine.chooseMove(s, s.currentPlayerIndex, s.diceValue!);
    if (chosen == null) {
      _advanceTurnAfterNoMove(s);
      return;
    }
    unawaited(selectToken(chosen, fromAi: true));
  }

  /// Moves a selected token step-by-step and saves a single Undo snapshot for human moves.
  Future<void> selectToken(int tokenIndex, {bool fromAi = false}) async {
    final s = _state;
    if (s == null || s.turnPhase != TurnPhase.awaitingMove) return;
    if (!fromAi && s.currentPlayer.isAi) return;

    final dice = s.diceValue;
    if (dice == null) return;

    final playerIdx = s.currentPlayerIndex;
    final targetStep = s.targetStepForMove(playerIdx, tokenIndex, dice);
    if (targetStep == null) {
      if (!fromAi) {
        unawaited(_sound.playInvalidMove());
      }
      return;
    }

    _cancelTimers();
    final epoch = ++_actionEpoch;
    final player = s.players[playerIdx];
    final fromStep = player.tokenSteps[tokenIndex];
    final capture = s.findCaptureTarget(playerIdx, targetStep);

    // Capture full snapshot RIGHT BEFORE mutating state (only for human moves).
    final UndoSnapshot? snapshot = player.isAi
        ? null
        : UndoSnapshot(
            ownerPlayerIndex: playerIdx,
            diceValue: dice,
            consecutiveSixes: s.consecutiveSixes,
            playerTokenSteps: s.players
                .map((p) => List<int>.unmodifiable(p.tokenSteps))
                .toList(),
            finishOrder: List<int>.unmodifiable(s.finishOrder),
            movedTokenIndex: tokenIndex,
            fromStep: fromStep,
            toStep: targetStep,
            capturedPlayerIndex: capture?.$1,
            capturedTokenIndex: capture?.$2,
          );

    // Lock phase during step-by-step hop animation.
    _state = s.copyWith(
      turnPhase: TurnPhase.animating,
      clearUndoSnapshot: snapshot == null,
      lastUndoSnapshot: snapshot,
      statusMessage: '${player.name} moving...',
    );
    notifyListeners();

    // Animate step-by-step.
    if (fromStep == BoardGeometry.yardStep) {
      _hoppingToken = (playerIdx, tokenIndex);
      _hopIsUnlock = true;
      _hopLift = 1.0;
      _updateTokenStepInMemory(playerIdx, tokenIndex, 0);
      unawaited(_sound.playTokenUnlock());
      notifyListeners();
      if (unlockDuration > Duration.zero) {
        await Future<void>.delayed(unlockDuration);
      }
      if (_disposed || epoch != _actionEpoch) return;
      _hopLift = 0.0;
      _hopIsUnlock = false;
      _hoppingToken = null;
    } else {
      for (var step = fromStep + 1; step <= targetStep; step++) {
        _hoppingToken = (playerIdx, tokenIndex);
        _hopIsUnlock = false;
        _hopLift = 1.0;
        _updateTokenStepInMemory(playerIdx, tokenIndex, step);
        unawaited(_sound.playStepHop());
        notifyListeners();
        if (stepHopDuration > Duration.zero) {
          await Future<void>.delayed(stepHopDuration);
        }
        if (_disposed || epoch != _actionEpoch) return;
      }
      _hopLift = 0.0;
      _hoppingToken = null;
    }

    // Apply post-landing outcomes (capture, star chime, home entry, win check).
    final updatedPlayers = List<PlayerState>.from(_state!.players);
    var didCapture = false;
    String statusMsg;

    if (capture != null) {
      didCapture = true;
      final oppIdx = capture.$1;
      final oppTokenIdx = capture.$2;
      final oppSteps = List<int>.from(updatedPlayers[oppIdx].tokenSteps);
      oppSteps[oppTokenIdx] = BoardGeometry.yardStep;
      updatedPlayers[oppIdx] = updatedPlayers[oppIdx].copyWith(
        tokenSteps: oppSteps,
      );
      unawaited(_sound.playCapture());
      statusMsg =
          '${player.name} captured ${updatedPlayers[oppIdx].color.displayName}! Bonus roll';
      _state = _state!.copyWith(
        players: updatedPlayers,
        statusMessage: statusMsg,
      );
      notifyListeners();
      if (captureDuration > Duration.zero) {
        await Future<void>.delayed(captureDuration);
      }
      if (_disposed || epoch != _actionEpoch) return;
    } else if (targetStep == BoardGeometry.homeStep) {
      unawaited(_sound.playHomeEntry());
      statusMsg = '${player.name} reached Home!';
    } else if (BoardGeometry.isStarStep(player.color, targetStep)) {
      unawaited(_sound.playSafeStar());
      statusMsg = '${player.name} safe on star';
    } else if (fromStep == BoardGeometry.yardStep) {
      statusMsg = '${player.name} unlocked a token';
    } else {
      statusMsg = '';
    }

    final finishOrder = List<int>.from(_state!.finishOrder);
    if (updatedPlayers[playerIdx].hasAllTokensHome &&
        !finishOrder.contains(playerIdx)) {
      finishOrder.add(playerIdx);
    }

    final tempState = _state!.copyWith(
      players: updatedPlayers,
      finishOrder: finishOrder,
      lastUndoSnapshot: snapshot,
      clearUndoSnapshot: snapshot == null,
    );

    if (tempState.isMatchComplete && updatedPlayers[playerIdx].hasAllTokensHome) {
      unawaited(_sound.playMatchWin());
      final winState = tempState.copyWith(
        turnPhase: TurnPhase.gameOver,
        statusMessage: '${player.name} wins!',
      );
      _commitState(winState);
      return;
    }

    final earnedBonusTurn =
        !updatedPlayers[playerIdx].hasAllTokensHome &&
        (dice == 6 || didCapture);

    if (earnedBonusTurn) {
      final msg = statusMsg.isNotEmpty
          ? statusMsg
          : (dice == 6
                ? '${player.name} rolled 6 — Roll again!'
                : '${player.name} — Bonus roll!');
      final bonusState = tempState.copyWith(
        currentPlayerIndex: playerIdx,
        turnPhase: TurnPhase.awaitingRoll,
        statusMessage: msg,
      );
      _commitState(bonusState);

      if (bonusState.currentPlayer.isAi) {
        _scheduleAiRoll(delay: aiThinkDuration, showGraceRing: false);
      }
      return;
    }

    // Advance turn to the next active player.
    final nextIdx = tempState.nextActivePlayerIndex(playerIdx);
    updatedPlayers[nextIdx] = updatedPlayers[nextIdx].copyWith(
      undoUsedInTurn: false,
    );
    final nextPlayer = updatedPlayers[nextIdx];
    final nextIsAi = nextPlayer.isAi;
    final nextState = tempState.copyWith(
      players: updatedPlayers,
      currentPlayerIndex: nextIdx,
      turnPhase: TurnPhase.awaitingRoll,
      consecutiveSixes: 0,
      statusMessage: nextIsAi
          ? (snapshot != null
                ? 'Undo available • ${nextPlayer.name} next'
                : '${nextPlayer.name} rolling...')
          : '${nextPlayer.name} — Tap dice to roll',
    );
    _commitState(nextState);

    if (nextIsAi) {
      final giveGrace =
          snapshot != null && nextState.canUndo(_settings.undoLimitMode);
      _scheduleAiRoll(
        delay: giveGrace ? aiGraceDuration : aiThinkDuration,
        showGraceRing: giveGrace,
      );
    }
  }

  /// Reverts the single last completed human move, keeping the exact dice value.
  void undoLastMove() {
    final s = _state;
    if (s == null || !s.canUndo(_settings.undoLimitMode)) return;

    final snap = s.lastUndoSnapshot!;
    _cancelTimers();
    _actionEpoch++;
    _hoppingToken = null;
    _hopLift = 0.0;
    _hopIsUnlock = false;
    _isAiGraceActive = false;
    _aiGraceProgress = 0.0;

    final restoredPlayers = List<PlayerState>.generate(4, (idx) {
      final p = s.players[idx];
      final restoredSteps = List<int>.unmodifiable(snap.playerTokenSteps[idx]);
      if (idx == snap.ownerPlayerIndex) {
        return p.copyWith(
          tokenSteps: restoredSteps,
          undoUsedInMatch: true,
          undoUsedInTurn: true,
        );
      }
      return p.copyWith(tokenSteps: restoredSteps);
    });

    final restored = s.copyWith(
      players: restoredPlayers,
      currentPlayerIndex: snap.ownerPlayerIndex,
      turnPhase: TurnPhase.awaitingMove,
      diceValue: snap.diceValue,
      consecutiveSixes: snap.consecutiveSixes,
      finishOrder: List<int>.unmodifiable(snap.finishOrder),
      clearUndoSnapshot: true, // Strictly single-step undo (no chaining).
      statusMessage:
          'Move undone — Pick a token (${snap.diceValue})',
    );

    unawaited(_sound.playUndo());
    _commitState(restored);
  }

  // ---------------------------------------------------------------------------
  // Internal Helpers
  // ---------------------------------------------------------------------------

  void _updateTokenStepInMemory(int playerIdx, int tokenIdx, int newStep) {
    final s = _state;
    if (s == null) return;
    final players = List<PlayerState>.from(s.players);
    final steps = List<int>.from(players[playerIdx].tokenSteps);
    steps[tokenIdx] = newStep;
    players[playerIdx] = players[playerIdx].copyWith(tokenSteps: steps);
    _state = s.copyWith(players: players);
  }

  void _advanceTurnAfterNoMove(GameState current) {
    final nextIdx = current.nextActivePlayerIndex(current.currentPlayerIndex);
    final players = List<PlayerState>.from(current.players);
    players[nextIdx] = players[nextIdx].copyWith(undoUsedInTurn: false);
    final nextState = current.copyWith(
      players: players,
      currentPlayerIndex: nextIdx,
      turnPhase: TurnPhase.awaitingRoll,
      consecutiveSixes: 0,
      clearUndoSnapshot: true,
      statusMessage: players[nextIdx].isAi
          ? '${players[nextIdx].name} rolling...'
          : '${players[nextIdx].name} — Tap dice to roll',
    );
    _commitState(nextState);
    if (nextState.currentPlayer.isAi) {
      _scheduleAiRoll(delay: aiThinkDuration, showGraceRing: false);
    }
  }

  void _scheduleAiRoll({required Duration delay, required bool showGraceRing}) {
    _cancelTimers();
    final epoch = _actionEpoch;

    if (showGraceRing && delay > Duration.zero) {
      _isAiGraceActive = true;
      _aiGraceProgress = 1.0;
      final totalMs = delay.inMilliseconds;
      final stopwatch = Stopwatch()..start();
      _graceTickTimer = Timer.periodic(const Duration(milliseconds: 50), (t) {
        if (_disposed || epoch != _actionEpoch) {
          t.cancel();
          return;
        }
        final remaining = 1.0 - (stopwatch.elapsedMilliseconds / totalMs);
        _aiGraceProgress = remaining.clamp(0.0, 1.0);
        notifyListeners();
      });
      notifyListeners();
    } else {
      _isAiGraceActive = false;
      _aiGraceProgress = 0.0;
    }

    _aiTimer = Timer(delay, () {
      if (_disposed || epoch != _actionEpoch) return;
      _isAiGraceActive = false;
      _aiGraceProgress = 0.0;
      _graceTickTimer?.cancel();
      _graceTickTimer = null;
      unawaited(rollDice(fromAi: true));
    });
  }

  void _commitState(GameState next) {
    _state = next;
    _savedMatch = next;
    unawaited(_storage.saveActiveMatch(next));
    notifyListeners();
  }

  void _cancelTimers() {
    _aiTimer?.cancel();
    _aiTimer = null;
    _graceTickTimer?.cancel();
    _graceTickTimer = null;
    _diceTicker?.cancel();
    _diceTicker = null;
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelTimers();
    super.dispose();
  }
}
