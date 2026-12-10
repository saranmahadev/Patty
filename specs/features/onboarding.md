# Onboarding

Purpose: a first run that gets a new user to a useful Today screen in about a minute. It is a step process that cannot be skipped. Every step has a sensible default, so tapping Continue is always possible once the few required answers are given. Boards: `design/Welcome.dc.html`, `design/Profile.dc.html`, `design/Customise.dc.html`.

Rules: nothing is written until the last step, so going back leaves no trace. No computed calorie or weight recommendation is shown (that would be a medical claim); presets and the user's own numbers only.

## Criteria

- [ ] ONB-1 A new install shows onboarding instead of Today, and Today cannot be reached until it is finished
- [ ] ONB-2 There is no skip button; Back returns to the previous step and keeps the answers
- [ ] ONB-3 Welcome states the offline, no-account promise and offers "I already have a backup"
- [ ] ONB-4 Restoring a backup from Welcome loads it and finishes onboarding (the backup's own settings decide)
- [ ] ONB-5 About you asks for units, height and current weight; Continue stays disabled until height and weight are valid
- [ ] ONB-6 Your aim offers lose, maintain, gain or just track; lose and gain need a target weight on the correct side of the current weight
- [ ] ONB-7 What to track sets the dashboard tiles; at least one stays selected
- [ ] ONB-8 Starter pack shows habits and goals matched to what is tracked, pre-ticked, and the user can untick any
- [ ] ONB-9 Targets offer water presets and calorie presets or the user's own number, with no recommendation
- [ ] ONB-10 Reminders offers "No reminders" as a real choice; reminders are off unless chosen
- [ ] ONB-11 Choosing reminders asks for notification permission, and a denial leaves them off with a clear message
- [ ] ONB-12 With reminders chosen, a "Keep reminders reliable" row opens the battery dialog directly and shows whether it is allowed
- [ ] ONB-13 Ready summarises the choices; Finish creates the first weight log, the aim goal with the starting weight as its baseline, the starter habits and goals, dashboard tiles, targets and reminders, then opens Today
- [ ] ONB-14 Closing the app mid-way resumes at the same step with the answers kept
- [ ] ONB-15 The finished flag is stored in settings and travels in backups; settings from before onboarding existed count as finished
- [ ] ONB-16 Delete all data returns to onboarding
- [ ] ONB-17 Settings can re-run the setup steps without deleting any data, and it then adds nothing twice
- [ ] ONB-18 Every step works at large text size and with the dark theme
- [ ] ONB-19 Onboarding adds no network or camera permission
