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

1. In the Firebase project `stride-11129`, Hosting, add a site named `patty-saranmahadev`. If the name is taken, pick another and put it in `firebase.json`.
2. On that site, add the custom domain `patty.saranmahadev.in` and create the DNS records Firebase shows.
3. In this repository's Settings, Secrets and variables, Actions: add the secret `FIREBASE_SERVICE_ACCOUNT` (a JSON key of `github-deployer@stride-11129.iam.gserviceaccount.com`).
4. Merge to `main`. The **Site** workflow deploys on every change to `site/`.

## Releasing

Raise `version:` in `pubspec.yaml` (and the number after `+`), add a `## x.y.z` entry at the top of `CHANGELOG.md`, and merge to `main`. The **Release** workflow publishes `patty.apk` on GitHub, which the site's download button picks up, and keeps the Play bundle as the artifact `patty-play-bundle`. The **Site** workflow rebuilds the changelog page.
