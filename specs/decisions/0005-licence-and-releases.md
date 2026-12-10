# 0005 Licence and releases

Status: decided.

**Licence.** MIT. Short, permissive, and fits an open-source personal utility. See `LICENSE`.

**Releases.** A merge to `main` runs `.github/workflows/release.yml`, which re-runs the quality gates, builds the release APK and publishes a GitHub pre-release. Versions are computed in the workflow from `pubspec.yaml` and the existing tags, so no bot commits back to `main`: the base is `version:` in pubspec, each merge becomes the next `-rc.N`, and a manual run with *stable* publishes the plain version and moves the base on to the next patch.

**Signing.** Until testing on a real device is done, APKs are signed with the debug key. Real signing needs a keystore stored as repository secrets and is tracked in `ROADMAP.md`. Debug-signed builds cannot be updated in place by a later release-signed build, so testers will need to uninstall once.
