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
            tooltip: 'Previous',
            enabled: canGoPrevious,
            onPressed: onPrevious,
            icon: style.previousIcon ??
                const Icon(Icons.keyboard_arrow_up_rounded),
          ),
          _navButton(
            tooltip: 'Next',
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
    required String tooltip,
    required bool enabled,
    required VoidCallback? onPressed,
    required Widget icon,
  }) {
    // IconTheme so custom icons pick up the enabled/disabled color without
    // having to hardcode it.
    return IconButton(
      tooltip: tooltip,
      onPressed: enabled ? onPressed : null,
      icon: IconTheme.merge(
        data: IconThemeData(
          color: enabled ? style.foregroundColor : style.disabledColor,
        ),
        child: icon,
      ),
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
        TextButton(
          onPressed: onSubmit,
          child: Text(submitText!, style: style.submitTextStyle),
        ),
      if (showDone) doneWidget ?? _doneButton(),
    ];
  }

  Widget _doneButton() {
    final icon = style.doneIcon;
    if (icon == null) {
      return TextButton(
        onPressed: onDone,
        child: Text(doneText, style: style.doneTextStyle),
      );
    }
    return IconButton(
      tooltip: doneText,
      onPressed: onDone,
      icon: IconTheme.merge(
        data: IconThemeData(color: style.foregroundColor),
        child: icon,
      ),
    );
  }
}
