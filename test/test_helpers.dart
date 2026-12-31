import 'dart:math';

import 'package:ludo_offline/services/sound_service.dart';

/// Deterministic RNG for scripted dice rolls in unit tests.
class SequenceRandom implements Random {
  SequenceRandom(List<int> diceFaces)
    : _values = diceFaces.map((f) => f - 1).toList();

  final List<int> _values;
  int _index = 0;

  @override
  int nextInt(int max) {
    if (_index >= _values.length) return 0;
    return _values[_index++] % max;
  }

  @override
  double nextDouble() => 0.0;

  @override
  bool nextBool() => false;
}

/// No-op sound service that records played effect names without platform channels.
class RecordingSoundService extends SoundService {
  RecordingSoundService() : super(enabled: true);

  final List<String> events = [];

  @override
  Future<void> init() async {}

  @override
  Future<void> playDiceRoll() async {
    if (isEnabled) events.add('dice_roll');
  }

  @override
  Future<void> playStepHop() async {
    if (isEnabled) events.add('step_hop');
  }

  @override
  Future<void> playTokenUnlock() async {
    if (isEnabled) events.add('token_unlock');
  }

  @override
  Future<void> playSafeStar() async {
    if (isEnabled) events.add('safe_star');
  }

  @override
  Future<void> playCapture() async {
    if (isEnabled) events.add('capture');
  }

  @override
  Future<void> playHomeEntry() async {
    if (isEnabled) events.add('home_entry');
  }

  @override
  Future<void> playUndo() async {
    if (isEnabled) events.add('undo');
  }

  @override
  Future<void> playButtonTap() async {
    if (isEnabled) events.add('button_tap');
  }

  @override
  Future<void> playInvalidMove() async {
    if (isEnabled) events.add('invalid_move');
  }

  @override
  Future<void> playMatchWin() async {
    if (isEnabled) events.add('match_win');
  }

  @override
  Future<void> dispose() async {}
}
