import 'dart:async';

import 'package:core/core.dart';
import 'package:feature_auth/feature_auth.dart';
import 'package:feature_availability/feature_availability.dart';
import 'package:feature_task/feature_task.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:ui_kit/ui_kit.dart';

import '../gate/cubit/app_gate_cubit.dart';
import '../gate/cubit/patch_gate_cubit.dart';
import '../language/cubit/language_cubit.dart';
import '../routing/shell_paths.dart';
import '../routing/shell_routes.dart';
import '../view/splash_screen.dart';
import '../view/task_overlay.dart';

/// Root widget of both apps: app-scoped blocs, router guard, lifecycle
/// hooks (resume, connectivity) and the task overlay.
class ShellApp extends StatefulWidget {
  const ShellApp({
    required this.routes,
    required this.formFactor,
    this.getIt,
    super.key,
  });

  final ShellRoutes routes;

  /// Fixed for the watch; null means adaptive phone/tablet.
  final FormFactor? formFactor;
  final GetIt? getIt;

  @override
  State<ShellApp> createState() => _ShellAppState();
}

class _ShellAppState extends State<ShellApp> {
  late final GetIt _g = widget.getIt ?? GetIt.instance;
  late final AppConfig _config = _g<AppConfig>();
  late final SessionCubit _session = _g<SessionCubit>();
  late final TaskSessionBloc _tasks = _g<TaskSessionBloc>();
  late final AvailabilityBloc _availability = AvailabilityBloc(
    repository: _g<AvailabilityRepository>(),
    readiness: _g<ReadinessService>(),
    tasks: _tasks,
    connectivity: _g<ConnectivityService>(),
    clock: _g<AppClock>(),
    realtime: _g<RealtimeService>(),
  );
  late final RealtimeService _realtime = _g<RealtimeService>();
  late final ForegroundKeepAlive _keepAlive = _g<ForegroundKeepAlive>();
  late final ShiftEndCubit _shift = ShiftEndCubit(
    session: _session,
    tasks: _tasks,
    availability: _availability,
    clock: _g<AppClock>(),
    patches: _g<PatchUpdater>(),
    config: _config,
    // Shift end is a version-check point (doc 13.1).
    onShiftEnd: () => unawaited(_gate.check()),
  );
  late final AppGateCubit _gate = AppGateCubit(_g<VersionGate>());
  late final PatchGateCubit _patch = PatchGateCubit(
    updater: _g<PatchUpdater>(),
    taskActiveChanges: _tasks.stream.map(_isTaskActive).distinct(),
    taskActive: _isTaskActive(_tasks.state),
  );
  late final LanguageCubit _language = LanguageCubit(
    store: _g<LanguageStore>(),
    deviceLanguage: AppLanguage.tryParse(
      WidgetsBinding.instance.platformDispatcher.locale.languageCode,
    ),
  );
  final _navigatorKey = GlobalKey<NavigatorState>();
  late final _RouterRefresh _refresh = _RouterRefresh([
    _gate.stream,
    _session.stream,
    // Only when blocking changes, so a download step does not rerun routing.
    _patch.stream.map((s) => s.blocks).distinct(),
    // A force update waits for the job to end (D-29).
    _tasks.stream.map(_isTaskActive).distinct(),
    _language.stream.map((s) => (s.restored, s.chosen)).distinct(),
  ]);
  late final GoRouter _router = _buildRouter();
  late final AppLifecycleListener _lifecycle;
  final _subs = <StreamSubscription<Object?>>[];

  @override
  void initState() {
    super.initState();
    final connectivity = _g<ConnectivityService>();
    unawaited(connectivity.start());
    unawaited(
      _g<TaskNotifications>().initialize(
        onTap: (response) {
          final id = TaskNotifications.taskIdFromPayload(response.payload);
          if (id != null) _tasks.add(TaskNotificationTapped(id));
        },
      ),
    );

    _subs
      ..add(_session.stream.listen(_onSession))
      ..add(_language.stream.listen((s) => _applyLanguage(s.language)))
      ..add(
        connectivity.onlineChanges.listen((online) {
          if (online) _onRegainedAttention(fromConnectivity: true);
        }),
      )
      ..add(
        _g<SystemAppClock>().offsetChanges.listen((offset) {
          unawaited(
            _g<KeyValueStore>().write(
              clockOffsetKey,
              '${offset.inMilliseconds}',
            ),
          );
        }),
      );

    _lifecycle = AppLifecycleListener(
      onResume: () => _onRegainedAttention(fromConnectivity: false),
    );

    unawaited(_gate.check());
    unawaited(_restore());
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => unawaited(_afterFirstFrame()),
    );
  }

  Future<void> _restore() async {
    final kv = _g<KeyValueStore>();
    final offset = int.tryParse(await kv.read(clockOffsetKey) ?? '');
    if (offset != null) {
      _g<SystemAppClock>().seedOffset(Duration(milliseconds: offset));
    }
    await _language.restore();
    _applyLanguage(_language.state.language);
    await _session.restore();
  }

  /// What the widget tree cannot localize by itself: date names, the task
  /// alert and the keep-alive notification.
  void _applyLanguage(AppLanguage language) {
    JakartaTime.useLocale(language.intlLocale);
    final l10n = lookupAppLocalizations(Locale(language.code));
    _g<TaskNotifications>().copy = TaskAlertCopy(
      title: l10n.taskNewTitle,
      respondWithin: l10n.taskRespondWithin,
    );
    unawaited(
      _keepAlive.updateText(
        title: l10n.keepAliveTitle,
        body: l10n.keepAliveBody,
      ),
    );
  }

  /// Work that must not delay the first frame (doc 18).
  Future<void> _afterFirstFrame() async {
    // Version and running patch for Profile, on every build.
    unawaited(_patch.loadVersion());
    final settings = _g<RemoteSettings>();
    if (settings is LayeredRemoteSettings) await settings.initialize();
    await settings.fetch();
    if (!_tasks.state.isAssigned) await settings.applyPending();
    // Background download, then the blocking restart screen (D-29).
    _patch.start();
  }

  /// Profil > Bahasa.
  Future<void> _pickLanguage(BuildContext context) async {
    final picked = await showLanguageSheet(
      context,
      current: _language.state.language,
    );
    if (picked != null && picked != _language.state.language) {
      await _language.choose(picked);
    }
  }

  /// A job the restart screen must not interrupt (doc 13.2).
  static bool _isTaskActive(TaskSessionState s) =>
      s.isAssigned || s.isInProgress;

  /// The socket and its keep-alive service while signed in (DECISIONS D-28).
  ///
  /// The backend has no push, so the socket is the only way a job arrives and
  /// must stay up with the screen off. Battery: the service holds no wake lock
  /// and shows one quiet notification; the socket sends no traffic of its own
  /// (heartbeats are the server's), does not retry without a network, and
  /// spreads its retries (see `SocketIoRealtimeService`).
  Future<void> _startDelivery() async {
    _realtime.start(RealtimeMode.paired);
    final l10n = lookupAppLocalizations(Locale(_language.state.language.code));
    await _keepAlive.start(
      title: l10n.keepAliveTitle,
      body: l10n.keepAliveBody,
    );
  }

  Future<void> _stopDelivery() async {
    // The watch QR screen runs its own unpaired socket; leave it alone.
    if (_realtime.mode == RealtimeMode.paired) await _realtime.stop();
    await _keepAlive.stop();
  }

  void _onSession(SessionState s) {
    switch (s) {
      case SessionAuthenticated():
        _tasks.add(const TaskSessionStarted());
        _availability.add(const AvailabilityStarted());
        _g<OutboxService>().start();
        unawaited(_startDelivery());
        _shift.evaluate();
      case SessionUnauthenticated():
        unawaited(_stopDelivery());
        _tasks.add(const TaskSessionStopped());
        _availability.add(const AvailabilityReset());
        _shift.evaluate();
      case SessionUnknown():
        break;
    }
  }

  /// Resume and reconnect: recover missed state, re-run the shift-end and
  /// version checks (doc 4.3, 9.2, 13.1).
  void _onRegainedAttention({required bool fromConnectivity}) {
    // A dropped socket is retried now instead of after the backoff.
    _realtime.reconnectNow();
    if (_session.state is SessionAuthenticated) {
      _tasks.add(const TaskReconcileRequested());
      _availability.add(const AvailabilityRefreshed());
      unawaited(_g<OutboxService>().flush());
      // Readiness on every resume (doc 12), e.g. notifications turned off
      // in Settings while Available.
      if (!fromConnectivity) {
        _availability.add(const ReadinessRecheckRequested());
      }
    }
    _shift.evaluate();
    final safePoint = !_tasks.state.isAssigned;
    if (_gate.shouldRecheck) {
      unawaited(_gate.check(applySettings: safePoint));
    }
    if (!fromConnectivity) {
      // Safe point: never mid-popup (doc 14).
      if (safePoint) unawaited(_g<RemoteSettings>().applyPending());
      unawaited(_patch.check());
    }
  }

  GoRouter _buildRouter() {
    final routes = widget.routes;
    return GoRouter(
      navigatorKey: _navigatorKey,
      initialLocation: ShellPaths.splash,
      refreshListenable: _refresh,
      redirect: (context, state) {
        final loc = state.matchedLocation;
        final gate = _gate.state;
        final session = _session.state;
        if (session is SessionUnknown ||
            gate is GateChecking ||
            !_language.state.restored) {
          return loc == ShellPaths.splash ? null : ShellPaths.splash;
        }
        // Never interrupt a job: the update screens wait until it ends.
        final taskActive = _isTaskActive(_tasks.state);
        if (gate is GateForceUpdate && !taskActive) {
          return loc == ShellPaths.update ? null : ShellPaths.update;
        }
        // A downloaded patch blocks every screen, signed in or not, until
        // the restart. Never while a job is open (PatchGateState.blocks).
        if (_patch.state.blocks) {
          return loc == ShellPaths.patch ? null : ShellPaths.patch;
        }
        // One-time choice on every device, before sign-in (D-30).
        if (!_language.state.chosen) {
          return loc == ShellPaths.language ? null : ShellPaths.language;
        }
        final signedOut = routes.signedOutPaths;
        if (session is SessionUnauthenticated) {
          return signedOut.contains(loc) ? null : routes.signedOutLocation;
        }
        if (loc == ShellPaths.splash ||
            loc == ShellPaths.update ||
            loc == ShellPaths.patch ||
            loc == ShellPaths.language ||
            signedOut.contains(loc)) {
          return ShellPaths.home;
        }
        return null;
      },
      routes: [
        GoRoute(
          path: ShellPaths.splash,
          builder: (_, _) => const SplashScreen(),
        ),
        GoRoute(
          path: ShellPaths.update,
          builder: (context, _) => UpdateRequiredScreen(
            config: switch (_gate.state) {
              GateForceUpdate(:final config) => config,
              _ => null,
            },
            inAppUpdateEnabled: _g<FeatureFlags>().isEnabled(
              FeatureFlag.inAppApkUpdate,
            ),
            updater: _g<ApkUpdater>(),
            onRetry: _gate.check,
          ),
        ),
        GoRoute(
          path: ShellPaths.language,
          builder: (context, _) => LanguageSelectScreen(
            initial: _language.state.language,
            onConfirm: (l) => unawaited(_language.choose(l)),
          ),
        ),
        GoRoute(
          path: ShellPaths.patch,
          builder: (context, _) => BlocBuilder<PatchGateCubit, PatchGateState>(
            buildWhen: (a, b) => a.status != b.status,
            builder: (context, s) => PatchRestartScreen(
              appVersion: s.status.appVersion,
              buildNumber: s.status.buildNumber,
              currentPatch: s.status.currentPatch,
              nextPatch: s.status.nextPatch,
              canRestartItself: _g<PatchUpdater>().canRestartItself,
              onRestart: _patch.restart,
            ),
          ),
        ),
        GoRoute(
          path: ShellPaths.home,
          builder: (context, _) {
            final info = _session.state.infoOrNull;
            if (info == null) return const SplashScreen();
            return HomeScreen(
              session: info,
              onOpenHistory: () => context.push(ShellPaths.history),
              onOpenProfile: () => context.push(ShellPaths.profile),
              onScanQr: routes.scanLocation == null
                  ? null
                  : () => context.push(routes.scanLocation!),
            );
          },
        ),
        GoRoute(
          path: ShellPaths.history,
          builder: (context, _) => HistoryScreen(
            repository: _g<TaskRepository>(),
            onBack: () => context.pop(),
            onOpenInProgress: () => context.pop(),
            onOpenDetail: (id) => context.push(ShellPaths.workOrder(id)),
          ),
          routes: [
            GoRoute(
              path: ':id',
              builder: (context, state) => WorkOrderDetailScreen(
                repository: _g<TaskRepository>(),
                workOrderId: state.pathParameters['id']!,
                onBack: () => context.pop(),
              ),
            ),
          ],
        ),
        GoRoute(
          path: ShellPaths.profile,
          builder: (context, _) {
            final info = _session.state.infoOrNull;
            if (info == null) return const SplashScreen();
            return BlocBuilder<PatchGateCubit, PatchGateState>(
              buildWhen: (a, b) =>
                  a.status.appVersion != b.status.appVersion ||
                  a.status.buildNumber != b.status.buildNumber ||
                  a.status.currentPatch != b.status.currentPatch,
              builder: (context, patch) => ProfileScreen(
                repository: _g<AuthRepository>(),
                user: info.user,
                // Only the phone can list and unpair watches.
                showWatches: !_config.isWatch,
                onBack: () => context.pop(),
                onOpenAttendance: () => context.push(ShellPaths.attendance),
                onLogout: () => logoutWithConfirm(context),
                languageLabel: languageName(
                  AppLocalizations.of(context),
                  _language.state.language,
                ),
                onChangeLanguage: () => unawaited(_pickLanguage(context)),
                appVersion: patch.status.appVersion == null
                    ? null
                    : appVersionText(
                        AppLocalizations.of(context),
                        version: patch.status.appVersion,
                        buildNumber: patch.status.buildNumber,
                        patch: patch.status.currentPatch,
                      ),
              ),
            );
          },
        ),
        GoRoute(
          path: ShellPaths.attendance,
          builder: (context, _) => AttendanceScreen(
            repository: _g<AvailabilityRepository>(),
            onBack: () => context.pop(),
          ),
        ),
        // Deep link from a notification or MDM (doc 9.2). The popup itself
        // is the overlay; the task id only triggers a reload.
        GoRoute(
          path: '/task/:id',
          redirect: (_, state) {
            final id = state.pathParameters['id'];
            if (id != null) _tasks.add(TaskNotificationTapped(id));
            return ShellPaths.home;
          },
        ),
        ...routes.signedOutRoutes,
        ...routes.signedInRoutes,
      ],
    );
  }

  @override
  void dispose() {
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    _lifecycle.dispose();
    _refresh.dispose();
    _router.dispose();
    unawaited(_shift.close());
    unawaited(_availability.close());
    unawaited(_gate.close());
    unawaited(_patch.close());
    unawaited(_language.close());
    unawaited(_tasks.close());
    unawaited(_session.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ff = widget.formFactor;
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: _config),
        RepositoryProvider.value(value: _g<AppClock>()),
        RepositoryProvider.value(value: _g<ConnectivityService>()),
        RepositoryProvider.value(value: _g<FeatureFlags>()),
        RepositoryProvider.value(value: _g<RealtimeService>()),
        RepositoryProvider.value(value: _g<ReadinessService>()),
        RepositoryProvider.value(value: _g<ReadinessActions>()),
        RepositoryProvider.value(value: _g<AuthRepository>()),
        RepositoryProvider.value(value: _g<TaskRepository>()),
        RepositoryProvider.value(value: _g<ApkUpdater>()),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider.value(value: _session),
          BlocProvider.value(value: _tasks),
          BlocProvider.value(value: _availability),
          BlocProvider.value(value: _shift),
          BlocProvider.value(value: _gate),
          BlocProvider.value(value: _patch),
          BlocProvider.value(value: _language),
        ],
        // The whole UI follows the chosen language (D-30).
        child: BlocBuilder<LanguageCubit, LanguageState>(
          buildWhen: (a, b) => a.language != b.language,
          builder: (context, lang) => MaterialApp.router(
            debugShowCheckedModeBanner: false,
            onGenerateTitle: (c) => AppLocalizations.of(c).appName,
            theme: AppTheme.light(formFactor: ff ?? FormFactor.phone),
            locale: Locale(lang.language.code),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            routerConfig: _router,
            builder: (context, child) {
              final content = _Frame(
                navigatorKey: _navigatorKey,
                child: TaskOverlay(child: child ?? const SizedBox.shrink()),
              );
              return ff == null
                  ? DeviceProfile.adaptive(child: content)
                  : DeviceProfile(formFactor: ff, child: content);
            },
          ),
        ),
      ),
    );
  }
}

/// Offline banner above every screen and the soft-update prompt.
class _Frame extends StatelessWidget {
  const _Frame({required this.navigatorKey, required this.child});

  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;

  @override
  Widget build(BuildContext context) => BlocListener<AppGateCubit, GateState>(
    listenWhen: (_, b) => b is GateOpen && b.softUpdate,
    listener: (context, state) {
      final gate = context.read<AppGateCubit>();
      final navContext = navigatorKey.currentContext;
      if (navContext == null) return;
      // Never over a job. Not marked as shown, so the next check offers it.
      final task = context.read<TaskSessionBloc>().state;
      if (task.isAssigned || task.isInProgress) return;
      final config = (state as GateOpen).config;
      final inApp =
          context.read<FeatureFlags>().isEnabled(FeatureFlag.inAppApkUpdate) &&
          config?.apk != null;
      unawaited(gate.softPromptShown());
      unawaited(
        showSoftUpdateDialog(
          navContext,
          onUpdate: !inApp
              ? null
              : () => navigatorKey.currentState?.push(
                  MaterialPageRoute<void>(
                    builder: (_) => UpdateRequiredScreen(
                      config: config,
                      inAppUpdateEnabled: true,
                      updater: context.read<ApkUpdater>(),
                      onRetry: () {},
                      dismissible: true,
                    ),
                  ),
                ),
        ),
      );
    },
    child: OnlineBuilder(
      builder: (context, online) {
        if (online) return child;
        return Column(
          children: [
            const SafeArea(bottom: false, child: OfflineBanner()),
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: child,
              ),
            ),
          ],
        );
      },
    ),
  );
}

/// Re-runs the router redirect when the gate or session changes.
class _RouterRefresh extends ChangeNotifier {
  _RouterRefresh(List<Stream<Object?>> streams) {
    for (final s in streams) {
      _subs.add(s.listen((_) => notifyListeners()));
    }
  }

  final _subs = <StreamSubscription<Object?>>[];

  @override
  void dispose() {
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    super.dispose();
  }
}
