import 'package:flutter/material.dart';

/// The whole liquid-glass look in one file.
///
/// Every widget reads these tokens instead of picking colours by hand, so a
/// future change (lighter glass, more purple, slower sweep) is a one-file edit.
/// Nothing here touches the protocol layer: it is paint, radius and timing only.
abstract final class Glass {
  // ---------------------------------------------------------------- stage
  /// Base stage. Near-black with a blue cast — pure black makes the blurred
  /// edges of a glass pane look dirty.
  static const Color stage = Color(0xFF05060A);
  static const Color stageVeil = Color(0xFF0B1019);

  /// The two aurora colours. Purple is the action colour, cyan only ever means
  /// "data is moving right now" (see [live]).
  static const Color aurora = Color(0xFF7C5CFF);
  static const Color auroraAlt = Color(0xFF22D3EE);

  // ---------------------------------------------------------------- panes
  /// Pane body. Kept very low: the blur does the work, the tint only lifts the
  /// pane off the stage.
  static const Color tint = Color(0x1AFFFFFF);
  static const Color tintActive = Color(0x26FFFFFF);
  static const Color tintDeep = Color(0x0AFFFFFF);

  /// The bright rim. Top-left is strongest — that is what reads as "glass"
  /// rather than "translucent box".
  static const Color edgeTop = Color(0xE6FFFFFF);
  static const Color edgeSide = Color(0x4DFFFFFF);
  static const Color edgeLow = Color(0x22FFFFFF);
  static const Color innerLine = Color(0x40000000);
  static const Color specular = Color(0x26FFFFFF);

  // ---------------------------------------------------------------- ink
  static const Color ink = Color(0xFFE9EDF5);
  static const Color inkMuted = Color(0xFF97A0B4);
  static const Color inkFaint = Color(0xFF5F6779);

  // ------------------------------------------------------------- semantic
  static const Color live = Color(0xFF22D3EE);
  static const Color done = Color(0xFF58E0A8);
  static const Color warn = Color(0xFFFFB86B);
  static const Color fail = Color(0xFFFF6B6B);

  // ------------------------------------------------------------- geometry
  static const double rPanel = 28;
  static const double rCard = 20;
  static const double rChip = 14;
  static const double blur = 24;

  // --------------------------------------------------------------- motion
  static const Duration fast = Duration(milliseconds: 120);
  static const Duration base = Duration(milliseconds: 200);
  static const Duration page = Duration(milliseconds: 280);
  static const Duration sweep = Duration(seconds: 7);

  /// The scheme the app runs on while this look is active.
  ///
  /// Deliberately dark in both "light" and "dark" system settings: a liquid
  /// glass pane needs something behind it to refract, and on a white stage the
  /// whole effect collapses into a grey box.
  static ColorScheme get darkScheme {
    final base = ColorScheme.fromSeed(seedColor: aurora, brightness: Brightness.dark);
    return base.copyWith(
      primary: aurora,
      onPrimary: Colors.white,
      secondary: auroraAlt,
      onSecondary: const Color(0xFF001B22),
      surface: stageVeil,
      onSurface: ink,
      surfaceTint: Colors.transparent,
      surfaceContainerHighest: const Color(0xFF16202F),
      error: fail,
      onError: Colors.white,
      outline: edgeSide,
    );
  }
}
