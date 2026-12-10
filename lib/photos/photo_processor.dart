import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

class ProcessedPhoto {
  const ProcessedPhoto({
    required this.full,
    required this.thumb,
    required this.width,
    required this.height,
  });
  final Uint8List full, thumb;
  final int width, height;
}

/// Turns a picked image into what Patty stores: a JPEG at most
/// [fullEdge] px on its long edge and a [thumbEdge] px thumbnail, with EXIF
/// and location data removed.
abstract class PhotoProcessor {
  static const fullEdge = 1600;
  static const thumbEdge = 320;

  /// Throws [FormatException] if [raw] is not an image.
  Future<ProcessedPhoto> process(Uint8List raw);

  /// A thumbnail of an already processed photo.
  Future<Uint8List> thumbnail(Uint8List jpeg);
}

class ImagePhotoProcessor implements PhotoProcessor {
  /// Work runs in a separate isolate so the screen stays smooth; tests turn
  /// that off.
  ImagePhotoProcessor({this.inIsolate = true});
  final bool inIsolate;

  @override
  Future<ProcessedPhoto> process(Uint8List raw) => inIsolate
      ? Isolate.run(() => _process(raw))
      : Future(() => _process(raw));

  @override
  Future<Uint8List> thumbnail(Uint8List jpeg) =>
      inIsolate ? Isolate.run(() => _thumb(jpeg)) : Future(() => _thumb(jpeg));
}

img.Image _fit(img.Image im, int edge) {
  final long = im.width > im.height ? im.width : im.height;
  if (long <= edge) return im;
  return im.width >= im.height
      ? img.copyResize(
          im,
          width: edge,
          interpolation: img.Interpolation.average,
        )
      : img.copyResize(
          im,
          height: edge,
          interpolation: img.Interpolation.average,
        );
}

Uint8List _encode(img.Image im, int quality) {
  im.exif = img.ExifData();
  return Uint8List.fromList(img.encodeJpg(im, quality: quality));
}

ProcessedPhoto _process(Uint8List raw) {
  final decoded = img.decodeImage(raw);
  if (decoded == null) throw const FormatException('Not an image');
  final upright = img.bakeOrientation(decoded);
  final full = _fit(upright, PhotoProcessor.fullEdge);
  final thumb = _fit(full, PhotoProcessor.thumbEdge);
  return ProcessedPhoto(
    full: _encode(full, 85),
    thumb: _encode(thumb, 75),
    width: full.width,
    height: full.height,
  );
}

Uint8List _thumb(Uint8List jpeg) {
  final im = img.decodeJpg(jpeg);
  if (im == null) throw const FormatException('Not a JPEG');
  return _encode(_fit(im, PhotoProcessor.thumbEdge), 75);
}
