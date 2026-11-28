import 'package:flutter/cupertino.dart' show CupertinoDynamicColor;
import 'package:flutter/material.dart';

import '../platform/platform_check.dart';
import '../theme/keyboard_actions_theme.dart';

/// Fully resolved style for the keyboard action bar.
///
/// This is computed on every frame from [KeyboardActionsThemeData] plus runtime
/// state (keyboard visibility, platform). Users configure the bar through
/// [KeyboardActionsThemeData]; they never build this directly.
class KeyboardBarStyle {
  final Color backgroundColor;
  final Color foregroundColor;
  final Color disabledColor;
  final double height;
  final double elevation;
  final BorderRadius? borderRadius;
  final EdgeInsetsGeometry padding;
  final TextStyle doneTextStyle;
  final TextStyle submitTextStyle;
  final Widget? previousIcon;
  final Widget? nextIcon;
  final Widget? doneIcon;
  final bool cupertinoButtons;

  /// Gap between bar and system keyboard (iOS 26+).
  final double keyboardGap;

  /// Space between the bar and each screen edge. Zero unless the bar floats.
  final double horizontalMargin;

  const KeyboardBarStyle({
    required this.backgroundColor,
    required this.foregroundColor,
    required this.disabledColor,
    this.height = 46,
    this.elevation = 0,
    this.borderRadius,
    this.padding = const EdgeInsets.symmetric(horizontal: 2),
    this.doneTextStyle = const TextStyle(fontWeight: FontWeight.bold),
    this.submitTextStyle = const TextStyle(fontWeight: FontWeight.w600),
    this.previousIcon,
    this.nextIcon,
    this.doneIcon,
    this.cupertinoButtons = false,
    this.keyboardGap = 0,
    this.horizontalMargin = 0,
  });

  /// Resolves the bar style from [theme] and the ambient Material theme.
  factory KeyboardBarStyle.resolve(
    BuildContext context, {
    KeyboardActionsThemeData? theme,
    bool keyboardShowing = false,
  }) {
    final data = theme ?? const KeyboardActionsThemeData();
    final materialTheme = Theme.of(context);
    final scheme = materialTheme.colorScheme;
    final integratedBar = data.integratedBar ?? false;
    final rounded =
        !integratedBar && PlatformCheck.isIOS26OrAbove && keyboardShowing;

    // Theme colors may be CupertinoDynamicColors (see the cupertino preset);
    // resolve them here so light and dark mode both paint correctly.
    Color? resolveColor(Color? color) =>
        CupertinoDynamicColor.maybeResolve(color, context);

    TextStyle label(TextStyle base, TextStyle? custom) {
      final merged = base.merge(custom);
      return merged.copyWith(color: resolveColor(merged.color));
    }

    final foregroundColor =
        resolveColor(data.foregroundColor) ?? scheme.primary;
    final borderRadius =
        data.borderRadius ?? (rounded ? BorderRadius.circular(20) : null);
    final floating = !integratedBar && borderRadius != null;

    return KeyboardBarStyle(
      backgroundColor: resolveColor(data.barColor) ??
          (materialTheme.useMaterial3
              ? scheme.surfaceContainerHigh
              : (materialTheme.brightness == Brightness.dark
                  ? const Color(0xFF2C2C2E)
                  : const Color(0xFFD1D5DB))),
      foregroundColor: foregroundColor,
      disabledColor:
          resolveColor(data.disabledColor) ?? materialTheme.disabledColor,
      height: data.barHeight ?? 46,
      elevation: data.elevation ?? (materialTheme.useMaterial3 ? 0 : 12),
      borderRadius: borderRadius,
      padding: data.padding ?? const EdgeInsets.symmetric(horizontal: 2),
      doneTextStyle: label(
        TextStyle(color: foregroundColor, fontWeight: FontWeight.bold),
        data.doneTextStyle,
      ),
      submitTextStyle: label(
        TextStyle(color: foregroundColor, fontWeight: FontWeight.w600),
        data.submitTextStyle,
      ),
      previousIcon: data.previousIcon,
      nextIcon: data.nextIcon,
      doneIcon: data.doneIcon,
      cupertinoButtons: data.cupertinoButtons ?? false,
      keyboardGap: data.keyboardGap ?? (rounded ? 8 : 0),
      horizontalMargin: floating ? (data.horizontalMargin ?? 0) : 0,
    );
  }
}
