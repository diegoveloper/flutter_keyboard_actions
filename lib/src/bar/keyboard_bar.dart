import 'package:flutter/material.dart';

import 'keyboard_bar_style.dart';

typedef KeyboardBarButtonBuilder = Widget Function(FocusNode focusNode);

/// Builds the content of the action bar, replacing the default row of arrows
/// and Done / Submit buttons. The bar keeps its background, shape and
/// position; only what is inside changes.
typedef KeyboardBarBuilder = Widget Function(
  BuildContext context,
  KeyboardBarDetails details,
);

/// State of the action bar for the focused field, passed to a
/// [KeyboardBarBuilder].
///
/// Callbacks are `null` when the action is not available, so they can be
/// passed straight to a button's `onPressed` to disable it.
@immutable
class KeyboardBarDetails {
  /// Focus node of the field the bar is attached to.
  final FocusNode? focusNode;

  /// Whether the default bar would show the Previous / Next arrows.
  final bool showNavigation;

  /// Whether the default bar would show Done.
  final bool showDone;

  /// Done label, already resolved from the widget and the theme.
  final String doneText;

  /// Submit label, already resolved from the widget and the theme.
  final String submitText;

  /// Moves focus to the previous field. `null` on the first field.
  final VoidCallback? onPrevious;

  /// Moves focus to the next field. `null` on the last field.
  final VoidCallback? onNext;

  /// Dismisses the keyboard, like the default Done button.
  final VoidCallback onDone;

  /// Runs `KeyboardActions.onSubmit`. Only set on the last field, and only
  /// when `onSubmit` was provided.
  final VoidCallback? onSubmit;

  const KeyboardBarDetails({
    required this.focusNode,
    required this.showNavigation,
    required this.showDone,
    required this.doneText,
    required this.submitText,
    required this.onPrevious,
    required this.onNext,
    required this.onDone,
    required this.onSubmit,
  });

  bool get canGoPrevious => onPrevious != null;

  bool get canGoNext => onNext != null;

  /// Whether the focused field is the last one.
  bool get isLast => onNext == null;

  /// Whether the default bar would show Submit instead of Done.
  bool get showSubmit => onSubmit != null;
}

/// Floating bar above the keyboard: optional Prev/Next + Done/Submit/custom.
class KeyboardBar extends StatelessWidget {
  final KeyboardBarStyle style;
  final bool showNavigation;
  final bool canGoPrevious;
  final bool canGoNext;
  final bool showDone;
  final bool showSubmit;
  final String doneText;
  final String? submitText;
  final Widget? doneWidget;
  final List<KeyboardBarButtonBuilder>? trailingButtons;
  final KeyboardBarBuilder? builder;
  final FocusNode? focusNode;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final VoidCallback? onDone;
  final VoidCallback? onSubmit;

  const KeyboardBar({
    super.key,
    required this.style,
    this.showNavigation = false,
    this.canGoPrevious = false,
    this.canGoNext = false,
    this.showDone = true,
    this.showSubmit = false,
    this.doneText = 'Done',
    this.submitText,
    this.doneWidget,
    this.trailingButtons,
    this.builder,
    this.focusNode,
    this.onPrevious,
    this.onNext,
    this.onDone,
    this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: style.backgroundColor,
      elevation: style.elevation,
      borderRadius: style.borderRadius,
      child: SizedBox(
        height: style.height,
        child: Padding(
          padding: style.padding,
          child: builder != null ? _custom(context) : _row(),
        ),
      ),
    );
  }

  Widget _custom(BuildContext context) {
    final details = KeyboardBarDetails(
      focusNode: focusNode,
      showNavigation: showNavigation,
      showDone: showDone,
      doneText: doneText,
      submitText: submitText ?? 'Submit',
      onPrevious: canGoPrevious ? onPrevious : null,
      onNext: canGoNext ? onNext : null,
      onDone: onDone ?? () {},
      onSubmit: showSubmit ? onSubmit : null,
    );
    return IconTheme.merge(
      data: IconThemeData(color: style.foregroundColor),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: style.foregroundColor),
        child: builder!(context, details),
      ),
    );
  }

  Widget _row() {
    return Row(
      children: [
        if (showNavigation) ...[
          _navButton(
            label: 'Previous',
            enabled: canGoPrevious,
            onPressed: onPrevious,
            icon: style.previousIcon ??
                const Icon(Icons.keyboard_arrow_up_rounded),
          ),
          // Native iOS 26 spacing between the two chevrons.
          if (style.cupertinoButtons) const SizedBox(width: 8),
          _navButton(
            label: 'Next',
            enabled: canGoNext,
            onPressed: onNext,
            icon:
                style.nextIcon ?? const Icon(Icons.keyboard_arrow_down_rounded),
          ),
        ],
        const Spacer(),
        ..._trailing(),
      ],
    );
  }

  Widget _navButton({
    required String label,
    required bool enabled,
    required VoidCallback? onPressed,
    required Widget icon,
  }) {
    // IconTheme so custom icons pick up the enabled/disabled color without
    // having to hardcode it.
    final themed = IconTheme.merge(
      data: IconThemeData(
        color: enabled ? style.foregroundColor : style.disabledColor,
      ),
      child: icon,
    );
    if (style.cupertinoButtons) {
      return _CupertinoBarButton(
        label: label,
        onPressed: enabled ? onPressed : null,
        child: themed,
      );
    }
    return IconButton(
      tooltip: label,
      onPressed: enabled ? onPressed : null,
      icon: themed,
    );
  }

  List<Widget> _trailing() {
    if (trailingButtons != null &&
        trailingButtons!.isNotEmpty &&
        focusNode != null) {
      return [for (final b in trailingButtons!) b(focusNode!)];
    }

    return [
      if (showSubmit && submitText != null)
        _textButton(
          label: submitText!,
          onPressed: onSubmit,
          textStyle: style.submitTextStyle,
        ),
      if (showDone) doneWidget ?? _doneButton(),
    ];
  }

  Widget _textButton({
    required String label,
    required VoidCallback? onPressed,
    required TextStyle textStyle,
  }) {
    final text = Text(label, style: textStyle);
    if (style.cupertinoButtons) {
      return _CupertinoBarButton(
        label: label,
        onPressed: onPressed,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: text,
      );
    }
    return TextButton(onPressed: onPressed, child: text);
  }

  Widget _doneButton() {
    final icon = style.doneIcon;
    if (icon == null) {
      return _textButton(
        label: doneText,
        onPressed: onDone,
        textStyle: style.doneTextStyle,
      );
    }
    final themed = IconTheme.merge(
      data: IconThemeData(color: style.foregroundColor),
      child: icon,
    );
    if (style.cupertinoButtons) {
      return _CupertinoBarButton(
        label: doneText,
        onPressed: onDone,
        child: themed,
      );
    }
    return IconButton(tooltip: doneText, onPressed: onDone, icon: themed);
  }
}

/// iOS-style bar button: fades while pressed, no ripple and no tooltip.
class _CupertinoBarButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final EdgeInsetsGeometry? padding;
  final Widget child;

  const _CupertinoBarButton({
    required this.label,
    required this.onPressed,
    required this.child,
    this.padding,
  });

  @override
  State<_CupertinoBarButton> createState() => _CupertinoBarButtonState();
}

class _CupertinoBarButtonState extends State<_CupertinoBarButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    // Matches CupertinoButton: dim instantly on press, recover gently.
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => _setPressed(true) : null,
        onTapUp: enabled ? (_) => _setPressed(false) : null,
        onTapCancel: enabled ? () => _setPressed(false) : null,
        onTap: widget.onPressed,
        child: AnimatedOpacity(
          opacity: _pressed ? 0.4 : 1,
          duration: Duration(milliseconds: _pressed ? 0 : 180),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 46),
            child: Padding(
              padding: widget.padding ?? EdgeInsets.zero,
              child: Center(widthFactor: 1, child: widget.child),
            ),
          ),
        ),
      ),
    );
  }
}
