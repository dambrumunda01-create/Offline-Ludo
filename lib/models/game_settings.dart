import 'ludo_enums.dart';

/// Persisted offline preferences, selected visuals, and configurable match rules.
class GameSettings {
  const GameSettings({
    this.soundEnabled = true,
    this.hapticsEnabled = true,
    this.undoLimitMode = UndoLimitMode.perMatch,
    this.threeSixesForfeitEnabled = true,
    this.labelRotationEnabled = true,
    this.selectedTokenSkin = TokenSkin.classicPin,
    this.selectedTheme = BoardThemeId.classicBlue,
  });

  final bool soundEnabled;
  final bool hapticsEnabled;
  final UndoLimitMode undoLimitMode;
  final bool threeSixesForfeitEnabled;
  final bool labelRotationEnabled;
  final TokenSkin selectedTokenSkin;
  final BoardThemeId selectedTheme;

  GameSettings copyWith({
    bool? soundEnabled,
    bool? hapticsEnabled,
    UndoLimitMode? undoLimitMode,
    bool? threeSixesForfeitEnabled,
    bool? labelRotationEnabled,
    TokenSkin? selectedTokenSkin,
    BoardThemeId? selectedTheme,
  }) {
    return GameSettings(
      soundEnabled: soundEnabled ?? this.soundEnabled,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      undoLimitMode: undoLimitMode ?? this.undoLimitMode,
      threeSixesForfeitEnabled:
          threeSixesForfeitEnabled ?? this.threeSixesForfeitEnabled,
      labelRotationEnabled: labelRotationEnabled ?? this.labelRotationEnabled,
      selectedTokenSkin: selectedTokenSkin ?? this.selectedTokenSkin,
      selectedTheme: selectedTheme ?? this.selectedTheme,
    );
  }

  Map<String, dynamic> toJson() => {
    'soundEnabled': soundEnabled,
    'hapticsEnabled': hapticsEnabled,
    'undoLimitMode': undoLimitMode.name,
    'threeSixesForfeitEnabled': threeSixesForfeitEnabled,
    'labelRotationEnabled': labelRotationEnabled,
    'selectedTokenSkin': selectedTokenSkin.name,
    'selectedTheme': selectedTheme.name,
  };

  factory GameSettings.fromJson(Map<String, dynamic> json) {
    final modeName = json['undoLimitMode'] as String?;
    final skinName = json['selectedTokenSkin'] as String?;
    final themeName = json['selectedTheme'] as String?;
    return GameSettings(
      soundEnabled: json['soundEnabled'] as bool? ?? true,
      hapticsEnabled: json['hapticsEnabled'] as bool? ?? true,
      undoLimitMode: UndoLimitMode.values.firstWhere(
        (m) => m.name == modeName,
        orElse: () => UndoLimitMode.perMatch,
      ),
      threeSixesForfeitEnabled:
          json['threeSixesForfeitEnabled'] as bool? ?? true,
      labelRotationEnabled: json['labelRotationEnabled'] as bool? ?? true,
      selectedTokenSkin: TokenSkin.values.firstWhere(
        (s) => s.name == skinName,
        orElse: () => TokenSkin.classicPin,
      ),
      selectedTheme: BoardThemeId.values.firstWhere(
        (t) => t.name == themeName,
        orElse: () => BoardThemeId.classicBlue,
      ),
    );
  }
}
