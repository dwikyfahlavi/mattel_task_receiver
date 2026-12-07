import 'package:app_shell/app_shell.dart';
import 'package:core/core.dart';
import 'package:feature_auth/feature_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:ui_kit/ui_kit.dart';

import 'pair_watch/view/scan_watch_screen.dart';

abstract final class MobilePaths {
  static const login = '/login';
  static const scan = '/scan';
}

/// Phone and tablet app (doc 3.1 / 3.3). Layout adapts by `shortestSide`.
Future<void> runMobileApp(AppEnvironment environment) => bootstrapApp(
  environment: environment,
  kind: AppKind.mobile,
  routes: mobileRoutes(),
);

ShellRoutes mobileRoutes() => ShellRoutes(
  signedOutLocation: MobilePaths.login,
  scanLocation: MobilePaths.scan,
  signedOutRoutes: [
    GoRoute(
      path: MobilePaths.login,
      builder: (context, _) => BlocBuilder<PatchGateCubit, PatchGateState>(
        buildWhen: (a, b) =>
            a.status.appVersion != b.status.appVersion ||
            a.status.buildNumber != b.status.buildNumber ||
            a.status.currentPatch != b.status.currentPatch,
        builder: (context, patch) => LoginScreen(
          repository: context.read<AuthRepository>(),
          year: context.read<AppClock>().jakartaNow().year,
          sessionEndMessage: sessionEndMessage(context),
          onSignedIn: context.read<SessionCubit>().signedIn,
          // Vendor Technician is not built yet (doc 14): no route, so the
          // button stays hidden even if the flag is switched on.
          // Change the language before signing in (D-30).
          languageSwitch: BlocBuilder<LanguageCubit, LanguageState>(
            buildWhen: (a, b) => a.language != b.language,
            builder: (context, s) => LanguageSwitchButton(
              current: s.language,
              onChanged: context.read<LanguageCubit>().choose,
            ),
          ),
          appVersion: patch.status.appVersion == null
              ? null
              : appVersionText(
                  AppLocalizations.of(context),
                  version: patch.status.appVersion,
                  buildNumber: patch.status.buildNumber,
                  patch: patch.status.currentPatch,
                ),
        ),
      ),
    ),
  ],
  signedInRoutes: [
    GoRoute(
      path: MobilePaths.scan,
      builder: (context, _) => ScanWatchScreen(onDone: () => context.pop()),
    ),
  ],
);
