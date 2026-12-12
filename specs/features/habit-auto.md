# Habits follow your logs, and a clearer year view

A habit tied to a tracker (its category: Weight, Body, Nutrition, Water, Sleep, Workout or Mood) is done for a day as soon as that tracker has a log that day, so its ring changes by itself. The year section is rebuilt so it is readable in light and dark.

## Auto-complete
- [ ] AUTO-1 A habit whose category has a log today is marked done for today; a habit with no log, a day with only an unrelated log, or a habit that has not started yet is left alone.
- [ ] AUTO-2 Weight habits follow weigh-ins, Body habits measurements, Nutrition food, Water water, Sleep sleep, Workout workouts, Mood mood.
- [ ] AUTO-3 A day the person already marked done or skipped is never changed, and a habit the person undoes stays undone for the rest of the session even if more logs arrive.
- [ ] AUTO-4 Deleting the log later does not undo the habit (no punishment).
- [ ] AUTO-5 A new log made while the app is open completes the habit within a moment, and the rings on Habits update without leaving the screen.

## Year section
- [ ] YEAR-1 The Year section shows a month calendar of the selected habit (or all habits): one circle per day, filled when everything scheduled was done, partly shaded when some was, outlined and dashed when skipped, faint and empty when nothing was done, and nothing for days before the habit began or after today. Today has a ring around it. Arrows move between months, never past the current month or before the first week of the window.
- [ ] YEAR-2 Under the calendar the 52-week grid stays, with empty cells that can be seen in light and dark and a month label that is never cut off.
- [ ] YEAR-3 Choosing a habit is a single scrolling row of compact chips (All first), not a stack of full-width bars.
- [?] YEAR-4 The new year section looks right on a phone in light and dark.
