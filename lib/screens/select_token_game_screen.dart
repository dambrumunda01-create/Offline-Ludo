import 'package:material_ui/material_ui.dart';

import '../controllers/game_controller.dart';
import '../models/ludo_enums.dart';
import '../theme/ludo_palette.dart';
import '../widgets/choose_theme_modal.dart';
import '../widgets/glossy_ui.dart';
import '../widgets/tiled_background.dart';
import '../widgets/token_widget.dart';
import 'choose_players_screen.dart';

/// "SELECT TOKEN" horizontal slider (4 free unlocked skins) + "SELECT GAME"
/// (Classic, Classic Team Up, green glossy QUICK), leading to Choose Theme modal.
class SelectTokenGameScreen extends StatefulWidget {
  const SelectTokenGameScreen({
    super.key,
    required this.controller,
    required this.gameMode,
    this.initialRule = GameRule.classic,
  });

  final GameController controller;
  final GameMode gameMode;
  final GameRule initialRule;

  @override
  State<SelectTokenGameScreen> createState() => _SelectTokenGameScreenState();
}

class _SelectTokenGameScreenState extends State<SelectTokenGameScreen> {
  late TokenSkin _selectedSkin;
  late GameRule _selectedRule;
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _selectedSkin = widget.controller.settings.selectedTokenSkin;
    _selectedRule = widget.initialRule;
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _cycleSkin(int delta) {
    final idx = TokenSkin.values.indexOf(_selectedSkin);
    final nextIdx =
        (idx + delta + TokenSkin.values.length) % TokenSkin.values.length;
    final nextSkin = TokenSkin.values[nextIdx];
    setState(() => _selectedSkin = nextSkin);
    widget.controller.setTokenSkin(nextSkin);
  }

  Future<void> _onNext() async {
    final chosenTheme = await showChooseThemeModal(
      context,
      initialTheme: widget.controller.settings.selectedTheme,
      tokenSkin: _selectedSkin,
      confirmLabel: 'Next',
    );
    if (chosenTheme == null || !mounted) return;
    widget.controller.setBoardTheme(chosenTheme);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChoosePlayersScreen(
          controller: widget.controller,
          gameMode: widget.gameMode,
          gameRule: _selectedRule,
          tokenSkin: _selectedSkin,
          boardTheme: chosenTheme,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeId = widget.controller.settings.selectedTheme;

    return Scaffold(
      body: TiledLudoBackground(
        themeId: themeId,
        child: SafeArea(
          child: Stack(
            children: [
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 86),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // SELECT TOKEN banner with horizontal slider and yellow arrows.
                        GlossyPanel(
                          borderRadius: 20,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 14,
                          ),
                          child: Column(
                            children: [
                              const GlossyHeading('SELECT TOKEN', fontSize: 20),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  GestureDetector(
                                    key: const Key('token_prev_arrow'),
                                    onTap: () => _cycleSkin(-1),
                                    child: const Padding(
                                      padding: EdgeInsets.all(4),
                                      child: Icon(
                                        Icons.arrow_left_rounded,
                                        color: LudoPalette.goldBright,
                                        size: 38,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: SizedBox(
                                      height: 92,
                                      child: ListView.separated(
                                        controller: _scrollController,
                                        scrollDirection: Axis.horizontal,
                                        itemCount: TokenSkin.values.length,
                                        separatorBuilder: (_, _) =>
                                            const SizedBox(width: 12),
                                        itemBuilder: (context, idx) {
                                          final skin = TokenSkin.values[idx];
                                          final selected = skin == _selectedSkin;
                                          return GestureDetector(
                                            key: Key('skin_${skin.name}'),
                                            onTap: () {
                                              setState(() => _selectedSkin = skin);
                                              widget.controller.setTokenSkin(skin);
                                            },
                                            child: SizedBox(
                                              width: 68,
                                              child: Column(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  Stack(
                                                    clipBehavior: Clip.none,
                                                    alignment: Alignment.center,
                                                    children: [
                                                      Container(
                                                        width: 56,
                                                        height: 56,
                                                        decoration: BoxDecoration(
                                                          shape: BoxShape.circle,
                                                          color: selected
                                                              ? Colors.white
                                                                  .withValues(alpha: 0.20)
                                                              : Colors.black
                                                                  .withValues(alpha: 0.16),
                                                          border: Border.all(
                                                            color: selected
                                                                ? LudoPalette.goldBright
                                                                : Colors.white
                                                                    .withValues(alpha: 0.24),
                                                            width: selected ? 2.8 : 1.5,
                                                          ),
                                                        ),
                                                        alignment: Alignment.center,
                                                        child: TokenWidget(
                                                          color: PlayerColor.blue,
                                                          size: 36,
                                                          isSelectable: false,
                                                          pulseValue: 0,
                                                          skin: skin,
                                                          themeId: themeId,
                                                        ),
                                                      ),
                                                      if (selected)
                                                        Positioned(
                                                          left: -2,
                                                          top: -2,
                                                          child: Container(
                                                            width: 22,
                                                            height: 22,
                                                            decoration: BoxDecoration(
                                                              color: LudoPalette.goldBright,
                                                              borderRadius:
                                                                  BorderRadius.circular(6),
                                                              border: Border.all(
                                                                color: const Color(0xFF0A326B),
                                                                width: 2,
                                                              ),
                                                            ),
                                                            child: const Icon(
                                                              Icons.check_rounded,
                                                              size: 14,
                                                              color: Color(0xFF0A326B),
                                                            ),
                                                          ),
                                                        ),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 5),
                                                  Text(
                                                    skin.displayName,
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      color: selected
                                                          ? LudoPalette.goldBright
                                                          : Colors.white,
                                                      fontSize: 10.5,
                                                      fontWeight: FontWeight.w800,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ),
                                  GestureDetector(
                                    key: const Key('token_next_arrow'),
                                    onTap: () => _cycleSkin(1),
                                    child: const Padding(
                                      padding: EdgeInsets.all(4),
                                      child: Icon(
                                        Icons.arrow_right_rounded,
                                        color: LudoPalette.goldBright,
                                        size: 38,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),

                        // SELECT GAME panel matching bold royal-blue & green QUICK options.
                        GlossyPanel(
                          borderRadius: 20,
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                          child: Column(
                            children: [
                              const GlossyHeading('SELECT GAME', fontSize: 20),
                              const SizedBox(height: 16),
                              _RuleOptionRow(
                                key: const Key('rule_classic'),
                                icon: Icons.groups_rounded,
                                label: 'Classic',
                                subtitle: 'All 4 tokens home wins',
                                selected: _selectedRule == GameRule.classic,
                                isGreen: false,
                                onTap: () =>
                                    setState(() => _selectedRule = GameRule.classic),
                              ),
                              const SizedBox(height: 14),
                              _RuleOptionRow(
                                key: const Key('rule_teamUp'),
                                icon: Icons.handshake_rounded,
                                label: 'Classic Team Up',
                                subtitle: '2v2 diagonal partners',
                                selected: _selectedRule == GameRule.teamUp,
                                isGreen: false,
                                onTap: () =>
                                    setState(() => _selectedRule = GameRule.teamUp),
                              ),
                              const SizedBox(height: 14),
                              _RuleOptionRow(
                                key: const Key('rule_quick'),
                                icon: Icons.bolt_rounded,
                                label: 'QUICK',
                                subtitle: 'First 1 token home wins!',
                                selected: _selectedRule == GameRule.quick,
                                isGreen: true,
                                onTap: () =>
                                    setState(() => _selectedRule = GameRule.quick),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),

                        Center(
                          child: GlossyButton(
                            key: const Key('select_game_next_button'),
                            borderRadius: 26,
                            highlighted: true,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 54,
                              vertical: 12,
                            ),
                            onTap: _onNext,
                            child: const GlossyHeading(
                              'Next',
                              fontSize: 21,
                              color: Colors.white,
                              italic: true,
                            ),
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
                  key: const Key('select_token_back_button'),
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

class _RuleOptionRow extends StatelessWidget {
  const _RuleOptionRow({
    super.key,
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.selected,
    required this.isGreen,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final bool selected;
  final bool isGreen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Row(
        children: [
          // Small square glossy icon badge.
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF1584F0), Color(0xFF063D91)],
              ),
              border: Border.all(
                color: selected ? LudoPalette.goldBright : LudoPalette.goldMid,
                width: selected ? 3.0 : 2.2,
              ),
            ),
            child: Icon(icon, color: Colors.white, size: 32),
          ),
          const SizedBox(width: 12),

          // Chunky radio pill with yellow checkmark.
          Expanded(
            child: GlossyButton(
              style: isGreen
                  ? GlossyButtonStyle.green
                  : GlossyButtonStyle.royalBlue,
              highlighted: selected,
              borderRadius: 28,
              borderWidth: selected ? 3.2 : 2.2,
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
              onTap: onTap,
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF042657),
                      border: Border.all(
                        color: LudoPalette.goldBright,
                        width: 2.8,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: selected
                        ? const Icon(
                            Icons.check_rounded,
                            color: LudoPalette.goldBright,
                            size: 26,
                          )
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GlossyHeading(
                          label,
                          fontSize: 18,
                          color: Colors.white,
                          textAlign: TextAlign.left,
                          italic: true,
                        ),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.88),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
