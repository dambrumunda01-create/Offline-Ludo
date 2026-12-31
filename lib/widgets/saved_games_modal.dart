import 'package:material_ui/material_ui.dart';

import '../controllers/game_controller.dart';
import '../models/saved_game_entry.dart';
import '../theme/ludo_palette.dart';
import 'glossy_ui.dart';

/// Chunky royal-blue modal listing local SharedPreferences saved games with Resume & Delete.
Future<void> showSavedGamesModal(
  BuildContext context, {
  required GameController controller,
  VoidCallback? onResumed,
}) {
  return showDialog<void>(
    context: context,
    barrierColor: const Color(0xAA021126),
    builder: (dialogContext) {
      return ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final saves = controller.savedGames;
          return Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
            child: GlossyPanel(
              borderRadius: 24,
              padding: const EdgeInsets.all(18),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 460),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: GlossyHeading(
                            'SAVED GAMES',
                            fontSize: 20,
                            textAlign: TextAlign.left,
                          ),
                        ),
                        GlossyCircleButton(
                          icon: Icons.close_rounded,
                          size: 38,
                          borderWidth: 2.2,
                          onTap: () => Navigator.of(dialogContext).pop(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (saves.isEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 28,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.18),
                          ),
                        ),
                        child: const Text(
                          'No saved games yet.\nStart a match and it saves automatically!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      )
                    else
                      Flexible(
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: saves.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (context, idx) {
                            final entry = saves[idx];
                            return _SavedGameRow(
                              entry: entry,
                              onResume: () {
                                Navigator.of(dialogContext).pop();
                                controller.resumeSavedMatch(entry.id);
                                onResumed?.call();
                              },
                              onDelete: () =>
                                  controller.deleteSavedGame(entry.id),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

class _SavedGameRow extends StatelessWidget {
  const _SavedGameRow({
    required this.entry,
    required this.onResume,
    required this.onDelete,
  });

  final SavedGameEntry entry;
  final VoidCallback onResume;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1466C7), Color(0xFF0A3A7E)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: LudoPalette.goldBright.withValues(alpha: 0.85),
          width: 2,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: LudoPalette.primary(entry.state.currentPlayer.color),
              border: Border.all(color: Colors.white, width: 2),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  entry.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.82),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          GlossyButton(
            style: GlossyButtonStyle.green,
            borderRadius: 16,
            borderWidth: 2,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            onTap: onResume,
            child: const Text(
              'Resume',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          IconButton(
            onPressed: onDelete,
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: Color(0xFFFFB2B2),
              size: 22,
            ),
            tooltip: 'Delete saved game',
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}
