import 'package:commandvibe/features/calendar/data/calendar_models.dart';
import 'package:commandvibe/features/today/data/today_models.dart';
import 'package:commandvibe/features/today/data/today_repository.dart';
import 'package:ks_core/ks_core.dart';

TaskItem aTodayTask() => const TaskItem(
  id: 'snowman',
  title: TaskText(uk: 'Сніговик', en: 'Snowman'),
  description: TaskText(uk: 'Зліпи сніговика', en: 'Build a snowman'),
  custom: false,
  categories: [GameCategory.winter],
);

final serverNow = DateTime.utc(2026, 12, 1, 7, 0, 30);

RealtimeEvent eventOf(String type) => RealtimeEvent(
  topic: 'group:g1',
  type: type,
  data: const {},
  id: 'e-$type',
  serverTime: serverNow,
);

Today aToday({
  TodayStatus status = TodayStatus.active,
  DayState state = DayState.open,
  TaskItem? task,
  bool withTask = true,
  String? pickerMemberId,
  bool? isMyTurn,
  DateTime? pickDeadlineAt,
  SpinInfo? spin,
  MemberSpinInfo? memberSpin,
  bool canStartWheel = false,
  DateTime? at,
  VoteInfo? vote,
  bool canCloseVote = false,
  SurpriseInfo? surprise,
  List<PairPartner> myPair = const [],
  GameMode mode = GameMode.auto,
}) => Today(
  status: status,
  mode: mode,
  serverTime: at ?? serverNow,
  day: status == TodayStatus.notConfigured
      ? null
      : TodayDay(
          day: CalendarDay(
            dayIndex: 0,
            date: '2026-12-01',
            opensAt: DateTime.utc(2026, 12, 1, 7),
            state: state,
            task: withTask && state == DayState.open
                ? task ?? aTodayTask()
                : null,
          ),
          pickerMemberId: pickerMemberId,
          pickDeadlineAt: pickDeadlineAt,
          isMyTurn: isMyTurn,
          spin: spin,
          memberSpin: memberSpin,
          canStartWheel: canStartWheel,
          vote: vote,
          canCloseVote: canCloseVote,
          surprise: surprise,
          myPair: myPair,
        ),
);

VoteInfo aVote({int? myVote, int total = 0, int? winnerIndex}) => VoteInfo(
  options: const [
    VoteOption(dayIndex: 0, categories: [GameCategory.home], custom: false),
    VoteOption(dayIndex: 3, categories: [GameCategory.kids], custom: false),
    VoteOption(dayIndex: 5, categories: [], custom: true),
  ],
  deadlineAt: DateTime.utc(2026, 12, 1, 8),
  total: total,
  myVote: myVote,
  winnerIndex: winnerIndex,
  counts: winnerIndex == null ? null : const [0, 2, 1],
);

MemberSpinInfo aMemberSpinAt(DateTime startAt) => MemberSpinInfo(
  startAt: startAt,
  duration: const Duration(seconds: 5),
  names: const ['Олена', 'Ігор', 'Марта'],
  winnerIndex: 2,
);

SpinInfo aSpinAt(DateTime startAt) => SpinInfo(
  startAt: startAt,
  duration: const Duration(seconds: 5),
  doors: const [3, 0, 5, 1, 2, 4, 6],
  winnerIndex: 1,
  by: 'member',
);

class FakeTodayRepository implements TodayRepository {
  FakeTodayRepository(this.next);

  Today next;
  Object? error;
  int reads = 0;
  int spins = 0;

  /// Answers for successive reads; the last one repeats.
  List<Today> script = const [];

  @override
  Future<Today> today(String groupId) async {
    reads++;
    if (error != null) {
      throw error!;
    }
    if (script.isNotEmpty) {
      return script[(reads - 1).clamp(0, script.length - 1)];
    }
    return next;
  }

  int memberPicks = 0;

  @override
  Future<void> pickMember(String groupId) async {
    memberPicks++;
    if (error != null) {
      throw error!;
    }
  }

  final List<int> votes = [];
  int voteCloses = 0;

  @override
  Future<void> vote(String groupId, int option) async {
    votes.add(option);
    if (error != null) {
      throw error!;
    }
  }

  @override
  Future<void> closeVote(String groupId) async {
    voteCloses++;
  }

  @override
  Future<void> spin(String groupId) async {
    spins++;
    if (error != null) {
      throw error!;
    }
  }
}
