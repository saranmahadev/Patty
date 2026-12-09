# Reminders

Purpose: optional nudges to log. Off by default. No motivation, no streak or achievement wording, no health numbers in the text. Boards: `design/Reminders.dc.html`.

Daily reminders for weight, water, meals, sleep and mood, plus one per habit. Scheduling goes through a seam so tests use a fake; delivery uses inexact daily alarms, so no exact-alarm permission is needed.

- [ ] REM-1 With nothing enabled, nothing is scheduled
- [ ] REM-2 Turning a reminder on asks for notification permission, then schedules it daily at the chosen time
- [ ] REM-3 Each reminder has its own time and switch; changing the time reschedules only that one
- [ ] REM-4 Turning a reminder off cancels only that one
- [ ] REM-5 A habit with a reminder schedules it; archiving or deleting the habit cancels it
- [ ] REM-6 Notification text is plain and never contains a number, a streak or praise
- [ ] REM-7 If permission is refused the reminder stays off and the user is told why
- [ ] REM-8 After a restore or delete-all, schedules are rebuilt from the settings and habits
- [ ] REM-9 The Reminders screen lists the five reminders and per-habit times, all off by default
- [?] REM-10 Notifications arrive on a real device at the set time (needs a phone)
