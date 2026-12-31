import 'package:material_ui/material_ui.dart';

import '../controllers/game_controller.dart';
import '../models/ludo_enums.dart';
import '../theme/ludo_palette.dart';
import '../widgets/glossy_ui.dart';
import '../widgets/logo_emblem.dart';
import '../widgets/menu_sheet.dart';
import '../widgets/saved_games_modal.dart';
import '../widgets/tiled_background.dart';
import 'select_token_game_screen.dart';

/// Vibrant Royal Blue & Gold Home screen with hero emblem, chunky mode buttons,
/// highlighted Saved Games pill, and top-corner Sound & Settings controls.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.controller});

  final GameController controller;

  void _openSetup(
    BuildContext context, {
    required GameMode mode,
    GameRule initialRule = GameRule.classic,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SelectTokenGameScreen(
          controller: controller,
          gameMode: mode,
          initialRule: initialRule,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = controller.settings;
    final saveCount = controller.savedGames.length;
    final hasSaves = saveCount > 0;

    return Scaffold(
      body: TiledLudoBackground(
        themeId: settings.selectedTheme,
        child: SafeArea(
          child: Column(
            children: [
              // Compact top-right Sound & Settings gear buttons (no coins/ads/bars).
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    GlossyCircleButton(
                      key: const Key('home_sound_button'),
                      icon: settings.soundEnabled
                          ? Icons.volume_up_rounded
                          : Icons.volume_off_rounded,
                      size: 44,
                      borderWidth: 2.5,
                      onTap: controller.toggleSound,
                    ),
                    const SizedBox(width: 10),
                    GlossyCircleButton(
                      key: const Key('home_settings_button'),
                      icon: Icons.settings_rounded,
                      size: 44,
                      borderWidth: 2.5,
                      onTap: () => showGameMenuSheet(
                        context,
                        controller: controller,
                        inMatch: false,
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 8,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 400),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Original glossy "OFFLINE LUDO" hero emblem.
                          OfflineLudoEmblem(themeId: settings.selectedTheme),
                          const SizedBox(height: 22),

                          // Mode buttons matching bold chunky gold-bordered game cards.
                          Row(
                            children: [
                              Expanded(
                                child: _HomeModeTile(
                                  key: const Key('start_vs_ai_card'),
                                  icon: Icons.smart_toy_rounded,
                                  label: 'VS\nCOMPUTER',
                                  accent: const Color(0xFF39A9FF),
                                  onTap: () => _openSetup(
                                    context,
                                    mode: GameMode.vsAi,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _HomeModeTile(
                                  key: const Key('start_pass_play_card'),
                                  icon: Icons.groups_rounded,
                                  label: 'PASS N\nPLAY',
                                  accent: const Color(0xFFFFD11A),
                                  onTap: () => _openSetup(
                                    context,
                                    mode: GameMode.passAndPlay,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          SizedBox(
                            width: double.infinity,
                            child: GlossyButton(
                              key: const Key('start_team_up_card'),
                              style: GlossyButtonStyle.orange,
                              borderRadius: 22,
                              borderWidth: 3.0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 13,
                              ),
                              onTap: () => _openSetup(
                                context,
                                mode: GameMode.passAndPlay,
                                initialRule: GameRule.teamUp,
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.handshake_rounded,
                                    color: Colors.white,
                                    size: 28,
                                  ),
                                  SizedBox(width: 10),
                                  GlossyHeading(
                                    'TEAM UP (2v2)',
                                    fontSize: 20,
                                    color: Colors.white,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),

                          // Compact glossy "SAVED GAMES" pill (highlights when saves exist).
                          GlossyButton(
                            key: const Key('saved_games_pill'),
                            style: hasSaves
                                ? GlossyButtonStyle.green
                                : GlossyButtonStyle.royalBlue,
                            highlighted: hasSaves,
                            borderRadius: 22,
                            borderWidth: 2.5,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 22,
                              vertical: 10,
                            ),
                            onTap: () => showSavedGamesModal(
                              context,
                              controller: controller,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.save_rounded,
                                  color: hasSaves
                                      ? Colors.white
                                      : LudoPalette.goldBright,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                GlossyHeading(
                                  hasSaves
                                      ? 'SAVED GAMES ($saveCount)'
                                      : 'SAVED GAMES',
                                  fontSize: 15,
                                  color: Colors.white,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeModeTile extends StatelessWidget {
  const _HomeModeTile({
    super.key,
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GlossyButton(
      style: GlossyButtonStyle.royalBlue,
      borderRadius: 22,
      borderWidth: 3.0,
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 12),
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.16),
              border: Border.all(
                color: LudoPalette.goldBright,
                width: 2.4,
              ),
            ),
            child: Icon(icon, color: accent, size: 34),
          ),
          const SizedBox(height: 8),
          GlossyHeading(
            label,
            fontSize: 16,
            color: Colors.white,
          ),
        ],
      ),
    );
  }
}
