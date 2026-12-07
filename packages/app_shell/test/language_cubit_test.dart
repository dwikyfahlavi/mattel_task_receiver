import 'package:app_shell/app_shell.dart';
import 'package:core/core.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

/// Watch, phone and tablet choose the language the same way (D-30).
void main() {
  late AppDatabase db;
  late LanguageStore store;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    store = LanguageStore(KeyValueStore(db));
  });
  tearDown(() => db.close());

  LanguageCubit build({AppLanguage? device}) =>
      LanguageCubit(store: store, deviceLanguage: device);

  test('first start asks, preselecting the device language', () async {
    final cubit = build(device: AppLanguage.en);
    expect(cubit.state.restored, isFalse, reason: 'splash until read');
    await cubit.restore();
    expect(cubit.state.chosen, isFalse);
    expect(cubit.state.language, AppLanguage.en);
    await cubit.close();
  });

  test('an unsupported device language falls back to Indonesian', () async {
    final cubit = build();
    await cubit.restore();
    expect(cubit.state.language, AppLanguage.id);
    await cubit.close();
  });

  test('a choice is asked only once', () async {
    final first = build();
    await first.restore();
    await first.choose(AppLanguage.en);
    expect(first.state.chosen, isTrue);
    await first.close();

    final next = build(device: AppLanguage.id);
    await next.restore();
    expect(next.state.chosen, isTrue);
    expect(next.state.language, AppLanguage.en);
    await next.close();
  });

  test('the choice is kept after a logout wipe (shared watch)', () async {
    final cubit = build();
    await cubit.restore();
    await cubit.choose(AppLanguage.en);
    await db.wipeSessionData();
    await cubit.close();

    final again = build();
    await again.restore();
    expect(again.state.language, AppLanguage.en);
    expect(again.state.chosen, isTrue);
    await again.close();
  });
}
