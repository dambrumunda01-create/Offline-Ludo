import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/board_geometry.dart';
import '../models/game_settings.dart';
import '../models/game_state.dart';
import '../models/ludo_enums.dart';
import '../models/player_state.dart';
import '../models/saved_game_entry.dart';
import '../models/undo_snapshot.dart';
import '../services/ai_engine.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';

/// Orchestrates turns, multi-mode rules (Classic, Team Up 2v2, Quick, One Token Out),
/// animations, capture/confetti VFX events, haptics, AI grace countdown, 1-step Undo,
/// and multiple local Saved Games.
class GameController extends ChangeNotifier {
  GameController({
    required this._storage,
    required this._sound,
    Random? random,
    this.diceRollDuration = const Duration(milliseconds: 480),
    this.stepHopDuration = const Duration(milliseconds: 145),
    this.unlockDuration = const Duration(milliseconds: 260),
    this.captureDuration = const Duration(milliseconds: 340),
    this.aiThinkDuration = const Duration(milliseconds: 520),
    this.aiGraceDuration = const Duration(milliseconds: 2000),
    this.noMoveNoticeDuration = const Duration(milliseconds: 900),
  }) : _random = random ?? Random.secure(),
       _settings = _storage.loadSettings() {
    _sound.setEnabled(_settings.soundEnabled);
    _savedGames = _storage.loadSavedGames();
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
  List<SavedGameEntry> _savedGames = const [];

  int _rollingDisplayFace = 1;
  bool _isDiceRolling = false;
  bool _isAiGraceActive = false;
  double _aiGraceProgress = 0.0; // 1.0 -> 0.0 countdown
  bool _disposed = false;

  int _actionEpoch = 0;

  // Token animation state.
  (int playerIndex, int tokenIndex)? _hoppingToken;
  bool _hopIsUnlock = false;
  bool _isSquashLanding = false;
  (int playerIndex, int tokenIndex)? _returningToken;

  // Transient VFX triggers consumed by LudoBoardWidget / GameScreen.
  int _captureVfxTick = 0;
  GridPos? _captureVfxPos;
  PlayerColor? _captureVfxColor;
  int _confettiTick = 0;
  bool _confettiIsWin = false;
  GridPos? _confettiOrigin;

  Timer? _aiTimer;
  Timer? _graceTickTimer;
  Timer? _diceTicker;

  GameSettings get settings => _settings;
  GameState? get state => _state;
  List<SavedGameEntry> get savedGames => List.unmodifiable(_savedGames);
  GameState? get savedMatch => _savedGames.isEmpty ? null : _savedGames.first.state;
  bool get hasSavedMatch => _savedGames.isNotEmpty;

  bool get isDiceRolling => _isDiceRolling;
  int get displayedDiceValue =>
      _isDiceRolling ? _rollingDisplayFace : (_state?.diceValue ?? 1);

  bool get isAiGraceActive => _isAiGraceActive;
  double get aiGraceProgress => _aiGraceProgress;

  (int playerIndex, int tokenIndex)? get hoppingToken => _hoppingToken;
  bool get hopIsUnlock => _hopIsUnlock;
  bool get isSquashLanding => _isSquashLanding;
  (int playerIndex, int tokenIndex)? get returningToken => _returningToken;

  int get captureVfxTick => _captureVfxTick;
  GridPos? get captureVfxPos => _captureVfxPos;
  PlayerColor? get captureVfxColor => _captureVfxColor;
  int get confettiTick => _confettiTick;
  bool get confettiIsWin => _confettiIsWin;
  GridPos? get confettiOrigin => _confettiOrigin;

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

  /// Whose tokens are currently selectable (matches partner index in Team Up when assisting).
  int? get selectableOwnerIndex {
    final s = _state;
    if (s == null || s.turnPhase != TurnPhase.awaitingMove || s.currentPlayer.isAi) {
      return null;
    }
    return s.effectiveMoverIndex(s.currentPlayerIndex);
  }

  Set<int> get selectableTokenIndices {
    final s = _state;
    if (s == null) return const {};
    if (s.turnPhase != TurnPhase.awaitingMove || s.currentPlayer.isAi) {
      return const {};
    }
    final dice = s.diceValue;
    if (dice == null) return const {};
    final mover = s.effectiveMoverIndex(s.currentPlayerIndex);
    return s.validTokenIndices(mover, dice).toSet();
  }

  // ---------------------------------------------------------------------------
  // Match Lifecycle & Multi-Save Management
  // ---------------------------------------------------------------------------

  void startNewMatch({
    required GameMode gameMode,
    GameRule gameRule = GameRule.classic,
    bool oneTokenOut = false,
    int playerCount = 4,
    int pairIndex = 0,
    Map<int, String>? customNames,
    TokenSkin? tokenSkin,
    BoardThemeId? boardTheme,
  }) {
    _cancelTimers();
    _actionEpoch++;
    _clearTransientVisuals();

    final fresh = GameState.newMatch(
      gameMode: gameMode,
      gameRule: gameRule,
      oneTokenOut: oneTokenOut,
      playerCount: playerCount,
      pairIndex: pairIndex,
      customNames: customNames,
      tokenSkin: tokenSkin ?? _settings.selectedTokenSkin,
      boardTheme: boardTheme ?? _settings.selectedTheme,
    );
    _commitState(fresh);
    _playTapFeedback();
  }

  void resumeSavedMatch([String? saveId]) {
    _savedGames = _storage.loadSavedGames();
    GameState? target;
    if (saveId != null) {
      for (final entry in _savedGames) {
        if (entry.id == saveId) {
          target = entry.state;
          break;
        }
      }
    } else if (_savedGames.isNotEmpty) {
      target = _savedGames.first.state;
    }
    if (target == null) return;

    _cancelTimers();
    _actionEpoch++;
    _clearTransientVisuals();
    _state = target;
    _playTapFeedback();
    notifyListeners();
    _scheduleAiIfNeededAfterRestore();
  }

  Future<void> deleteSavedGame(String saveId) async {
    await _storage.deleteSavedGame(saveId);
    _savedGames = _storage.loadSavedGames();
    _playTapFeedback();
    notifyListeners();
  }

  void restartCurrentMatch() {
    final s = _state;
    if (s == null) return;
    final customNames = {
      for (var i = 0; i < 4; i++) i: s.players[i].name,
    };
    startNewMatch(
      gameMode: s.gameMode,
      gameRule: s.gameRule,
      oneTokenOut: s.oneTokenOut,
      playerCount: s.playerCount,
      pairIndex: s.pairIndex,
      customNames: customNames,
      tokenSkin: _settings.selectedTokenSkin,
      boardTheme: _settings.selectedTheme,
    );
  }

  void returnToHomeMenu() {
    final s = _state;
    _cancelTimers();
    _actionEpoch++;
    if (s != null) {
      unawaited(_persistMatch(s));
    }
    _state = null;
    _clearTransientVisuals();
    _playTapFeedback();
    notifyListeners();
  }

  void continueForRemainingRanks() {
    final s = _state;
    if (s == null || s.turnPhase != TurnPhase.gameOver) return;
    if (s.gameRule != GameRule.classic) return;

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
      statusMessage: null,
    );
    _commitState(nextState);
    if (nextState.currentPlayer.isAi) {
      _scheduleAiRoll(delay: aiThinkDuration, showGraceRing: false);
    }
  }

  /// Tap-to-skip the remaining ~2.0s AI grace countdown when Undo is not needed.
  void skipAiGrace() {
    if (!_isAiGraceActive) return;
    final s = _state;
    if (s == null || s.turnPhase != TurnPhase.awaitingRoll || !s.currentPlayer.isAi) {
      return;
    }
    _cancelTimers();
    _isAiGraceActive = false;
    _aiGraceProgress = 0.0;
    _playTapFeedback();
    notifyListeners();
    unawaited(rollDice(fromAi: true));
  }

  void onAppPaused() {
    _cancelTimers();
    final s = _state;
    if (s != null) {
      unawaited(_persistMatch(s));
    }
  }

  void onAppResumed() {
    _scheduleAiIfNeededAfterRestore();
  }

  void _scheduleAiIfNeededAfterRestore() {
    final s = _state;
    if (s == null) return;
    if (s.turnPhase == TurnPhase.awaitingRoll && s.currentPlayer.isAi) {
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

  void toggleHaptics() {
    final next = _settings.copyWith(hapticsEnabled: !_settings.hapticsEnabled);
    _settings = next;
    if (next.hapticsEnabled) {
      _hapticSelection();
    }
    unawaited(_storage.saveSettings(next));
    notifyListeners();
  }

  void setUndoLimitMode(UndoLimitMode mode) {
    if (_settings.undoLimitMode == mode) return;
    _settings = _settings.copyWith(undoLimitMode: mode);
    unawaited(_storage.saveSettings(_settings));
    _playTapFeedback();
    notifyListeners();
  }

  void toggleThreeSixesRule() {
    _settings = _settings.copyWith(
      threeSixesForfeitEnabled: !_settings.threeSixesForfeitEnabled,
    );
    unawaited(_storage.saveSettings(_settings));
    _playTapFeedback();
    notifyListeners();
  }

  void toggleLabelRotation() {
    _settings = _settings.copyWith(
      labelRotationEnabled: !_settings.labelRotationEnabled,
    );
    unawaited(_storage.saveSettings(_settings));
    _playTapFeedback();
    notifyListeners();
  }

  void setTokenSkin(TokenSkin skin) {
    _settings = _settings.copyWith(selectedTokenSkin: skin);
    final s = _state;
    if (s != null) {
      _commitState(s.copyWith(tokenSkin: skin));
    }
    unawaited(_storage.saveSettings(_settings));
    _playTapFeedback();
    notifyListeners();
  }

  void setBoardTheme(BoardThemeId theme) {
    _settings = _settings.copyWith(selectedTheme: theme);
    final s = _state;
    if (s != null) {
      _commitState(s.copyWith(boardTheme: theme));
    }
    unawaited(_storage.saveSettings(_settings));
    _playTapFeedback();
    notifyListeners();
  }

  Future<void> saveBeforeExit() async {
    _cancelTimers();
    await _storage.saveSettings(_settings);
    final s = _state;
    if (s != null) {
      await _persistMatch(s);
    }
  }

  // ---------------------------------------------------------------------------
  // Core Gameplay Actions
  // ---------------------------------------------------------------------------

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
      clearStatusMessage: true,
    );
    _state = rollingState;
    _isDiceRolling = true;
    _isAiGraceActive = false;
    _aiGraceProgress = 0.0;
    notifyListeners();

    unawaited(_sound.playDiceRoll());
    _hapticLight();

    if (diceRollDuration > Duration.zero) {
      _diceTicker = Timer.periodic(const Duration(milliseconds: 60), (_) {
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

    if (_settings.threeSixesForfeitEnabled && nextSixes >= 3) {
      final forfeited = rollingState.copyWith(
        diceValue: rolled,
        consecutiveSixes: 0,
        turnPhase: TurnPhase.animating,
        clearUndoSnapshot: true,
        statusMessage: '3 sixes! Forfeited',
      );
      _commitState(forfeited);
      unawaited(_sound.playInvalidMove());
      _hapticMedium();

      await Future<void>.delayed(noMoveNoticeDuration);
      if (_disposed || epoch != _actionEpoch) return;
      _advanceTurnAfterNoMove(forfeited);
      return;
    }

    final moverIdx = rollingState.effectiveMoverIndex(
      rollingState.currentPlayerIndex,
    );
    final validMoves = rollingState.validTokenIndices(moverIdx, rolled);

    if (validMoves.isEmpty) {
      final noMoveState = rollingState.copyWith(
        diceValue: rolled,
        consecutiveSixes: 0,
        turnPhase: TurnPhase.animating,
        clearUndoSnapshot: true,
        statusMessage: 'No moves',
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
      statusMessage: moverIdx != rollingState.currentPlayerIndex
          ? 'Help ${rollingState.players[moverIdx].name}!'
          : null,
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
    final mover = s.effectiveMoverIndex(s.currentPlayerIndex);
    final chosen = AiEngine.chooseMove(s, mover, s.diceValue!);
    if (chosen == null) {
      _advanceTurnAfterNoMove(s);
      return;
    }
    unawaited(selectToken(chosen, fromAi: true));
  }

  /// Moves a valid token step-by-step with parabolic hops, capture VFX, confetti, and 1-step Undo snapshot.
  Future<void> selectToken(int tokenIndex, {bool fromAi = false}) async {
    final s = _state;
    if (s == null || s.turnPhase != TurnPhase.awaitingMove) return;
    if (!fromAi && s.currentPlayer.isAi) return;

    final dice = s.diceValue;
    if (dice == null) return;

    final turnIdx = s.currentPlayerIndex;
    final moverIdx = s.effectiveMoverIndex(turnIdx);
    final targetStep = s.targetStepForMove(moverIdx, tokenIndex, dice);
    if (targetStep == null) {
      if (!fromAi) {
        unawaited(_sound.playInvalidMove());
      }
      return;
    }

    _cancelTimers();
    final epoch = ++_actionEpoch;
    final turnPlayer = s.players[turnIdx];
    final mover = s.players[moverIdx];
    final fromStep = mover.tokenSteps[tokenIndex];
    final capture = s.findCaptureTarget(moverIdx, targetStep);

    // Save immutable snapshot RIGHT BEFORE mutating state (human turns only).
    final UndoSnapshot? snapshot = turnPlayer.isAi
        ? null
        : UndoSnapshot(
            ownerPlayerIndex: turnIdx,
            activeMoverIndex: moverIdx,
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

    _state = s.copyWith(
      turnPhase: TurnPhase.animating,
      clearUndoSnapshot: snapshot == null,
      lastUndoSnapshot: snapshot,
      clearStatusMessage: true,
    );
    notifyListeners();

    if (fromStep == BoardGeometry.yardStep) {
      _hoppingToken = (moverIdx, tokenIndex);
      _hopIsUnlock = true;
      _isSquashLanding = false;
      _updateTokenStepInMemory(moverIdx, tokenIndex, 0);
      unawaited(_sound.playTokenUnlock());
      _hapticMedium();
      notifyListeners();
      if (unlockDuration > Duration.zero) {
        await Future<void>.delayed(unlockDuration);
      }
      if (_disposed || epoch != _actionEpoch) return;
      _hoppingToken = null;
      _hopIsUnlock = false;
    } else {
      for (var step = fromStep + 1; step <= targetStep; step++) {
        _hoppingToken = (moverIdx, tokenIndex);
        _hopIsUnlock = false;
        _isSquashLanding = false;
        _updateTokenStepInMemory(moverIdx, tokenIndex, step);
        unawaited(_sound.playStepHop());
        _hapticLight();
        notifyListeners();
        if (stepHopDuration > Duration.zero) {
          await Future<void>.delayed(stepHopDuration);
        }
        if (_disposed || epoch != _actionEpoch) return;
      }
      // Subtle squash-and-settle beat on landing.
      _isSquashLanding = true;
      _hoppingToken = null;
      notifyListeners();
      if (stepHopDuration > Duration.zero) {
        await Future<void>.delayed(const Duration(milliseconds: 70));
      }
      if (_disposed || epoch != _actionEpoch) return;
      _isSquashLanding = false;
    }

    final updatedPlayers = List<PlayerState>.from(_state!.players);
    var didCapture = false;

    if (capture != null) {
      didCapture = true;
      final oppIdx = capture.$1;
      final oppTokenIdx = capture.$2;
      final oppColor = updatedPlayers[oppIdx].color;
      final capturePos = BoardGeometry.tokenPosition(
        mover.color,
        tokenIndex,
        targetStep,
      );

      // Fire micro screen shake + impact flash + spark burst VFX.
      _captureVfxTick++;
      _captureVfxPos = capturePos;
      _captureVfxColor = oppColor;
      _returningToken = (oppIdx, oppTokenIdx);

      final oppSteps = List<int>.from(updatedPlayers[oppIdx].tokenSteps);
      oppSteps[oppTokenIdx] = BoardGeometry.yardStep;
      updatedPlayers[oppIdx] = updatedPlayers[oppIdx].copyWith(
        tokenSteps: oppSteps,
      );
      unawaited(_sound.playCapture());
      _hapticHeavy();

      _state = _state!.copyWith(
        players: updatedPlayers,
        statusMessage: 'Captured!',
      );
      notifyListeners();
      if (captureDuration > Duration.zero) {
        await Future<void>.delayed(captureDuration);
      }
      if (_disposed || epoch != _actionEpoch) return;
      _returningToken = null;
    } else if (targetStep == BoardGeometry.homeStep) {
      unawaited(_sound.playHomeEntry());
      _hapticHeavy();
      _confettiTick++;
      _confettiIsWin = false;
      _confettiOrigin = BoardGeometry.tokenPosition(
        mover.color,
        tokenIndex,
        BoardGeometry.homeStep,
      );
    } else if (BoardGeometry.isStarStep(mover.color, targetStep)) {
      unawaited(_sound.playSafeStar());
      _hapticMedium();
    }

    final finishOrder = List<int>.from(_state!.finishOrder);
    if (updatedPlayers[moverIdx].hasAllTokensHome &&
        !finishOrder.contains(moverIdx)) {
      finishOrder.add(moverIdx);
    } else if (_state!.gameRule == GameRule.quick &&
        updatedPlayers[moverIdx].tokensInHomeCount >= 1 &&
        !finishOrder.contains(moverIdx)) {
      finishOrder.add(moverIdx);
    }

    final tempState = _state!.copyWith(
      players: updatedPlayers,
      finishOrder: finishOrder,
      lastUndoSnapshot: snapshot,
      clearUndoSnapshot: snapshot == null,
      clearStatusMessage: !didCapture,
    );

    if (tempState.isMatchComplete) {
      unawaited(_sound.playMatchWin());
      _hapticHeavy();
      _confettiTick++;
      _confettiIsWin = true;
      _confettiOrigin = const GridPos(7.5, 7.5);
      final winState = tempState.copyWith(
        turnPhase: TurnPhase.gameOver,
        statusMessage: tempState.winnerHeadline,
      );
      _commitState(winState);
      return;
    }

    final earnedBonusTurn = dice == 6 || didCapture;
    if (earnedBonusTurn) {
      final bonusState = tempState.copyWith(
        currentPlayerIndex: turnIdx,
        turnPhase: TurnPhase.awaitingRoll,
        statusMessage: didCapture ? 'Captured! Roll again' : 'Bonus roll!',
      );
      _commitState(bonusState);

      if (bonusState.currentPlayer.isAi) {
        _scheduleAiRoll(delay: aiThinkDuration, showGraceRing: false);
      }
      return;
    }

    // Advance turn cleanly to next active seat.
    final nextIdx = tempState.nextActivePlayerIndex(turnIdx);
    updatedPlayers[nextIdx] = updatedPlayers[nextIdx].copyWith(
      undoUsedInTurn: false,
    );
    final nextIsAi = updatedPlayers[nextIdx].isAi;
    final nextState = tempState.copyWith(
      players: updatedPlayers,
      currentPlayerIndex: nextIdx,
      turnPhase: TurnPhase.awaitingRoll,
      consecutiveSixes: 0,
      clearStatusMessage: true,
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

  /// Reverts the single last completed human move across all rules, keeping the exact dice roll.
  void undoLastMove() {
    final s = _state;
    if (s == null || !s.canUndo(_settings.undoLimitMode)) return;

    final snap = s.lastUndoSnapshot!;
    _cancelTimers();
    _actionEpoch++;
    _clearTransientVisuals();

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
      clearUndoSnapshot: true,
      clearStatusMessage: true,
    );

    unawaited(_sound.playUndo());
    _hapticSelection();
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
      clearStatusMessage: true,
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
      _graceTickTimer = Timer.periodic(const Duration(milliseconds: 40), (t) {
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
    unawaited(_persistMatch(next));
    notifyListeners();
  }

  Future<void> _persistMatch(GameState next) async {
    await _storage.upsertSavedGame(next);
    _savedGames = _storage.loadSavedGames();
  }

  void _clearTransientVisuals() {
    _hoppingToken = null;
    _hopIsUnlock = false;
    _isSquashLanding = false;
    _returningToken = null;
    _isDiceRolling = false;
    _isAiGraceActive = false;
    _aiGraceProgress = 0.0;
  }

  void _playTapFeedback() {
    unawaited(_sound.playButtonTap());
    _hapticSelection();
  }

  void _hapticSelection() {
    if (!_settings.hapticsEnabled) return;
    try {
      unawaited(HapticFeedback.selectionClick());
    } catch (_) {}
  }

  void _hapticLight() {
    if (!_settings.hapticsEnabled) return;
    try {
      unawaited(HapticFeedback.lightImpact());
    } catch (_) {}
  }

  void _hapticMedium() {
    if (!_settings.hapticsEnabled) return;
    try {
      unawaited(HapticFeedback.mediumImpact());
    } catch (_) {}
  }

  void _hapticHeavy() {
    if (!_settings.hapticsEnabled) return;
    try {
      unawaited(HapticFeedback.heavyImpact());
    } catch (_) {}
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
