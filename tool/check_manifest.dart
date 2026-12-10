import 'dart:io';

/// Permissions Patty may ask for, each with its reason.
const allowedPermissions = <String, String>{
  'android.permission.USE_BIOMETRIC': 'app lock with fingerprint or face',
  'android.permission.POST_NOTIFICATIONS':
      'optional reminders (off by default)',
  'android.permission.RECEIVE_BOOT_COMPLETED':
      'restore scheduled reminders after reboot',
  'android.permission.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS':
      'optional: ask to run in the background so reminders arrive on time',
  'android.permission.SCHEDULE_EXACT_ALARM': 'none; must stay absent',
  'android.permission.health.READ_WEIGHT':
      'bring in weight from Health Connect (optional, off by default)',
  'android.permission.health.WRITE_WEIGHT':
      'send weight to Health Connect (optional, off by default)',
  'android.permission.health.READ_BODY_FAT':
      'bring in body fat from Health Connect (optional, off by default)',
  'android.permission.health.WRITE_BODY_FAT':
      'send body fat to Health Connect (optional, off by default)',
  'android.permission.health.READ_HYDRATION':
      'bring in hydration from Health Connect (optional, off by default)',
  'android.permission.health.WRITE_HYDRATION':
      'send hydration to Health Connect (optional, off by default)',
  'android.permission.health.READ_SLEEP':
      'bring in sleep from Health Connect (optional, off by default)',
  'android.permission.health.WRITE_SLEEP':
      'send sleep to Health Connect (optional, off by default)',
  'android.permission.health.READ_EXERCISE':
      'bring in exercise from Health Connect (optional, off by default)',
  'android.permission.health.WRITE_EXERCISE':
      'send exercise to Health Connect (optional, off by default)',
  'android.permission.health.READ_DISTANCE':
      'bring in distance from Health Connect (optional, off by default)',
  'android.permission.health.WRITE_DISTANCE':
      'send distance to Health Connect (optional, off by default)',
  'android.permission.health.READ_NUTRITION':
      'bring in nutrition from Health Connect (optional, off by default)',
  'android.permission.health.WRITE_NUTRITION':
      'send nutrition to Health Connect (optional, off by default)',
};

/// The Health Connect permissions the manifest may declare, and no others.
final healthPermissions = allowedPermissions.keys
    .where((k) => k.startsWith('android.permission.health.'))
    .toSet();

/// The `android.permission.health.*` permissions declared in [manifestXml].
Set<String> declaredHealthPermissions(String manifestXml) => RegExp(
  r'<uses-permission[^>]*android:name="(android\.permission\.health\.[^"]+)"',
).allMatches(manifestXml).map((m) => m.group(1)!).toSet();

/// Permissions that must never appear in Patty's release manifest.
const forbiddenPermissions = [
  'android.permission.INTERNET',
  'android.permission.ACCESS_NETWORK_STATE',
  'android.permission.ACCESS_FINE_LOCATION',
  'android.permission.ACCESS_COARSE_LOCATION',
  'android.permission.READ_CONTACTS',
  'android.permission.READ_SMS',
  'android.permission.READ_CALL_LOG',
  'android.permission.CAMERA',
  'android.permission.RECORD_AUDIO',
  'com.google.android.gms.permission.AD_ID',
];

/// Returns the forbidden permissions declared in [manifestXml].
List<String> findForbiddenPermissions(String manifestXml) {
  final declared = RegExp(r'<uses-permission[^>]*android:name="([^"]+)"')
      .allMatches(manifestXml)
      .map((m) => m.group(1)!)
      .toSet();
  return [
    for (final p in forbiddenPermissions)
      if (declared.contains(p)) p,
  ];
}

void main(List<String> args) {
  final target = args.isEmpty ? 'android/app/src/main' : args.first;
  final files = FileSystemEntity.isDirectorySync(target)
      ? Directory(target)
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('AndroidManifest.xml'))
            .toList()
      : [File(target)];
  var bad = false;
  for (final f in files) {
    final xml = f.readAsStringSync();
    final extra = declaredHealthPermissions(xml).difference(healthPermissions);
    for (final p in extra) {
      stderr.writeln('${f.path}: unexpected health permission $p');
      bad = true;
    }
    final found = findForbiddenPermissions(xml);
    for (final p in found) {
      stderr.writeln('${f.path}: forbidden permission $p');
      bad = true;
    }
  }
  if (bad) exit(1);
  stdout.writeln('manifest ok (${files.length} file(s))');
}
