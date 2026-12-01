import 'dart:typed_data';

export 'file_saver_io.dart' if (dart.library.js_interop) 'file_saver_web.dart';

/// The shape of [saveFile], so a screen can take it as a parameter and a test can stand in for it.
typedef FileSaver =
    Future<void> Function(Uint8List bytes, String name, String mimeType);
