# Redesign: quick-log ring, check-ring habits, Habits tab

Purpose: one round plus on Today replaces the Quick logging row; habit status reads at a glance without the word "Pending"; the fourth tab becomes Habits with a year grid. Approved proposal: `design/proposals/2026-12-quick-log-and-habits.html` (habit status style A, the check ring).

## Quick log ring
- [x] QL-1 Today has a round plus button in the top right labelled "Quick log"; the Quick logging row is gone from Today
- [x] QL-2 Tapping it opens a ring of the six trackers (Weight, Food, Water, Sleep, Workout, Mood), each a labelled button at least 48 px across
- [x] QL-3 Choosing a tracker closes the ring and opens that tracker's log screen or sheet
- [x] QL-4 The close button, a tap outside the ring or Back closes it without opening anything
- [x] QL-5 With reduced motion the ring appears at once, still usable

## Habit status: check ring
- [x] HS-1 A habit's status is a ring: empty when due, a filled check when done, a dashed ring with a dash when skipped, a pale ring when missed. The word "Pending" appears nowhere
- [x] HS-2 Tap toggles done and undo; long press skips and unskips; every ring has a spoken label naming the habit and its state and offers both actions

## Habits tab
- [x] NAV-1 The fourth tab is Habits (it replaces Goals). It opens on Habits with a Habits | Goals switch; the Goals list and its screens are unchanged
- [x] NAV-2 Habits no longer appear on Today; the active goal still does

## Year grid
- [x] GRID-1 The grid covers 52 weeks, Monday first, ending with the current week; days after today and days before a habit starts are empty
- [x] GRID-2 All habits: a day's level (0 to 4) is the share of that day's scheduled habits that were done (under 40 percent is 1, under 70 is 2, under 100 is 3); 100 percent is level 4 and is drawn as a circle; a day where every scheduled habit was skipped is a skipped cell
- [x] GRID-3 A weekly habit counts on a day only when it was done or skipped that day
- [x] GRID-4 One habit selected: done is level 4, skipped is a skipped cell, anything else on or after its start is missed (level 0, not red)
- [x] GRID-5 Streaks: for All, a day is kept at 70 percent or more done, or when all was skipped, and an open today never breaks the streak; for one habit it is the habit's own streak. Longest, full days and the last-30-days rate come from the same data
- [x] GRID-6 Every figure comes from stored days; with no habits the tab says what a habit is and shows no grid or numbers
- [x] GRID-7 The grid has a spoken summary of the selected view
- [x] GRID-8 Reads use a 52-week window of habit days, never the whole table
- [?] GRID-9 The ring, the grid and the Habits tab match the approved proposal in light and dark (visual check on a device)
