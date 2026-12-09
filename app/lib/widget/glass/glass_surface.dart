import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:localsend_app/config/glass.dart';

/// A liquid-glass pane.
///
/// The optics are **not** ours any more. Everything visible here — the
/// refraction of whatever sits behind the pane, the fresnel rim, the specular
/// highlight, the chromatic dispersion and the frost budget — comes from
/// [`liquid_glass_widgets`](https://pub.dev/packages/liquid_glass_widgets)
/// (v1.27.0, MIT), a pure-Dart + Impeller fragment-shader reimplementation of
/// Apple's iOS 26/27 `glassEffect`.
///
/// What this file still owns is only the app's *vocabulary*: the token names
/// from `config/glass.dart` (radius, tint, blur, active) and the press
/// feedback. The widget tree is one [GlassContainer] in own-layer mode so it
/// can be dropped anywhere — inside a `ListView`, inside a `Stack`, over the
/// stage — without needing an ancestor glass layer.
///
/// Why this replaced the hand-written version: the previous implementation
/// stacked a [BackdropFilter] blur, a gradient sheen, a moving white band and a
/// hand-painted rim. That is *frosted plastic* — a blur of the backdrop with
/// light painted on top. Real liquid glass displaces the backdrop along the
/// lens normal, so the pixels behind the pane visibly bend near the edges and
/// the pane picks up the colour of what it sits on. That displacement is what
/// the eye reads as "liquid", and it needs a shader, not a blur.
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
    this.highQuality = false,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;

  /// When true the pane is "live": stronger tint, thicker lens and visible
  /// dispersion. Used while a transfer is running or a server is up.
  final bool active;

  /// Legacy blur token. The library's frost is calibrated in its own units, so
  /// this is scaled down into the range the preset was tuned for. Passing 0
  /// gives the thinnest frost the shader allows.
  final double blur;

  final Color? tint;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// False degrades the pane to a flat tint with no shader at all — the escape
  /// hatch for low-memory situations.
  final bool enableBlur;

  /// True for a pane that is the visual centre of a static screen (no
  /// scrolling parent). Enables the full multi-pass preview pipeline with
  /// texture capture and chromatic aberration. Leave false inside lists: the
  /// single-pass path is 5–10× cheaper and safe while scrolling.
  final bool highQuality;

  @override
  State<GlassSurface> createState() => _GlassSurfaceState();
}

class _GlassSurfaceState extends State<GlassSurface> {
  bool _pressed = false;

  GlassQuality get _quality {
    if (!widget.enableBlur) {
      return GlassQuality.minimal;
    }
    // Premium captures the backdrop texture and is documented as unsafe inside
    // scrollables, so it is opt-in per call site rather than tied to `active`.
    return widget.highQuality ? GlassQuality.premium : GlassQuality.standard;
  }

  @override
  Widget build(BuildContext context) {
    final tint = widget.tint ?? (widget.active ? Glass.tintActive : Glass.tint);
    final frost = (widget.blur / 4).clamp(3.0, 10.0).toDouble();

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
        child: GlassContainer(
          useOwnLayer: true,
          quality: _quality,
          shape: LiquidRoundedSuperellipse(borderRadius: widget.radius),
          padding: widget.padding,
          clipBehavior: Clip.antiAlias,
          settings: LiquidGlassSettings(
            glassColor: tint,
            // Lens thickness: how far the rim bends the backdrop.
            thickness: widget.active ? 26 : 20,
            blur: frost,
            // 1.0 = no bending, 1.33 = water, 1.52 = window glass. Stay under
            // real glass: on a dark stage a high index pulls the aurora into
            // the rim and the pane reads as a dirty smudge.
            refractiveIndex: widget.active ? 1.42 : 1.32,
            saturation: 1.6,
            lightIntensity: 0.62,
            fresnelStrength: 1.15,
            chromaticAberration: widget.active ? 0.014 : 0.008,
            specularSharpness: GlassSpecularSharpness.medium,
          ),
          child: widget.child,
        ),
      ),
    );
  }
}
