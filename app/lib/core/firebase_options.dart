import 'package:commandvibe/core/app_config.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Non-secret client config of the `commandvibe-ks` Firebase project, per platform.
///
/// Kept in Dart (like flutterfire's generated file) so the native projects need no plist or gradle plugin.
/// Android Analytics still reads its app id from resources, so `res/values/strings.xml` repeats the
/// Android values below and must stay equal to them.
FirebaseOptions firebaseOptionsFor(Uri page) {
  if (kIsWeb) {
    return AppConfig.webFirebaseOptions(page);
  }
  return switch (defaultTargetPlatform) {
    TargetPlatform.android => const FirebaseOptions(
      apiKey: 'AIzaSyCqzMDl2qig7LqF7uqyRP4t3c9QyuXyOtk',
      appId: '1:889388170734:android:0936be4b6e199318cce2ff',
      messagingSenderId: '889388170734',
      projectId: 'commandvibe-ks',
      storageBucket: 'commandvibe-ks.firebasestorage.app',
    ),
    TargetPlatform.iOS => const FirebaseOptions(
      apiKey: 'AIzaSyBp9d7jgHVFaYshvb_QCG4bz60aAej54ZE',
      appId: '1:889388170734:ios:283b6e4f51ee9eb2cce2ff',
      messagingSenderId: '889388170734',
      projectId: 'commandvibe-ks',
      storageBucket: 'commandvibe-ks.firebasestorage.app',
      iosBundleId: 'com.karavanstudio.commandvibe',
    ),
    _ => throw UnsupportedError('CommandVibe runs on web, Android and iOS'),
  };
}
