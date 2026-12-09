import 'dart:io';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Where backups go and come from. The user picks the destination through
/// the system share sheet and the source through the system file picker, so
/// Patty never needs storage or network permission.
abstract class BackupIo {
  /// Hands [bytes] to the user as a file called [name].
  Future<void> saveFile(String name, Uint8List bytes);

  /// Lets the user pick a backup file; null if they cancel.
  Future<Uint8List?> pickFile();
}

class SystemBackupIo implements BackupIo {
  @override
  Future<void> saveFile(String name, Uint8List bytes) async {
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/$name');
    await f.writeAsBytes(bytes, flush: true);
    await SharePlus.instance.share(
      ShareParams(files: [XFile(f.path)], title: name),
    );
  }

  @override
  Future<Uint8List?> pickFile() async {
    final x = await openFile();
    return x?.readAsBytes();
  }
}
