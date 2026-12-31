import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Offline low-latency SFX engine backed by bundled WAV assets.
///
/// Uses a small round-robin pool for rapid step hops so sequential moves never
/// stutter or drop audio ticks on Android.
class SoundService {
  SoundService({this._enabled = true});

  static const _hopPoolSize = 3;
  static const _sfxFiles = <String>[
    'dice_roll.wav',
    'step_hop.wav',
    'token_unlock.wav',
    'safe_star.wav',
    'capture.wav',
    'home_entry.wav',
    'undo.wav',
    'button_tap.wav',
    'invalid_move.wav',
    'match_win.wav',
  ];

  bool _enabled;
  bool _initialized = false;
  bool _disposed = false;
  int _hopCursor = 0;

  final List<AudioPlayer> _hopPool = [];
  final Map<String, AudioPlayer> _players = {};

  bool get isEnabled => _enabled;

  Future<void> init() async {
    if (_initialized || _disposed) return;
    _initialized = true;
    try {
      await AudioPlayer.global.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: false,
            stayAwake: false,
            contentType: AndroidContentType.sonification,
            usageType: AndroidUsageType.game,
            audioFocus: AndroidAudioFocus.none,
          ),
        ),
      );

      for (var i = 0; i < _hopPoolSize; i++) {
        final player = AudioPlayer(playerId: 'ludo_hop_$i');
        await player.setPlayerMode(PlayerMode.lowLatency);
        await player.setReleaseMode(ReleaseMode.stop);
        await player.setVolume(0.75);
        await player.setSource(AssetSource('sounds/step_hop.wav'));
        _hopPool.add(player);
      }

      for (final file in _sfxFiles) {
        if (file == 'step_hop.wav') continue;
        final player = AudioPlayer(playerId: 'ludo_$file');
        await player.setPlayerMode(PlayerMode.lowLatency);
        await player.setReleaseMode(ReleaseMode.stop);
        await player.setVolume(file == 'button_tap.wav' ? 0.55 : 0.9);
        await player.setSource(AssetSource('sounds/$file'));
        _players[file] = player;
      }
    } catch (e) {
      // Headless tests or devices without audio backend safely ignore init failures.
      debugPrint('SoundService init skipped: $e');
    }
  }

  void setEnabled(bool enabled) {
    _enabled = enabled;
  }

  Future<void> playDiceRoll() => _playSingle('dice_roll.wav');
  Future<void> playTokenUnlock() => _playSingle('token_unlock.wav');
  Future<void> playSafeStar() => _playSingle('safe_star.wav');
  Future<void> playCapture() => _playSingle('capture.wav');
  Future<void> playHomeEntry() => _playSingle('home_entry.wav');
  Future<void> playUndo() => _playSingle('undo.wav');
  Future<void> playButtonTap() => _playSingle('button_tap.wav');
  Future<void> playInvalidMove() => _playSingle('invalid_move.wav');
  Future<void> playMatchWin() => _playSingle('match_win.wav');

  Future<void> playStepHop() async {
    if (!_enabled || _disposed || _hopPool.isEmpty) return;
    final player = _hopPool[_hopCursor % _hopPool.length];
    _hopCursor++;
    try {
      await player.stop();
      await player.play(AssetSource('sounds/step_hop.wav'));
    } catch (e) {
      debugPrint('SoundService hop skipped: $e');
    }
  }

  Future<void> _playSingle(String file) async {
    if (!_enabled || _disposed) return;
    final player = _players[file];
    if (player == null) return;
    try {
      await player.stop();
      await player.play(AssetSource('sounds/$file'));
    } catch (e) {
      debugPrint('SoundService play($file) skipped: $e');
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    for (final p in _hopPool) {
      try {
        await p.dispose();
      } catch (_) {}
    }
    for (final p in _players.values) {
      try {
        await p.dispose();
      } catch (_) {}
    }
    _hopPool.clear();
    _players.clear();
  }
}
