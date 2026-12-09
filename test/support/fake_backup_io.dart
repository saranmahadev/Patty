import 'dart:typed_data';

import 'package:patty/backup/backup_io.dart';

/// Records what would be shared and returns a chosen file for the picker.
class FakeBackupIo implements BackupIo {
  final saved = <String, Uint8List>{};
  Uint8List? toPick;

  @override
  Future<void> saveFile(String name, Uint8List bytes) async =>
      saved[name] = bytes;

  @override
  Future<Uint8List?> pickFile() async => toPick;
}
