import 'package:material_ui/material_ui.dart';

import '../models/board_geometry.dart';
import '../models/ludo_enums.dart';
import '../theme/ludo_palette.dart';
import 'glossy_ui.dart';
import 'ludo_board_painter.dart';
import 'tiled_background.dart';
import 'token_widget.dart';

/// Choose Theme modal with live 15x15 mini preview box framed in yellow,
/// left/right yellow arrows, "✓ Selected" pill, and Next/Apply button.
Future<BoardThemeId?> showChooseThemeModal(
  BuildContext context, {
  required BoardThemeId initialTheme,
  required TokenSkin tokenSkin,
  String confirmLabel = 'Next',
}) {
  return showDialog<BoardThemeId>(
    context: context,
    barrierColor: const Color(0xD9021229),
    builder: (dialogContext) => _ChooseThemeDialog(
      initialTheme: initialTheme,
      tokenSkin: tokenSkin,
      confirmLabel: confirmLabel,
    ),
  );
}

class _ChooseThemeDialog extends StatefulWidget {
  const _ChooseThemeDialog({
    required this.initialTheme,
    required this.tokenSkin,
    required this.confirmLabel,
  });

  final BoardThemeId initialTheme;
  final TokenSkin tokenSkin;
  final String confirmLabel;

  @override
  State<_ChooseThemeDialog> createState() => _ChooseThemeDialogState();
}

class _ChooseThemeDialogState extends State<_ChooseThemeDialog> {
  late int _themeIndex;

  @override
  void initState() {
    super.initState();
    _themeIndex = BoardThemeId.values.indexOf(widget.initialTheme);
  }

  void _cycle(int delta) {
    setState(() {
      _themeIndex =
          (_themeIndex + delta + BoardThemeId.values.length) %
          BoardThemeId.values.length;
    });
  }

  @override
  Widget build(BuildContext context) {
    final themeId = BoardThemeId.values[_themeIndex];
    final themeData = LudoPalette.of(themeId);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const GlossyHeading(
                      'Choose Theme',
                      fontSize: 28,
                      italic: true,
                    ),
                    const SizedBox(height: 8),

                    // Theme name badge sitting atop the preview panel.
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF4F0E0E),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: LudoPalette.goldBright,
                          width: 2.2,
                        ),
                      ),
                      child: GlossyHeading(
                        themeId.displayName,
                        fontSize: 15,
                        italic: true,
                      ),
                    ),
                    const SizedBox(height: 8),

                    GlossyPanel(
                      borderRadius: 20,
                      borderColor: LudoPalette.goldMid,
                      topColor: themeData.panelTop,
                      bottomColor: themeData.panelBottom,
                      padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.25),
                              ),
                            ),
                            child: const Text(
                              'FREE',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 11.5,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Live yellow-framed mini 15x15 themed preview.
                          Container(
                            key: Key('theme_preview_${themeId.name}'),
                            width: 214,
                            height: 280,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: LudoPalette.goldBright,
                                width: 3.0,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x8802142B),
                                  blurRadius: 12,
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(5),
                              child: TiledLudoBackground(
                                themeId: themeId,
                                child: Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(6),
                                    child: AspectRatio(
                                      aspectRatio: 1,
                                      child: _MiniBoardWithSampleTokens(
                                        themeId: themeId,
                                        skin: widget.tokenSkin,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Left / Right yellow triangle arrows + "✓ Selected" pill.
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              _YellowArrowButton(
                                key: const Key('theme_prev_arrow'),
                                pointRight: false,
                                onTap: () => _cycle(-1),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF06326E),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: LudoPalette.goldBright,
                                    width: 2.2,
                                  ),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.check_rounded,
                                      color: Colors.white,
                                      size: 18,
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      'Selected',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 13.5,
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              _YellowArrowButton(
                                key: const Key('theme_next_arrow'),
                                pointRight: true,
                                onTap: () => _cycle(1),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    GlossyButton(
                      key: const Key('theme_confirm_button'),
                      borderRadius: 24,
                      highlighted: true,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 52,
                        vertical: 11,
                      ),
                      onTap: () => Navigator.of(context).pop(themeId),
                      child: GlossyHeading(
                        widget.confirmLabel,
                        fontSize: 20,
                        color: Colors.white,
                        italic: true,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      themeId.subtitle.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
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
            bottom: 18,
            child: SafeArea(
              child: GlossyCircleButton(
                key: const Key('theme_back_button'),
                icon: Icons.reply_rounded,
                size: 52,
                onTap: () => Navigator.of(context).pop(null),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniBoardWithSampleTokens extends StatelessWidget {
  const _MiniBoardWithSampleTokens({
    required this.themeId,
    required this.skin,
  });

  final BoardThemeId themeId;
  final TokenSkin skin;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cell = constraints.maxWidth / BoardGeometry.boardSize;
        final samples = <(PlayerColor, GridPos)>[
          (PlayerColor.blue, BoardGeometry.yardSlots[PlayerColor.blue]![0]),
          (PlayerColor.blue, BoardGeometry.yardSlots[PlayerColor.blue]![1]),
          (PlayerColor.blue, BoardGeometry.outerTrack[0].center),
          (PlayerColor.red, BoardGeometry.yardSlots[PlayerColor.red]![0]),
          (PlayerColor.red, BoardGeometry.outerTrack[17].center),
          (PlayerColor.green, BoardGeometry.yardSlots[PlayerColor.green]![1]),
          (PlayerColor.green, BoardGeometry.yardSlots[PlayerColor.green]![3]),
          (PlayerColor.yellow, BoardGeometry.yardSlots[PlayerColor.yellow]![2]),
          (PlayerColor.yellow, BoardGeometry.outerTrack[35].center),
        ];
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: LudoBoardPainter(themeId: themeId, isPreview: true),
              ),
            ),
            for (final (color, pos) in samples)
              Positioned(
                left: pos.x * cell - cell * 0.56,
                top: pos.y * cell - cell * 0.78,
                width: cell * 1.12,
                height: cell * 1.32,
                child: TokenWidget(
                  color: color,
                  size: cell * 1.05,
                  isSelectable: false,
                  pulseValue: 0,
                  skin: skin,
                  themeId: themeId,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _YellowArrowButton extends StatelessWidget {
  const _YellowArrowButton({
    super.key,
    required this.pointRight,
    required this.onTap,
  });

  final bool pointRight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: CustomPaint(
        size: const Size(36, 38),
        painter: _TriangleArrowPainter(pointRight: pointRight),
      ),
    );
  }
}

class _TriangleArrowPainter extends CustomPainter {
  const _TriangleArrowPainter({required this.pointRight});

  final bool pointRight;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    if (pointRight) {
      path
        ..moveTo(4, 3)
        ..lineTo(size.width - 3, size.height / 2)
        ..lineTo(4, size.height - 3)
        ..close();
    } else {
      path
        ..moveTo(size.width - 4, 3)
        ..lineTo(3, size.height / 2)
        ..lineTo(size.width - 4, size.height - 3)
        ..close();
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF7D4300)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFEE58), Color(0xFFFF9800)],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );
  }

  @override
  bool shouldRepaint(covariant _TriangleArrowPainter oldDelegate) =>
      oldDelegate.pointRight != pointRight;
}
