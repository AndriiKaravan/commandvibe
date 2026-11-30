import 'package:commandvibe/core/theme/glass_tokens.dart';
import 'package:flutter/material.dart';

/// Light and dark themes of the "Glass" style.
abstract final class AppTheme {
  static ThemeData dark({bool blur = true}) =>
      _build(GlassTokens.dark.copyWith(blurEnabled: blur), Brightness.dark);

  static ThemeData light({bool blur = true}) =>
      _build(GlassTokens.light.copyWith(blurEnabled: blur), Brightness.light);

  static ThemeData _build(GlassTokens glass, Brightness brightness) {
    final onSurface = brightness == Brightness.dark
        ? const Color(0xFFF1F4FA)
        : const Color(0xFF131B2E);
    final scheme =
        ColorScheme.fromSeed(
          seedColor: glass.accent,
          brightness: brightness,
        ).copyWith(
          surface: glass.background,
          onSurface: onSurface,
          primary: glass.primaryButton,
          onPrimary: glass.onPrimaryButton,
        );
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.transparent,
      extensions: [glass],
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
      ),
      // The phone's bottom bar, in the same colours as the side rail.
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: glass.solidFill,
        indicatorColor: glass.accentFill,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? glass.onAccent
                : onSurface,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: glass.fill,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: glass.border),
        ),
      ),
      textTheme: Typography.material2021(
        platform: TargetPlatform.android,
      ).englishLike.apply(bodyColor: onSurface, displayColor: onSurface),
    );
  }
}

/// A filled button that sits beside other widgets in a [Row].
///
/// The theme makes filled buttons as wide as the space they get, and a [Row] gives them all of it:
/// the button then pushes its neighbours off the screen. This one is only as wide as its label.
final ButtonStyle inlineFilledButtonStyle = FilledButton.styleFrom(
  minimumSize: const Size(64, 54),
);
