# Store and site

| What | Where | Made by |
|---|---|---|
| Listing texts and Play Console answers | `listing.md` | by hand |
| Feature graphic, icon | `feature-graphic.png`, `icon-512.png` | `node design/store/render.cjs` |
| Phone screenshots | `screenshots/` | `SHOTS=build/shots flutter test --run-skipped --tags shots test/store/shots_test.dart`, then copied from `build/shots/store` |
| Site and privacy policy | `site/` | by hand; plain files |

`test/store/site_test.dart` checks sizes, lengths, links and that the policy covers every permission.

## Putting the site online

The app and the listing link to `https://patty.saranmahadev.in/privacy.html`, so this comes before the first upload to Play.

1. DNS for `saranmahadev.in`: a `CNAME` record, `patty` to `saranmahadev.github.io`. It now points to an older Patty site on Firebase, so replace that record and remove the domain from the Firebase project.
2. Repository Settings, Pages: Source "GitHub Actions", Custom domain `patty.saranmahadev.in`, then Enforce HTTPS when the certificate is ready.
3. Repository Settings, General: make `main` the default branch. It is still `claude/health-tracker-design-ku0kwb`, and Pages only deploys from the default branch unless its environment says otherwise.
4. Merge to `main`, which runs the **Site** workflow.

With GitHub Actions as the source, GitHub reads the domain from Settings; `site/CNAME` only records it.

## The bundle for Play

Once the signing secrets are set (README, Signing), the **Release** workflow also keeps `app-release.aab` as the artifact `patty-play-bundle`. Upload that file in Play Console and keep Play App Signing on. The build number is the workflow run number, so it rises by itself.
