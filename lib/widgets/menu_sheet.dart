import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../controllers/game_controller.dart';
import '../models/ludo_enums.dart';
import '../theme/ludo_palette.dart';

/// Bottom-left in-game menu sheet containing all match controls and local settings.
Future<void> showGameMenuSheet(
  BuildContext context, {
  required GameController controller,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: LudoPalette.surfaceCard,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final settings = controller.settings;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: LudoPalette.borderSubtle,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Match Menu',
                    style: TextStyle(
                      color: LudoPalette.textPrimary,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Restart Match
                  _MenuTile(
                    key: const Key('menu_restart'),
                    icon: Icons.refresh_rounded,
                    label: 'Restart Match',
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _confirmRestart(context, controller);
                    },
                  ),
                  const SizedBox(height: 8),

                  // Sound On/Off
                  _MenuToggleTile(
                    key: const Key('menu_sound_toggle'),
                    icon: settings.soundEnabled
                        ? Icons.volume_up_rounded
                        : Icons.volume_off_rounded,
                    label: 'Sound Effects',
                    subtitle: settings.soundEnabled ? 'On' : 'Off',
                    value: settings.soundEnabled,
                    onChanged: (_) => controller.toggleSound(),
                  ),
                  const SizedBox(height: 8),

                  // Undo Limit Setting (1 per match vs 1 per turn)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: LudoPalette.surfaceElevated,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: LudoPalette.borderSubtle),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.undo_rounded,
                              color: LudoPalette.accentGold,
                              size: 20,
                            ),
                            SizedBox(width: 10),
                            Text(
                              'Undo Limit',
                              style: TextStyle(
                                color: LudoPalette.textPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _SegmentChoice(
                                key: const Key('undo_limit_match'),
                                label: '1 per match',
                                selected:
                                    settings.undoLimitMode ==
                                    UndoLimitMode.perMatch,
                                onTap: () => controller.setUndoLimitMode(
                                  UndoLimitMode.perMatch,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _SegmentChoice(
                                key: const Key('undo_limit_turn'),
                                label: '1 per turn',
                                selected:
                                    settings.undoLimitMode ==
                                    UndoLimitMode.perTurn,
                                onTap: () => controller.setUndoLimitMode(
                                  UndoLimitMode.perTurn,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),

                  // 3-Consecutive-6s Rule Toggle
                  _MenuToggleTile(
                    key: const Key('menu_three_sixes_toggle'),
                    icon: Icons.casino_rounded,
                    label: '3-Consecutive-6s Forfeit',
                    subtitle: settings.threeSixesForfeitEnabled
                        ? 'Forfeit turn on 3rd six'
                        : 'No forfeit on consecutive sixes',
                    value: settings.threeSixesForfeitEnabled,
                    onChanged: (_) => controller.toggleThreeSixesRule(),
                  ),
                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Expanded(
                        child: _MenuActionButton(
                          key: const Key('menu_main_menu'),
                          icon: Icons.home_rounded,
                          label: 'Main Menu',
                          onTap: () {
                            Navigator.of(sheetContext).pop();
                            controller.returnToHomeMenu();
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _MenuActionButton(
                          key: const Key('menu_exit'),
                          icon: Icons.exit_to_app_rounded,
                          label: 'Exit',
                          destructive: true,
                          onTap: () async {
                            Navigator.of(sheetContext).pop();
                            await controller.saveBeforeExit();
                            await SystemNavigator.pop();
                          },
                        ),
                      ),
                    ],
                  ),
                ],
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
  final shouldRestart = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: LudoPalette.surfaceCard,
      title: const Text(
        'Restart match?',
        style: TextStyle(color: LudoPalette.textPrimary),
      ),
      content: const Text(
        'Current board progress will be reset.',
        style: TextStyle(color: LudoPalette.textSecondary),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: LudoPalette.bluePrimary,
          ),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Restart'),
        ),
      ],
    ),
  );
  if (shouldRestart == true) {
    controller.restartCurrentMatch();
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: LudoPalette.surfaceElevated,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: LudoPalette.borderSubtle),
          ),
          child: Row(
            children: [
              Icon(icon, color: LudoPalette.textPrimary, size: 22),
              const SizedBox(width: 12),
              Text(
                label,
                style: const TextStyle(
                  color: LudoPalette.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              const Icon(
                Icons.chevron_right_rounded,
                color: LudoPalette.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuToggleTile extends StatelessWidget {
  const _MenuToggleTile({
    super.key,
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: LudoPalette.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: LudoPalette.borderSubtle),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: value ? LudoPalette.accentGold : LudoPalette.textSecondary,
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: LudoPalette.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: LudoPalette.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            activeThumbColor: LudoPalette.accentGold,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _SegmentChoice extends StatelessWidget {
  const _SegmentChoice({
    super.key,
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
      color: selected ? LudoPalette.bluePrimary : LudoPalette.surfaceCard,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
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
              color: selected
                  ? Colors.white
                  : LudoPalette.textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuActionButton extends StatelessWidget {
  const _MenuActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: destructive
            ? const Color(0xFFFF8A8A)
            : LudoPalette.textPrimary,
        side: BorderSide(
          color: destructive
              ? LudoPalette.redPrimary.withValues(alpha: 0.7)
              : LudoPalette.borderSubtle,
        ),
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      icon: Icon(icon, size: 19),
      label: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
    );
  }
}
