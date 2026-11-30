import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

/// "Glass" style tokens (owner's choice 26.11, mockups E dark / E2 light).
@immutable
class GlassTokens extends ThemeExtension<GlassTokens> {
  const GlassTokens({
    required this.background,
    required this.blobs,
    required this.fill,
    required this.solidFill,
    required this.border,
    required this.highlight,
    required this.shadow,
    required this.textSecondary,
    required this.primaryButton,
    required this.onPrimaryButton,
    required this.accent,
    required this.accentFill,
    required this.onAccent,
    required this.success,
    required this.warning,
    required this.blurSigma,
    required this.radius,
    required this.blurEnabled,
  });

  static const dark = GlassTokens(
    background: Color(0xFF0E121D),
    blobs: [Color(0xFF6D3BD7), Color(0xFF1C8FA8), Color(0xFFB5368F)],
    fill: Color(0x1FFFFFFF),
    solidFill: Color(0xF2171C2B),
    border: Color(0x2EFFFFFF),
    highlight: Color(0x38FFFFFF),
    shadow: Color(0x80000000),
    textSecondary: Color(0xFFC6CDDE),
    primaryButton: Color(0xFFF1F4FA),
    onPrimaryButton: Color(0xFF0E121D),
    accent: Color(0xFFD2CBFF),
    accentFill: Color(0xFF6B4CE0),
    onAccent: Color(0xFFFFFFFF),
    success: Color(0xFF86E6BE),
    warning: Color(0xFFFFCB70),
    blurSigma: 16,
    radius: 20,
    blurEnabled: true,
  );

  static const light = GlassTokens(
    background: Color(0xFFF4F6FA),
    blobs: [Color(0xFFF6B8D4), Color(0xFFB7DDF5), Color(0xFFFBD98B)],
    fill: Color(0xB8FFFFFF),
    solidFill: Color(0xF7FFFFFF),
    border: Color(0xFFDFE5EF),
    highlight: Color(0xFFFFFFFF),
    shadow: Color(0x1A131B2E),
    textSecondary: Color(0xFF475169),
    primaryButton: Color(0xFF131B2E),
    onPrimaryButton: Color(0xFFFFFFFF),
    accent: Color(0xFF4B39C9),
    accentFill: Color(0xFFE6E3FB),
    onAccent: Color(0xFF2A1F7A),
    success: Color(0xFF157347),
    warning: Color(0xFF9A5B00),
    blurSigma: 16,
    radius: 20,
    blurEnabled: true,
  );

  final Color background;

  /// Soft colour spots behind the glass.
  final List<Color> blobs;

  /// Panel fill over a blurred background.
  final Color fill;

  /// Panel fill when blur is off: opaque enough for text on its own.
  final Color solidFill;
  final Color border;

  /// Thin top inner light of a panel.
  final Color highlight;
  final Color shadow;
  final Color textSecondary;
  final Color primaryButton;
  final Color onPrimaryButton;

  /// The brand violet as text and icons on the page background.
  final Color accent;

  /// Background of a selected item (a tab, a rail entry, a chip); [onAccent] is the text on it.
  final Color accentFill;
  final Color onAccent;

  /// Status colours that stay readable as text on the page background.
  final Color success;
  final Color warning;
  final double blurSigma;
  final double radius;

  /// False on devices where BackdropFilter costs too much (fallback measured in the day-1 spike).
  final bool blurEnabled;

  @override
  GlassTokens copyWith({bool? blurEnabled}) => GlassTokens(
    background: background,
    blobs: blobs,
    fill: fill,
    solidFill: solidFill,
    border: border,
    highlight: highlight,
    shadow: shadow,
    textSecondary: textSecondary,
    primaryButton: primaryButton,
    onPrimaryButton: onPrimaryButton,
    accent: accent,
    accentFill: accentFill,
    onAccent: onAccent,
    success: success,
    warning: warning,
    blurSigma: blurSigma,
    radius: radius,
    blurEnabled: blurEnabled ?? this.blurEnabled,
  );

  @override
  GlassTokens lerp(covariant GlassTokens? other, double t) {
    if (other == null) {
      return this;
    }
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return GlassTokens(
      background: mix(background, other.background),
      blobs: [
        for (var i = 0; i < blobs.length; i++)
          mix(blobs[i], other.blobs[i % other.blobs.length]),
      ],
      fill: mix(fill, other.fill),
      solidFill: mix(solidFill, other.solidFill),
      border: mix(border, other.border),
      highlight: mix(highlight, other.highlight),
      shadow: mix(shadow, other.shadow),
      textSecondary: mix(textSecondary, other.textSecondary),
      primaryButton: mix(primaryButton, other.primaryButton),
      onPrimaryButton: mix(onPrimaryButton, other.onPrimaryButton),
      accent: mix(accent, other.accent),
      accentFill: mix(accentFill, other.accentFill),
      onAccent: mix(onAccent, other.onAccent),
      success: mix(success, other.success),
      warning: mix(warning, other.warning),
      blurSigma: lerpDouble(blurSigma, other.blurSigma, t)!,
      radius: lerpDouble(radius, other.radius, t)!,
      blurEnabled: t < 0.5 ? blurEnabled : other.blurEnabled,
    );
  }
}
