import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/testing.dart';
import 'package:ui_kit/ui_kit.dart';

void main() {
  void size(WidgetTester tester, Size s) {
    tester.view.physicalSize = s;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  for (final entry in TestScreens.all.entries) {
    final (screen, ff) = entry.value;

    testWidgets('language screen lays out on ${entry.key}', (tester) async {
      size(tester, screen);
      await tester.pumpWidget(
        testApp(
          LanguageSelectScreen(initial: AppLanguage.id, onConfirm: (_) {}),
          formFactor: ff,
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Pilih Bahasa'), findsOneWidget);
      expect(find.text('Bahasa Indonesia'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      expect(find.text('Lanjut'), findsOneWidget);
    });
  }

  testWidgets('picking English previews it, Continue confirms it', (
    tester,
  ) async {
    AppLanguage? confirmed;
    await tester.pumpWidget(
      testApp(
        LanguageSelectScreen(
          initial: AppLanguage.id,
          onConfirm: (l) => confirmed = l,
        ),
      ),
    );
    await tester.tap(find.text('English'));
    await tester.pump();
    // The screen itself switches before anything is saved.
    expect(find.text('Choose Language'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    expect(confirmed, isNull);

    await tester.tap(find.text('Continue'));
    expect(confirmed, AppLanguage.en);
  });

  testWidgets('the switch button opens the sheet and reports the pick', (
    tester,
  ) async {
    AppLanguage? changed;
    await tester.pumpWidget(
      testApp(
        Scaffold(
          body: Center(
            child: LanguageSwitchButton(
              current: AppLanguage.id,
              onChanged: (l) => changed = l,
            ),
          ),
        ),
      ),
    );
    expect(find.text('ID'), findsOneWidget);
    await tester.tap(find.byType(LanguageSwitchButton));
    await tester.pumpAndSettle();
    expect(find.text('Bahasa'), findsOneWidget);

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(changed, AppLanguage.en);
  });

  for (final s in [TestScreens.watchHdpi, TestScreens.watchXhdpi]) {
    testWidgets('the language sheet fits the watch at $s', (tester) async {
      size(tester, s);
      AppLanguage? changed;
      await tester.pumpWidget(
        testApp(
          Scaffold(
            body: Center(
              child: LanguageSwitchButton(
                current: AppLanguage.id,
                onChanged: (l) => changed = l,
              ),
            ),
          ),
          formFactor: FormFactor.watch,
        ),
      );
      await tester.tap(find.byType(LanguageSwitchButton));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('English'));
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      expect(changed, AppLanguage.en);
    });
  }

  testWidgets('picking the current language reports nothing', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      testApp(
        Scaffold(
          body: Center(
            child: LanguageSwitchButton(
              current: AppLanguage.id,
              onChanged: (_) => calls++,
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(LanguageSwitchButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bahasa Indonesia'));
    await tester.pumpAndSettle();
    expect(calls, 0);
  });

  testWidgets('screens render in English', (tester) async {
    await tester.pumpWidget(
      testApp(
        PatchRestartScreen(
          appVersion: '1.4.2',
          buildNumber: 57,
          currentPatch: 3,
          nextPatch: 4,
          canRestartItself: true,
          onRestart: () async {},
        ),
        locale: const Locale('en'),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Update Ready to Install'), findsOneWidget);
    expect(find.text('Restart Now'), findsOneWidget);
    expect(find.text('Current patch'), findsOneWidget);
  });
}
