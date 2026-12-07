import 'package:clock/clock.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../helpers.dart';

void main() {
  test('parses codes and locale tags, rejects the rest', () {
    expect(AppLanguage.tryParse('id'), AppLanguage.id);
    expect(AppLanguage.tryParse('EN'), AppLanguage.en);
    expect(AppLanguage.tryParse('en_US'), AppLanguage.en);
    expect(AppLanguage.tryParse('en-GB'), AppLanguage.en);
    expect(AppLanguage.tryParse('fr'), isNull);
    expect(AppLanguage.tryParse('indonesia'), isNull);
    expect(AppLanguage.tryParse(''), isNull);
    expect(AppLanguage.tryParse(null), isNull);
  });

  group('LanguageStore', () {
    late AppDatabase db;
    late LanguageStore store;

    setUp(() {
      db = memoryDatabase();
      store = LanguageStore(KeyValueStore(db));
    });
    tearDown(() => db.close());

    test('nothing stored means the user has not chosen', () async {
      expect(await store.read(), isNull);
    });

    test('the choice survives the logout wipe (device setting)', () async {
      await store.write(AppLanguage.en);
      await db.wipeSessionData();
      expect(await store.read(), AppLanguage.en);
    });
  });

  group('dates follow the language, always in Jakarta time', () {
    setUpAll(() async {
      for (final l in JakartaTime.locales) {
        await initializeDateFormatting(l);
      }
    });
    tearDown(() => JakartaTime.useLocale(AppLanguage.id.intlLocale));

    // 02:16 UTC is 09:16 in Jakarta.
    final instant = DateTime.utc(2026, 10, 26, 2, 16);
    final clock = SystemAppClock(Clock.fixed(instant));

    test('Indonesian', () {
      JakartaTime.useLocale(AppLanguage.id.intlLocale);
      expect(clock.formatDateTime(instant), 'Sen, 26 Okt 2026 | 09:16');
    });

    test('English', () {
      JakartaTime.useLocale(AppLanguage.en.intlLocale);
      expect(clock.formatDateTime(instant), 'Mon, 26 Oct 2026 | 09:16');
      expect(clock.formatDate(instant), '26 Oct 2026');
    });

    test('an unknown locale is ignored', () {
      JakartaTime.useLocale('fr_FR');
      expect(JakartaTime.locale, 'id_ID');
    });
  });
}
