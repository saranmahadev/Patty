# Home screen widgets

Purpose: log water and mood and read today's totals from the Android home screen. Decision: `decisions/0008-home-widgets.md`. Boards: the canvas "Home widgets and Fasting timer" (Fasting is not built; steps became active minutes).

## Widgets
Quick log (4 x 1), Water (2 x 2), Mood (2 x 2), Today (4 x 2). Light and dark follow the system.

## Settings
Settings > "Show numbers on widgets", on by default.

## Criteria

- [x] WGT-1 The snapshot's water, energy, sleep and active minutes come from today's logs, with the user's units
- [x] WGT-2 The water bar and the "+ N ml" label come from the target and serving settings
- [x] WGT-3 The mood widget names the last mood of today and its time; none says "Not logged"
- [x] WGT-4 With numbers off the snapshot carries no health value and every label stays
- [x] WGT-5 "Show numbers on widgets" defaults on, is saved, and is switched in Settings
- [x] WGT-6 The water action logs one serving of the user's usual size
- [x] WGT-7 The mood action logs levels 1 to 5 and ignores anything else
- [x] WGT-8 An unknown action logs nothing
- [x] WGT-9 The snapshot is published at start, after each log change and after a setting change, and matches the database each time (Trash included)
- [x] WGT-10 A failing widget store never stops the app or a log
- [x] WGT-11 Delete all data leaves a snapshot with zero totals and "Not logged"
- [x] WGT-12 A widget route opens its capture sheet from the shell; an unknown route does nothing; a waiting route is taken once
- [x] WGT-13 The manifest declares the four providers and the action receiver (not exported), and adds no permission and no INTERNET
- [x] WGT-14 The widget colour resources equal the light and dark `PattyTokens`
- [?] WGT-15 The widgets can be added, render and open the app from a real launcher (needs a device)
- [?] WGT-16 Water and mood log from the widget with the app closed (needs a device)
- [?] WGT-17 The widgets match the board in light and dark (needs a device)
