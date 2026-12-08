import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

void main() {
  final id = lookupAppLocalizations(const Locale('id'));
  final en = lookupAppLocalizations(const Locale('en'));

  group('releaseVersionText', () {
    test('joins version and build number', () {
      // Arrange & Act
      final text = releaseVersionText('1.4.2', 57);

      // Assert
      expect(text, '1.4.2 (57)');
    });

    test('omits an unknown build number and returns null without version', () {
      // Arrange & Act & Assert
      expect(releaseVersionText('1.4.2', null), '1.4.2');
      expect(releaseVersionText(null, 57), isNull);
    });
  });

  group('appVersionText', () {
    test('adds the running Shorebird patch', () {
      // Arrange & Act
      final text = appVersionText(
        en,
        version: '1.4.2',
        buildNumber: 57,
        patch: 3,
      );

      // Assert
      expect(text, '1.4.2 (57) · Patch 3');
    });

    test('an unpatched release shows only the release', () {
      // Arrange & Act
      final text = appVersionText(
        id,
        version: '1.0.0',
        buildNumber: 1,
        patch: null,
      );

      // Assert
      expect(text, '1.0.0 (1)');
    });

    test('profile label is localized', () {
      // Arrange & Act & Assert
      expect(id.profileAppVersion('1.0.0 (1)'), 'Versi aplikasi 1.0.0 (1)');
      expect(en.profileAppVersion('1.0.0 (1)'), 'App version 1.0.0 (1)');
    });
  });
}
