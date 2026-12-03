import 'package:commandvibe/core/realtime/live_loader.dart';
import 'package:commandvibe/features/feed/ui/floating_strip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

ScrollUpdateNotification _scroll({
  required double pixels,
  required double delta,
  int depth = 0,
  double max = 1000,
}) {
  final element = _FakeContext();
  return ScrollUpdateNotification(
    metrics: FixedScrollMetrics(
      minScrollExtent: 0,
      maxScrollExtent: max,
      pixels: pixels,
      viewportDimension: 600,
      axisDirection: AxisDirection.down,
      devicePixelRatio: 1,
    ),
    context: element,
    scrollDelta: delta,
    depth: depth,
  );
}

class _FakeContext extends Fake implements BuildContext {}

void main() {
  group('StripShift', () {
    test('should slide with the feed and come back going up', () {
      final shift = StripShift()..height = 80;
      shift.follow(_scroll(pixels: 50, delta: 50));
      expect(shift.value, 50);
      shift.follow(_scroll(pixels: 200, delta: 150));
      expect(shift.value, 80);
      shift.follow(_scroll(pixels: 170, delta: -30));
      expect(shift.value, 50);
    });

    test('should ignore the bounce past the end and nested lists', () {
      final shift = StripShift()..height = 80;
      shift.follow(_scroll(pixels: 1000, delta: 200));
      shift.follow(_scroll(pixels: 1020, delta: -20));
      expect(shift.value, 80, reason: 'bouncing back at the end');
      shift.follow(_scroll(pixels: 10, delta: -60, depth: 1));
      expect(shift.value, 80, reason: 'a list inside a card');
    });

    test('should stay within a smaller strip', () {
      final shift = StripShift()..height = 80;
      shift.follow(_scroll(pixels: 300, delta: 300));
      shift.height = 40;
      expect(shift.value, 40);
    });
  });

  test(
    'a finished game should refresh the group, which hides the waiting tasks',
    () {
      expect(groupEvents, contains('game.finished'));
    },
  );
}
