import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

enum PhotoSource { camera, gallery }

/// Gets an image from the system camera or gallery app. Both are separate
/// apps that hand the picture back, so Patty needs no camera permission.
abstract class PhotoPicker {
  /// The image bytes, or null if the user cancelled.
  Future<Uint8List?> pick(PhotoSource source);
}

class SystemPhotoPicker implements PhotoPicker {
  final _picker = ImagePicker();

  @override
  Future<Uint8List?> pick(PhotoSource source) async {
    try {
      final x = await _picker.pickImage(
        source: source == PhotoSource.camera
            ? ImageSource.camera
            : ImageSource.gallery,
      );
      return x == null ? null : await x.readAsBytes();
    } catch (_) {
      return null;
    }
  }
}
