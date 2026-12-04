import 'dart:io';

import 'package:commandvibe/core/firebase_options.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Android Firebase resources', () {
    test('should give native Analytics the same app id the Dart options use', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final appId = firebaseOptionsFor(Uri.parse('app://')).appId;
      debugDefaultTargetPlatformOverride = null;

      // Analytics on Android reads google_app_id from resources only; without it events are dropped.
      final strings = File('android/app/src/main/res/values/strings.xml');
      expect(strings.existsSync(), isTrue, reason: 'strings.xml with google_app_id is missing');
      final match = RegExp(
        r'<string name="google_app_id" translatable="false">([^<]+)</string>',
      ).firstMatch(strings.readAsStringSync());
      expect(match?.group(1), appId);
    });
  });
}
