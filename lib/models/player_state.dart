import 'board_geometry.dart';
import 'ludo_enums.dart';

/// Immutable state for one player seat (Blue, Red, Green, or Yellow).
class PlayerState {
  const PlayerState({
    required this.color,
    required this.name,
    required this.isAi,
    required this.isActive,
    required this.tokenSteps,
    this.undoUsedInMatch = false,
    this.undoUsedInTurn = false,
  });

  final PlayerColor color;
  final String name;
  final bool isAi;
  final bool isActive;
  final List<int> tokenSteps;

  /// Separate flags ensure toggling `perMatch` <-> `perTurn` mid-match never cheats.
  final bool undoUsedInMatch;
  final bool undoUsedInTurn;

  int get tokensInHomeCount =>
      tokenSteps.where((step) => step == BoardGeometry.homeStep).length;

  int get tokensInYardCount =>
      tokenSteps.where((step) => step == BoardGeometry.yardStep).length;

  bool get hasAllTokensHome => tokensInHomeCount == BoardGeometry.tokensPerPlayer;

  int remainingUndoCharges(UndoLimitMode mode) {
    if (!isActive || isAi) return 0;
    return switch (mode) {
      UndoLimitMode.perMatch => undoUsedInMatch ? 0 : 1,
      UndoLimitMode.perTurn => undoUsedInTurn ? 0 : 1,
    };
  }

  PlayerState copyWith({
    String? name,
    bool? isAi,
    bool? isActive,
    List<int>? tokenSteps,
    bool? undoUsedInMatch,
    bool? undoUsedInTurn,
  }) {
    return PlayerState(
      color: color,
      name: name ?? this.name,
      isAi: isAi ?? this.isAi,
      isActive: isActive ?? this.isActive,
      tokenSteps: tokenSteps != null
          ? List<int>.unmodifiable(tokenSteps)
          : this.tokenSteps,
      undoUsedInMatch: undoUsedInMatch ?? this.undoUsedInMatch,
      undoUsedInTurn: undoUsedInTurn ?? this.undoUsedInTurn,
    );
  }

  Map<String, dynamic> toJson() => {
    'color': color.name,
    'name': name,
    'isAi': isAi,
    'isActive': isActive,
    'tokenSteps': tokenSteps,
    'undoUsedInMatch': undoUsedInMatch,
    'undoUsedInTurn': undoUsedInTurn,
  };

  factory PlayerState.fromJson(Map<String, dynamic> json) {
    final colorName = json['color'] as String?;
    final color = PlayerColor.values.firstWhere(
      (c) => c.name == colorName,
      orElse: () => PlayerColor.blue,
    );
    final rawSteps = (json['tokenSteps'] as List<dynamic>?)
        ?.map((e) => (e as num).toInt())
        .toList();
    final steps = (rawSteps != null && rawSteps.length == 4)
        ? rawSteps
        : const [-1, -1, -1, -1];
    return PlayerState(
      color: color,
      name: json['name'] as String? ?? color.displayName,
      isAi: json['isAi'] as bool? ?? false,
      isActive: json['isActive'] as bool? ?? true,
      tokenSteps: List<int>.unmodifiable(steps),
      undoUsedInMatch: json['undoUsedInMatch'] as bool? ?? false,
      undoUsedInTurn: json['undoUsedInTurn'] as bool? ?? false,
    );
  }
}
