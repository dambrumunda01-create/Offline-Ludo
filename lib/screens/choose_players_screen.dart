import 'package:material_ui/material_ui.dart';

import '../controllers/game_controller.dart';
import '../models/ludo_enums.dart';
import '../theme/ludo_palette.dart';
import '../widgets/glossy_ui.dart';
import '../widgets/saved_games_modal.dart';
import '../widgets/tiled_background.dart';
import '../widgets/token_widget.dart';

/// Choose Color & Name screen featuring "Load Saved Games" pill, diagonal color pair
/// selector (Blue+Green or Red+Yellow with green checkmark), editable dashed white name
/// inputs, glowing orange 2P/3P/4P pills, and Play / Play - One Token Out - buttons.
class ChoosePlayersScreen extends StatefulWidget {
  const ChoosePlayersScreen({
    super.key,
    required this.controller,
    required this.gameMode,
    required this.gameRule,
    required this.tokenSkin,
    required this.boardTheme,
  });

  final GameController controller;
  final GameMode gameMode;
  final GameRule gameRule;
  final TokenSkin tokenSkin;
  final BoardThemeId boardTheme;

  @override
  State<ChoosePlayersScreen> createState() => _ChoosePlayersScreenState();
}

class _ChoosePlayersScreenState extends State<ChoosePlayersScreen> {
  late int _playerCount;
  int _pairIndex = 0; // 0 = Blue+Green, 1 = Red+Yellow (for 2P)
  late final List<TextEditingController> _nameCtrls;

  @override
  void initState() {
    super.initState();
    _playerCount = widget.gameRule == GameRule.teamUp ? 4 : 4;
    _nameCtrls = List.generate(4, (idx) {
      final defaultName = widget.gameMode == GameMode.vsAi
          ? (idx == 0 ? 'You' : '${PlayerColor.values[idx].displayName} Bot')
          : 'Player ${idx + 1}';
      return TextEditingController(text: defaultName);
    });
  }

  @override
  void dispose() {
    for (final c in _nameCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  void _launch({required bool oneTokenOut}) {
    final customNames = {
      for (var i = 0; i < 4; i++) i: _nameCtrls[i].text.trim(),
    };
    widget.controller.startNewMatch(
      gameMode: widget.gameMode,
      gameRule: widget.gameRule,
      oneTokenOut: oneTokenOut,
      playerCount: _playerCount,
      pairIndex: _pairIndex,
      customNames: customNames,
      tokenSkin: widget.tokenSkin,
      boardTheme: widget.boardTheme,
    );
    // Clear setup routes so GameScreen cleanly replaces HomeScreen root.
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final isTeamUp = widget.gameRule == GameRule.teamUp;
    final hasSaves = widget.controller.hasSavedMatch;

    return Scaffold(
      body: TiledLudoBackground(
        themeId: widget.boardTheme,
        child: SafeArea(
          child: Stack(
            children: [
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 86),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Centered "Load Saved Games" glossy pill above the panel.
                        GlossyButton(
                          key: const Key('load_saved_games_pill'),
                          style: hasSaves
                              ? GlossyButtonStyle.green
                              : GlossyButtonStyle.royalBlue,
                          highlighted: hasSaves,
                          borderRadius: 22,
                          borderWidth: 2.5,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 22,
                            vertical: 8,
                          ),
                          onTap: () => showSavedGamesModal(
                            context,
                            controller: widget.controller,
                            onResumed: () => Navigator.of(context)
                                .popUntil((route) => route.isFirst),
                          ),
                          child: const GlossyHeading(
                            'Load Saved Games',
                            fontSize: 14.5,
                            color: LudoPalette.goldBright,
                            italic: true,
                          ),
                        ),
                        const SizedBox(height: 10),

                        GlossyPanel(
                          borderRadius: 22,
                          padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
                          child: Column(
                            children: [
                              const GlossyHeading(
                                'CHOOSE COLOR AND NAME',
                                fontSize: 17.5,
                              ),
                              if (isTeamUp) ...[
                                const SizedBox(height: 4),
                                Text(
                                  'Team A: Blue + Green  •  Team B: Red + Yellow',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.9),
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 14),

                              if (_playerCount == 2) ...[
                                _DiagonalPairBlock(
                                  key: const Key('pair_blue_green'),
                                  selected: _pairIndex == 0,
                                  firstColor: PlayerColor.blue,
                                  secondColor: PlayerColor.green,
                                  firstCtrl: _nameCtrls[0],
                                  secondCtrl: _nameCtrls[2],
                                  skin: widget.tokenSkin,
                                  themeId: widget.boardTheme,
                                  onSelect: () => setState(() => _pairIndex = 0),
                                ),
                                const SizedBox(height: 10),
                                _DiagonalPairBlock(
                                  key: const Key('pair_red_yellow'),
                                  selected: _pairIndex == 1,
                                  firstColor: PlayerColor.red,
                                  secondColor: PlayerColor.yellow,
                                  firstCtrl: _nameCtrls[1],
                                  secondCtrl: _nameCtrls[3],
                                  skin: widget.tokenSkin,
                                  themeId: widget.boardTheme,
                                  onSelect: () => setState(() => _pairIndex = 1),
                                ),
                              ] else ...[
                                for (final idx in [0, 1, 2, 3])
                                  if (idx < _playerCount) ...[
                                    _SingleNameRow(
                                      color: PlayerColor.values[idx],
                                      controller: _nameCtrls[idx],
                                      skin: widget.tokenSkin,
                                      themeId: widget.boardTheme,
                                      tag: isTeamUp
                                          ? (idx.isEven ? 'A' : 'B')
                                          : null,
                                    ),
                                    const SizedBox(height: 9),
                                  ],
                              ],
                              const SizedBox(height: 12),

                              // Glowing orange-bordered circular 2P / 3P / 4P pills.
                              if (!isTeamUp)
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  children: [
                                    for (final count in [2, 3, 4])
                                      _PlayerCountCircle(
                                        key: Key('count_pill_${count}p'),
                                        label: '${count}P',
                                        selected: _playerCount == count,
                                        onTap: () =>
                                            setState(() => _playerCount = count),
                                      ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),

                        GlossyButton(
                          key: const Key('play_button'),
                          borderRadius: 24,
                          highlighted: true,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 52,
                            vertical: 11,
                          ),
                          onTap: () => _launch(oneTokenOut: false),
                          child: const GlossyHeading(
                            'Play',
                            fontSize: 22,
                            color: Colors.white,
                            italic: true,
                          ),
                        ),
                        const SizedBox(height: 12),

                        GlossyButton(
                          key: const Key('play_one_token_out_button'),
                          style: GlossyButtonStyle.orange,
                          borderRadius: 24,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 28,
                            vertical: 10,
                          ),
                          onTap: () => _launch(oneTokenOut: true),
                          child: const Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              GlossyHeading(
                                'Play',
                                fontSize: 20,
                                color: Colors.white,
                                italic: true,
                              ),
                              Text(
                                '- One Token Out -',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w900,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Bottom-left chunky yellow circular back arrow.
              Positioned(
                left: 16,
                bottom: 16,
                child: GlossyCircleButton(
                  key: const Key('choose_players_back_button'),
                  icon: Icons.reply_rounded,
                  size: 52,
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DiagonalPairBlock extends StatelessWidget {
  const _DiagonalPairBlock({
    super.key,
    required this.selected,
    required this.firstColor,
    required this.secondColor,
    required this.firstCtrl,
    required this.secondCtrl,
    required this.skin,
    required this.themeId,
    required this.onSelect,
  });

  final bool selected;
  final PlayerColor firstColor;
  final PlayerColor secondColor;
  final TextEditingController firstCtrl;
  final TextEditingController secondCtrl;
  final TokenSkin skin;
  final BoardThemeId themeId;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onSelect,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFF1476E0).withValues(alpha: 0.78)
              : Colors.black.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? const Color(0xFF42F566)
                : Colors.white.withValues(alpha: 0.20),
            width: selected ? 2.4 : 1.4,
          ),
        ),
        child: Row(
          children: [
            // Green circle checkmark selector.
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected
                    ? const Color(0xFF1FD447)
                    : Colors.transparent,
                border: Border.all(
                  color: selected ? Colors.white : const Color(0xFF2AF555),
                  width: 3,
                ),
              ),
              child: selected
                  ? const Icon(Icons.check_rounded, color: Colors.white, size: 28)
                  : null,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                children: [
                  _SingleNameRow(
                    color: firstColor,
                    controller: firstCtrl,
                    skin: skin,
                    themeId: themeId,
                    enabled: selected,
                  ),
                  const SizedBox(height: 8),
                  _SingleNameRow(
                    color: secondColor,
                    controller: secondCtrl,
                    skin: skin,
                    themeId: themeId,
                    enabled: selected,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SingleNameRow extends StatelessWidget {
  const _SingleNameRow({
    required this.color,
    required this.controller,
    required this.skin,
    required this.themeId,
    this.enabled = true,
    this.tag,
  });

  final PlayerColor color;
  final TextEditingController controller;
  final TokenSkin skin;
  final BoardThemeId themeId;
  final bool enabled;
  final String? tag;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (tag != null) ...[
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: tag == 'A'
                  ? LudoPalette.greenPrimary
                  : LudoPalette.redBadge,
              border: Border.all(color: Colors.white, width: 1.5),
            ),
            alignment: Alignment.center,
            child: Text(
              tag!,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 6),
        ],
        TokenWidget(
          color: color,
          size: 32,
          isSelectable: false,
          pulseValue: 0,
          skin: skin,
          themeId: themeId,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: CustomPaint(
            painter: _DashedBorderPainter(
              borderColor: LudoPalette.primary(color),
              enabled: enabled,
            ),
            child: Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              alignment: Alignment.centerLeft,
              child: TextField(
                controller: controller,
                enabled: enabled,
                maxLength: 14,
                style: TextStyle(
                  color: enabled ? const Color(0xFF141E2B) : Colors.black54,
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                ),
                decoration: const InputDecoration(
                  isDense: true,
                  counterText: '',
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Icon(
          Icons.casino_rounded,
          color: enabled ? Colors.white : Colors.white38,
          size: 26,
        ),
      ],
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({
    required this.borderColor,
    required this.enabled,
  });

  final Color borderColor;
  final bool enabled;

  @override
  void paint(Canvas canvas, Size size) {
    final rr = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(8),
    );
    canvas.drawRRect(
      rr,
      Paint()..color = enabled ? Colors.white : const Color(0xFFCBD5E1),
    );
    final path = Path()..addRRect(rr.deflate(1.2));
    final paint = Paint()
      ..color = enabled ? borderColor : Colors.black26
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    for (final metric in path.computeMetrics()) {
      var dist = 0.0;
      const dash = 5.0;
      const gap = 3.5;
      while (dist < metric.length) {
        final next = (dist + dash).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(dist, next), paint);
        dist += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) =>
      oldDelegate.borderColor != borderColor || oldDelegate.enabled != enabled;
}

class _PlayerCountCircle extends StatelessWidget {
  const _PlayerCountCircle({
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
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: 54,
        height: 54,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: selected
                ? const [Color(0xFF1A84F0), Color(0xFF073E8C)]
                : const [Color(0xFF082E66), Color(0xFF041A3B)],
          ),
          border: Border.all(
            color: selected
                ? LudoPalette.goldBright
                : LudoPalette.orangeGlow.withValues(alpha: 0.45),
            width: selected ? 3.5 : 2.0,
          ),
          boxShadow: [
            if (selected)
              BoxShadow(
                color: LudoPalette.orangeGlow.withValues(alpha: 0.72),
                blurRadius: 14,
                spreadRadius: 1.2,
              ),
          ],
        ),
        alignment: Alignment.center,
        child: GlossyHeading(
          label,
          fontSize: 16,
          color: selected ? Colors.white : Colors.white70,
        ),
      ),
    );
  }
}
