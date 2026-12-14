# 0008 Home screen widgets

Status: decided. Four widgets, no new Dart package, no new Android permission.

## Choice
Native Android widgets in Kotlin (`RemoteViews`, `AppWidgetProvider`), fed by a small snapshot the app writes. The Dart side owns every number and label; Kotlin only draws strings.

| Widget | Size | Tap |
|---|---|---|
| Quick log | 4 x 1 | Water logs the usual serving; Mood, Walk and Weigh open their sheet in the app |
| Water | 2 x 2 | "+ N ml" logs the serving, the bar shows today against the target |
| Mood | 2 x 2 | One of five faces logs that mood |
| Today | 4 x 2 | Opens Today. Water, energy, sleep, active minutes |

Skipped on purpose: a Fasting widget (the Fasting timer is not being built) and a steps figure (Patty has no steps tracker; the design sketch is replaced by active minutes).

## Why not a plugin
`home_widget` would work, but it adds a package for what is about 400 lines of Kotlin, and Patty already talks to Kotlin for Health Connect. The snapshot is one JSON string in `SharedPreferences`, written through the `patty/widgets` channel.

## One-tap logging with the app closed
The two buttons that need no input (water serving, mood level) fire a broadcast. A receiver starts a short-lived Flutter engine that runs `widgetBackgroundEntry` (same idea as the reminder notification buttons): open the encrypted database, add the log, publish a fresh snapshot, close, stop the engine. Everything else opens the app with a route (`capture:mood`, `capture:workout`, `capture:weight`, `today`).

## Privacy
- The snapshot is not encrypted (a widget cannot open the encrypted database). It holds only today's totals, so it is optional: **Settings > Show numbers on widgets** (on by default). Off means widgets show labels and buttons, no values, and the snapshot carries none.
- A widget on the home screen is not behind the app lock. A background log only adds an entry and reveals nothing.
- No network permission, no analytics, nothing new in the manifest except the receivers.

## Staleness
Every snapshot carries its local day. A widget whose snapshot is from an earlier day shows dashes until the app next publishes (open, resume, any log change, or a widget tap).
