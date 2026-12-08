import 'dart:math';

import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

/// Counts how often the service tried to open a connection (each attempt
/// builds a new signed handshake).
class _CountingAuth extends RealtimeAuth {
  _CountingAuth() : super(tokens: TokenStore(SecureStore()));

  int builds = 0;

  @override
  Future<Map<String, dynamic>> build(RealtimeMode mode) async {
    builds++;
    return {'token': 'test'};
  }
}

void main() {
  late _CountingAuth auth;
  late bool online;
  late SocketIoRealtimeService service;

  setUp(() {
    auth = _CountingAuth();
    online = false;
    service = SocketIoRealtimeService(
      // Nothing listens here: every attempt fails fast.
      url: Uri.parse('https://127.0.0.1:1/technician'),
      auth: auth,
      isOnline: () => online,
      random: Random(1),
      backoff: const [Duration(milliseconds: 20)],
    );
  });
  tearDown(() => service.dispose());

  test('no connection attempt and no retry timer while offline', () async {
    service.start(RealtimeMode.paired);
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(auth.builds, 0);
    expect(service.isConnected, isFalse);
  });

  test('reconnectNow connects as soon as the network is back', () async {
    service.start(RealtimeMode.paired);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(auth.builds, 0);
    online = true;
    service.reconnectNow();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(auth.builds, greaterThan(0));
  });

  test('going offline stops the retries', () async {
    online = true;
    service.start(RealtimeMode.paired);
    await Future<void>.delayed(const Duration(milliseconds: 150));
    expect(auth.builds, greaterThan(0));
    online = false;
    // Let the retry already in flight finish, then nothing more may happen.
    await Future<void>.delayed(const Duration(milliseconds: 100));
    final settled = auth.builds;
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(auth.builds, settled);
  });
}
