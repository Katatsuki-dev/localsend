import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:localsend_app/config/glass.dart';

/// The transfer progress as a ring around a percentage.
///
/// A ring instead of a full-width bar: during a transfer the user is holding a
/// phone, glancing, not reading — a ring keeps the number in the same place and
/// the moving end of the arc is the thing the eye follows.
class GlassProgressRing extends StatelessWidget {
  const GlassProgressRing({
    super.key,
    required this.progress,
    this.size = 76,
    this.stroke = 6,
    this.center,
    this.animate = true,
  });

  /// 0..1, or null for "no measurable progress yet" (spinner ring).
  final double? progress;
  final double size;
  final double stroke;
  final Widget? center;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final value = (progress ?? 0).clamp(0.0, 1.0);
    final painter = _RingPainter(value, stroke, indeterminate: progress == null);
    final child = SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(size: Size.square(size), painter: painter),
          if (center != null) center!,
        ],
      ),
    );
    if (!animate) {
      return child;
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: Glass.base,
      curve: Curves.easeOutCubic,
      builder: (context, v, _) {
        return SizedBox.square(
          dimension: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(size: Size.square(size), painter: _RingPainter(v, stroke, indeterminate: progress == null)),
              if (center != null) center!,
            ],
          ),
        );
      },
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value, this.stroke, {this.indeterminate = false});

  final double value;
  final double stroke;
  final bool indeterminate;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - stroke) / 2;

    // Track: barely there, so the un-filled part still reads as glass.
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = const Color(0x14FFFFFF),
    );

    final sweep = (indeterminate ? 0.28 : value) * 2 * math.pi;
    if (sweep <= 0) {
      return;
    }

    // The arc is drawn as 28 segments so it can fade purple → cyan along its
    // length. One gradient shader could do it, but a sweep shader maps to the
    // full circle, which makes a partial arc jump colour at its start.
    const start = -math.pi / 2;
    const segments = 28;
    final segmentArc = sweep / segments;
    final rectForArc = Rect.fromCircle(center: center, radius: radius);
    for (var i = 0; i < segments; i++) {
      final t = i / (segments - 1);
      final color = Color.lerp(Glass.aurora, Glass.auroraAlt, t)!;
      canvas.drawArc(
        rectForArc,
        start + segmentArc * i,
        segmentArc * 1.08, // slight overlap so the joins never show
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..color = color,
      );
    }

    // Live head: a glowing dot at the moving end of the arc.
    final angle = start + sweep;
    final head = Offset(center.dx + radius * math.cos(angle), center.dy + radius * math.sin(angle));
    canvas.drawCircle(
      head,
      stroke * 0.95,
      Paint()
        ..color = Glass.live.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawCircle(head, stroke * 0.42, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.value != value || old.stroke != stroke || old.indeterminate != indeterminate;
}
