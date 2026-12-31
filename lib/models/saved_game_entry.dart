import 'game_state.dart';
import 'ludo_enums.dart';

/// Metadata + snapshot entry persisted in the local Saved Games list.
class SavedGameEntry {
  const SavedGameEntry({
    required this.id,
    required this.updatedAtMs,
    required this.state,
  });

  final String id;
  final int updatedAtMs;
  final GameState state;

  String get title {
    final mode = state.gameMode == GameMode.vsAi
        ? 'VS Computer'
        : 'Pass N Play (${state.playerCount}P)';
    final rule = state.gameRule.shortLabel;
    final outTag = state.oneTokenOut ? ' • 1 Out' : '';
    return '$mode • $rule$outTag';
  }

  String get subtitle {
    final turn = state.currentPlayer.name;
    final dt = DateTime.fromMillisecondsSinceEpoch(updatedAtMs);
    final month = dt.month.toString().padLeft(2, '0');
    final day = dt.day.toString().padLeft(2, '0');
    final hour = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$turn to play • $day/$month $hour:$min';
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'updatedAtMs': updatedAtMs,
    'state': state.toJson(),
  };

  factory SavedGameEntry.fromJson(Map<String, dynamic> json) {
    return SavedGameEntry(
      id: json['id'] as String,
      updatedAtMs: (json['updatedAtMs'] as num).toInt(),
      state: GameState.fromJson(json['state'] as Map<String, dynamic>),
    );
  }
}
