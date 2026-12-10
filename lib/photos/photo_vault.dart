import 'dart:io';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// Where photo files live, encrypted at rest. A photo is a full-size file
/// and a thumbnail, both keyed by the attachment id.
abstract class PhotoVault {
  Future<void> put(String id, Uint8List full, Uint8List thumb);

  /// The decrypted bytes, or null if the file is missing or cannot be read.
  Future<Uint8List?> read(String id, {bool thumb = false});

  Future<void> delete(String id);

  /// Ids that have a file.
  Future<Set<String>> ids();
}

/// Files in [dir], each sealed with AES-256-GCM (nonce + cipher text + tag).
class FilePhotoVault implements PhotoVault {
  FilePhotoVault(this.dir, List<int> key) : _key = SecretKey(key);
  final Directory dir;
  final SecretKey _key;
  final _aes = AesGcm.with256bits();

  File _file(String id, bool thumb) =>
      File('${dir.path}/$id.${thumb ? 't' : 'p'}');

  Future<void> _write(File f, Uint8List bytes) async {
    final box = await _aes.encrypt(bytes, secretKey: _key);
    await f.writeAsBytes(box.concatenation(), flush: true);
  }

  @override
  Future<void> put(String id, Uint8List full, Uint8List thumb) async {
    await dir.create(recursive: true);
    await _write(_file(id, false), full);
    await _write(_file(id, true), thumb);
  }

  @override
  Future<Uint8List?> read(String id, {bool thumb = false}) async {
    final f = _file(id, thumb);
    if (!f.existsSync()) return null;
    try {
      final box = SecretBox.fromConcatenation(
        await f.readAsBytes(),
        nonceLength: 12,
        macLength: 16,
      );
      return Uint8List.fromList(await _aes.decrypt(box, secretKey: _key));
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> delete(String id) async {
    for (final t in [false, true]) {
      final f = _file(id, t);
      if (f.existsSync()) await f.delete();
    }
  }

  @override
  Future<Set<String>> ids() async {
    if (!dir.existsSync()) return {};
    return {
      for (final f in dir.listSync().whereType<File>())
        if (f.path.endsWith('.p'))
          f.uri.pathSegments.last.replaceFirst(RegExp(r'\.p$'), ''),
    };
  }
}
