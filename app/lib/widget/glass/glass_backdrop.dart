import 'package:flutter/material.dart';
import 'package:localsend_app/config/glass.dart';

/// The stage behind everything: near-black, two aurora washes, one hairline and
/// a fine dot grid.
///
/// The grid and the rims are the point. A [BackdropFilter] over a smooth
/// gradient is an identity operation — blurring a constant field returns the
/// same constant field — which is why the first version of the panes read as
/// plain translucent boxes: the middle of the screen was flat `#05060A` (the
/// radial gradient had already faded out above it), so there was nothing to
/// frost. Detail finer than the blur radius is what turns into frost, and a hard
/// edge is what turns into a soft smear.
class GlassBackdrop extends StatelessWidget {
  const GlassBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: ColoredBox(color: Glass.stage)),
        // Cached in its own layer: the stage never repaints, so scrolling a list
        // of panes on top of it costs nothing.
        const Positioned.fill(
          child: RepaintBoundary(child: CustomPaint(painter: _StagePainter())),
        ),
        Positioned.fill(child: child),
      ],
    );
  }
}

class _StagePainter extends CustomPainter {
  const _StagePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Two colour fields with a hard rim. The fill gives the pane a tint to pick
    // up, the rim gives the blur an edge to smear.
    _blob(canvas, Offset(w * 0.02, h * 0.44), w * 0.62, const Color(0x2E7C5CFF), const Color(0x667C5CFF));
    _blob(canvas, Offset(w * 1.02, h * 0.84), w * 0.5, const Color(0x1F22D3EE), const Color(0x5522D3EE));

    // One hairline across the middle band, so a pane near the centre always has
    // an edge behind it instead of a flat wash.
    final lineRect = Rect.fromLTWH(0, h * 0.3, w, h * 0.4);
    final line = Paint()
      ..shader = const LinearGradient(colors: [Colors.transparent, Color(0x33FFFFFF), Colors.transparent]).createShader(lineRect)
      ..strokeWidth = 1.2;
    canvas.drawLine(Offset(0, h * 0.66), Offset(w, h * 0.38), line);

    // Dot grid, 26 dp apart, well under the 22 px blur: this is the texture that
    // becomes visible frost inside every pane.
    final dot = Paint()..color = const Color(0x1FFFFFFF);
    const gap = 26.0;
    for (double y = gap * 0.5; y < h; y += gap) {
      for (double x = gap * 0.5; x < w; x += gap) {
        canvas.drawCircle(Offset(x, y), 1.1, dot);
      }
    }
  }

  void _blob(Canvas canvas, Offset center, double radius, Color fill, Color rim) {
    canvas.drawCircle(center, radius, Paint()..color = fill);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = rim,
    );
  }

  @override
  bool shouldRepaint(covariant _StagePainter oldDelegate) => false;
}
