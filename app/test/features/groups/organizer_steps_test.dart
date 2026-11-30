import 'package:commandvibe/core/design/step_strip.dart';
import 'package:commandvibe/features/groups/ui/organizer_steps.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('organizerStepStates', () {
    test('should start at the invite when nobody has joined', () {
      expect(
        organizerStepStates(teammates: 0, calendarDays: 0, hasPrizes: false),
        [StepProgress.current, StepProgress.todo, StepProgress.todo],
      );
    });

    test('should move to the calendar once the team is in', () {
      expect(
        organizerStepStates(teammates: 4, calendarDays: 0, hasPrizes: false),
        [StepProgress.done, StepProgress.current, StepProgress.todo],
      );
    });

    test('should move to the prizes when the calendar is set', () {
      expect(
        organizerStepStates(teammates: 4, calendarDays: 14, hasPrizes: false),
        [StepProgress.done, StepProgress.done, StepProgress.current],
      );
    });

    test('should have everything done', () {
      expect(
        organizerStepStates(teammates: 4, calendarDays: 14, hasPrizes: true),
        [StepProgress.done, StepProgress.done, StepProgress.done],
      );
    });

    test('should keep an earlier gap current even if a later step is done', () {
      expect(
        organizerStepStates(teammates: 0, calendarDays: 14, hasPrizes: true),
        [StepProgress.current, StepProgress.done, StepProgress.done],
      );
    });
  });
}
