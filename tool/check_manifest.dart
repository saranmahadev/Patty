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
};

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
    final found = findForbiddenPermissions(f.readAsStringSync());
    for (final p in found) {
      stderr.writeln('${f.path}: forbidden permission $p');
      bad = true;
    }
  }
  if (bad) exit(1);
  stdout.writeln('manifest ok (${files.length} file(s))');
}
