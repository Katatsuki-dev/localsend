import 'package:flutter/material.dart';
import 'package:localsend_app/config/glass.dart';
import 'package:localsend_app/widget/responsive_builder.dart';

/// The "pick files / photo / text" buttons.
///
/// Deliberately *not* a [BackdropFilter]: a send screen can show half a dozen of
/// these at once, and one blurred pane per button is how a 60 fps list dies.
/// They read as glass through a translucent fill and a hairline rim instead.
class BigButton extends StatelessWidget {
  static const double desktopWidth = 100.0;
  static const double mobileWidth = 90.0;

  final IconData icon;
  final String label;
  final bool filled;
  final double? width;
  final VoidCallback onTap;

  const BigButton({
    required this.icon,
    required this.label,
    required this.filled,
    this.width,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final sizingInformation = SizingInformation(MediaQuery.sizeOf(context).width);
    final buttonWidth = width ?? (sizingInformation.isDesktop ? desktopWidth : mobileWidth);
    final radius = BorderRadius.circular(16);
    final foreground = filled ? Colors.white : Glass.ink;

    return SizedBox(
      width: buttonWidth,
      height: 64,
      child: Material(
        color: filled ? Glass.aurora : const Color(0x1AFFFFFF),
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(color: filled ? Colors.transparent : Glass.edgeSide, width: 1),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, size: 21, color: foreground),
                FittedBox(
                  alignment: Alignment.bottomCenter,
                  child: Text(label, maxLines: 1, style: TextStyle(fontSize: 12, color: foreground, height: 1.1)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
