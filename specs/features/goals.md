# Goals

Purpose: measurable outcomes that update themselves from the logs. A goal is never edited by hand to record progress. Boards: `design/Goals.dc.html`, `NewGoal.dc.html`, `GoalDetail.dc.html`.

Kinds and the metrics each can use:

| Kind | Metrics | Current value |
| --- | --- | --- |
| target | weight (kg), waist (cm) | latest log since the start date, else the baseline |
| daily | calories, protein, water, sleep | today's total |
| weekly | workouts (sessions), workout minutes, water (ml) | this week's total (Monday start) |
| consistency | any tracker | days this week with a log of that tracker, against N days |

- [x] GOAL-1 A target goal stores the latest value at creation as its baseline, and progress runs from baseline to target, up or down
- [x] GOAL-2 A daily goal shows today's total against the target and the days it was met in the last 7
- [x] GOAL-3 A weekly goal counts this week (Monday start) against the target
- [x] GOAL-4 A consistency goal counts days with a log this week against N days
- [x] GOAL-5 Progress changes when a log is added, edited or deleted, with no manual step
- [x] GOAL-6 Pause, resume and complete; a completed goal keeps its completion date and moves to history
- [x] GOAL-7 Editing a goal keeps its baseline and start date
- [x] GOAL-8 A goal reaching 100% is offered for completion, never auto-closed
- [x] GOAL-9 The Goals tab lists active goals first, then paused, with a history section for completed ones
- [x] GOAL-10 The new-goal flow offers only metrics valid for the chosen kind
- [x] GOAL-11 Goal progress reads only a date window, never every log
- [x] GOAL-12 Today shows the first active goal with its progress
- [?] GOAL-13 Goals list, new goal and detail match the boards (visual check)
