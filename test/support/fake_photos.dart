import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:patty/photos/photo_picker.dart';
import 'package:patty/photos/photo_vault.dart';

/// A small JPEG, optionally carrying EXIF (a camera make) to be stripped.
Uint8List testJpeg({int w = 300, int h = 200, bool exif = false}) {
  final im = img.Image(width: w, height: h);
  img.fill(im, color: img.ColorRgb8(30, 120, 80));
  if (exif) im.exif.imageIfd.make = 'TestCam';
  return Uint8List.fromList(img.encodeJpg(im, quality: 90));
}

class MemoryPhotoVault implements PhotoVault {
  final files = <String, (Uint8List, Uint8List)>{};

  @override
  Future<void> put(String id, Uint8List full, Uint8List thumb) async =>
      files[id] = (full, thumb);

  @override
  Future<Uint8List?> read(String id, {bool thumb = false}) async {
    final f = files[id];
    return f == null ? null : (thumb ? f.$2 : f.$1);
  }

  @override
  Future<void> delete(String id) async => files.remove(id);

  @override
  Future<Set<String>> ids() async => files.keys.toSet();
}

class FakePicker implements PhotoPicker {
  Uint8List? next;
  final asked = <PhotoSource>[];

  @override
  Future<Uint8List?> pick(PhotoSource source) async {
    asked.add(source);
    return next;
  }
}
