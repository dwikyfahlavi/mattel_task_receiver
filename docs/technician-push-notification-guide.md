# Push notifications (FCM) for the technician apps: guide for the mobile developer

**Status: built on the backend (2026-11-17), checked by unit tests and a type check, not yet run against real Firebase or a real device.**
The two endpoints and the push message below are what the backend does. Everything else in `technician-app-implementation-guide.md` stays as it is,
except that its line "No push notifications" is now outdated: this guide replaces it.

Backend switch: pushes are sent only when the server runs with `TECHNICIAN_DISPATCHER_FCM_ENABLED=true`. When it is off (local development) the registration
endpoints still work, but nothing is sent; the backend only logs who it would have reached.

## 0. What changes and why

Keeping a socket open all day (an Android foreground service) drains the watch battery. So the work is split between two channels:

| | **Push (FCM)** | **Socket** |
|---|---|---|
| Job | wake the app for the few events that must never be missed | live updates while someone is looking at the app |
| When it works | always, even with the screen off and the app closed | **only while the app is open** |
| Battery | cheap (Android keeps one shared connection for all apps) | costs battery if kept open in the background |

Rules:
1. **The socket is opened when the app comes to the foreground and closed when it goes to the background.** No foreground service for the socket anymore.
2. **The important events are sent on both channels** (redundancy). The app shows the job once (step 5).
3. The socket still sends `state:snapshot` right after connecting, so anything missed while the app was closed is restored when the app opens.

## 1. Which event goes where

| Event | Push | Socket |
|---|---|---|
| New job assigned (`work-order:assigned`) | **yes** | yes |
| Job changed: accepted, declined, auto-declined, cancelled (`work-order:updated`). Not sent for `COMPLETED` | **yes** | yes |
| Session ended by someone else: the watch was unpaired from the other device, replaced, expired, or disabled (`session:ended`). Not sent for `LOGOUT`, which is your own action | **yes** | yes |
| Pairing approved (`pairing:approved`) | no (the pairing screen is open, it only lasts 60 s) | yes |
| Status changed, watch paired / unpaired, snapshot | no | yes |

Phone: gets the push for its own technician. Watch: gets the push only while it has an open session for that technician
(an unpaired watch gets nothing).

## 2. The push message

A **data-only** message (no `notification` block), high priority. Your app builds the notification itself, so it can show the countdown and the buttons.
All values are strings (an FCM rule).

```json
{
  "type": "work-order:assigned",
  "work_order_id": "5b0c1f1e-0000-0000-0000-000000000000",
  "respond_by": "2026-11-17T08:00:30.000Z",
  "server_time": "2026-11-17T07:59:30.000Z"
}
```

| Field | Present in | Meaning |
|---|---|---|
| `type` | all | `work-order:assigned`, `work-order:updated` or `session:ended` |
| `work_order_id` | the two work-order types | the job. Fetch details with `GET /technicians/me/work-orders/{id}` |
| `respond_by` | `work-order:assigned` | the moment the job can no longer be answered |
| `server_time` | all | the server clock when the push was sent. Use it to fix a wrong watch clock (step 6) |
| `reason` | `work-order:updated` | `ACCEPTED`, `DECLINED`, `AUTO_DECLINED`, `CANCELLED` or `COMPLETED` |
| `session_id` | `session:ended` | the session that ended. Absent when the whole watch was disabled (every session on it ended) |
| `reason` | `session:ended` | `CHECK_OUT`, `REPLACED`, `EXPIRED` or `DEVICE_DISABLED` |

The push carries **no customer or machine data** on purpose (it would show on the lock screen). Fetch the details after you decide to show it.
For `work-order:assigned` the push expires after 60 seconds (FCM drops it if the device was unreachable), so a very old job is never delivered.

## 3. Phone app: steps

### Step 1. Set up Firebase
Add the Firebase project's `google-services.json` and the FCM dependency. Use the config of the right environment (local, dev, prod each have their own Firebase project or key).

### Step 2. Register the token
After login, get the FCM token and send it. Do it again whenever the token changes (`onNewToken`) and on every login.

`PUT /technicians/me/push-token` with `Authorization: Bearer <token>`
```json
{ "token": "<the FCM registration token>" }
```
200 `data`: `{ "registered": true }`.
- The token is stored **for the current login session**. Logging out, or the session ending, removes it automatically. **You never have to delete it.**
- Calling it again with the same token is fine. If another technician logs in on the same phone, the token moves to them.

### Step 3. Receive the push
Handle it in your `FirebaseMessagingService.onMessageReceived` (called for data messages in the foreground and the background).
- `work-order:assigned`: go to step 5 and 6, then show a heads-up notification (or open the job screen) with Accept and Decline.
- `work-order:updated`: close the job prompt if it is open, or update the screen.
- `session:ended`: if `session_id` is the session this app is using, clear the stored token and go to the login screen. Ignore it if the id belongs to an older session.

### Step 4. Socket only while the app is open
Connect on `onStart`, disconnect on `onStop`. After connecting you get `state:snapshot`: draw the screen from it (see step 3 of the main guide).
When the user taps a push notification, the app opens, connects, and the snapshot confirms the real state.

### Step 5. Show each job once
The same job can arrive twice (push and socket). Remember the last handled `work_order_id` + `type` (+ `reason`) in memory and ignore a repeat.
If the app is open and the socket already showed the job, ignore the push.

### Step 6. Respect the deadline
The backend gives a technician 60 seconds from the moment the job was created, and auto-declines (and checks the technician out) at about 65 seconds.
A push can arrive late, so:
1. Work out the remaining time: `respond_by - (phone_clock + offset)`, where `offset = server_time - phone_clock` at the moment the push was received.
2. **If the remaining time is 0 or less, do not show the job.** It is already gone; accepting it would be rejected with a `409`.
3. Otherwise show the countdown from the remaining time, not from 60.

## 4. Watch app: steps

Same as the phone, with these differences.

### Step 2 (watch). Register the token
The token belongs to the **watch**, not to the technician, so it survives from one shift to the next. It uses the signed requests from the main guide (Part 2),
and **does not need the technician token**, so it can be done right after enrollment.

`PUT /shared-devices/me/push-token` with the four signature headers (`X-Device-Id`, `X-Timestamp`, `X-Nonce`, `X-Signature`)
```json
{ "token": "<the FCM registration token>" }
```
200 `data`: `{ "registered": true }`.
- Send it after enrollment, on every app start if the token changed, and on `onNewToken`.
- You never delete it. The backend only pushes to the watch while it has an open session for that technician.

### Other differences
- `session:ended` on the watch: unpair locally, remove the technician token and go back to the pairing screen. Keep the device id and the key pair. Do this only if `session_id` is the watch's current session, or is absent (the watch was disabled). A push about an older session must be ignored.
- Do not keep the unpaired watch's socket open all day. Open it only on the pairing screen (the pairing lasts 60 s).
- Check on the real Newland WD1 II that the app is not force-stopped or restricted by battery settings, because FCM does not reach a stopped app.

## 5. Quick reference

| Call | Who | Auth | Body |
|---|---|---|---|
| `PUT /technicians/me/push-token` | phone | `Authorization: Bearer` | `{ "token": "…" }` |
| `PUT /shared-devices/me/push-token` | watch | 4 signature headers | `{ "token": "…" }` |

Errors: `400` empty or too long token, `401` bad credentials or signature, `403` the phone endpoint was called with a watch session (a watch uses its own endpoint).

## 6. Testing

- Before the backend is deployed, the Firebase console's "Send test message" (with your token) only proves that the token and the app setup work.
  It sends a *notification* message, so it does not exercise your `onMessageReceived` the way the real data-only message does.
- With the backend, a real assignment on a development server sends the data message. Try these cases:
  1. app in the foreground, socket connected: the job shows once.
  2. app in the background or closed: the push shows the job, tapping opens the app.
  3. screen off on the watch: the push wakes the app.
  4. turn the network off for 70 seconds, then on: the job is not shown (expired).
  5. decline on one device while the other has the prompt open: `work-order:updated` closes it.
