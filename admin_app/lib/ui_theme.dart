import 'dart:ui';
import 'package:flutter/material.dart';

const kBgDeep = Color(0xFF070A12);
const kBgSlate = Color(0xFF0D1321);
const kCardGlass = Color(0x99161C2A);
const kPanelDark = Color(0x14FFFFFF);
const kAmber = Color(0xFFFFB84D);
const kCrimson = Color(0xFFFF5E57);
const kGreen = Color(0xFF30D158);
const kBlue = Color(0xFF38A5FF);
const kPurple = Color(0xFFBF5AF2);
const kFrostBorder = Color(0x24FFFFFF);

class AmbientCockpitBg extends StatelessWidget {
  final Widget child;
  const AmbientCockpitBg({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF070A12), Color(0xFF0C1220), Color(0xFF080B14)],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -160,
            left: -120,
            child: IgnorePointer(
              child: Container(
                width: 520,
                height: 520,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [kBlue.withAlpha(42), Colors.transparent],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: -80,
            right: -140,
            child: IgnorePointer(
              child: Container(
                width: 480,
                height: 480,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [kPurple.withAlpha(32), Colors.transparent],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -170,
            left: 160,
            child: IgnorePointer(
              child: Container(
                width: 500,
                height: 500,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [kAmber.withAlpha(24), Colors.transparent],
                  ),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final Color borderColor;
  final bool glow;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.borderColor = kFrostBorder,
    this.glow = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: glow ? kBlue.withAlpha(36) : Colors.black.withAlpha(85),
            blurRadius: glow ? 28 : 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xA61A2233), Color(0x88111726)],
              ),
              border: Border.all(
                color: glow ? kAmber.withAlpha(110) : borderColor,
                width: 1,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class StatusPill extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;

  const StatusPill({super.key, required this.label, required this.color, this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
      decoration: BoxDecoration(
        color: color.withAlpha(36),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withAlpha(115), width: 0.9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              color: Color.lerp(color, Colors.white, 0.16),
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}

class KpiTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;

  const KpiTile({
    super.key,
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withAlpha(38),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: color.withAlpha(105), width: 0.9),
            ),
            child: Icon(icon, color: color, size: 19),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                  color: Color.lerp(color, Colors.white, 0.14),
                ),
              ),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: Colors.white60,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class GlassButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final Color color;
  final Color textColor;
  final bool outlined;

  const GlassButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.color = kAmber,
    this.textColor = Colors.black,
    this.outlined = false,
  });

  @override
  State<GlassButton> createState() => _GlassButtonState();
}

class _GlassButtonState extends State<GlassButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.onPressed != null;
    return MouseRegion(
      cursor: active ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedScale(
        scale: _hover && active ? 1.02 : 1.0,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: widget.outlined
                ? LinearGradient(colors: [widget.color.withAlpha(_hover ? 54 : 26), widget.color.withAlpha(12)])
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color.lerp(widget.color, Colors.white, _hover ? 0.16 : 0.08)!,
                      widget.color,
                    ],
                  ),
            border: Border.all(
              color: widget.outlined ? widget.color.withAlpha(155) : Colors.white.withAlpha(65),
              width: 0.9,
            ),
            boxShadow: _hover && active
                ? [BoxShadow(color: widget.color.withAlpha(90), blurRadius: 18, offset: const Offset(0, 4))]
                : [BoxShadow(color: Colors.black.withAlpha(65), blurRadius: 8, offset: const Offset(0, 3))],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: widget.onPressed,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9.5),
                child: DefaultTextStyle(
                  style: TextStyle(
                    color: widget.outlined ? Color.lerp(widget.color, Colors.white, 0.18) : widget.textColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    letterSpacing: -0.1,
                  ),
                  child: IconTheme(
                    data: IconThemeData(
                      color: widget.outlined ? Color.lerp(widget.color, Colors.white, 0.18) : widget.textColor,
                      size: 16.5,
                    ),
                    child: widget.child,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PlayerAvatar extends StatelessWidget {
  final String avatarUrl;
  final String? fallbackText;
  final double size;
  final bool online;
  final Color accentColor;

  const PlayerAvatar({
    super.key,
    required this.avatarUrl,
    this.fallbackText,
    this.size = 40,
    this.online = false,
    this.accentColor = kAmber,
  });

  @override
  Widget build(BuildContext context) {
    final trimmed = avatarUrl.trim();
    final hasValidUrl = trimmed.startsWith('http://') || trimmed.startsWith('https://');
    final initial = (fallbackText ?? '').trim();
    final fallback = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: accentColor.withAlpha(32),
        shape: BoxShape.circle,
        border: Border.all(color: accentColor.withAlpha(110), width: 1),
      ),
      alignment: Alignment.center,
      child: initial.isNotEmpty
          ? Text(
              initial[0].toUpperCase(),
              style: TextStyle(
                color: accentColor,
                fontWeight: FontWeight.w800,
                fontSize: size * 0.40,
              ),
            )
          : Icon(Icons.person_rounded, color: accentColor, size: size * 0.55),
    );

    final circle = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: kFrostBorder, width: 1),
      ),
      child: ClipOval(
        child: hasValidUrl
            ? Image.network(
                trimmed,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback,
              )
            : fallback,
      ),
    );

    if (!online) return circle;

    return SizedBox(
      width: size + 2,
      height: size + 2,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          circle,
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: kGreen,
                shape: BoxShape.circle,
                border: Border.all(color: kPanelDark, width: 2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
