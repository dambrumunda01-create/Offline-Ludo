import 'package:material_ui/material_ui.dart';

import '../controllers/game_controller.dart';
import '../models/ludo_enums.dart';
import '../theme/ludo_palette.dart';

/// Clean full-screen launch screen with mode selection and optional Resume Match card.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.controller});

  final GameController controller;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _passPlayCount = 4;

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final saved = controller.savedMatch;
    final settings = controller.settings;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [LudoPalette.bgTop, LudoPalette.bgBottom],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Emblem & Title
                    Center(
                      child: Container(
                        width: 82,
                        height: 82,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: LudoPalette.surfaceCard,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: LudoPalette.borderSubtle,
                            width: 1.8,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.35),
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: GridView.count(
                          crossAxisCount: 2,
                          mainAxisSpacing: 6,
                          crossAxisSpacing: 6,
                          physics: const NeverScrollableScrollPhysics(),
                          children: const [
                            _EmblemTile(color: LudoPalette.redPrimary),
                            _EmblemTile(color: LudoPalette.greenPrimary),
                            _EmblemTile(color: LudoPalette.bluePrimary),
                            _EmblemTile(color: LudoPalette.yellowPrimary),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Offline Ludo',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: LudoPalette.textPrimary,
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Classic 4-player board • Ad-free • Zero internet',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: LudoPalette.textSecondary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 28),

                    // Resume Match card when a saved game exists
                    if (saved != null) ...[
                      _ModeCard(
                        key: const Key('resume_match_card'),
                        accent: LudoPalette.accentGold,
                        icon: Icons.play_circle_filled_rounded,
                        title: 'Resume Match',
                        subtitle:
                            '${saved.gameMode == GameMode.vsAi ? 'Vs 3 AI Bots' : 'Pass & Play (${saved.playerCount}P)'} • ${saved.currentPlayer.name} to play',
                        onTap: controller.resumeSavedMatch,
                      ),
                      const SizedBox(height: 14),
                    ],

                    // Mode 1: You vs 3 Computer AI bots
                    _ModeCard(
                      key: const Key('start_vs_ai_card'),
                      accent: LudoPalette.bluePrimary,
                      icon: Icons.smart_toy_rounded,
                      title: 'You vs 3 AI Bots',
                      subtitle: 'Blue (You) vs Red, Green & Yellow bots',
                      onTap: () => controller.startNewMatch(
                        gameMode: GameMode.vsAi,
                        playerCount: 4,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Mode 2: Pass & Play (2, 3, or 4 players)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: LudoPalette.surfaceCard,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: LudoPalette.greenPrimary.withValues(alpha: 0.7),
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: LudoPalette.greenPrimary.withValues(
                                    alpha: 0.2,
                                  ),
                                  borderRadius: BorderRadius.circular(13),
                                ),
                                child: const Icon(
                                  Icons.groups_rounded,
                                  color: LudoPalette.greenPrimary,
                                  size: 26,
                                ),
                              ),
                              const SizedBox(width: 14),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Pass & Play',
                                      style: TextStyle(
                                        color: LudoPalette.textPrimary,
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(
                                      '2, 3, or 4 players on one device',
                                      style: TextStyle(
                                        color: LudoPalette.textSecondary,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              for (final count in [2, 3, 4]) ...[
                                Expanded(
                                  child: _PlayerCountPill(
                                    label: '${count}P',
                                    selected: _passPlayCount == count,
                                    onTap: () =>
                                        setState(() => _passPlayCount = count),
                                  ),
                                ),
                                if (count != 4) const SizedBox(width: 8),
                              ],
                            ],
                          ),
                          const SizedBox(height: 12),
                          FilledButton(
                            key: const Key('start_pass_play_button'),
                            onPressed: () => controller.startNewMatch(
                              gameMode: GameMode.passAndPlay,
                              playerCount: _passPlayCount,
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: LudoPalette.greenPrimary,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              'Start $_passPlayCount-Player Match',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Quick toggles
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _QuickPill(
                          icon: settings.soundEnabled
                              ? Icons.volume_up_rounded
                              : Icons.volume_off_rounded,
                          label: settings.soundEnabled ? 'Sound On' : 'Sound Off',
                          active: settings.soundEnabled,
                          onTap: controller.toggleSound,
                        ),
                        const SizedBox(width: 10),
                        _QuickPill(
                          icon: Icons.casino_rounded,
                          label: settings.threeSixesForfeitEnabled
                              ? '3×6 Forfeit: On'
                              : '3×6 Forfeit: Off',
                          active: settings.threeSixesForfeitEnabled,
                          onTap: controller.toggleThreeSixesRule,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmblemTile extends StatelessWidget {
  const _EmblemTile({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.center,
      child: Container(
        width: 11,
        height: 11,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.9),
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    super.key,
    required this.accent,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final Color accent;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: LudoPalette.surfaceCard,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: accent.withValues(alpha: 0.78),
              width: 1.6,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: accent, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: LudoPalette.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: LudoPalette.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios_rounded, color: accent, size: 17),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlayerCountPill extends StatelessWidget {
  const _PlayerCountPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? LudoPalette.greenPrimary : LudoPalette.surfaceElevated,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? Colors.white70 : LudoPalette.borderSubtle,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : LudoPalette.textSecondary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickPill extends StatelessWidget {
  const _QuickPill({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: LudoPalette.surfaceCard,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: active
                  ? LudoPalette.accentGold.withValues(alpha: 0.7)
                  : LudoPalette.borderSubtle,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: active
                    ? LudoPalette.accentGold
                    : LudoPalette.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: LudoPalette.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
