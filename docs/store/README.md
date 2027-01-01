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

1. In your Firebase project, Hosting, add a site named `patty-saranmahadev`. If the name is taken, pick another and put it in `firebase.json`.
2. On that site, add the custom domain `patty.saranmahadev.in` and create the DNS records Firebase shows.
3. In this repository's Settings, Secrets and variables, Actions: add the variable `FIREBASE_PROJECT_ID` and the secret `FIREBASE_SERVICE_ACCOUNT` (a service account JSON key with the Firebase Hosting Admin role).
4. Merge to `main`. The **Site** workflow deploys on every change to `site/`.

## The bundle for Play

Once the signing secrets are set (README, Signing), the **Release** workflow also keeps `app-release.aab` as the artifact `patty-play-bundle`. Upload that file in Play Console and keep Play App Signing on. The build number is the workflow run number, so it rises by itself.
