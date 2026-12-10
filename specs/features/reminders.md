# Reminders

Purpose: optional nudges to log. Off by default. No motivation, no streak or achievement wording, no health numbers in the text. Boards: `design/Reminders.dc.html`.

Daily reminders for weight, water, meals, sleep and mood, plus one per habit. Scheduling goes through a seam so tests use a fake; delivery uses inexact daily alarms, so no exact-alarm permission is needed.

- [x] REM-1 With nothing enabled, nothing is scheduled
- [x] REM-2 Turning a reminder on asks for notification permission, then schedules it daily at the chosen time
- [x] REM-3 Each reminder has its own time and switch; changing the time reschedules only that one
- [x] REM-4 Turning a reminder off cancels only that one
- [x] REM-5 A habit with a reminder schedules it; archiving or deleting the habit cancels it
- [x] REM-6 Notification text is plain and never contains a number, a streak or praise (a habit's own name is shown as the user wrote it)
- [x] REM-7 If permission is refused the reminder stays off and the user is told why
- [x] REM-8 After a restore or delete-all, schedules are rebuilt from the settings and habits
- [x] REM-9 The Reminders screen lists the five reminders and per-habit times, all off by default
- [?] REM-10 Notifications arrive on a real device at the set time (needs a phone)
