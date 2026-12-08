import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../l10n/generated/app_localizations.dart';
import '../layout/device_profile.dart';
import 'app_button.dart';
import 'form_widgets.dart';

/// The language's own name (`Bahasa Indonesia`, `English`), so a user who
/// cannot read the current language still finds theirs.
String languageName(AppLocalizations l10n, AppLanguage language) =>
    switch (language) {
      AppLanguage.id => l10n.languageNameId,
      AppLanguage.en => l10n.languageNameEn,
    };

/// One-time language choice after the splash (D-30). Tapping an option
/// previews the screen in that language; [onConfirm] saves it.
class LanguageSelectScreen extends StatefulWidget {
  const LanguageSelectScreen({
    required this.initial,
    required this.onConfirm,
    super.key,
  });

  /// Preselected option (the device language when supported).
  final AppLanguage initial;
  final ValueChanged<AppLanguage> onConfirm;

  @override
  State<LanguageSelectScreen> createState() => _LanguageSelectScreenState();
}

class _LanguageSelectScreenState extends State<LanguageSelectScreen> {
  late AppLanguage _selected = widget.initial;

  @override
  Widget build(BuildContext context) => Localizations.override(
    context: context,
    locale: Locale(_selected.code),
    child: Builder(
      builder: (context) {
        final l10n = AppLocalizations.of(context);
        final c = AppColors.of(context);
        final theme = Theme.of(context).textTheme;
        final watch = context.isWatch;
        final header = [
          if (!watch) ...[
            const AppLogoHeader(centered: true),
            const SizedBox(height: 28),
          ],
          Text(
            l10n.languageTitle,
            style: watch ? theme.titleLarge : theme.headlineSmall,
            textAlign: TextAlign.center,
          ),
          SizedBox(height: watch ? 4 : 6),
          Text(
            l10n.languageSubtitle,
            style: theme.bodyMedium?.copyWith(color: c.textMuted),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: watch ? 10 : 20),
          LanguageOptionList(
            selected: _selected,
            onSelected: (l) => setState(() => _selected = l),
          ),
        ];
        final action = AppButton(
          label: l10n.actionContinue,
          onPressed: () => widget.onConfirm(_selected),
        );
        return PopScope(
          canPop: false,
          child: Scaffold(
            body: SafeArea(
              child: watch
                  // Watch: options scroll, Lanjut stays pinned (A.3).
                  ? Column(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: header,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                          child: action,
                        ),
                      ],
                    )
                  : Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: MaxWidth(
                          maxWidth: 440,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ...header,
                              const SizedBox(height: 20),
                              action,
                            ],
                          ),
                        ),
                      ),
                    ),
            ),
          ),
        );
      },
    ),
  );
}

/// The two languages as selectable rows.
class LanguageOptionList extends StatelessWidget {
  const LanguageOptionList({
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final AppLanguage selected;
  final ValueChanged<AppLanguage> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = AppColors.of(context);
    return Column(
      children: [
        for (final language in AppLanguage.values) ...[
          if (language != AppLanguage.values.first) const SizedBox(height: 8),
          Semantics(
            selected: language == selected,
            child: Material(
              color: language == selected ? c.infoSurface : c.surface,
              shape: RoundedRectangleBorder(
                side: BorderSide(
                  color: language == selected ? c.primary : c.border,
                ),
                borderRadius: BorderRadius.circular(AppShape.cardRadius),
              ),
              child: ListTile(
                minTileHeight: context.isWatch ? AppShape.watchMinTarget : 56,
                title: Text(languageName(l10n, language)),
                trailing: language == selected
                    ? Icon(LucideIcons.circleCheck, color: c.primary)
                    : null,
                onTap: () => onSelected(language),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Bottom sheet (dialog width on tablets) to change the language. Returns
/// the picked language, or null when dismissed.
Future<AppLanguage?> showLanguageSheet(
  BuildContext context, {
  required AppLanguage current,
}) => showModalBottomSheet<AppLanguage>(
  context: context,
  showDragHandle: !context.isWatch,
  isScrollControlled: true,
  constraints: const BoxConstraints(maxWidth: AppShape.tabletDialogMaxWidth),
  builder: (sheetContext) {
    final l10n = AppLocalizations.of(sheetContext);
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16, sheetContext.isWatch ? 12 : 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.languageSetting,
              style: Theme.of(sheetContext).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            LanguageOptionList(
              selected: current,
              onSelected: (l) => Navigator.of(sheetContext).pop(l),
            ),
          ],
        ),
      ),
    );
  },
);

/// Compact "ID / EN" button for the sign-in screen: changes the language
/// before login (D-30).
class LanguageSwitchButton extends StatelessWidget {
  const LanguageSwitchButton({
    required this.current,
    required this.onChanged,
    super.key,
  });

  final AppLanguage current;
  final ValueChanged<AppLanguage> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = AppColors.of(context);
    return Semantics(
      button: true,
      label: '${l10n.languageSetting}: ${languageName(l10n, current)}',
      excludeSemantics: true,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.text,
          side: BorderSide(color: c.border),
          minimumSize: Size(48, context.isWatch ? 48 : 40),
          padding: const EdgeInsets.symmetric(horizontal: 12),
        ),
        icon: const Icon(LucideIcons.languages, size: 18),
        label: Text(current.code.toUpperCase()),
        onPressed: () async {
          final picked = await showLanguageSheet(context, current: current);
          if (picked != null && picked != current) onChanged(picked);
        },
      ),
    );
  }
}
