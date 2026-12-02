import 'package:commandvibe/core/theme/glass_page_transitions.dart';
import 'package:commandvibe/core/theme/glass_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The status bar for a page of this [brightness]: dark icons on a light page, light icons on a dark one.
SystemUiOverlayStyle statusBarStyleFor(Brightness brightness) =>
    brightness == Brightness.dark
    ? SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent)
    : SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent);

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
      pageTransitionsTheme: opaquePageTransitions,
      extensions: [glass],
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 54),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
      ),
      // Dark icons over a light page, light icons over a dark one, on iOS and Android alike.
      appBarTheme: AppBarTheme(
        systemOverlayStyle: statusBarStyleFor(brightness),
      ),
      // The phone's bottom bar, in the same colours as the side rail. Six tabs share the width, so the
      // labels are small, centred and never break inside a word.
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: glass.solidFill,
        indicatorColor: glass.accentFill,
        labelPadding: EdgeInsets.zero,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 11,
            height: 1.2,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: onSurface,
          ),
        ),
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
