import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Both languages must have the same copy (D-30). A key missing in English
/// would silently fall back; a placeholder missing would show `{name}`.
void main() {
  Map<String, dynamic> read(String file) =>
      jsonDecode(File('lib/l10n/$file').readAsStringSync())
          as Map<String, dynamic>;

  Set<String> messages(Map<String, dynamic> arb) =>
      arb.keys.where((k) => !k.startsWith('@')).toSet();

  Set<String> placeholders(String text) =>
      RegExp(r'\{(\w+)\}').allMatches(text).map((m) => m[1]!).toSet();

  final id = read('app_id.arb');
  final en = read('app_en.arb');

  test('English has exactly the Indonesian keys', () {
    expect(messages(en).difference(messages(id)), isEmpty, reason: 'extra');
    expect(messages(id).difference(messages(en)), isEmpty, reason: 'missing');
  });

  test('every message keeps its placeholders', () {
    for (final key in messages(id)) {
      expect(
        placeholders(en[key] as String),
        placeholders(id[key] as String),
        reason: key,
      );
    }
  });

  test('no message is empty', () {
    for (final key in messages(en)) {
      expect((en[key] as String).trim(), isNotEmpty, reason: key);
    }
  });
}
