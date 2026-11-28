import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keyboard_actions/keyboard_actions.dart';
// KeyboardBar and KeyboardBarStyle are internal: reach for them directly.
import 'package:keyboard_actions/src/bar/keyboard_bar.dart';
import 'package:keyboard_actions/src/bar/keyboard_bar_style.dart';

import 'helpers.dart';

const _rounded = BorderRadius.all(Radius.circular(20));

void main() {
  Rect barRect(WidgetTester tester) =>
      tester.getRect(find.byType(KeyboardBar).first);

  Future<FocusNode> showBar(
    WidgetTester tester,
    KeyboardActionsThemeData theme, {
    PreferredSizeWidget? footer,
  }) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await pumpKeyboardApp(
      tester,
      child: KeyboardActions.done(
        theme: theme,
        child: footer == null
            ? TextField(focusNode: focus)
            : KeyboardField(footer: footer, child: TextField(focusNode: focus)),
      ),
    );
    focus.requestFocus();
    await tester.pumpAndSettle();
    return focus;
  }

  group('horizontalMargin', () {
    testWidgets('insets a floating bar from both edges', (tester) async {
      await showBar(
        tester,
        const KeyboardActionsThemeData(
          borderRadius: _rounded,
          horizontalMargin: 12,
        ),
      );

      final screenWidth =
          tester.view.physicalSize.width / tester.view.devicePixelRatio;
      final rect = barRect(tester);
      expect(rect.left, 12);
      expect(rect.right, screenWidth - 12);
    });

    testWidgets('is ignored by a flush bar', (tester) async {
      await showBar(
        tester,
        const KeyboardActionsThemeData(horizontalMargin: 12),
      );
      expect(barRect(tester).left, 0);
    });

    testWidgets('is ignored when integratedBar is true', (tester) async {
      await showBar(
        tester,
        const KeyboardActionsThemeData(
          integratedBar: true,
          borderRadius: _rounded,
          horizontalMargin: 12,
        ),
      );
      expect(barRect(tester).left, 0);
    });

    testWidgets('does not inset custom footers', (tester) async {
      const footerKey = Key('footer');
      await showBar(
        tester,
        const KeyboardActionsThemeData(
          borderRadius: _rounded,
          horizontalMargin: 12,
        ),
        footer: const PreferredSize(
          preferredSize: Size.fromHeight(120),
          child: SizedBox(
            key: footerKey,
            width: double.infinity,
            height: 120,
          ),
        ),
      );

      expect(barRect(tester).left, 12);
      expect(tester.getRect(find.byKey(footerKey)).left, 0);
    });
  });

  testWidgets('bar is gone as soon as the keyboard finishes closing',
      (tester) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await pumpKeyboardApp(
      tester,
      child: KeyboardActions.done(child: TextField(focusNode: focus)),
    );

    focus.requestFocus();
    await tester.pumpAndSettle();
    tester.view.viewInsets = FakeViewPadding(
      bottom: 300 * tester.view.devicePixelRatio,
    );
    addTearDown(tester.view.resetViewInsets);
    await tester.pump();
    expect(find.byType(KeyboardBar), findsOneWidget);

    final screenHeight = tester.view.physicalSize.height /
        tester.view.devicePixelRatio;
    final openBottom = tester.getRect(find.byType(KeyboardBar)).bottom;
    expect(openBottom, moreOrLessEquals(screenHeight - 300));

    await tester.tap(find.text('Done'));
    await tester.pump();
    // Still riding the keyboard down while it animates out.
    expect(find.byType(KeyboardBar), findsOneWidget);

    // Halfway down, the bar has slid past the keyboard top so it leaves the
    // screen together with the keyboard.
    tester.view.viewInsets = FakeViewPadding(
      bottom: 150 * tester.view.devicePixelRatio,
    );
    await tester.pump();
    final barHeight = tester.getSize(find.byType(KeyboardBar)).height;
    expect(
      tester.getRect(find.byType(KeyboardBar)).bottom,
      moreOrLessEquals(screenHeight - 150 + barHeight / 2),
    );

    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pump();
    // Well before the focus-gap debounce would tear the overlay down.
    expect(find.byType(KeyboardBar), findsNothing);

    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('doneIcon replaces the Done label and still dismisses',
      (tester) async {
    final focus = await showBar(
      tester,
      const KeyboardActionsThemeData(doneIcon: Icon(Icons.check)),
    );

    expect(find.text('Done'), findsNothing);
    expect(find.byTooltip('Done'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.check));
    await tester.pumpAndSettle();
    expect(focus.hasFocus, isFalse);
  });

  group('barBuilder', () {
    testWidgets('replaces the content and drives navigation', (tester) async {
      final a = FocusNode();
      final b = FocusNode();
      addTearDown(() {
        a.dispose();
        b.dispose();
      });
      KeyboardBarDetails? last;

      await pumpKeyboardApp(
        tester,
        child: KeyboardActions(
          dismissOnTapOutside: false,
          theme: KeyboardActionsThemeData(
            barBuilder: (context, bar) {
              last = bar;
              return Row(
                children: [
                  TextButton(onPressed: bar.onNext, child: const Text('Down')),
                  TextButton(onPressed: bar.onDone, child: const Text('Ok')),
                ],
              );
            },
          ),
          child: Column(
            children: [
              TextField(focusNode: a),
              KeyboardField(
                toolbarButtons: [(_) => const Text('Ignored')],
                child: TextField(focusNode: b),
              ),
            ],
          ),
        ),
      );

      a.requestFocus();
      await tester.pumpAndSettle();

      expect(find.text('Done'), findsNothing);
      expect(last!.focusNode, a);
      expect(last!.canGoPrevious, isFalse);
      expect(last!.canGoNext, isTrue);
      expect(last!.showNavigation, isTrue);

      await tester.tap(find.text('Down'));
      await tester.pumpAndSettle();

      expect(b.hasFocus, isTrue);
      expect(last!.isLast, isTrue);
      expect(last!.canGoPrevious, isTrue);
      expect(last!.showSubmit, isFalse);
      expect(find.text('Ignored'), findsNothing);

      await tester.tap(find.text('Ok'));
      await tester.pumpAndSettle();
      expect(b.hasFocus, isFalse);
    });

    testWidgets('exposes Submit on the last field', (tester) async {
      final a = FocusNode();
      final b = FocusNode();
      addTearDown(() {
        a.dispose();
        b.dispose();
      });
      var submitted = false;
      KeyboardBarDetails? last;

      await pumpKeyboardApp(
        tester,
        child: KeyboardActions(
          dismissOnTapOutside: false,
          submitText: 'Send',
          onSubmit: () => submitted = true,
          theme: KeyboardActionsThemeData(
            barBuilder: (context, bar) {
              last = bar;
              return const SizedBox.expand();
            },
          ),
          child: Column(
            children: [
              TextField(focusNode: a),
              TextField(focusNode: b),
            ],
          ),
        ),
      );

      a.requestFocus();
      await tester.pumpAndSettle();
      expect(last!.onSubmit, isNull);

      b.requestFocus();
      await tester.pumpAndSettle();
      expect(last!.submitText, 'Send');
      last!.onSubmit!();
      expect(submitted, isTrue);
    });
  });

  group('cupertino preset', () {
    Future<KeyboardBarStyle> resolve(
      WidgetTester tester,
      Brightness brightness,
    ) async {
      late KeyboardBarStyle resolved;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: Builder(
            builder: (context) {
              resolved = KeyboardBarStyle.resolve(
                context,
                theme: KeyboardActionsThemeData.cupertino(),
              );
              return const SizedBox();
            },
          ),
        ),
      );
      // MaterialApp animates theme changes; read the settled theme.
      await tester.pumpAndSettle();
      return resolved;
    }

    testWidgets('matches the native iOS 26 metrics', (tester) async {
      final style = await resolve(tester, Brightness.light);
      expect(style.height, 48);
      expect(style.borderRadius, BorderRadius.circular(24));
      expect(style.keyboardGap, 10);
      expect(style.horizontalMargin, 20);
      expect(style.cupertinoButtons, isTrue);
    });

    testWidgets('resolves light and dark colors', (tester) async {
      // A resolved CupertinoDynamicColor paints its active variant, so compare
      // the painted value rather than the object.
      int argb(Color? color) => color!.toARGB32();

      final light = await resolve(tester, Brightness.light);
      expect(argb(light.backgroundColor), 0xFFFFFFFF);
      expect(
        argb(light.foregroundColor),
        argb(CupertinoColors.label.color),
      );

      final dark = await resolve(tester, Brightness.dark);
      expect(argb(dark.backgroundColor), 0xFF636366);
      expect(
        argb(dark.foregroundColor),
        argb(CupertinoColors.label.darkColor),
      );
      expect(
        argb(dark.submitTextStyle.color),
        argb(CupertinoColors.systemBlue.darkColor),
      );
    });

    Future<(FocusNode, FocusNode)> pumpPreset(WidgetTester tester) async {
      final a = FocusNode();
      final b = FocusNode();
      addTearDown(() {
        a.dispose();
        b.dispose();
      });

      await pumpKeyboardApp(
        tester,
        child: KeyboardActions(
          dismissOnTapOutside: false,
          theme: KeyboardActionsThemeData.cupertino(),
          child: Column(
            children: [
              TextField(focusNode: a),
              TextField(focusNode: b),
            ],
          ),
        ),
      );

      a.requestFocus();
      await tester.pumpAndSettle();
      return (a, b);
    }

    testWidgets('shows chevrons and a plain checkmark Done', (tester) async {
      await pumpPreset(tester);

      expect(find.byIcon(CupertinoIcons.chevron_up), findsOneWidget);
      expect(find.byIcon(CupertinoIcons.chevron_down), findsOneWidget);
      expect(find.byIcon(CupertinoIcons.checkmark_alt), findsOneWidget);
      expect(find.text('Done'), findsNothing);
    });

    testWidgets('uses iOS buttons: no ripple, no tooltips', (tester) async {
      final (a, b) = await pumpPreset(tester);
      final bar = find.byType(KeyboardBar);

      expect(
        find.descendant(of: bar, matching: find.byType(InkWell)),
        findsNothing,
      );
      expect(
        find.descendant(of: bar, matching: find.byType(Tooltip)),
        findsNothing,
      );
      expect(find.bySemanticsLabel('Next'), findsOneWidget);
      expect(find.bySemanticsLabel('Done'), findsOneWidget);

      await tester.tap(find.byIcon(CupertinoIcons.chevron_down));
      await tester.pumpAndSettle();
      expect(b.hasFocus, isTrue);

      await tester.tap(find.byIcon(CupertinoIcons.checkmark_alt));
      await tester.pumpAndSettle();
      expect(b.hasFocus, isFalse);
      expect(a.hasFocus, isFalse);
    });

    testWidgets('pressed buttons fade instead of rippling', (tester) async {
      await pumpPreset(tester);

      double opacity() => tester
          .widget<AnimatedOpacity>(
            find
                .ancestor(
                  of: find.byIcon(CupertinoIcons.checkmark_alt),
                  matching: find.byType(AnimatedOpacity),
                )
                .first,
          )
          .opacity;

      final gesture = await tester.startGesture(
        tester.getCenter(find.byIcon(CupertinoIcons.checkmark_alt)),
      );
      await tester.pump();
      expect(opacity(), lessThan(1));

      await gesture.cancel();
      await tester.pumpAndSettle();
      expect(opacity(), 1);
    });

    test('lerp keeps dynamic colors dynamic', () {
      final preset = KeyboardActionsThemeData.cupertino();
      final mid = preset.lerp(preset.copyWith(barHeight: 50), 0.5);
      expect(mid.foregroundColor, isA<CupertinoDynamicColor>());
      expect(mid.barColor, isA<CupertinoDynamicColor>());
    });
  });
}
