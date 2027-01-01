import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The site (site/, published to Firebase Hosting) and the images and texts for
/// Google Play (docs/store/).
void main() {
  const host = 'patty.saranmahadev.in';
  String read(String path) => File(path).readAsStringSync();
  final pages = {
    for (final name in ['index.html', 'privacy.html']) name: read('site/$name'),
  };

  /// What a page or style sheet fetches by itself, links aside.
  Iterable<String> loaded(String source) sync* {
    for (final m in RegExp(
      '(?:src|srcset|poster)="([^"]+)"',
    ).allMatches(source)) {
      yield m[1]!;
    }
    for (final m in RegExp('<link[^>]+>').allMatches(source)) {
      if (m[0]!.contains('rel="canonical"')) continue;
      yield RegExp('href="([^"]+)"').firstMatch(m[0]!)![1]!;
    }
    for (final m in RegExp(r'url\("([^"]+)"\)').allMatches(source)) {
      yield m[1]!;
    }
  }

  test('STORE-3 the site loads only its own files, and all are there', () {
    for (final source in [...pages.values, read('site/style.css')]) {
      for (final url in loaded(source)) {
        expect(url, isNot(contains('//')));
        expect(File('site/$url').existsSync(), isTrue, reason: url);
      }
    }
  });

  test('STORE-3 the site is published at its own address', () {
    final hosting = read('firebase.json');
    expect(hosting, contains('"site": "patty-saranmahadev"'));
    expect(hosting, contains('"public": "site"'));
    expect(pages['index.html'], contains('href="https://$host/"'));
    expect(
      read('.github/workflows/site.yml'),
      contains('action-hosting-deploy'),
    );
  });

  test('STORE-2 the app, the site and the listing name one policy', () {
    const address = '$host/privacy.html';
    for (final path in [
      'android/app/src/main/kotlin/dev/patty/patty/PermissionsRationaleActivity.kt',
      'site/privacy.html',
      'docs/store/listing.md',
    ]) {
      expect(read(path), contains('https://$address'), reason: path);
    }
    expect(read('lib/settings/privacy_policy.dart'), contains(address));
  });

  test('STORE-2 the policy covers every permission asked for', () {
    final manifest = read('android/app/src/main/AndroidManifest.xml');
    final policy = pages['privacy.html']!;
    const words = {
      'USE_BIOMETRIC': 'Fingerprint or face',
      'POST_NOTIFICATIONS': 'Notifications',
      'RECEIVE_BOOT_COMPLETED': 'Run at start-up',
    };
    for (final m in RegExp(
      r'<uses-permission android:name="android\.permission\.([\w.]+)"',
    ).allMatches(manifest)) {
      final word = m[1]!.startsWith('health.') ? 'Health Connect' : words[m[1]];
      expect(word, isNotNull, reason: m[1]);
      expect(policy, contains(word), reason: m[1]);
    }
    expect(manifest, isNot(contains('android.permission.INTERNET')));
    expect(policy, contains('no internet permission'));
  });

  test('STORE-4 the images are the sizes Google Play takes', () {
    // Width, height and colour type sit at fixed places in a PNG; type 2 has
    // no transparency.
    (int, int, int) png(String path) {
      final b = File(path).readAsBytesSync().buffer.asByteData();
      return (b.getUint32(16), b.getUint32(20), b.getUint8(25));
    }

    expect(png('docs/store/feature-graphic.png'), (1024, 500, 2));
    expect(png('docs/store/icon-512.png'), (512, 512, 2));
    final shots = Directory('docs/store/screenshots').listSync();
    expect(shots.length, inInclusiveRange(4, 8));
    for (final shot in shots) {
      final (width, height, _) = png(shot.path);
      expect((width, height), (1080, 1920), reason: shot.path);
    }
  });

  test('STORE-4 the listing texts fit their limits', () {
    final parts = read('docs/store/listing.md')
        .split(RegExp('^## ', multiLine: true));
    for (final (title, most) in [
      ('Name', 30),
      ('Short description', 80),
      ('Full description', 4000),
    ]) {
      final part = parts.firstWhere((p) => p.startsWith('$title\n'));
      final text = part.substring(title.length).trim();
      expect(text.length, inInclusiveRange(1, most), reason: title);
    }
  });

  test('STORE-1 Android copies none of the data off the phone', () {
    expect(
      read('android/app/src/main/AndroidManifest.xml'),
      allOf(
        contains('android:allowBackup="false"'),
        contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
      ),
    );
    final rules = read(
      'android/app/src/main/res/xml/data_extraction_rules.xml',
    );
    for (final way in ['cloud-backup', 'device-transfer']) {
      final part = rules.substring(
        rules.indexOf('<$way>'),
        rules.indexOf('</$way>'),
      );
      for (final domain in ['root', 'file', 'database', 'sharedpref']) {
        expect(part, contains('exclude domain="$domain"'), reason: way);
      }
    }
  });
}
