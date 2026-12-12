import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:localsend_app/config/glass.dart';

/// A liquid-glass pane.
///
/// Four layers, painted back to front — this is the whole trick:
/// 1. the pane body: a blurred, slightly oversaturated copy of whatever is
///    behind it, tinted just enough to lift it off the stage;
/// 2. a top-down sheen inside the pane (the "lens pooling light" look);
/// 3. a specular band that drifts across the pane while [active] — moving light
///    is what makes glass read as liquid rather than frosted plastic;
/// 4. the rim: a bright top-left edge, a thin dark inner line for thickness, and
///    two half-pixel purple/cyan copies for a hint of dispersion.
///
/// Cost control: exactly one [BackdropFilter] per pane. Pass [enableBlur] false
/// while a long list is scrolling and the pane degrades to a plain tint instead
/// of dropping frames.
class GlassSurface extends StatefulWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.radius = Glass.rCard,
    this.padding = const EdgeInsets.all(14),
    this.active = false,
    this.blur = Glass.blur,
    this.tint,
    this.onTap,
    this.onLongPress,
    this.enableBlur = true,
    this.highQuality = true,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;

  /// When true the specular band keeps moving (transfer running, scanning).
  /// When false it parks at a fixed angle — a still pane with a still highlight.
  final bool active;

  final double blur;
  final Color? tint;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool enableBlur;

  /// 云端页面会传这个参数（send_tab / receive_tab 都传 true）。
  /// 语义：高画质模式下允许更贵的模糊与色散；关掉时退化为更省的绘制。
  final bool highQuality;

  @override
  State<GlassSurface> createState() => _GlassSurfaceState();
}

class _GlassSurfaceState extends State<GlassSurface> with SingleTickerProviderStateMixin {
  late final AnimationController _sweep = AnimationController(vsync: this, duration: Glass.sweep);
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _syncSweep();
  }

  @override
  void didUpdateWidget(covariant GlassSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) {
      _syncSweep();
    }
  }

  void _syncSweep() {
    if (widget.active) {
      if (!_sweep.isAnimating) {
        _sweep.repeat();
      }
    } else {
      _sweep.stop();
      _sweep.value = 0.42; // a parked highlight reads as "glass at rest"
    }
  }

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(widget.radius);
    final tint = widget.tint ?? (widget.active ? Glass.tintActive : Glass.tint);

    return AnimatedScale(
      scale: _pressed ? 0.986 : 1,
      duration: Glass.fast,
      curve: Curves.easeOutCubic,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: widget.onTap == null ? null : (_) => setState(() => _pressed = true),
        onTapUp: widget.onTap == null ? null : (_) => setState(() => _pressed = false),
        onTapCancel: widget.onTap == null ? null : () => setState(() => _pressed = false),
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth.isFinite ? constraints.maxWidth : 360.0;
            return Stack(
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: ClipRRect(
                      borderRadius: borderRadius,
                      child: _pane(tint),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: ClipRRect(
                      borderRadius: borderRadius,
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0x14FFFFFF), Color(0x03FFFFFF), Color(0x00000000)],
                            stops: [0, 0.55, 1],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: ClipRRect(
                      borderRadius: borderRadius,
                      child: _specularLayer(width),
                    ),
                  ),
                ),
                Padding(padding: widget.padding, child: widget.child),
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _GlassEdgePainter(radius: widget.radius, active: widget.active),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _pane(Color tint) {
    if (!widget.enableBlur) {
      return ColoredBox(color: tint);
    }
    final filter = ui.ImageFilter.compose(
      // Blur first, then lift the saturation: blurred colours lose life, and
      // saturated glass is what makes the pane look like a lens.
      outer: ui.ColorFilter.matrix(_saturate(1.4)),
      inner: ui.ImageFilter.blur(sigmaX: widget.blur, sigmaY: widget.blur, tileMode: TileMode.mirror),
    );
    return BackdropFilter(
      filter: filter,
      child: ColoredBox(color: tint),
    );
  }

  Widget _specularLayer(double width) {
    return AnimatedBuilder(
      animation: _sweep,
      builder: (context, _) {
        final dx = (_sweep.value * 2 - 1) * width * 1.25;
        return Stack(
          children: [
            Positioned.fill(
              child: Transform.translate(
                offset: Offset(dx, 0),
                child: Transform.rotate(
                  angle: -0.55,
                  child: FractionallySizedBox(
                    widthFactor: 0.55,
                    heightFactor: 2.4,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [Colors.transparent, Glass.specular, Colors.transparent],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Row-major 5x4 saturation matrix (luma weights, Rec.709).
List<double> _saturate(double s) {
  const lr = 0.2126, lg = 0.7152, lb = 0.0722;
  final ir = (1 - s) * lr, ig = (1 - s) * lg, ib = (1 - s) * lb;
  return [
    ir + s, ig, ib, 0, 0, //
    ir, ig + s, ib, 0, 0, //
    ir, ig, ib + s, 0, 0, //
    0, 0, 0, 1, 0, //
  ];
}

class _GlassEdgePainter extends CustomPainter {
  const _GlassEdgePainter({required this.radius, required this.active});

  final double radius;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect.deflate(0.7), Radius.circular(radius));

    // Bright rim: strongest at the top-left, fading along the sides.
    final rimShader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Glass.edgeTop, Glass.edgeSide, Glass.edgeLow],
      stops: const [0, 0.45, 1],
    ).createShader(rect);
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25
        ..shader = rimShader,
    );

    // Thin dark line just inside the rim: gives the pane a thickness.
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(2), Radius.circular(radius - 1.2)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = Glass.innerLine,
    );

    // Dispersion: two sub-pixel copies of the rim, one cyan, one purple.
    final dispersion = active ? 0.34 : 0.22;
    canvas.save();
    canvas.translate(0.85, 0);
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = Glass.auroraAlt.withValues(alpha: dispersion),
    );
    canvas.restore();
    canvas.save();
    canvas.translate(-0.85, 0);
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = Glass.aurora.withValues(alpha: dispersion),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GlassEdgePainter oldDelegate) => oldDelegate.active != active || oldDelegate.radius != radius;
}
