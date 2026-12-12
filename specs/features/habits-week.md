# Habits, week first

The Habits tab answers "am I on track today and this week" before "how was the year". Approved design: `specs/design/proposals/2026-12-trackers-habits-settings.html`, option A.

- [ ] HW-1 The tab opens with a ring "n of m done today" and a line "This week: x% of your plan, k to go". Habits skipped today are left out of m.
- [ ] HW-2 Each habit row shows its ring, name, the week's count (done/goal), a streak in plain words ("5 day streak", "1 day streak", none at 0) and seven dots Monday to Sunday: done filled, skipped dashed, missed empty, days after today faint, today outlined until done.
- [ ] HW-3 Plan maths: a daily habit plans every day of this week from its start date, minus skipped days; a weekly habit plans its times a week. Done counts are capped at the plan. The week percentage is done over planned across all habits, rounded; "to go" is planned minus done.
- [ ] HW-4 Marking a ring done updates the ring, the dot, the count and the top ring at once.
- [ ] HW-5 The year grid, habit picker and figures sit under a "Year" heading, in plain words: Streak, Best streak, Days in full, Last 30 days.
- [ ] HW-6 With no habits the tab explains what a habit is and shows no ring and no grid.
- [ ] HW-7 Reads stay in the 52-week window.
- [?] HW-8 The tab matches the approved design in light and dark on a phone.
