# 0005 Licence and releases

Status: decided.

**Licence.** MIT. Short, permissive, and fits an open-source personal utility. See `LICENSE`.

**Releases.** A new `version:` in `pubspec.yaml` on `main` is released once by `.github/workflows/release.yml`: gates, signed APK and Play bundle, and a GitHub Release. (Until 1.0.0 every merge published an `-rc.N` pre-release.)

**Signing.** Releases are signed with the release key held in the repository secrets.
