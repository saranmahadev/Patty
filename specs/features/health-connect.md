# Health Connect

Purpose: optional two-way exchange with Health Connect for weight, body fat, water, sleep, workouts and food, with the user deciding every conflict. Decision and full plan: `decisions/0004-health-connect.md`. Screens: Settings > Health Connect (switches, sync, standing choices, disconnect) and Incoming (accept, skip, duplicate choices). No board was drawn; they reuse the Settings and list patterns.

## Criteria

- [x] HC-1 Everything is off by default; read and write are separate switches per data type
- [x] HC-2 Health Connect unavailable: the screen says so and nothing else changes
- [x] HC-3 The manifest and the APK declare exactly the listed `android.permission.health.*` permissions, no `INTERNET`
- [x] HC-4 Each Patty log type maps to its Health Connect record and back; mood is never sent
- [x] HC-5 A write uses the log id as the client record id, so writing twice creates one record; an edit updates it
- [x] HC-6 Moving a log to Trash deletes its record; restoring writes it again
- [x] HC-7 Imported logs are never written back, and Patty's own records are skipped when reading
- [x] HC-8 Reads cover the last 30 days (never older); a record already seen, accepted or skipped is never offered again
- [x] HC-9 Nothing read is saved as a log until the user accepts it; pending items are not counted anywhere
- [x] HC-10 Accept turns an item into a log marked with its source app; Skip is remembered and never offered again
- [x] HC-11 A possible duplicate is shown beside the existing log with Keep mine, Use theirs and Keep both; Use theirs moves my log to Trash (recoverable for 30 days) and adds theirs
- [x] HC-12 No rule resolves a conflict unless the user set one; standing choices per data type and per source app are listed in Settings and can be cleared, and they never resolve a possible duplicate
- [x] HC-13 Duplicate detection thresholds: weight 10 minutes, water same minute and amount, sleep and workout overlap over half, food 5 minutes and equal energy
- [x] HC-14 A record deleted in Health Connect never deletes a Patty log
- [x] HC-15 Today shows "n new from Health Connect" only while items wait; History labels accepted items with their source
- [x] HC-16 Disconnect stops sync and asks whether to keep or remove imported logs
- [x] HC-17 Schema 3 upgrades in place; backups carry the new columns and inbox; old backups restore; Delete all data clears them
- [x] HC-18 A log is written to Health Connect automatically right after it is saved, when writing is on for its type, and Sync now also catches up
- [?] HC-19 Permission dialogs, the rationale screen and real reads and writes work on Android 14 or newer (needs a device)
- [?] HC-20 The same on Android 13 or older with the Health Connect app installed (needs a device)
