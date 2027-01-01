# Changelog

## 1.0.0

The first release of Patty.

- Body, nutrition, water, sleep, workouts and mood in one daily record.
- Goals that move when you log, habits with room for a day off, charts and insights.
- Optional Health Connect, off until you turn it on.
- Home screen widgets, reminders, backups and an app lock.
- No account, no internet permission. Patty is not a medical device.

## Before 1.0.0

Development history, kept for reference.

### Toward 1.0.0
- The app ID is now `in.saranmahadev.patty`. An earlier install counts as a different app: back up in it, install the new one and restore. The site is hosted on Firebase.
- Fix: Android no longer copies Patty's data to Google's cloud backup or to a new phone, where it could not be opened. Use Settings, Backup to move it.
- Fix: if the data cannot be opened, Patty says so instead of staying blank, and never replaces a damaged key.
- Reminders: "Keep reminders reliable" opens the phone's battery settings, and the direct battery permission is gone, as Google Play asks. The status updates when you come back.
- About: privacy policy, open-source licences and a note that Patty is not a medical device. The Health Connect screen links to the policy too.
- Releases are signed with a release key when one is configured. A site and the Google Play listing, images and bundle build.
- Phase 13: home screen widgets (Quick log 4x1, Water 2x2, Mood 2x2, Today 4x2). Water and mood log from the widget with the app closed; Walk, Weigh and Mood open their sheet. Numbers can be switched off in Settings (Show numbers on widgets). No new permission.
- Habits: a habit tied to a tracker is done as soon as you log it that day, so its ring changes by itself (never undone by deleting the log). The Year section now has a month calendar of day circles with arrows, a visible 52-week grid and a single scrolling row of habit chips.
- Profile: first name, date of birth (three pickers) and an optional photo in onboarding (now nine steps) and in a profile card on Settings with Edit profile; Today greets you by name. Settings rows are grouped by type with icons and current values.
- Trackers: an icon-only Insights button at the top right and one figure per tracker row; each tracker opens with its own layout (Body journey and weigh-in, Nutrition calorie ring, Water glass with one-tap servings, Sleep 24-hour dial, Workout week board, Mood faces and a month of shades).
- Habits: the tab opens on today's ring and each habit's own week as seven dots with a count and a streak; the year grid sits below.
- Health Connect: switches to select all data types at once for reading and writing.
- Redesign: a round plus in the top right of Today opens a ring of the six trackers (the Quick logging row is gone); habits show a check ring (due, done, skipped) instead of "Pending"; the fourth tab is now Habits and opens on a year grid where a fully done day is a circle, with streaks, a Habits | Goals switch and per-habit views. Habits leave Today; the active goal stays.
- Fix: release builds no longer hang on the logo (notification icon kept; reminders and Health Connect start after the first screen).
- Phase 12: optional two-way Health Connect for weight and body fat, water, sleep, workouts and food. Logs are written right after saving; records from other apps wait in an Incoming inbox (last 30 days) where you accept, skip or settle possible duplicates with Keep mine, Use theirs or Keep both. Off by default, per-type switches, standing choices, disconnect. Schema 3. Needs Android 8 or newer.
- Phase 11: weigh-in and meal photos, progress strip and Compare, ZIP backup carries photos.
- Phase 10: Reminders 2.0 (several times, weekdays, quiet hours, snooze, skip when logged, action buttons, battery guidance).
- Phase 9: new icon, step-by-step first-run setup, battery request.
- 1.0.0 beta: MIT licence, release workflow (merge to main publishes the next rc APK), docs fixes, Health Connect plan.
- Phase 8: full Settings (profile, units, theme, targets, dashboard, serving sizes), optional reminders off by default, About, chart summaries for screen readers, accessibility and dark/light smoke tests, release build with a permission check. Version 0.9.0.
- Phase 7: JSON, passphrase-protected, CSV and ZIP backup with checksummed all-or-nothing restore; trash and delete-all; optional app lock with PIN, wait after wrong tries, biometrics and background lock; Settings tab.
- Phase 6: unified History calendar and day journal; Insights with five cross-tracker observations worded as patterns, each stating its data and minimum.
- Phase 5: goals (target, daily, weekly, consistency) that update from logs with pause, resume, complete and history; habits with a calendar, skip, undo, archive and skip-aware streaks; Today shows habits and the active goal.
- Phase 0: Flutter project, Quiet Precision theme, calculation library.
- Phase 4: offline food database (90 foods), custom foods, favourites and recents, meals and diary, repeat previous meal, recipes with calculated per-serving nutrition, nutrition progress.
- Phase 3: sleep (log last night, consistency), workouts (two-tap walk, strength sets, pace, templates, repeat last), offline exercise library.
- Phase 2: weight and measurements (Body), mood with line-art faces, Water screen, line and bar charts, time filters, Progress hub.
- Phase 1: encrypted database, `log` model and repository, settings, units, Today dashboard with quick logging and timeline, water capture.
