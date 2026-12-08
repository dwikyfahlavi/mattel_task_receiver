import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';

import '../alerts/alert_service.dart';
import '../config/app_config.dart';
import '../config/remote_settings.dart';
import '../connectivity/connectivity_service.dart';
import '../db/app_database.dart';
import '../db/key_value_store.dart';
import '../device/device_identity.dart';
import '../flags/feature_flags.dart';
import '../language/app_language.dart';
import '../network/dio_factory.dart';
import '../network/error_mapper.dart';
import '../network/fake/fake_backend.dart';
import '../offline/outbox_service.dart';
import '../permissions/readiness.dart';
import '../realtime/keep_alive.dart';
import '../realtime/realtime_models.dart';
import '../realtime/realtime_service.dart';
import '../session/local_session_wiper.dart';
import '../session/session_events.dart';
import '../session/shift_schedule.dart';
import '../storage/secure_store.dart';
import '../storage/token_store.dart';
import '../tasks/task_event_processor.dart';
import '../tasks/task_event_store.dart';
import '../tasks/task_notifications.dart';
import '../time/app_clock.dart';
import '../update/update_services.dart';
import '../version/version_gate.dart';

/// Holds the fake backend when `USE_FAKE_BACKEND=true`; `backend` is null
/// otherwise.
class FakeBackendHolder {
  const FakeBackendHolder(this.backend);
  final FakeBackend? backend;
}

/// [AppConfig] is registered by each app before init.
@InjectableInit.microPackage(ignoreUnregisteredTypes: [AppConfig])
void initCoreMicroPackage() {}

/// Core registrations. Everything is a lazy singleton (doc 18): nothing is
/// created before it is first used.
@module
abstract class CoreModule {
  @lazySingleton
  SessionEventBus get sessionEvents => SessionEventBus();

  @lazySingleton
  SystemAppClock get systemClock => SystemAppClock();

  @lazySingleton
  AppClock clock(SystemAppClock clock) => clock;

  @lazySingleton
  SecureStore get secureStore => SecureStore();

  @lazySingleton
  TokenStore tokenStore(SecureStore secure) => TokenStore(secure);

  @LazySingleton(dispose: closeDatabase)
  AppDatabase get database => AppDatabase.open();

  @lazySingleton
  KeyValueStore keyValueStore(AppDatabase db) => KeyValueStore(db);

  @lazySingleton
  TaskEventStore taskEventStore(AppDatabase db) => TaskEventStore(db);

  @lazySingleton
  LanguageStore languageStore(KeyValueStore kv) => LanguageStore(kv);

  @lazySingleton
  ConnectivityService get connectivity => PlatformConnectivityService();

  @lazySingleton
  FakeBackendHolder fakeBackend(AppConfig config) =>
      FakeBackendHolder(config.useFakeBackend ? FakeBackend() : null);

  // ------------------------------------------------------- watch identity

  @lazySingleton
  DeviceKeyStore deviceKeys(AppConfig config) => config.useFakeBackend
      ? FakeDeviceKeyStore()
      : const PlatformDeviceKeyStore();

  @lazySingleton
  DeviceIdentity deviceIdentity(SecureStore secure, DeviceKeyStore keys) =>
      DeviceIdentity(secure: secure, keys: keys);

  @lazySingleton
  RequestSigner requestSigner(DeviceIdentity identity, AppClock clock) =>
      RequestSigner(identity: identity, clock: clock);

  // ------------------------------------------------------------- network

  @lazySingleton
  Dio dio(
    AppConfig config,
    AppClock clock,
    TokenStore tokens,
    SessionEventBus events,
    ConnectivityService connectivity,
    FakeBackendHolder fake,
    RequestSigner signer,
  ) => DioFactory.create(
    config: config,
    clock: clock,
    tokens: tokens,
    sessionEvents: events,
    connectivity: connectivity,
    // Only the watch signs its requests (the phone sends no X- headers).
    signer: config.isWatch ? signer : null,
    adapter: fake.backend?.adapter,
  );

  @lazySingleton
  ErrorMapper errorMapper(AppClock clock) => ErrorMapper(clock);

  // ------------------------------------------------------------ delivery

  @lazySingleton
  RealtimeService realtime(
    AppConfig config,
    TokenStore tokens,
    RequestSigner signer,
    FakeBackendHolder fake,
    ConnectivityService connectivity,
  ) {
    final backend = fake.backend;
    if (backend != null) return backend.realtime;
    return SocketIoRealtimeService(
      url: config.realtimeUrl,
      auth: RealtimeAuth(
        tokens: tokens,
        signer: config.isWatch ? signer : null,
      ),
      certificatePins: config.certificatePins,
      // No reconnect attempts without a network interface (battery).
      isOnline: () =>
          connectivity is! PlatformConnectivityService ||
          connectivity.hasNetworkInterface,
    );
  }

  @lazySingleton
  ForegroundKeepAlive get keepAlive => ForegroundKeepAlive();

  @lazySingleton
  ThisDevice thisDevice(AppConfig config, DeviceIdentity identity) =>
      ThisDevice(
        kind: config.isWatch ? SessionKind.shared : SessionKind.personal,
        deviceId: () => identity.deviceId,
      );

  @lazySingleton
  TaskEventProcessor taskEventProcessor(
    TaskEventStore store,
    ThisDevice self,
  ) => TaskEventProcessor(store, self: self);

  // ------------------------------------------------------ remote settings

  /// Compiled-in defaults only: the app ships with no Firebase (DECISIONS
  /// D-28). Add a [RemoteSettingsSource] here to serve them from a backend.
  @lazySingleton
  RemoteSettings remoteSettings() => LayeredRemoteSettings(
    sources: const [],
    defaults: {
      ...FeatureFlag.defaults,
      RemoteKeys.shiftSchedule: ShiftSchedule.defaultJson,
      RemoteKeys.shiftEndGraceMinutes: SessionPolicyFactory.defaultGraceMinutes,
    },
  );

  @lazySingleton
  FeatureFlags featureFlags(RemoteSettings settings) =>
      RemoteFeatureFlags(settings);

  // ------------------------------------------------------------- devices

  @lazySingleton
  TaskNotifications get notifications => TaskNotifications();

  @lazySingleton
  AlertService get alerts => VibrationAlertService();

  @lazySingleton
  ReadinessService readiness(
    ConnectivityService connectivity,
    AppClock clock,
    AppConfig config,
    RealtimeService realtime,
  ) => ReadinessService(
    PlatformReadinessProbe(
      connectivity: connectivity,
      clock: clock,
      realtimeConnected: () => realtime.isConnected,
    ),
    config.kind,
  );

  @lazySingleton
  ReadinessActions readinessActions(TaskNotifications notifications) =>
      ReadinessActions(notifications: notifications);

  @lazySingleton
  VersionGate versionGate(
    RemoteSettings settings,
    AppConfig config,
    KeyValueStore cache,
    AppClock clock,
  ) => VersionGate(
    settings: settings,
    config: config,
    cache: cache,
    clock: clock,
  );

  @lazySingleton
  OutboxService outbox(
    AppDatabase db,
    AppClock clock,
    ConnectivityService connectivity,
  ) => OutboxService(db: db, clock: clock, connectivity: connectivity);

  @lazySingleton
  PatchUpdater patchUpdater(AppConfig config) => PatchUpdater(config: config);

  @lazySingleton
  ApkUpdater get apkUpdater => ApkUpdater();

  @lazySingleton
  LocalSessionWiper wiper(
    TokenStore tokens,
    SecureStore secure,
    AppDatabase db,
    TaskNotifications notifications,
  ) => LocalSessionWiper(
    tokens: tokens,
    secure: secure,
    db: db,
    notifications: notifications,
  );
}

Future<void> closeDatabase(AppDatabase db) => db.close();
