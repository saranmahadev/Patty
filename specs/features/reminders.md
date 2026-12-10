# Reminders

Purpose: optional nudges to log. Off by default. No motivation, no streak or achievement wording, no health numbers in the text. Boards: `design/Reminders.dc.html`.

Reminders for weight, water, meals, sleep and mood, plus one per habit. Scheduling goes through a seam so tests use a fake; delivery uses inexact alarms, so no exact-alarm permission is needed.

Phase 10 (Reminders 2.0): each tracker reminder has up to three times and chosen weekdays. Patty schedules the next seven days of occurrences and re-plans whenever settings change, the app opens or resumes, or a log is added, so a reminder is skipped when the thing is already logged today. Habit reminders stay simple daily alarms. Notification actions log or snooze without opening the app.

- [x] REM-1 With nothing enabled, nothing is scheduled
- [x] REM-2 Turning a reminder on asks for notification permission, then schedules its occurrences for the next seven days at the chosen time
- [x] REM-3 Each reminder has its own times and switch; changing a time reschedules only that one
- [x] REM-4 Turning a reminder off cancels only that one
- [x] REM-5 A habit with a reminder schedules it; archiving or deleting the habit cancels it
- [x] REM-6 Notification title and text are plain and never contain a number, a streak or praise (a habit's own name is shown as the user wrote it); an action button may show a serving size
- [x] REM-7 If permission is refused the reminder stays off and the user is told why
- [x] REM-8 After a restore or delete-all, schedules are rebuilt from the settings and habits
- [x] REM-9 The Reminders screen lists the five reminders and per-habit times, all off by default
- [ ] REM-11 A reminder can have up to three times a day; more are refused
- [ ] REM-12 A reminder can be limited to chosen weekdays; at least one weekday stays chosen
- [ ] REM-13 Existing settings with one time per reminder keep working and become a single time on every day
- [ ] REM-14 Quiet hours (start and end, may cross midnight) silence any occurrence inside them; off by default
- [ ] REM-15 With "skip when already logged" on (default), today's occurrences are not scheduled once that tracker has a log today, and come back if the log is deleted
- [ ] REM-16 Adding a log re-plans at once without the user opening Reminders
- [ ] REM-17 "Not today" cancels the rest of today for that reminder and survives a re-plan; tomorrow is unaffected
- [ ] REM-18 Snooze schedules one extra notification ten minutes later
- [ ] REM-19 Water, weight, meals, sleep and mood each have their own notification channel
- [ ] REM-20 Water reminders offer "Log N ml" using the user's serving; mood reminders offer Good and Okay; every reminder offers Snooze; the actions log or snooze without opening the app and then re-plan
- [ ] REM-21 Reliability: the Reminders screen shows whether Patty may run in the background, offers the direct dialog, a link to Patty's app settings for phone-maker lists, and a banner while reminders are on but background running is not allowed
- [ ] REM-22 "Send a test reminder" schedules one notification one minute from now and tells the user it is coming
- [ ] REM-23 The Reminders screen edits times, weekdays, quiet hours and skip-when-logged, and marks times that quiet hours would silence
- [?] REM-24 Actions and snooze work from the notification while the app is closed (needs a phone)
- [?] REM-10 Notifications arrive on a real device at the set time (needs a phone)
