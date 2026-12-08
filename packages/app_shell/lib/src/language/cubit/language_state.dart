part of 'language_cubit.dart';

@immutable
class LanguageState {
  const LanguageState({
    required this.language,
    required this.chosen,
    this.restored = false,
  });

  final AppLanguage language;

  /// False until the user picked a language once: the router shows the
  /// language screen.
  final bool chosen;

  /// The stored choice was read.
  final bool restored;

  @override
  bool operator ==(Object other) =>
      other is LanguageState &&
      other.language == language &&
      other.chosen == chosen &&
      other.restored == restored;

  @override
  int get hashCode => Object.hash(language, chosen, restored);
}
