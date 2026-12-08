import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/testing.dart';
import 'package:ui_kit/ui_kit.dart';

/// The color the label is actually painted with: the text style merged with
/// the button's default text style, as the renderer sees it.
Color paintedColor(WidgetTester tester, String label) {
  final element = tester.element(find.text(label));
  final text = tester.widget<Text>(find.text(label));
  return DefaultTextStyle.of(element).style.merge(text.style).color!;
}

void main() {
  for (final entry in {
    AppButtonVariant.primary: 'primary',
    AppButtonVariant.success: 'success',
    AppButtonVariant.danger: 'danger',
    AppButtonVariant.brand: 'brand',
  }.entries) {
    for (final enabled in [true, false]) {
      testWidgets(
        '${entry.value} button text is white (${enabled ? 'enabled' : 'disabled'})',
        (tester) async {
          await tester.pumpWidget(
            testApp(
              Scaffold(
                body: AppButton(
                  label: 'Lanjut',
                  variant: entry.key,
                  onPressed: enabled ? () {} : null,
                ),
              ),
            ),
          );
          expect(paintedColor(tester, 'Lanjut'), Colors.white);
        },
      );
    }
  }

  testWidgets('neutral buttons keep dark text on their light background', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(
        Scaffold(
          body: AppButton(
            label: 'Batal',
            variant: AppButtonVariant.secondary,
            onPressed: () {},
          ),
        ),
      ),
    );
    expect(paintedColor(tester, 'Batal'), isNot(Colors.white));
  });
}
