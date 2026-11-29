import 'package:commandvibe/core/onboarding/onboarding.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('organizer onboarding', () {
    for (final language in ['uk', 'en']) {
      test('should walk the organizer through three tools in $language', () {
        final catalog = onboardingCatalog(language);
        final welcome = catalog.singleWhere((tutorial) => tutorial.isWelcome);

        expect(welcome.id, organizerOnboardingId);
        expect(welcome.steps.map((step) => step.targetId), [
          OnboardingTarget.invite,
          OnboardingTarget.calendar,
          OnboardingTarget.prizes,
        ]);
        for (final step in welcome.steps) {
          expect(step.text.trim(), isNotEmpty);
        }
      });
    }

    test('should speak English to an English organizer', () {
      final uk = onboardingCatalog('uk').single.steps.first.text;
      final en = onboardingCatalog('en').single.steps.first.text;

      expect(en, isNot(uk));
      expect(en, isNot(matches(RegExp('[А-Яа-яІіЇїЄє]'))));
      expect(onboardingLabels('en').next, 'Next');
      expect(onboardingLabels('uk').next, 'Далі');
    });
  });
}
