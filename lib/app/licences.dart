import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Adds the bundled typefaces to the licence page; Flutter lists the Dart
/// packages itself.
void registerAppLicences() => LicenseRegistry.addLicense(() async* {
  yield LicenseEntryWithLineBreaks(const [
    'Inter',
    'Manrope',
  ], await rootBundle.loadString('assets/fonts/OFL.txt'));
});
