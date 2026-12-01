import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

/// Apps have no downloads folder to speak of: the system share sheet saves or sends the file.
Future<void> saveFile(Uint8List bytes, String name, String mimeType) async {
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(bytes, name: name, mimeType: mimeType)],
      // The mobile share sheets take the name from here, not from the file.
      fileNameOverrides: [name],
    ),
  );
}
