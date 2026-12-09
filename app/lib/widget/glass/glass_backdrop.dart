import 'package:flutter/material.dart';
import 'package:localsend_app/config/glass.dart';

/// The stage behind everything: near-black, with one purple aurora at the top
/// and a fainter cyan wash at the bottom-right.
///
/// Glass needs something to refract. Without this the panes would sit on flat
/// black and the effect would read as plain translucency.
class GlassBackdrop extends StatelessWidget {
  const GlassBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: ColoredBox(color: Glass.stage)),
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -1.15),
                radius: 1.3,
                colors: [Color(0x667C5CFF), Color(0x247C5CFF), Color(0x00000000)],
                stops: [0, 0.42, 1],
              ),
            ),
          ),
        ),
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(1.2, 1.15),
                radius: 1.05,
                colors: [Color(0x2E22D3EE), Color(0x00000000)],
              ),
            ),
          ),
        ),
        Positioned.fill(child: child),
      ],
    );
  }
}
