import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Android manifest ad consent', () {
    late List<String> elements;

    setUp(() {
      final manifest = File(
        'android/app/src/main/AndroidManifest.xml',
      ).readAsStringSync();
      // Whole elements, whatever the attribute order or line breaks.
      elements = RegExp(
        r'<(?:uses-permission|meta-data)\b[^>]*>',
      ).allMatches(manifest).map((m) => m.group(0)!).toList();
      expect(elements, isNotEmpty);
    });

    String? element(String name) {
      final found = elements.where((e) => e.contains('android:name="$name"'));
      return found.isEmpty ? null : found.single;
    }

    String? value(String name) => RegExp(
      r'android:value="([^"]*)"',
    ).firstMatch(element(name) ?? '')?.group(1);

    bool removed(String permission) =>
        element(permission)?.contains('tools:node="remove"') ?? false;

    test(
      'should keep the advertising ID permission so it can be read after consent',
      () {
        expect(removed('com.google.android.gms.permission.AD_ID'), isFalse);
        // A hard switch here would keep the ID off even after the person agrees.
        expect(element('google_analytics_adid_collection_enabled'), isNull);
      },
    );

    test('should keep the Privacy Sandbox ad permissions out', () {
      expect(removed('android.permission.ACCESS_ADSERVICES_AD_ID'), isTrue);
      expect(
        removed('android.permission.ACCESS_ADSERVICES_ATTRIBUTION'),
        isTrue,
      );
    });

    test(
      'should start with collection and every ad signal denied until the person agrees',
      () {
        for (final name in [
          'firebase_analytics_collection_enabled',
          'google_analytics_default_allow_ad_storage',
          'google_analytics_default_allow_ad_user_data',
          'google_analytics_default_allow_ad_personalization_signals',
        ]) {
          expect(value(name), 'false', reason: name);
        }
      },
    );
  });
}
