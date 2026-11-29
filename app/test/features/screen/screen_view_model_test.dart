import 'package:commandvibe/core/api/api_exception.dart';
import 'package:commandvibe/features/screen/data/screen_models.dart';
import 'package:commandvibe/features/screen/ui/screen_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

final _serverNow = DateTime.utc(2026, 12, 3, 8);

Map<String, dynamic> _screen(Map<String, dynamic> day) => {
  'groupName': 'Офіс',
  'today': {
    'status': 'active',
    'serverTime': _serverNow.toIso8601String(),
    'day': {
      'dayIndex': 2,
      'date': '2026-12-03',
      'opensAt': '2026-12-03T07:00:00.000Z',
      ...day,
    },
  },
  'progress': {'done': 4, 'total': 9},
  'leaders': [
    {'displayName': 'Олена', 'points': 30, 'rank': 1},
    {'displayName': 'Ігор', 'points': 25, 'rank': 2},
  ],
  'serverTime': _serverNow.toIso8601String(),
};

void main() {
  group('ScreenViewModel', () {
    late List<Object> answers;
    late ScreenViewModel viewModel;

    setUp(() {
      answers = [];
      viewModel = ScreenViewModel(
        load: () async {
          final next = answers.removeAt(0);
          if (next is Exception) throw next;
          return ScreenData.fromJson(next as Map<String, dynamic>);
        },
        clock: () => _serverNow,
      );
    });

    tearDown(() => viewModel.dispose());

    test('should show the room the waiting meeting and the leaders', () async {
      answers.add(_screen({'state': 'picking'}));
      await viewModel.refresh();

      expect(viewModel.data?.groupName, 'Офіс');
      expect(viewModel.stage, isA<ScreenWaitingMeeting>());
      expect(viewModel.data?.leaders.first.displayName, 'Олена');
      expect(viewModel.data?.progress?.done, 4);
    });

    test(
      'should wait for the picker without calling it a meeting in roulette mode',
      () async {
        answers.add(_screen({'state': 'picking', 'pickerChosen': true}));
        await viewModel.refresh();

        expect(viewModel.stage, isA<ScreenWaitingPicker>());
      },
    );

    test('should play the people wheel while it turns', () async {
      answers.add(
        _screen({
          'state': 'picking',
          'memberSpin': {
            'startAt': _serverNow.toIso8601String(),
            'durationMs': 5000,
            'candidates': [
              {'displayName': 'Олена'},
              {'displayName': 'Ігор'},
            ],
            'winnerIndex': 1,
          },
        }),
      );
      await viewModel.refresh();

      final stage = viewModel.stage as ScreenPeopleWheel;
      expect(stage.names, ['Олена', 'Ігор']);
    });

    test('should show the task once the day is open', () async {
      answers.add(
        _screen({
          'state': 'open',
          'task': {
            'id': 't',
            'title': {'uk': 'Сніговик'},
            'description': {'uk': 'Зліпи'},
            'custom': false,
            'categories': ['winter'],
          },
        }),
      );
      await viewModel.refresh();

      expect((viewModel.stage as ScreenTask).task.title.uk, 'Сніговик');
    });

    test('should show the closed cards while the room votes', () async {
      answers.add(
        _screen({
          'state': 'voting',
          'vote': {
            'options': [
              {
                'dayIndex': 0,
                'categories': ['home'],
              },
              {
                'dayIndex': 3,
                'categories': ['office'],
              },
            ],
            'deadlineAt': '2026-12-01T08:00:00.000Z',
            'total': 4,
          },
        }),
      );
      await viewModel.refresh();

      final stage = viewModel.stage as ScreenVote;
      expect(stage.vote.options, hasLength(2));
      expect(stage.vote.total, 4);
    });

    test('should say the link is gone when the server forgets it', () async {
      answers.add(ApiException(404));
      await viewModel.refresh();

      expect(viewModel.gone, isTrue);
    });
  });
}
