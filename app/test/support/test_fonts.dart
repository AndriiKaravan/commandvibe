import 'dart:io';

import 'package:flutter/services.dart';

/// Loads the real Roboto and Material icons from the Flutter SDK, so golden images show readable
/// text and icons instead of the test font's blocks. Returns false (and leaves the blocks) when the
/// SDK fonts cannot be found.
Future<bool> loadTestFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) {
    return false;
  }
  final dir = '$root/bin/cache/artifacts/material_fonts';
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final file in files) {
      final bytes = File('$dir/$file').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }

  try {
    await load('Roboto', [
      'Roboto-Regular.ttf',
      'Roboto-Medium.ttf',
      'Roboto-Bold.ttf',
    ]);
    await load('MaterialIcons', ['MaterialIcons-Regular.otf']);
    return true;
  } on FileSystemException {
    return false;
  }
}
