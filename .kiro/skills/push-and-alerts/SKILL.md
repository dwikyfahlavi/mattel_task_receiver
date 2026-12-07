---
name: push-and-alerts
description: Change socket event handling, task event ordering, the alert notification channel, vibration or the keep-alive service. Use for anything touching work-order delivery or task alerts.
---
# Socket events and alerts

There is no push and no Firebase (D-28). Work orders arrive only over the socket.

## New socket event or field
1. Parse it in `RealtimeEvent.parse` (`packages/core/lib/src/realtime/realtime_event.dart`). Parsing must
   never throw (malformed -> `UnknownRealtimeEvent`).
2. Decide it in `TaskEventProcessor` (dedupe, out-of-order rules) and add a decision type if needed.
3. Handle the decision in `TaskSessionBloc` (the only listener).
4. Update `docs/api_contract.md` and the fake backend's `_event` calls.
5. Tests in `packages/core/test/realtime` and `packages/core/test/tasks` for parsing, ordering and
   duplicates, and in `feature_task` for the bloc.

## Socket changes (battery)
* No polling, no wake lock, no reconnect without a network interface; keep the jitter on the backoff.
  `packages/core/test/realtime/realtime_battery_test.dart` covers the offline gate.

## Notification channel changes
* Channel settings are immutable on Android. Bump `TaskNotifications.channelId` (`task_alert_v2`), add the
  old id to `_obsoleteChannelIds`, and ship a **new APK** (not a Shorebird patch).

## Alert behavior rules
* Vibration is primary; `AlertService` loops it in the foreground; the notification carries it in the background.
* Alerts must stop on every exit from `TaskAssigned` (`TaskSessionBloc.onChange`) and on `close()`.
* The popup stays non-dismissible (`PopScope(canPop: false)`) and keeps the screen on only while visible.

## Verify on hardware
Run the checklist in doc 9.5 on the WD1 II after any change here.
