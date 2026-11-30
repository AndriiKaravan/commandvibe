import 'package:commandvibe/core/design/step_strip.dart';

/// The three setup steps: the first one not done is the current one, a later gap stays "to do".
List<StepProgress> organizerStepStates({
  required int teammates,
  required int calendarDays,
  required bool hasPrizes,
}) {
  // [teammates] are the active members besides the organizer.
  final done = [teammates > 0, calendarDays > 0, hasPrizes];
  final firstOpen = done.indexOf(false);
  return [
    for (var i = 0; i < done.length; i++)
      done[i]
          ? StepProgress.done
          : i == firstOpen
          ? StepProgress.current
          : StepProgress.todo,
  ];
}
