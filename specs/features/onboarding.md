# Onboarding

Purpose: a first run that gets a new user to a useful Today screen in about a minute. Steps: Welcome, About you, Your aim, What to track, Targets, Starter pack, Reminders, Ready. It is a step process that cannot be skipped. Every step has a sensible default, so tapping Continue is always possible once the few required answers are given. Boards: `design/Welcome.dc.html`, `design/Profile.dc.html`, `design/Customise.dc.html`.

Rules: nothing is written until the last step, so going back leaves no trace. No computed calorie or weight recommendation is shown (that would be a medical claim); presets and the user's own numbers only.

## Criteria

- [x] ONB-1 A new install shows onboarding instead of Today, and Today cannot be reached until it is finished
- [x] ONB-2 There is no skip button; Back returns to the previous step and keeps the answers
- [x] ONB-3 Welcome states the offline, no-account promise and offers "I already have a backup"
- [x] ONB-4 Restoring a backup from Welcome loads it and finishes onboarding (the backup's own settings decide)
- [x] ONB-5 Your body (step 2, after About you; see profile.md) asks for units, height and current weight; Continue stays disabled until height and weight are valid
- [x] ONB-6 Your aim offers lose, maintain, gain or just track; lose and gain need a target weight on the correct side of the current weight
- [x] ONB-7 What to track sets the dashboard tiles; at least one stays selected
- [x] ONB-8 Starter pack shows habits and goals matched to what is tracked, pre-ticked, and the user can untick any
- [x] ONB-9 Targets offer water presets and calorie presets or the user's own number, with no recommendation
- [x] ONB-10 Reminders offers "No reminders" as a real choice; reminders are off unless chosen
- [x] ONB-11 Choosing reminders asks for notification permission, and a denial leaves them off with a clear message
- [x] ONB-12 With reminders chosen, a "Keep reminders reliable" row opens the battery dialog directly and shows whether it is allowed
- [x] ONB-13 Ready summarises the choices; Finish creates the first weight log, the aim goal with the starting weight as its baseline, the starter habits and goals, dashboard tiles, targets and reminders, then opens Today
- [x] ONB-14 Closing the app mid-way resumes at the same step with the answers kept
- [x] ONB-15 The finished flag is stored in settings and travels in backups; settings from before onboarding existed count as finished
- [x] ONB-16 Delete all data returns to onboarding
- [x] ONB-17 Settings can re-run the setup steps without deleting any data, and it then adds nothing twice
- [x] ONB-18 Every step works at large text size
- [x] ONB-19 Onboarding adds no network or camera permission; the one new permission is the optional battery request, with its reason in the allow-list
- [?] ONB-20 The battery dialog really opens and the status updates on a phone (needs a device)
- [?] ONB-21 The steps match the design boards in light and dark (needs a visual check on a device)
