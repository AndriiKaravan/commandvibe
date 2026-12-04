import 'dart:io';

import 'package:commandvibe/core/firebase_options.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Android Firebase resources', () {
    late Map<String, String> resources;

    setUp(() {
      final strings = File('android/app/src/main/res/values/strings.xml');
      expect(
        strings.existsSync(),
        isTrue,
        reason: 'run from app/; strings.xml is missing',
      );
      resources = {
        for (final m in RegExp(
          r'<string name="(\w+)"[^>]*>([^<]*)</string>',
        ).allMatches(strings.readAsStringSync()))
          m.group(1)!: m.group(2)!,
      };
    });

    test('should hold the same options the Dart code starts Firebase with', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final options = firebaseOptionsFor(Uri.parse('app://'));

      // Analytics reads google_app_id from resources only. Once it is there the native side also
      // starts a default app from these resources, and Dart's initializeApp throws "duplicate app"
      // unless the api key and bucket match too.
      expect(resources, {
        'google_app_id': options.appId,
        'google_api_key': options.apiKey,
        'gcm_defaultSenderId': options.messagingSenderId,
        'project_id': options.projectId,
        'google_storage_bucket': options.storageBucket,
      });
    });
  });
}
