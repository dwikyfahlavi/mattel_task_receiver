import 'package:core/core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'language_state.dart';

/// App language (D-30). App-scoped: the whole UI follows it.
///
/// Watch, phone and tablet work the same way: the user picks it once after
/// the splash, and can change it on the sign-in screen and in Profil. The
/// choice is stored on the device and survives logout, so a shared watch
/// keeps the language of the plant, not of the last technician. Nothing is
/// sent to the backend.
class LanguageCubit extends Cubit<LanguageState> {
  LanguageCubit({required LanguageStore store, AppLanguage? deviceLanguage})
    : _store = store,
      super(
        LanguageState(
          language: deviceLanguage ?? AppLanguage.fallback,
          chosen: false,
        ),
      );

  final LanguageStore _store;

  /// Loads the stored choice. Until then the router shows the splash.
  Future<void> restore() async {
    final stored = await _store.read();
    if (isClosed) return;
    emit(
      LanguageState(
        language: stored ?? state.language,
        chosen: stored != null,
        restored: true,
      ),
    );
  }

  /// The user picked [language] (first-run screen, sign-in, Profil).
  Future<void> choose(AppLanguage language) async {
    await _store.write(language);
    if (isClosed) return;
    emit(LanguageState(language: language, chosen: true, restored: true));
  }
}
