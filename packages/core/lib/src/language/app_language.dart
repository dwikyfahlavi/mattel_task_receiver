import '../db/key_value_store.dart';
import '../logging/app_logger.dart';

/// UI language (D-30). Indonesian is the default and the template of the
/// copy; English is the second language.
enum AppLanguage {
  id('id', 'id_ID'),
  en('en', 'en_US');

  const AppLanguage(this.code, this.intlLocale);

  /// Wire and Flutter locale code (`id`, `en`).
  final String code;

  /// `intl` locale used for dates (`id_ID`, `en_US`).
  final String intlLocale;

  static const fallback = AppLanguage.id;

  /// Null for anything that is not a supported language.
  static AppLanguage? tryParse(String? raw) {
    final code = raw?.trim().toLowerCase();
    if (code == null || code.isEmpty) return null;
    for (final l in values) {
      // Accept `en`, `en_US`, `en-GB`.
      if (code == l.code ||
          code.startsWith('${l.code}_') ||
          code.startsWith('${l.code}-')) {
        return l;
      }
    }
    return null;
  }
}

/// Persists the chosen language on the device. The key is outside the
/// `session.` namespace, so a logout or shift-end wipe keeps it (the choice
/// belongs to the device, D-30).
class LanguageStore {
  LanguageStore(this._kv);

  final KeyValueStore _kv;

  static const key = 'language.code';

  /// Null when the user has not chosen yet.
  Future<AppLanguage?> read() async {
    try {
      return AppLanguage.tryParse(await _kv.read(key));
    } on Object catch (e) {
      AppLogger.warn('Language could not be read', error: e);
      return null;
    }
  }

  Future<void> write(AppLanguage language) async {
    try {
      await _kv.write(key, language.code);
    } on Object catch (e) {
      AppLogger.warn('Language could not be saved', error: e);
    }
  }
}
