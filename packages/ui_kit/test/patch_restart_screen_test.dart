import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/testing.dart';
import 'package:ui_kit/ui_kit.dart';

void main() {
  Future<void> pump(
    WidgetTester tester,
    Size size,
    FormFactor ff, {
    bool canRestart = true,
    int? currentPatch = 3,
    Future<void> Function()? onRestart,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      testApp(
        PatchRestartScreen(
          appVersion: '1.4.2',
          buildNumber: 57,
          currentPatch: currentPatch,
          nextPatch: 4,
          canRestartItself: canRestart,
          onRestart: onRestart ?? () async {},
        ),
        formFactor: ff,
      ),
    );
  }

  for (final entry in TestScreens.all.entries) {
    final (size, ff) = entry.value;

    testWidgets(
      'shows version, patches and the restart button on ${entry.key}',
      (tester) async {
        await pump(tester, size, ff);
        expect(tester.takeException(), isNull);
        expect(find.text('Pembaruan Siap Dipasang'), findsOneWidget);
        expect(find.text('1.4.2 (57)'), findsOneWidget);
        expect(find.text('Patch saat ini'), findsOneWidget);
        expect(find.text('3'), findsOneWidget);
        expect(find.text('Patch baru'), findsOneWidget);
        expect(find.text('4'), findsOneWidget);
        expect(find.text('Mulai Ulang Sekarang'), findsOneWidget);
      },
    );

    testWidgets('without restart support asks to reopen on ${entry.key}', (
      tester,
    ) async {
      await pump(tester, size, ff, canRestart: false, currentPatch: null);
      expect(tester.takeException(), isNull);
      expect(find.text('Tanpa patch'), findsOneWidget);
      expect(find.text('Mulai Ulang Sekarang'), findsNothing);
      expect(
        find.text('Tutup aplikasi lalu buka kembali untuk memasang pembaruan.'),
        findsOneWidget,
      );
    });
  }

  testWidgets('the restart button calls onRestart once', (tester) async {
    var calls = 0;
    await pump(
      tester,
      TestScreens.phone,
      FormFactor.phone,
      onRestart: () async => calls++,
    );
    await tester.tap(find.text('Mulai Ulang Sekarang'));
    await tester.pump();
    expect(calls, 1);
    // A second tap while restarting does nothing.
    await tester.tap(find.byType(AppButton));
    await tester.pump();
    expect(calls, 1);
    expect(
      find.text(
        'Aplikasi tidak dapat dimulai ulang. Tutup aplikasi lalu buka kembali.',
      ),
      findsNothing,
      reason: 'the process is normally killed within the grace period',
    );
    await tester.pump(const Duration(seconds: 3));
    // Still alive after the call: the restart did not happen.
    expect(
      find.text(
        'Aplikasi tidak dapat dimulai ulang. Tutup aplikasi lalu buka kembali.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('back does not leave the screen', (tester) async {
    await pump(tester, TestScreens.phone, FormFactor.phone);
    final scope = find.byWidgetPredicate((w) => w is PopScope && !w.canPop);
    expect(scope, findsOneWidget);
  });
}
