import '../l10n/generated/app_localizations.dart';

/// Installed release as shown to users: `1.4.2 (57)`, or `1.4.2` when the
/// build number is unknown. Null when the version could not be read.
String? releaseVersionText(String? version, int? buildNumber) {
  if (version == null) return null;
  return buildNumber == null ? version : '$version ($buildNumber)';
}

/// Full running version: the release plus the Shorebird patch it runs, e.g.
/// `1.4.2 (57) · Patch 3`. A Shorebird patch keeps the release version, so
/// the patch number is what tells two devices on the same APK apart.
String appVersionText(
  AppLocalizations l10n, {
  required String? version,
  required int? buildNumber,
  required int? patch,
}) {
  final release = releaseVersionText(version, buildNumber) ?? l10n.patchUnknown;
  return patch == null ? release : l10n.versionWithPatch(release, patch);
}
