import 'package:ks_core/ks_core.dart';

/// Ids of the widgets the organizer's onboarding points at.
abstract final class OnboardingTarget {
  static const invite = 'onboarding-invite';
  static const calendar = 'onboarding-calendar';
  static const prizes = 'onboarding-prizes';
}

const organizerOnboardingId = 'organizer_welcome';

/// The tutorials of the app; texts are fixed at start in the person's language.
List<Tutorial> onboardingCatalog(String language) {
  final en = language == 'en';
  return [
    Tutorial(
      id: organizerOnboardingId,
      title: en ? 'Your group in 3 steps' : 'Твоя група за 3 кроки',
      description: en
          ? 'Where to invite people, set the calendar and name the prizes'
          : 'Де запросити людей, налаштувати календар і вписати призи',
      isWelcome: true,
      steps: [
        TutorialStep(
          targetId: OnboardingTarget.invite,
          title: en ? 'Invite' : 'Запроси',
          text: en
              ? 'Share the group link in your team chat: joining takes ten seconds, no sign-up.'
              : 'Поділись посиланням у чаті команди: приєднатися — десять секунд, без реєстрації.',
        ),
        TutorialStep(
          targetId: OnboardingTarget.calendar,
          title: en ? 'Calendar' : 'Календар',
          text: en
              ? 'Every day opens one task. Swap a task or write your own here.'
              : 'Щодня відкривається одне завдання. Тут можна замінити його або написати своє.',
        ),
        TutorialStep(
          targetId: OnboardingTarget.prizes,
          title: en ? 'Prizes' : 'Призи',
          text: en
              ? 'Name the prizes: show them now or keep them as a surprise for the final.'
              : 'Впиши призи: покажи одразу або залиш сюрпризом до фіналу.',
        ),
      ],
    ),
  ];
}

TutorialLabels onboardingLabels(String language) => language == 'en'
    ? const TutorialLabels()
    : TutorialLabels(
        next: 'Далі',
        back: 'Назад',
        skip: 'Пропустити',
        done: 'Готово',
        whatsNewTitle: 'Що нового',
        showMe: 'Показати',
        allTutorials: 'Усі підказки',
        close: 'Закрити',
        newBadge: 'Нове',
        completedBadge: 'Пройдено',
        listTitle: 'Підказки',
        stepCounter: (title, number, total) => '$title · $number з $total',
      );
