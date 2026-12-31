import 'package:material_ui/material_ui.dart';

import '../theme/ludo_palette.dart';

/// Bold glossy game heading with dark drop shadow and golden/white readability.
class GlossyHeading extends StatelessWidget {
  const GlossyHeading(
    this.text, {
    super.key,
    this.fontSize = 18,
    this.color = LudoPalette.goldBright,
    this.textAlign = TextAlign.center,
    this.italic = false,
  });

  final String text;
  final double fontSize;
  final Color color;
  final TextAlign textAlign;
  final bool italic;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Text(
          text,
          textAlign: textAlign,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            fontStyle: italic ? FontStyle.italic : FontStyle.normal,
            letterSpacing: 0.4,
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = fontSize * 0.17
              ..strokeJoin = StrokeJoin.round
              ..color = const Color(0xFF04224A),
          ),
        ),
        Text(
          text,
          textAlign: textAlign,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            fontStyle: italic ? FontStyle.italic : FontStyle.normal,
            letterSpacing: 0.4,
            color: color,
            shadows: const [
              Shadow(
                color: Color(0x99021633),
                offset: Offset(0, 2.5),
                blurRadius: 4,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Chunky bevelled royal-blue panel with glowing golden borders and top specular gloss.
class GlossyPanel extends StatelessWidget {
  const GlossyPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 22,
    this.borderWidth = 2.8,
    this.topColor = LudoPalette.panelRoyalTop,
    this.bottomColor = LudoPalette.panelRoyalBottom,
    this.borderColor = LudoPalette.goldMid,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final double borderWidth;
  final Color topColor;
  final Color bottomColor;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [topColor, bottomColor],
        ),
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: [
          BoxShadow(
            color: borderColor.withValues(alpha: 0.34),
            blurRadius: 14,
            spreadRadius: 0.5,
          ),
          const BoxShadow(
            color: Color(0x7A021833),
            offset: Offset(0, 6),
            blurRadius: 14,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius - borderWidth),
        child: Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: 22,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withValues(alpha: 0.24),
                        Colors.white.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
  }
}

enum GlossyButtonStyle { royalBlue, green, gold, orange }

/// Chunky bevelled 3D game button with golden rim, specular top highlight, bottom lip, and press bounce.
class GlossyButton extends StatefulWidget {
  const GlossyButton({
    super.key,
    required this.child,
    required this.onTap,
    this.style = GlossyButtonStyle.royalBlue,
    this.borderRadius = 26,
    this.padding = const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
    this.borderWidth = 2.8,
    this.highlighted = false,
    this.height,
  });

  final Widget child;
  final VoidCallback? onTap;
  final GlossyButtonStyle style;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final double borderWidth;
  final bool highlighted;
  final double? height;

  @override
  State<GlossyButton> createState() => _GlossyButtonState();
}

class _GlossyButtonState extends State<GlossyButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final (top, bottom, lip, border) = switch (widget.style) {
      GlossyButtonStyle.royalBlue => (
        const Color(0xFF1584F0),
        const Color(0xFF064096),
        const Color(0xFF03265E),
        widget.highlighted ? LudoPalette.goldBright : LudoPalette.orangeGlow,
      ),
      GlossyButtonStyle.green => (
        const Color(0xFF33D450),
        const Color(0xFF0A8527),
        const Color(0xFF065418),
        LudoPalette.goldBright,
      ),
      GlossyButtonStyle.gold => (
        const Color(0xFFFFDE4A),
        const Color(0xFFF39C00),
        const Color(0xFFB36500),
        Colors.white,
      ),
      GlossyButtonStyle.orange => (
        const Color(0xFFFFAD1F),
        const Color(0xFFE06400),
        const Color(0xFF913C00),
        LudoPalette.goldBright,
      ),
    };

    return GestureDetector(
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: enabled
          ? (_) {
              setState(() => _pressed = false);
              widget.onTap?.call();
            }
          : null,
      child: AnimatedScale(
        scale: _pressed ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 90),
        child: Opacity(
          opacity: enabled ? 1.0 : 0.55,
          child: Container(
            height: widget.height,
            padding: const EdgeInsets.only(bottom: 4),
            decoration: BoxDecoration(
              color: lip,
              borderRadius: BorderRadius.circular(widget.borderRadius),
              boxShadow: [
                BoxShadow(
                  color: border.withValues(alpha: widget.highlighted ? 0.65 : 0.40),
                  blurRadius: widget.highlighted ? 16 : 10,
                  spreadRadius: widget.highlighted ? 1 : 0,
                ),
                const BoxShadow(
                  color: Color(0x7002142B),
                  offset: Offset(0, 5),
                  blurRadius: 10,
                ),
              ],
            ),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(widget.borderRadius),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [top, bottom],
                ),
                border: Border.all(color: border, width: widget.borderWidth),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(
                  mathClampRadius(widget.borderRadius - widget.borderWidth),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned(
                      left: 2,
                      right: 2,
                      top: 0,
                      height: 18,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(widget.borderRadius),
                            ),
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.white.withValues(alpha: 0.46),
                                Colors.white.withValues(alpha: 0.04),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Padding(padding: widget.padding, child: widget.child),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  double mathClampRadius(double r) => r < 2 ? 2 : r;
}

/// Chunky glossy circular icon button used for Back, Menu, Gear, and Sound controls.
class GlossyCircleButton extends StatefulWidget {
  const GlossyCircleButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.size = 54,
    this.topColor = const Color(0xFF1A84EE),
    this.bottomColor = const Color(0xFF073E8C),
    this.borderColor = LudoPalette.goldBright,
    this.iconColor = LudoPalette.goldBright,
    this.borderWidth = 3.0,
    this.enabled = true,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final Color topColor;
  final Color bottomColor;
  final Color borderColor;
  final Color iconColor;
  final double borderWidth;
  final bool enabled;

  @override
  State<GlossyCircleButton> createState() => _GlossyCircleButtonState();
}

class _GlossyCircleButtonState extends State<GlossyCircleButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.enabled && widget.onTap != null;
    return GestureDetector(
      onTapDown: active ? (_) => setState(() => _pressed = true) : null,
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: active
          ? (_) {
              setState(() => _pressed = false);
              widget.onTap?.call();
            }
          : null,
      child: AnimatedScale(
        scale: _pressed ? 0.92 : 1.0,
        duration: const Duration(milliseconds: 90),
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: active
                  ? [widget.topColor, widget.bottomColor]
                  : [const Color(0xFF6B7B93), const Color(0xFF425066)],
            ),
            border: Border.all(
              color: active ? widget.borderColor : const Color(0xFF9FB0C8),
              width: widget.borderWidth,
            ),
            boxShadow: [
              BoxShadow(
                color: active
                    ? widget.borderColor.withValues(alpha: 0.48)
                    : Colors.black26,
                blurRadius: active ? 10 : 3,
              ),
              const BoxShadow(
                color: Color(0x7002142B),
                offset: Offset(0, 4),
                blurRadius: 6,
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                top: widget.size * 0.08,
                width: widget.size * 0.62,
                height: widget.size * 0.28,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(widget.size),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: active ? 0.46 : 0.18),
                          Colors.white.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Icon(
                widget.icon,
                color: active
                    ? widget.iconColor
                    : Colors.white.withValues(alpha: 0.52),
                size: widget.size * 0.54,
                shadows: const [
                  Shadow(
                    color: Color(0x99021633),
                    offset: Offset(0, 1.5),
                    blurRadius: 2,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
