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

    testWidgets('floats with a margin on every platform', (tester) async {
      final style = await resolve(tester, Brightness.light);
      expect(style.borderRadius, isNotNull);
      expect(style.keyboardGap, 8);
      expect(style.horizontalMargin, 8);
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
      expect(argb(dark.backgroundColor), 0xFF3A3A3C);
      expect(
        argb(dark.foregroundColor),
        argb(CupertinoColors.label.darkColor),
      );
      expect(
        argb(dark.submitTextStyle.color),
        argb(CupertinoColors.systemBlue.darkColor),
      );
    });

    testWidgets('shows chevrons and a checkmark Done', (tester) async {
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

      expect(find.byIcon(CupertinoIcons.chevron_up), findsOneWidget);
      expect(find.byIcon(CupertinoIcons.chevron_down), findsOneWidget);
      expect(find.byIcon(CupertinoIcons.checkmark), findsOneWidget);
      expect(find.text('Done'), findsNothing);
    });

    test('lerp keeps dynamic colors dynamic', () {
      final preset = KeyboardActionsThemeData.cupertino();
      final mid = preset.lerp(preset.copyWith(barHeight: 50), 0.5);
      expect(mid.foregroundColor, isA<CupertinoDynamicColor>());
      expect(mid.barColor, isA<CupertinoDynamicColor>());
    });
  });
}
