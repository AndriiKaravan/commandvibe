import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Android manifest ad consent', () {
    late String manifest;

    setUp(() {
      manifest = File(
        'android/app/src/main/AndroidManifest.xml',
      ).readAsStringSync();
    });

    String? meta(String name) => RegExp(
      'android:name="$name"\\s+android:value="([^"]+)"',
    ).firstMatch(manifest)?.group(1);

    test(
      'should keep the advertising ID permission so it can be read after consent',
      () {
        expect(
          manifest,
          isNot(
            contains(
              'android:name="com.google.android.gms.permission.AD_ID" tools:node="remove"',
            ),
          ),
        );
        // A hard switch here would keep the ID off even after the person agrees.
        expect(meta('google_analytics_adid_collection_enabled'), isNull);
      },
    );

    test(
      'should start with collection and every ad signal denied until the person agrees',
      () {
        expect(meta('firebase_analytics_collection_enabled'), 'false');
        expect(meta('google_analytics_default_allow_ad_storage'), 'false');
        expect(meta('google_analytics_default_allow_ad_user_data'), 'false');
        expect(
          meta('google_analytics_default_allow_ad_personalization_signals'),
          'false',
        );
      },
    );
  });
}
