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

/// The app's bottom navigation, wearing the same glass as the rest of the UI.
///
/// Why this exists: until v4 the bottom bar was a Material 3 [NavigationBar]
/// handed straight to `Scaffold.bottomNavigationBar`. That widget paints its own
/// opaque `surfaceContainer` fill and a solid `secondaryContainer` pill behind
/// the selected item, so it stayed a grey slab on top of the aurora stage while
/// everything else was glass — which is exactly what the eye picked out first.
///
/// The optics come from [`liquid_glass_widgets`](https://pub.dev/packages/liquid_glass_widgets)
/// (v1.27.0, MIT) — the same package that already renders [GlassSurface]. The
/// bar itself is one [GlassTabBar.bottom]: a floating capsule that refracts the
/// stage, with a second, smaller lens as the selection indicator.
///
/// ## Frame budget
///
/// The bottom bar is *always on screen*, so everything the library would spend
/// per frame here is paid on every frame of the app's life, not just while a
/// tab changes. Three levers are pulled, and only three:
///
/// | lever | value | what it buys | what it costs |
/// |---|---|---|---|
/// | `quality` / `backgroundQuality` | [GlassQuality.standard] | single-pass fragment shader instead of the premium multi-pass pipeline with texture capture + dispersion; library measures it at 5–10× cheaper than `BackdropFilter` | no per-channel chromatic dispersion on the platter |
/// | `indicatorLens` | [IndicatorLensOptics.disabled] | skips the premium "lifted lens" content-fold pass, which is the only part of the indicator that re-samples the icons underneath every frame it moves | the indicator is a plain lens, without the iOS 27 spectral fringe |
/// | `maskingQuality` | [MaskingQuality.off] | drops the dual-layer `saveLayer` clip; the glass pill is still drawn, it just no longer blooms past its own bounds while travelling | 300 ms of jelly overshoot is trimmed to the pill silhouette |
///
/// Deliberately **not** downgraded to [GlassQuality.minimal]: that tier is a
/// plain `BackdropFilter`, i.e. the frosted-plastic look this whole redesign
/// exists to get away from. Standard is the cheapest tier that still bends the
/// backdrop along the lens normal.
///
/// `interactionBehavior` is set to [GlassInteractionBehavior.none] so tapping a
/// tab does not spin up the radial glow blur; the lens and the spring under the
/// indicator already carry the feedback.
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
    final bar = GlassTabBar.bottom(
      selectedIndex: selectedIndex,
      onTabSelected: onSelected,
      tabs: [
        for (final item in items)
          GlassTab(
            icon: Icon(item.icon),
            label: item.label,
            semanticLabel: item.label,
          ),
      ],
      // ---- frame budget (see class docs) ----
      quality: GlassQuality.standard,
      backgroundQuality: GlassQuality.standard,
      indicatorLens: IndicatorLensOptics.disabled,
      maskingQuality: MaskingQuality.off,
      interactionBehavior: GlassInteractionBehavior.none,
      // ---- geometry: sized to sit where Material's 80 dp NavigationBar did ----
      barHeight: 58,
      barBorderRadius: 28,
      horizontalPadding: 16,
      verticalPadding: 10,
      spacing: 4,
      tabPadding: const EdgeInsets.symmetric(horizontal: 4),
      iconSize: 22,
      labelFontSize: 10.5,
      // ---- ink ----
      selectedIconColor: Glass.ink,
      unselectedIconColor: Glass.inkMuted,
      selectedLabelColor: Glass.ink,
      unselectedLabelColor: Glass.inkFaint,
      // ---- glass ----
      settings: _platter,
      indicatorSettings: _indicator,
      indicatorPinchStrength: 0.30,
    );

    // `GlassTabBar.bottom` lays the pill out inside `verticalPadding` and does
    // not know about the gesture inset, so the safe area is applied here: the
    // bar keeps clear of the system gesture handle instead of sitting under it.
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 6),
      child: bar,
    );
  }
}
