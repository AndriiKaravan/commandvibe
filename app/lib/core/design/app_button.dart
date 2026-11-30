import 'package:commandvibe/core/design/tokens.dart';
import 'package:flutter/material.dart';

enum AppButtonKind { primary, secondary, tertiary }

/// The app's button: one look for every screen, as wide as its label unless told to [expand].
///
/// The plain filled button of the theme is as wide as the space it gets, which pushes its neighbours off
/// the screen inside a [Row]; this one never does. [expand] is for a button alone in a column.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.kind,
    required this.label,
    required this.onPressed,
    this.icon,
    this.expand = false,
  });

  const AppButton.primary({
    Key? key,
    required String label,
    required VoidCallback? onPressed,
    IconData? icon,
    bool expand = false,
  }) : this(
         key: key,
         kind: AppButtonKind.primary,
         label: label,
         onPressed: onPressed,
         icon: icon,
         expand: expand,
       );

  const AppButton.secondary({
    Key? key,
    required String label,
    required VoidCallback? onPressed,
    IconData? icon,
    bool expand = false,
  }) : this(
         key: key,
         kind: AppButtonKind.secondary,
         label: label,
         onPressed: onPressed,
         icon: icon,
         expand: expand,
       );

  const AppButton.tertiary({
    Key? key,
    required String label,
    required VoidCallback? onPressed,
    IconData? icon,
    bool expand = false,
  }) : this(
         key: key,
         kind: AppButtonKind.tertiary,
         label: label,
         onPressed: onPressed,
         icon: icon,
         expand: expand,
       );

  final AppButtonKind kind;
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final style = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(
        Size(expand ? double.infinity : 64, AppSizes.touchTarget),
      ),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: AppSpacing.md),
      ),
      shape: const WidgetStatePropertyAll<OutlinedBorder>(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.sm)),
        ),
      ),
      // Starts from the theme's own label style, so the font family stays the app's.
      textStyle: WidgetStatePropertyAll(
        Theme.of(context).textTheme.labelLarge?.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
    final text = Text(label, textAlign: TextAlign.center);
    return switch (kind) {
      AppButtonKind.primary =>
        icon == null
            ? FilledButton(onPressed: onPressed, style: style, child: text)
            : FilledButton.icon(
                onPressed: onPressed,
                style: style,
                icon: Icon(icon, size: 20),
                label: text,
              ),
      AppButtonKind.secondary =>
        icon == null
            ? OutlinedButton(onPressed: onPressed, style: style, child: text)
            : OutlinedButton.icon(
                onPressed: onPressed,
                style: style,
                icon: Icon(icon, size: 20),
                label: text,
              ),
      AppButtonKind.tertiary =>
        icon == null
            ? TextButton(onPressed: onPressed, style: style, child: text)
            : TextButton.icon(
                onPressed: onPressed,
                style: style,
                icon: Icon(icon, size: 20),
                label: text,
              ),
    };
  }
}
