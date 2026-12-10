// Travel-themed decoration: an animated "postcard" backdrop and pill tabs.

import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Gradient sky with a soft sun and gently moving waves. Used behind trip
/// headers, trip cards and the home banner. It carries no foreground motifs,
/// so text placed on top always stays readable.
class TravelBackdrop extends StatefulWidget {
  const TravelBackdrop({super.key, required this.color, this.child, this.animate = true, this.radius = 0});

  final Color color;
  final Widget? child;
  final bool animate;
  final double radius;

  @override
  State<TravelBackdrop> createState() => _TravelBackdropState();
}

class _TravelBackdropState extends State<TravelBackdrop> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 9));

  @override
  void initState() {
    super.initState();
    if (widget.animate) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.color;
    final hsl = HSLColor.fromColor(c);
    final deep = hsl.withLightness((hsl.lightness * 0.55).clamp(0.08, 1.0)).toColor();
    final warm = HSLColor.fromAHSL(1, (hsl.hue + 28) % 360, (hsl.saturation * 0.9).clamp(0.0, 1.0), (hsl.lightness + 0.05).clamp(0.0, 0.7)).toColor();
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.radius),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [warm, c, deep], stops: const [0, 0.45, 1]),
        ),
        child: Stack(fit: StackFit.passthrough, children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: _c,
                builder: (context, _) => CustomPaint(painter: _BackdropPainter(_c.value)),
              ),
            ),
          ),
          ?widget.child,
        ]),
      ),
    );
  }
}

class _BackdropPainter extends CustomPainter {
  _BackdropPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;

    // Soft sun glow tucked into the top corner, away from any content.
    final sun = Offset(w * 0.98, -h * 0.04);
    final pulse = 1 + sin(t * 2 * pi) * 0.03;
    canvas.drawCircle(sun, h * 0.62 * pulse, Paint()..color = Colors.white.withValues(alpha: 0.04));
    canvas.drawCircle(sun, h * 0.42 * pulse, Paint()..color = Colors.white.withValues(alpha: 0.05));
    canvas.drawCircle(sun, h * 0.24 * pulse, Paint()..color = Colors.white.withValues(alpha: 0.07));

    // Gently moving waves along the bottom.
    for (var i = 0; i < 3; i++) {
      final y = h * (0.78 + i * 0.08);
      final path = Path()..moveTo(0, y);
      for (double x = 0; x <= w; x += 8) {
        path.lineTo(x, y + sin((x / w * 2 * pi * 1.5) + t * 2 * pi + i) * 5);
      }
      path
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      canvas.drawPath(path, Paint()..color = Colors.white.withValues(alpha: 0.05 + i * 0.02));
    }
  }

  @override
  bool shouldRepaint(_BackdropPainter old) => old.t != t;
}

/// A trip's journey as its own row: start ── plane ── end. The plane sits at
/// [progress] (0 before the trip, 1 when it is over) and floats gently.
class JourneyTrack extends StatefulWidget {
  const JourneyTrack({super.key, required this.progress, required this.startLabel, required this.endLabel});

  final double progress;
  final String startLabel;
  final String endLabel;

  @override
  State<JourneyTrack> createState() => _JourneyTrackState();
}

class _JourneyTrackState extends State<JourneyTrack> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.progress.clamp(0.0, 1.0);
    final label = TextStyle(color: Colors.white.withValues(alpha: 0.92), fontWeight: FontWeight.w700, fontSize: 12);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(
        height: 28,
        child: LayoutBuilder(builder: (context, box) {
          const plane = 26.0, dot = 10.0;
          final usable = box.maxWidth - dot;
          final x = dot / 2 + usable * p;
          return Stack(clipBehavior: Clip.none, children: [
            Positioned.fill(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: p),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (context, v, _) => CustomPaint(painter: _TrackPainter(v)),
              ),
            ),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: dot / 2, end: x),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (context, px, child) => Positioned(
                left: (px - plane / 2).clamp(0.0, box.maxWidth - plane),
                top: 1,
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (context, child) => Transform.translate(
                    offset: Offset(0, -2.5 + Curves.easeInOut.transform(_c.value) * 5),
                    child: child,
                  ),
                  child: child,
                ),
              ),
              child: Container(
                width: plane,
                height: plane,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 8, offset: const Offset(0, 2))],
                ),
                child: Transform.rotate(
                  angle: pi / 2,
                  child: const Icon(Icons.flight_rounded, size: 16, color: Color(0xFF16323A)),
                ),
              ),
            ),
          ]);
        }),
      ),
      const SizedBox(height: 4),
      Row(children: [
        Text(widget.startLabel, style: label),
        const Spacer(),
        Text(widget.endLabel, style: label),
      ]),
    ]);
  }
}

class _TrackPainter extends CustomPainter {
  _TrackPainter(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const r = 5.0;
    final y = size.height / 2;
    final start = const Offset(r, 0).translate(0, y), end = Offset(size.width - r, y);
    final split = start.dx + (end.dx - start.dx) * progress;

    // Travelled part: solid; ahead: dashed.
    canvas.drawLine(start, Offset(split, y), Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round);
    final dash = Paint()
      ..color = Colors.white.withValues(alpha: 0.5)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var x = split + 4; x < end.dx - r; x += 9) {
      canvas.drawLine(Offset(x, y), Offset(min(x + 4, end.dx - r), y), dash);
    }

    canvas.drawCircle(start, r, Paint()..color = Colors.white);
    canvas.drawCircle(end, r, Paint()..color = progress >= 1 ? Colors.white : Colors.white.withValues(alpha: 0.35));
    canvas.drawCircle(end, r, Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2);
  }

  @override
  bool shouldRepaint(_TrackPainter old) => old.progress != progress;
}

/// Rounded segmented control with a sliding highlight.
class PillSegments<T> extends StatelessWidget {
  const PillSegments({super.key, required this.values, required this.selected, required this.label, required this.onChanged, this.icon});

  final List<T> values;
  final T selected;
  final String Function(T) label;
  final IconData Function(T)? icon;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final index = values.indexOf(selected);
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: scheme.surfaceContainerHigh, borderRadius: BorderRadius.circular(16)),
      child: LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth / values.length;
        return Stack(children: [
          AnimatedPositioned(
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutBack,
            left: w * index,
            top: 0,
            bottom: 0,
            width: w,
            child: Container(
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 8, offset: const Offset(0, 2))],
              ),
            ),
          ),
          Row(children: [
            for (final v in values)
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    if (v == selected) return;
                    HapticFeedback.selectionClick();
                    onChanged(v);
                  },
                  child: Center(
                    child: AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 200),
                      style: TextStyle(
                        fontFamily: 'Jakarta',
                        fontSize: 14,
                        fontWeight: v == selected ? FontWeight.w800 : FontWeight.w600,
                        color: v == selected ? scheme.primary : scheme.onSurfaceVariant,
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        if (icon != null) ...[
                          Icon(icon!(v), size: 17, color: v == selected ? scheme.primary : scheme.onSurfaceVariant),
                          const SizedBox(width: 6),
                        ],
                        Flexible(child: Text(label(v), maxLines: 1, overflow: TextOverflow.ellipsis)),
                      ]),
                    ),
                  ),
                ),
              ),
          ]),
        ]);
      }),
    );
  }
}

/// Translucent round button for use on coloured headers.
class GlassButton extends StatelessWidget {
  const GlassButton({super.key, required this.icon, required this.onPressed, this.tooltip});

  final IconData icon;
  final VoidCallback onPressed;
  final String? tooltip;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: IconButton(
          tooltip: tooltip,
          onPressed: onPressed,
          style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.2), foregroundColor: Colors.white),
          icon: Icon(icon, size: 20),
        ),
      );
}
