# Process

Specs describe the application, tests pin the behaviour, code follows. This is modelled on the working agreement of the sibling project Moment: strict test-first, small slices, a gate before every phase closes.

## The loop (one pass per slice)

A slice is the smallest usable piece, for example "log water and see today's total".

1. **Spec.** Write or update the feature spec in `specs/features/`. Commit alone: `spec(water): ...`.
2. **Red.** Write the tests, named after the criterion IDs (`WAT-1`, ...). Commit: `test(water): ...`. This commit is allowed to fail.
3. **Green.** Write the least code that passes. Commit: `feat(water): ...`, with the criteria ticked `[x]` in the spec and the roadmap updated. Refactors get their own `refactor:` commit and never change behaviour.
4. **Gate.** Before pushing, all of these pass:
   - `dart format --set-exit-if-changed lib test tool`
   - `flutter analyze` (no issues)
   - `flutter test`
   - `dart run tool/check_manifest.dart`
   - `scripts/spec_check.sh` (every `[x]` criterion has a test)
5. **Push** after each green slice.

If the code must differ from a spec, change the spec first in its own commit. They never disagree.

## Spec format

Each feature file: purpose, screens, data, edge cases, numbered criteria.

```
- [x] WAT-1 One tap on a serving logs it and the total updates
- [ ] WAT-2 ...
```

`[x]` done and tested, `[ ]` todo, `[?]` built but unverified (needs a device, an emulator or a real person).

## Phase exit gate

A phase closes only when its exit gate in `ROADMAP.md` is met and the full gate above passes, plus `flutter build apk --debug`. Then: update `CHANGELOG.md`, tag `phase-N` (tags may not reach the remote from this environment; say so in the report), and report: what works, what the tests cover, what is `[?]`.

## Git

- One branch: `claude/health-tracker-design-ku0kwb`. No other branch, pull request, merge or force-push unless asked.
- Conventional Commits: `type(scope): summary`, imperative, 72 characters or fewer. Types: `feat fix test refactor spec docs chore ci build`.
- Never commit generated `*.g.dart` files, keys, user data.

## Rules (enforced by tests where possible)

- No network permission, analytics or tracking. `tool/check_manifest.dart` and `PRIV-*` tests guard it.
- Screens never write a colour; they read `PattyTokens`.
- A screen reads a page, a date window or a count, never every log to show a few.
- Every number on screen comes from stored data; every device-facing package sits behind an interface with a fake in `test/`.
- A new log type goes into backup, export, history and Trash before it is offered in the capture sheet.
- Migrations are additive; never drop user tables.
- Insights are observations, never causes or medical claims. No health score.
- Anything not verifiable here (device, biometrics) is marked `[?]`.

## Checkpoints

Report at the end of each phase. Stop and ask only for real decisions, recorded in `specs/decisions/`.

## Release flow

Work happens on a branch and reaches `main` through a pull request that passes CI. The merge runs the Release workflow, which publishes the next `-rc` pre-release with the APK attached. See `README.md` and `specs/decisions/0005-licence-and-releases.md`.
