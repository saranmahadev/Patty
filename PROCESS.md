# Process

The specs describe the application. Code follows the specs. Git records both.

## The loop (one pass per slice)

A slice is the smallest usable piece, for example "log water and see today's total".

1. **Spec.** Write or update the spec in `specs/`. Commit it alone: `spec(water): ...`.
2. **Test.** Write tests named after the criterion IDs (`WAT-1`, `WAT-2`, ...).
3. **Build.** Implement in Flutter. Calculations stay in `lib/domain`, pure Dart.
4. **Gate.** All must pass:
   - `flutter analyze` with no issues
   - `flutter test`
   - `flutter build apk --debug`
   - `scripts/spec_check.sh` (every `done` criterion has a test)
5. **Close.** Mark the criteria `done` in the spec, tick the roadmap, commit `feat(water): ...`, push.
6. **Check design.** Compare against the board in `specs/design`, light and dark.

If code must differ from a spec, change the spec first in its own commit. They never disagree.

## Spec format

Each feature file has: purpose, screens, data, edge cases and numbered criteria.

```
- [x] WAT-1 One tap on 250 ml adds a 250 ml entry and updates the total
- [ ] WAT-2 ...
```

`[x]` done, `[ ]` todo, `[?]` implemented but unverified (needs a device).

## Git

- Branch: `claude/health-tracker-design-ku0kwb`. No other branch, no pull request, merge or force-push without being asked.
- Small commits with prefixes: `spec`, `feat`, `test`, `fix`, `chore`, `docs`.
- Push after every slice. Tag each finished phase `phase-N`.

## Checkpoints

- Report after each phase: what works, what the tests cover, what could not be verified.
- Stop and ask only at the end of a phase or for a real decision, recorded in `specs/decisions/`.

## Rules

- No feature outside the roadmap without asking.
- Every number on screen comes from stored data.
- No network permission, analytics or tracking libraries.
- Migrations never drop user data.
- Anything that cannot be verified here (device, biometrics) is marked `[?]`.
