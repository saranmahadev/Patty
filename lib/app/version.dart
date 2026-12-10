/// The version shown in About. Release builds pass the full tag version
/// (for example `1.0.0-rc.3`) with `--dart-define=PATTY_VERSION=...`; the
/// default is the base version in pubspec.yaml (a test keeps them equal).
const appVersion = String.fromEnvironment(
  'PATTY_VERSION',
  defaultValue: '1.0.0',
);
