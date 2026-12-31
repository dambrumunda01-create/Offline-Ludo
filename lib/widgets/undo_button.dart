import 'package:material_ui/material_ui.dart';

import '../theme/ludo_palette.dart';

/// Prominent chunky orange-gold glossy circular 1-Step Undo button with bold red
/// remaining-charge badge and crisp circular countdown ring.
class UndoButton extends StatefulWidget {
  const UndoButton({
    super.key,
    required this.enabled,
    required this.remainingCount,
    required this.isGraceActive,
    required this.graceProgress,
    required this.onTap,
  });

  final bool enabled;
  final int remainingCount;
  final bool isGraceActive;
  final double graceProgress;
  final VoidCallback onTap;

  @override
  State<UndoButton> createState() => _UndoButtonState();
}

class _UndoButtonState extends State<UndoButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.enabled;

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        // Circular countdown ring (prominent during the ~2.0s AI grace window).
        SizedBox(
          width: 74,
          height: 74,
          child: widget.isGraceActive && active
              ? CircularProgressIndicator(
                  value: widget.graceProgress,
                  strokeWidth: 5.0,
                  strokeCap: StrokeCap.round,
                  backgroundColor: Colors.white.withValues(alpha: 0.25),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    LudoPalette.goldBright,
                  ),
                )
              : null,
        ),

        GestureDetector(
          key: const Key('undo_button'),
          onTapDown: active ? (_) => setState(() => _pressed = true) : null,
          onTapCancel: () => setState(() => _pressed = false),
          onTapUp: active
              ? (_) {
                  setState(() => _pressed = false);
                  widget.onTap();
                }
              : null,
          child: AnimatedScale(
            scale: _pressed ? 0.90 : 1.0,
            duration: const Duration(milliseconds: 90),
            child: Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: active
                      ? const [Color(0xFFFFD638), Color(0xFFFF7A00)]
                      : const [Color(0xFF7B8FA8), Color(0xFF4B5D75)],
                ),
                border: Border.all(
                  color: active ? Colors.white : const Color(0xFFB3C3D9),
                  width: active ? 3.2 : 2.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: active
                        ? LudoPalette.orangeGlow.withValues(alpha: 0.72)
                        : Colors.black26,
                    blurRadius: active ? 16 : 4,
                    spreadRadius: active ? 1 : 0,
                  ),
                  const BoxShadow(
                    color: Color(0x885C2400),
                    offset: Offset(0, 4),
                    blurRadius: 6,
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Top specular gloss sheen.
                  Positioned(
                    top: 5,
                    width: 38,
                    height: 16,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.white.withValues(alpha: active ? 0.58 : 0.22),
                              Colors.white.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Icon(
                    Icons.undo_rounded,
                    color: active
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.55),
                    size: 34,
                    shadows: const [
                      Shadow(
                        color: Color(0x994A1E00),
                        offset: Offset(0, 2),
                        blurRadius: 3,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),

        // Bold red remaining-charge badge ("1" / "0").
        Positioned(
          right: 2,
          top: 2,
          child: Container(
            key: const Key('undo_badge'),
            constraints: const BoxConstraints(minWidth: 25, minHeight: 25),
            padding: const EdgeInsets.symmetric(horizontal: 5),
            decoration: BoxDecoration(
              gradient: widget.remainingCount > 0
                  ? const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFFF4242), Color(0xFFB50E0E)],
                    )
                  : const LinearGradient(
                      colors: [Color(0xFF6B7280), Color(0xFF4B5563)],
                    ),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2.2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x66000000),
                  offset: Offset(0, 2),
                  blurRadius: 4,
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Text(
              '${widget.remainingCount}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12.5,
                fontWeight: FontWeight.w900,
                height: 1,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
