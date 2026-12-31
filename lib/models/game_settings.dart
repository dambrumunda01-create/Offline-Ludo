import 'ludo_enums.dart';

/// Persisted offline preferences and configurable match rules.
class GameSettings {
  const GameSettings({
    this.soundEnabled = true,
    this.undoLimitMode = UndoLimitMode.perMatch,
    this.threeSixesForfeitEnabled = true,
  });

  final bool soundEnabled;
  final UndoLimitMode undoLimitMode;
  final bool threeSixesForfeitEnabled;

  GameSettings copyWith({
    bool? soundEnabled,
    UndoLimitMode? undoLimitMode,
    bool? threeSixesForfeitEnabled,
  }) {
    return GameSettings(
      soundEnabled: soundEnabled ?? this.soundEnabled,
      undoLimitMode: undoLimitMode ?? this.undoLimitMode,
      threeSixesForfeitEnabled:
          threeSixesForfeitEnabled ?? this.threeSixesForfeitEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
    'soundEnabled': soundEnabled,
    'undoLimitMode': undoLimitMode.name,
    'threeSixesForfeitEnabled': threeSixesForfeitEnabled,
  };

  factory GameSettings.fromJson(Map<String, dynamic> json) {
    final modeName = json['undoLimitMode'] as String?;
    return GameSettings(
      soundEnabled: json['soundEnabled'] as bool? ?? true,
      undoLimitMode: UndoLimitMode.values.firstWhere(
        (m) => m.name == modeName,
        orElse: () => UndoLimitMode.perMatch,
      ),
      threeSixesForfeitEnabled:
          json['threeSixesForfeitEnabled'] as bool? ?? true,
    );
  }
}
