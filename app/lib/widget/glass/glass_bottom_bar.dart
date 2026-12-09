import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:localsend_app/config/glass.dart';

/// One destination in the bottom glass bar.
///
/// Deliberately tiny: the bar only ever needs an icon and a label, and keeping
/// the library's `GlassTab` out of the call site means `home_page.dart` does not
/// have to import the glass package at all.
class GlassBottomBarItem {
  const GlassBottomBarItem({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;
}

// ---------------------------------------------------------------------------
// Geometry. These are the same numbers the v4 bar asked `GlassTabBar.bottom`
// for, so the bar still sits exactly where the old Material `NavigationBar`
// did (58 dp of content + 10 dp vertical inset + the gesture inset).
// ---------------------------------------------------------------------------
const double _kBarHeight = 58;
const double _kBarRadius = 28;
const double _kIconSize = 22;
const double _kLabelFontSize = 10.5;
const EdgeInsets _kOuterInset = EdgeInsets.symmetric(horizontal: 16, vertical: 10);

/// The app's bottom navigation, wearing the same glass as the rest of the UI.
///
/// ## Why this is a plain Row and not `GlassTabBar.bottom`
///
/// v4 handed the bar to `GlassTabBar.bottom` (liquid_glass_widgets 1.27.0).
/// That widget paints the tab strip **twice** and relies on the two copies
/// landing on the same pixels:
///
/// * `childUnselected` — every tab, in the unselected style, laid out as a Row
///   of `tabs.length` `Expanded` slots across the full bar
///   (`src/widgets/surfaces/tab_bar_bottom_layout.dart:424-460`);
/// * a "persistent selected-icon overlay" — `Align` + `FractionallySizedBox`
///   sized to **one slot** (`widthFactor: 1 / tabCount`), whose child is
///   *another* Row of `tabs.length` `Expanded` slots, built by
///   `selectedTabBuilder` (`…/tab_bar_bottom_internal.dart:1064-1078` and
///   `…/tab_bar_bottom_layout.dart:528-598`).
///
/// The overlay is only pixel-aligned for the **middle** tab. The inner Row still
/// reserves one slot per tab inside a box that is only 1/n wide, so for tab `i`
/// the selected copy is drawn at slot `i` *of a 1/n-wide box*: for `n = 3` the
/// first tab's copy lands in the left ninth of the bar and the last tab's copy
/// in the right ninth, while the tab itself occupies the outer third. With
/// `MaskingQuality.off` — which v4 picked for the frame budget — nothing clips
/// the stray copy, so the selected item is painted a second time, squeezed to
/// the bar's edge: a duplicated label, or (once the squeezed box is narrower
/// than the text) an icon with its label pushed out of view.
///
/// That is the bug the user saw: 接收 / 发送 / ▶ / 设置 / 设置. Measured on the
/// alignment maths, not guessed: `computeTabAlignment(2, 3) = +1.0`
/// (`utils/draggable_indicator_physics.dart:162-165`) maps the *index* onto the
/// bar edges, so the 1/3-wide overlay box is inscribed at `[2W/3, W]` and the
/// selected copy then sits at `[8W/9, W]` — offset by `W/9` from its own slot.
///
/// So the bar is built here instead: one Row, exactly `items.length` `Expanded`
/// slots, one icon and one label per slot, and the selection is carried by a
/// glass pill that is *positioned* (not re-rendered content). Nothing about the
/// tab strip is ever painted twice, so no alignment maths can drift.
///
/// ## Frame budget
///
/// Two standard-tier passes stay on screen for the app's whole life — the
/// platter and the moving pill. That is the same count v4 paid, and both keep
/// `GlassQuality.standard` (single-pass fragment shader, no texture capture,
/// no dispersion): the cheapest tier that still bends the backdrop along the
/// lens normal, instead of the frosted-plastic look of `GlassQuality.minimal`.
class GlassBottomBar extends StatelessWidget {
  const GlassBottomBar({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.items,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<GlassBottomBarItem> items;

  /// The platter: the capsule the three items sit in.
  ///
  /// Brighter than [Glass.tint] on purpose — a 10 % white pane over a near-black
  /// stage at the very edge of the screen has no bright backdrop behind it to
  /// pull colour from, so it reads as a hole rather than as glass.
  static const LiquidGlassSettings _platter = LiquidGlassSettings(
    glassColor: Color(0x24FFFFFF),
    // Thin lens: the bar is 58 dp tall, so a 22 dp rim would eat the icon row.
    thickness: 22,
    blur: 4,
    refractiveIndex: 1.30,
    saturation: 1.5,
    lightIntensity: 0.55,
    fresnelStrength: 1.05,
    chromaticAberration: 0.006,
    specularSharpness: GlassSpecularSharpness.medium,
  );

  /// The selected pill. Kept un-blurred and dispersion-free: it travels on every
  /// tab switch, and chromatic aberration inside a moving 40×50 dp rect is the
  /// one place it turns into visible colour fringing instead of "liquid".
  static const LiquidGlassSettings _indicator = LiquidGlassSettings(
    glassColor: Color(0x1FFFFFFF),
    thickness: 18,
    blur: 0.0,
    refractiveIndex: 1.26,
    saturation: 1.35,
    lightIntensity: 0.60,
    fresnelStrength: 1.10,
    chromaticAberration: 0.0,
  );

  @override
  Widget build(BuildContext context) {
    // The bar keeps clear of the system gesture handle instead of sitting under
    // it: 6 dp minimum inset, same as v4.
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 6),
      child: Padding(
        padding: _kOuterInset,
        child: SizedBox(
          height: _kBarHeight,
          child: GlassContainer(
            useOwnLayer: true,
            quality: GlassQuality.standard,
            shape: const LiquidRoundedSuperellipse(borderRadius: _kBarRadius),
            clipBehavior: Clip.antiAlias,
            settings: _platter,
            padding: const EdgeInsets.all(4),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final slot = constraints.maxWidth / items.length;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    // The selection indicator. Position, duration and curve are
                    // the only state: the items themselves never move or redraw.
                    AnimatedPositioned(
                      duration: Glass.page,
                      curve: Curves.easeOutCubic,
                      left: slot * selectedIndex + 2,
                      top: 2,
                      bottom: 2,
                      width: slot - 4,
                      child: IgnorePointer(
                        child: GlassContainer(
                          useOwnLayer: true,
                          quality: GlassQuality.standard,
                          shape: const LiquidRoundedSuperellipse(borderRadius: _kBarRadius - 6),
                          settings: _indicator,
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        for (var i = 0; i < items.length; i++)
                          Expanded(
                            child: _BarItem(
                              item: items[i],
                              selected: i == selectedIndex,
                              onTap: () => onSelected(i),
                            ),
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// One slot: one icon, one label, nothing else.
class _BarItem extends StatelessWidget {
  const _BarItem({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final GlassBottomBarItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: selected ? 1 : 0),
            duration: Glass.base,
            curve: Curves.easeOut,
            builder: (context, t, _) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    item.icon,
                    size: _kIconSize,
                    color: Color.lerp(Glass.inkMuted, Glass.ink, t),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.label,
                    // One line, always. A wrapped label is what made the old bar
                    // look like it had two of them.
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: _kLabelFontSize,
                      height: 1.0,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: Color.lerp(Glass.inkFaint, Glass.ink, t),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
