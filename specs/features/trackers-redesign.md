# Trackers: hub and a signature layout per tracker

Approved design: `specs/design/proposals/2026-12-trackers-habits-settings.html`. Each tracker opens with its own top section instead of a shared template; the existing stats, charts, history and time filters stay below it. Reads stay in the screen's date window.

## Hub
- [ ] TRK-1 The Trackers screen has a round icon-only Insights button at the top right (semantic label "Insights", at least 40 px, no text, badge or count) that opens Insights, and no Insights row in the list.
- [ ] TRK-2 Each tracker row shows one figure from the last 30 days: Body the latest weight, Nutrition today's calories, Water today's total against the target, Sleep the last night, Workout the sessions in the last 7 days, Mood the latest mood; "Nothing yet" when there is none.

## Signatures
- [ ] TRK-3 Body opens with a journey track from the start weight of the period through now to the target (or no target marker without one) and a weigh-in stepper (minus, plus, Save) that logs the weight in the user's units.
- [ ] TRK-4 Nutrition opens with a calorie ring for today against the target and bars for protein, carbs, fat and fibre.
- [ ] TRK-5 Water opens with a glass that fills with today's total, the percentage and remaining amount, and one-tap quick-add buttons for the configured serving sizes plus Custom.
- [ ] TRK-6 Sleep opens with a 24-hour dial showing last night's bedtime to wake-up with the duration in the middle.
- [ ] TRK-7 Workout opens with the week as seven day columns Monday to Sunday marking days with a session, with the sessions and minutes this week.
- [ ] TRK-8 Mood opens with five faces that log a mood in one tap, and a month calendar shading each day by that day's mood (no red, no health score).
- [ ] TRK-9 Every signature section has a spoken summary for screen readers and works at large text size.
- [?] TRK-10 The trackers match the approved design in light and dark on a phone.

Not in this version: the Weight/Measures/Photos tab split on Body, meal sections with a plus each and a day switcher on Nutrition, and the 7-night bar view on Sleep. Their content still exists lower on the screens.
