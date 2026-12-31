import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../controllers/game_controller.dart';
import '../models/ludo_enums.dart';
import '../theme/ludo_palette.dart';
import 'choose_theme_modal.dart';
import 'glossy_ui.dart';

/// Bright glossy Royal Blue & Gold Menu/Settings modal.
Future<void> showGameMenuSheet(
  BuildContext context, {
  required GameController controller,
  bool inMatch = true,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheetContext) {
      return ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final settings = controller.settings;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: GlossyPanel(
                borderRadius: 24,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                    Row(
                      children: [
                        Expanded(
                          child: GlossyHeading(
                            inMatch ? 'GAME MENU' : 'SETTINGS',
                            fontSize: 20,
                            textAlign: TextAlign.left,
                          ),
                        ),
                        GlossyCircleButton(
                          icon: Icons.close_rounded,
                          size: 38,
                          borderWidth: 2.2,
                          onTap: () => Navigator.of(sheetContext).pop(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    if (inMatch) ...[
                      Row(
                        children: [
                          Expanded(
                            child: GlossyButton(
                              key: const Key('menu_restart'),
                              borderRadius: 16,
                              borderWidth: 2.2,
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              onTap: () {
                                Navigator.of(sheetContext).pop();
                                _confirmRestart(context, controller);
                              },
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.refresh_rounded, color: LudoPalette.goldBright, size: 20),
                                  SizedBox(width: 6),
                                  Text(
                                    'Restart',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: GlossyButton(
                              key: const Key('menu_main_menu'),
                              borderRadius: 16,
                              borderWidth: 2.2,
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              onTap: () {
                                Navigator.of(sheetContext).pop();
                                controller.returnToHomeMenu();
                              },
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.home_rounded, color: LudoPalette.goldBright, size: 20),
                                  SizedBox(width: 6),
                                  Text(
                                    'Main Menu',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                    ],

                    // Theme switcher shortcut.
                    _GlossyActionRow(
                      key: const Key('menu_theme_button'),
                      icon: Icons.palette_rounded,
                      label: 'Board Theme',
                      valueText: settings.selectedTheme.displayName,
                      onTap: () async {
                        final picked = await showChooseThemeModal(
                          context,
                          initialTheme: settings.selectedTheme,
                          tokenSkin: settings.selectedTokenSkin,
                          confirmLabel: 'Apply',
                        );
                        if (picked != null) {
                          controller.setBoardTheme(picked);
                        }
                      },
                    ),
                    const SizedBox(height: 8),

                    // Sound & Haptics side-by-side compact glossy switches.
                    Row(
                      children: [
                        Expanded(
                          child: _CompactToggleCard(
                            key: const Key('menu_sound_toggle'),
                            icon: settings.soundEnabled
                                ? Icons.volume_up_rounded
                                : Icons.volume_off_rounded,
                            label: 'Sound',
                            enabled: settings.soundEnabled,
                            onTap: controller.toggleSound,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _CompactToggleCard(
                            key: const Key('menu_haptics_toggle'),
                            icon: Icons.vibration_rounded,
                            label: 'Haptics',
                            enabled: settings.hapticsEnabled,
                            onTap: controller.toggleHaptics,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Undo Limit (1 per match vs 1 per turn).
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF062C63),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: LudoPalette.goldMid.withValues(alpha: 0.7),
                          width: 1.6,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.undo_rounded, color: LudoPalette.goldBright, size: 18),
                              SizedBox(width: 6),
                              Text(
                                'Undo Limit',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: GlossyButton(
                                  key: const Key('undo_limit_match'),
                                  style: settings.undoLimitMode == UndoLimitMode.perMatch
                                      ? GlossyButtonStyle.orange
                                      : GlossyButtonStyle.royalBlue,
                                  borderRadius: 12,
                                  borderWidth: 2,
                                  padding: const EdgeInsets.symmetric(vertical: 7),
                                  onTap: () => controller.setUndoLimitMode(
                                    UndoLimitMode.perMatch,
                                  ),
                                  child: const Text(
                                    '1 per match',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: GlossyButton(
                                  key: const Key('undo_limit_turn'),
                                  style: settings.undoLimitMode == UndoLimitMode.perTurn
                                      ? GlossyButtonStyle.orange
                                      : GlossyButtonStyle.royalBlue,
                                  borderRadius: 12,
                                  borderWidth: 2,
                                  padding: const EdgeInsets.symmetric(vertical: 7),
                                  onTap: () => controller.setUndoLimitMode(
                                    UndoLimitMode.perTurn,
                                  ),
                                  child: const Text(
                                    '1 per turn',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),

                    // 3-Sixes Rule & Label Rotation toggles.
                    _SwitchRow(
                      key: const Key('menu_three_sixes_toggle'),
                      icon: Icons.casino_rounded,
                      label: '3-Consecutive-6s Forfeit',
                      value: settings.threeSixesForfeitEnabled,
                      onChanged: (_) => controller.toggleThreeSixesRule(),
                    ),
                    const SizedBox(height: 6),
                    _SwitchRow(
                      key: const Key('menu_label_rotation_toggle'),
                      icon: Icons.screen_rotation_rounded,
                      label: 'Rotate Yard Labels',
                      value: settings.labelRotationEnabled,
                      onChanged: (_) => controller.toggleLabelRotation(),
                    ),

                    if (inMatch) ...[
                      const SizedBox(height: 10),
                      GlossyButton(
                        key: const Key('menu_exit'),
                        style: GlossyButtonStyle.orange,
                        borderRadius: 16,
                        borderWidth: 2.2,
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        onTap: () async {
                          Navigator.of(sheetContext).pop();
                          await controller.saveBeforeExit();
                          await SystemNavigator.pop();
                        },
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.exit_to_app_rounded, color: Colors.white, size: 20),
                            SizedBox(width: 6),
                            Text(
                              'Exit App',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              ),
            ),
          );
        },
      );
    },
  );
}

Future<void> _confirmRestart(
  BuildContext context,
  GameController controller,
) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => Dialog(
      backgroundColor: Colors.transparent,
      child: GlossyPanel(
        borderRadius: 22,
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const GlossyHeading('Restart Match?', fontSize: 22),
            const SizedBox(height: 8),
            const Text(
              'Current board progress will reset.',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: GlossyButton(
                    borderRadius: 16,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    onTap: () => Navigator.of(dialogContext).pop(false),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GlossyButton(
                    style: GlossyButtonStyle.green,
                    borderRadius: 16,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    onTap: () => Navigator.of(dialogContext).pop(true),
                    child: const Text(
                      'Restart',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  if (ok == true) {
    controller.restartCurrentMatch();
  }
}

class _CompactToggleCard extends StatelessWidget {
  const _CompactToggleCard({
    super.key,
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GlossyButton(
      style: enabled ? GlossyButtonStyle.green : GlossyButtonStyle.royalBlue,
      borderRadius: 14,
      borderWidth: 2,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
      onTap: onTap,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.white, size: 17),
          const SizedBox(width: 4),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$label: ${enabled ? "On" : "Off"}',
                maxLines: 1,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlossyActionRow extends StatelessWidget {
  const _GlossyActionRow({
    super.key,
    required this.icon,
    required this.label,
    required this.valueText,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String valueText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFF062C63),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: LudoPalette.goldMid.withValues(alpha: 0.7),
            width: 1.6,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: LudoPalette.goldBright, size: 20),
            const SizedBox(width: 10),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 13.5,
              ),
            ),
            const Spacer(),
            Text(
              valueText,
              style: const TextStyle(
                color: LudoPalette.goldBright,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right_rounded, color: LudoPalette.goldBright, size: 20),
          ],
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF062C63),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: LudoPalette.goldMid.withValues(alpha: 0.65),
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: value ? LudoPalette.goldBright : Colors.white54,
            size: 19,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Switch(
            value: value,
            activeThumbColor: LudoPalette.goldBright,
            activeTrackColor: LudoPalette.greenGlossBottom,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
