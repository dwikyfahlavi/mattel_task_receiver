# Work-order delivery: socket (D-28)

The apps carry no Firebase. Work orders, status changes and session events arrive over one Socket.IO
connection to `/technician`; HTTP does the actions. There is no `task_delivery` setting any more.

The earlier comparison of socket and FCM (and the `both` mode that opened the socket only in the
foreground) is in git history, before D-28.

## How the socket stays cheap

| Measure | Where |
| --- | --- |
| One connection, no polling, no traffic of our own: heartbeats are the server's (Socket.IO `pingInterval` 25 s, `pingTimeout` 20 s on dev) | `SocketIoRealtimeService` |
| Foreground service with **no wake lock** and one quiet (`IMPORTANCE_LOW`) notification, only while signed in | `KeepAliveService.kt` |
| **No reconnect attempts without a network interface.** The app reconnects when the interface returns or on resume (`reconnectNow`), so a Wi-Fi dead spot costs no radio wakeups | `RealtimeService` + `PlatformConnectivityService.hasNetworkInterface` |
| Retries back off 1, 2, 5, 10, 30, 60 s with +-20 % jitter, so devices that lost the same access point do not reconnect together | `SocketIoRealtimeService.defaultBackoff` |
| An `Unauthorized` handshake retries at the slowest step; `session:ended` stops the socket for good | `SocketIoRealtimeService` |
| No Firebase: no Play Services connection, fewer plugins, smaller APK, faster start | build |
| Wakelock only on the QR and popup screens, vibration only while a job waits | `wakelock_plus`, `AlertService` |

Reducing the server heartbeat rate (for example `pingInterval` 60 s) is the largest remaining saving and
is a backend setting; ask the backend team after measuring.

## What the socket cannot do

With no push, a device that is off, in deep Doze or without Wi-Fi misses a job; the backend times it out
after 65 s and the app explains it from `GET /technicians/me/state` when it is back (`offline_missed`).
Ask MDM for the battery-optimization exemption (readiness item `batteryOptimization`).

## How to measure (one shift, same device, same Wi-Fi)

```powershell
adb shell dumpsys batterystats --reset
adb shell dumpsys battery
adb shell dumpsys batterystats --charged com.altimeda.mattel.watch > stats.txt
```

Also count `Realtime disconnected` / `connected` lines in logcat per hour, and the time from the
backend sending a job to the popup (screen on, screen off 10 min, screen off 1 h).

| Device | Battery used per 8 h | Max temp | Popup latency p50 / p95 (screen off) | Missed jobs | Socket drops / h |
| --- | --- | --- | --- | --- | --- |
| WD1 II | | | | | |
| Phone | | | | | |