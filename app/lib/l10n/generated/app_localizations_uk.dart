// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Ukrainian (`uk`).
class AppLocalizationsUk extends AppLocalizations {
  AppLocalizationsUk([String locale = 'uk']) : super(locale);

  @override
  String get welcomeTitle => 'Фото-челендж для своїх';

  @override
  String get welcomeBody =>
      'Щодня нове завдання, фото друзів відкриваються, коли виконаєш і ти.';

  @override
  String get organizerSignIn => 'Я організатор';

  @override
  String get haveInvite => 'У мене є посилання-запрошення';

  @override
  String get signInWithGoogle => 'Увійти через Google';

  @override
  String get signInWithApple => 'Увійти через Apple';

  @override
  String get signInFailed => 'Не вдалося увійти. Спробуй ще раз.';

  @override
  String get openInBrowserHint =>
      'Якщо вхід не відкривається, відкрий сторінку у браузері.';

  @override
  String get createGroupTitle => 'Нова група';

  @override
  String get groupNameLabel => 'Назва групи';

  @override
  String get playsTooLabel => 'Я теж граю';

  @override
  String get approveNewLabel => 'Підтверджувати нових учасників';

  @override
  String get createGroupAction => 'Створити';

  @override
  String get inviteTitle => 'Запроси учасників';

  @override
  String get inviteBody =>
      'Надішли це посилання в чат групи. Хто відкриє — вводить ім\'я і вже в грі.';

  @override
  String get shareInvite => 'Поділитися посиланням';

  @override
  String get copyInvite => 'Скопіювати';

  @override
  String get copied => 'Скопійовано';

  @override
  String get inviteQrTitle => 'QR-код запрошення';

  @override
  String get inviteQrCaption => 'Скануй, щоб приєднатися';

  @override
  String get inviteQrDownload => 'Завантажити PNG';

  @override
  String get inviteQrFullscreen => 'На весь екран';

  @override
  String get inviteQrClose => 'Закрити';

  @override
  String get toGroup => 'До групи';

  @override
  String joinTitle(String groupName) {
    return 'Вас запросили в «$groupName»';
  }

  @override
  String joinMembers(int count) {
    return 'Уже в грі: $count';
  }

  @override
  String get yourNameLabel => 'Твоє ім\'я або нікнейм';

  @override
  String get joinAction => 'Увійти в гру';

  @override
  String get alreadyPlaying => 'Я вже в грі';

  @override
  String get telegramTaken =>
      'Цей Telegram уже в групі під іншим ім\'ям. Увійди через «Я вже в грі» з тим ім\'ям і PIN.';

  @override
  String get telegramWelcomeTitle => 'Відкрий посилання з групи';

  @override
  String get telegramWelcomeBody =>
      'Застосунок відкрито з меню бота, тож він ще не знає твоєї групи. Відкрий посилання-запрошення в чаті групи або встав посилання чи код нижче.';

  @override
  String get telegramInviteLabel => 'Посилання або код запрошення';

  @override
  String get nameTaken =>
      'Таке ім\'я вже є в групі. Обери інше або натисни «Я вже в грі».';

  @override
  String get inviteClosed =>
      'Організатор оновив посилання-запрошення — попроси нове. Якщо ти вже учасник, увійди через свій акаунт.';

  @override
  String get groupFull => 'У групі вже немає місць.';

  @override
  String get invalidName => 'Введи ім\'я до 40 символів.';

  @override
  String get pendingApproval => 'Чекаємо підтвердження організатора.';

  @override
  String get pinTitle => 'Придумай PIN';

  @override
  String get pinBody => '4 цифри, щоб увійти з іншого пристрою.';

  @override
  String get pinLabel => 'PIN';

  @override
  String get pinSave => 'Зберегти';

  @override
  String get pinSkip => 'Пізніше';

  @override
  String get pinInvalid => 'PIN — рівно 4 цифри.';

  @override
  String get returningTitle => 'Повернення в гру';

  @override
  String get returningAction => 'Увійти';

  @override
  String wrongPin(int attemptsLeft) {
    return 'Невірний PIN. Лишилось спроб: $attemptsLeft';
  }

  @override
  String pinLocked(int minutes) {
    return 'Забагато спроб. Спробуй через $minutes хв або попроси організатора скинути PIN.';
  }

  @override
  String get noSuchLogin => 'Не знайшли такого гравця з PIN. Перевір ім\'я.';

  @override
  String get networkError => 'Немає зв\'язку з сервером. Перевір інтернет.';

  @override
  String get genericError => 'Щось пішло не так. Спробуй ще раз.';

  @override
  String get membersTitle => 'Учасники';

  @override
  String get pendingMembers => 'Чекають підтвердження';

  @override
  String get approve => 'Підтвердити';

  @override
  String get remove => 'Вилучити';

  @override
  String get you => 'ти';

  @override
  String get signOut => 'Вийти';

  @override
  String get organizerOwnLink =>
      'Ти увійшов як організатор. Щоб грати в цій групі як учасник, вийди з акаунта організатора.';

  @override
  String get groupCalendarButton => 'Календар гри';

  @override
  String get calendarTitle => 'Календар гри';

  @override
  String get gameSetupTitle => 'Налаштування гри';

  @override
  String startDateLabel(String date) {
    return 'Перший день: $date';
  }

  @override
  String daysLabel(int count) {
    return 'Тривалість: $count дн.';
  }

  @override
  String openTimeLabel(String time) {
    return 'Час відкриття дня: $time';
  }

  @override
  String get modeLabel => 'Як обираємо завдання';

  @override
  String get modeAuto => 'Авто щодня';

  @override
  String get modeRoulette => 'Рулетка';

  @override
  String get categoriesLabel => 'Теми завдань';

  @override
  String get categoryHome => 'Вдома';

  @override
  String get categoryStreet => 'Вулиця';

  @override
  String get categoryOffice => 'Офіс';

  @override
  String get categoryCheap => 'Дешево';

  @override
  String get categoryKids => 'З дітьми';

  @override
  String get categoryWinter => 'Зима';

  @override
  String get categorySummer => 'Літо';

  @override
  String get categoryTeam => 'Командне';

  @override
  String get categoryPair => 'Парне';

  @override
  String get saveGame => 'Скласти календар';

  @override
  String get setupStartInPast => 'Перший день не може бути в минулому.';

  @override
  String get setupInvalidDays => 'Тривалість — від 7 до 31 дня.';

  @override
  String get setupNoCategories => 'Обери хоча б одну тему.';

  @override
  String get setupGameStarted =>
      'Гра вже почалась — налаштування змінити не можна.';

  @override
  String dayNumber(int number) {
    return 'День $number';
  }

  @override
  String get dayOpenState => 'відкрито';

  @override
  String get dayPickingState => 'обирає рулетка';

  @override
  String get otherTask => 'Інше';

  @override
  String get pickTask => 'З каталогу';

  @override
  String get ownTask => 'Своє';

  @override
  String get moveDayUp => 'Вище';

  @override
  String get moveDayDown => 'Нижче';

  @override
  String get editDayOpened => 'Цей день уже відкрився — змінити його не можна.';

  @override
  String get editNoMoreTasks => 'Більше немає нових завдань для цих тем.';

  @override
  String get editTaskInGame => 'Це завдання вже є в календарі.';

  @override
  String get calendarNotSetUp => 'Календар ще не складено.';

  @override
  String get setUpGame => 'Налаштувати гру';

  @override
  String get changeSettings => 'Змінити налаштування';

  @override
  String get catalogSearchHint => 'Пошук завдання';

  @override
  String get catalogAllCategories => 'Усі теми';

  @override
  String get catalogNothingFound => 'Нічого не знайдено.';

  @override
  String get ownTaskTitle => 'Своє завдання';

  @override
  String get ownTaskNameLabel => 'Назва';

  @override
  String get ownTaskDescriptionLabel => 'Опис';

  @override
  String get ownTaskNameEnLabel => 'Title (англійською, за бажанням)';

  @override
  String get ownTaskDescriptionEnLabel =>
      'Description (англійською, за бажанням)';

  @override
  String get saveTask => 'Зберегти';

  @override
  String get retry => 'Повторити';

  @override
  String get todayTitle => 'Завдання дня';

  @override
  String get todayNotConfigured => 'Гру ще не налаштовано.';

  @override
  String todayBeforeStart(String when) {
    return 'Гра починається $when';
  }

  @override
  String get todayWaitingMine => 'Твоя черга крутити рулетку!';

  @override
  String get todayWaitingOther =>
      'Рулетку крутить інший гравець. Якщо не встигне, крутне гра.';

  @override
  String todaySpinUntil(String time) {
    return 'Крутити до $time';
  }

  @override
  String get todaySpin => 'Крутити';

  @override
  String get todaySpinning => 'Рулетка крутиться…';

  @override
  String get todayLoadingTask => 'Завантажуємо завдання…';

  @override
  String get todayFinished => 'Гру завершено. Дякуємо за гру!';

  @override
  String get todayTurnOver => 'Рулетку вже крутнули.';

  @override
  String get photoSubmit => 'Виконати';

  @override
  String get photoDone => 'Виконано';

  @override
  String get photoReplace => 'Змінити фото';

  @override
  String get photoFromCamera => 'Зняти';

  @override
  String get photoFromGallery => 'Обрати з галереї';

  @override
  String get photoUploading => 'Надсилаємо…';

  @override
  String get photoConfirmReplace => 'Замінити фото? Попереднє зникне';

  @override
  String get photoReplaceYes => 'Замінити';

  @override
  String get photoCancel => 'Скасувати';

  @override
  String get photoCaptionLabel => 'Підпис (необов\'язково)';

  @override
  String get photoCaptionEdit => 'Змінити підпис';

  @override
  String get photoCaptionAdd => 'Додати підпис';

  @override
  String get photoErrChanged => 'Фото щойно змінилось — відкрий його ще раз';

  @override
  String get photoRetry => 'Спробувати ще раз';

  @override
  String get photoErrTooLarge => 'Фото завелике — зніми ще раз або обери менше';

  @override
  String get photoErrHeic =>
      'Формат HEIC поки не підтримується — зніми фото камерою або обери інше';

  @override
  String get photoErrOneFile => 'Перетягни один файл за раз';

  @override
  String get photoDropHint => 'Або перетягни фото сюди';

  @override
  String get photoDropRelease => 'Відпусти, щоб завантажити';

  @override
  String get photoDropOff =>
      'Перетягування вимкнене: група просить фото з камери.';

  @override
  String get photoErrInvalid => 'Не вдалося прочитати фото — обери інше';

  @override
  String get photoErrRevealPassed =>
      'Фото цього дня вже відкрились — замінити не можна';

  @override
  String get photoErrDayClosed => 'Цей день уже не приймає фото';

  @override
  String get photoErrHidden =>
      'Твоє фото приховав організатор — замінити не можна';

  @override
  String get photoErrNetwork =>
      'Не вдалося надіслати — перевір з\'єднання і спробуй ще раз';

  @override
  String get photoBlurTitle => 'Виконай завдання — і побач одразу';

  @override
  String photoBlurReveal(String date, String time) {
    return 'або відкриється $date о $time';
  }

  @override
  String get photoLateHint => 'Ще можна виконати — до кінця челенджу';

  @override
  String get photoReport => 'Поскаржитись';

  @override
  String get photoReasonInappropriate => 'Недоречне фото';

  @override
  String get photoReasonNotTask => 'Не за завданням';

  @override
  String get photoReasonOther => 'Інше';

  @override
  String get photoReported => 'Скаргу надіслано';

  @override
  String get photoTakenEarlier => 'Знято раніше, ніж відкрито завдання';

  @override
  String get photoSourceCamera => 'Знято камерою';

  @override
  String get photoSourceGallery => 'З галереї';

  @override
  String get photoHide => 'Приховати';

  @override
  String get photoRestore => 'Повернути';

  @override
  String get photoDismiss => 'Відхилити скаргу';

  @override
  String get photoHiddenBadge => 'Приховано організатором';

  @override
  String photoOpenComplaints(int count) {
    return 'Скарг: $count';
  }

  @override
  String get photoViewerFailed => 'Не вдалося завантажити фото';

  @override
  String get complaintsTitle => 'Скарги';

  @override
  String complaintsButton(int count) {
    return 'Скарги ($count)';
  }

  @override
  String get complaintsEmpty => 'Скарг немає';

  @override
  String complaintsDay(int day) {
    return 'День $day';
  }

  @override
  String get photoOpen => 'Відкрити фото';

  @override
  String get myGroupsTitle => 'Мої групи';

  @override
  String get myGroupsFailed => 'Не вдалося завантажити групи';

  @override
  String get myGroupsRetry => 'Спробувати ще раз';

  @override
  String myGroupsMembers(int count) {
    return 'Учасників: $count';
  }

  @override
  String get groupStatusDraft => 'Налаштування';

  @override
  String get groupStatusActive => 'Гра триває';

  @override
  String get groupStatusFinished => 'Завершено';

  @override
  String get groupInviteButton => 'Запросити учасників';

  @override
  String get inviteResetTitle => 'Скинути посилання?';

  @override
  String get inviteRotateWarning =>
      'Створимо нове посилання, а старе перестане діяти. Учасники, які вже в групі, зможуть увійти знову лише за новим посиланням.';

  @override
  String get inviteRotateButton => 'Створити нове посилання';

  @override
  String get inviteFailed => 'Не вдалося створити посилання — спробуй ще раз';

  @override
  String get tabDays => 'Календар';

  @override
  String get tabFeed => 'Стрічка';

  @override
  String get tabRating => 'Рейтинг';

  @override
  String get tabMe => 'Я';

  @override
  String get tabPanel => 'Панель';

  @override
  String get tabPanelWide => 'Панель організатора';

  @override
  String get panelTitle => 'Панель організатора';

  @override
  String get panelStepInvite => '1. Запросіть команду';

  @override
  String panelStepInviteCaption(int count) {
    return '$count учасників';
  }

  @override
  String get panelStepCalendar => '2. Налаштуйте календар';

  @override
  String panelStepCalendarDone(int count) {
    return '$count днів';
  }

  @override
  String get panelStepCalendarTodo => 'Ще не налаштовано';

  @override
  String get panelStepPrizes => '3. Додайте призи';

  @override
  String get panelStepPrizesDone => 'Призи додано';

  @override
  String get panelStepPrizesTodo => 'Ще не додано';

  @override
  String get panelTabOverview => 'Огляд та запрошення';

  @override
  String get panelTabSettings => 'Налаштування гри';

  @override
  String get panelTabMembers => 'Учасники та посилання';

  @override
  String get panelTabSanta => 'Таємний Санта';

  @override
  String get panelTabReports => 'Звіти та модерація';

  @override
  String get panelCardInvite => 'Запросити команду';

  @override
  String get panelCardInviteHint => 'Поділіться посиланням, щоб додати колег';

  @override
  String panelCardMembers(int count) {
    return 'Учасники ($count)';
  }

  @override
  String get panelDangerZone => 'Небезпечна зона';

  @override
  String get panelCardGame => 'Гра';

  @override
  String get panelCardSwitches => 'Показ і фото';

  @override
  String get panelCardModeration => 'Скарги та модерація';

  @override
  String get panelCardReport => 'Звіт';

  @override
  String get santaSummaryOff => 'Не запущено';

  @override
  String get santaSummaryDone => 'Жеребкування проведено';

  @override
  String santaSummaryOpen(int count) {
    return 'Збір учасників: $count';
  }

  @override
  String santaSummaryDraw(String date) {
    return 'Жеребкування: $date';
  }

  @override
  String get santaOpen => 'Відкрити';

  @override
  String get tabGroup => 'Група';

  @override
  String get tabMyProfile => 'Мій профіль';

  @override
  String get feedFilterAllPhotos => 'Усі фото';

  @override
  String get daysToday => 'Сьогодні';

  @override
  String get daysProgressTitle => 'Ваш прогрес';

  @override
  String daysProgressDone(int done, int total) {
    return '$done з $total днів виконано';
  }

  @override
  String daysProgressPlace(int rank) {
    return '$rank-е місце в рейтингу';
  }

  @override
  String get daysInspectorTitle => 'Інспектор дня';

  @override
  String get viewerPrevious => 'Попереднє фото';

  @override
  String get viewerNext => 'Наступне фото';

  @override
  String shellDayOf(int day, int total) {
    return 'День $day з $total';
  }

  @override
  String get shellManageGroup => 'Керування групою';

  @override
  String get roleOrganizer => 'Організатор';

  @override
  String get roleMember => 'Учасник';

  @override
  String get avatarPickerTitle => 'Обери аватар';

  @override
  String get avatarUseInitials => 'Лише ініціали';

  @override
  String get avatarSaveFailed => 'Не вдалося зберегти — спробуй ще раз';

  @override
  String get progressTitle => 'Хід дня';

  @override
  String progressCount(int done, int total) {
    return '$done з $total уже виконали';
  }

  @override
  String get progressGoalHint => 'Спільна ціль — 80% групи';

  @override
  String get progressGoalReached => 'Спільна ціль досягнута!';

  @override
  String myPlaceTitle(int rank) {
    return 'Ти $rank-й';
  }

  @override
  String myPlaceGap(int rank, int points) {
    return 'до $rank-го — $points б.';
  }

  @override
  String ratingYourPlace(int rank) {
    return 'Ваше місце: $rank';
  }

  @override
  String get ratingTabLeaders => 'Таблиця лідерів';

  @override
  String get ratingTabJournal => 'Мій журнал балів';

  @override
  String get ratingColumnPlace => 'Місце';

  @override
  String get ratingColumnMember => 'Учасник';

  @override
  String get ratingColumnPoints => 'Бали';

  @override
  String get myPlaceLeader => 'Ти попереду всіх';

  @override
  String pointsShort(int points) {
    return '$points б.';
  }

  @override
  String get eventsTitle => 'Події';

  @override
  String eventPhotoSent(String name) {
    return 'Нове фото: $name';
  }

  @override
  String eventDayOpened(int day) {
    return 'Відкрилось завдання дня $day';
  }

  @override
  String eventPhotosRevealed(int day) {
    return 'Фото дня $day відкрились';
  }

  @override
  String daySheetTitle(int day) {
    return 'День $day';
  }

  @override
  String get dayStateClosed => 'Ще зачинено';

  @override
  String get dayStateOpen => 'Відкрито';

  @override
  String get dayStateCanDo => 'Ще можна виконати';

  @override
  String get dayStateDone => 'Виконано';

  @override
  String get dayStateRevealed => 'Фото відкрито';

  @override
  String get daysPickHint =>
      'Обери день у календарі — тут з\'являться завдання й фото.';

  @override
  String get daysNoGame => 'Гру ще не налаштовано';

  @override
  String get feedEmpty => 'Поки немає фото';

  @override
  String get feedFilterMine => 'Мої';

  @override
  String get feedFilterDay => 'День';

  @override
  String get feedFilterMember => 'Учасник';

  @override
  String feedDayTask(int day, String task) {
    return 'День $day · $task';
  }

  @override
  String get ratingEmpty => 'Поки немає балів';

  @override
  String profileDays(int done, int total) {
    return 'Виконано днів: $done з $total';
  }

  @override
  String get profileChangeAvatar => 'Змінити аватар';

  @override
  String get profileChangePin => 'Змінити PIN';

  @override
  String get likeTooltip => 'Вподобати';

  @override
  String get unlikeTooltip => 'Прибрати вподобання';

  @override
  String get likersTitle => 'Вподобали';

  @override
  String get commentsTitle => 'Коментарі';

  @override
  String get commentsEmpty => 'Поки без коментарів';

  @override
  String get commentHint => 'Напиши коментар…';

  @override
  String get commentSend => 'Надіслати';

  @override
  String get commentDelete => 'Видалити коментар';

  @override
  String get commentMenu => 'Дії з коментарем';

  @override
  String get commentEdit => 'Редагувати';

  @override
  String get commentEditTitle => 'Редагувати коментар';

  @override
  String get commentSave => 'Зберегти';

  @override
  String get commentEdited => 'змінено';

  @override
  String get commentJustNow => 'щойно';

  @override
  String commentMinutesAgo(int minutes) {
    return '$minutes хв';
  }

  @override
  String commentYesterday(String time) {
    return 'вчора $time';
  }

  @override
  String get commentDeleteShort => 'Видалити';

  @override
  String get commentTooLong => 'Не більше 500 символів';

  @override
  String get commentEmpty => 'Напиши хоч слово';

  @override
  String get commentFailed => 'Не вдалося — спробуй ще раз';

  @override
  String get pointsJournalTitle => 'Мої бали';

  @override
  String get pointsJournalEmpty => 'Поки без балів';

  @override
  String get pointsKindDone => 'Виконано';

  @override
  String pointsKindSpeed(int place) {
    return 'Швидкість · $place-й';
  }

  @override
  String pointsKindLate(int days) {
    return 'Пізно · $days дн.';
  }

  @override
  String pointsKindSympathy(int count) {
    return 'Симпатії · лайків: $count';
  }

  @override
  String get pointsKindGoal => 'Спільна ціль';

  @override
  String get pointsKindOther => 'Інше';

  @override
  String pointsTotal(int points) {
    return 'Разом: $points б.';
  }

  @override
  String profileFans(int count) {
    return 'Прихильників: $count';
  }

  @override
  String get profilePointsJournal => 'Журнал балів';

  @override
  String get groupLikesCountOnly => 'Лише кількість лайків';

  @override
  String get groupLikesCountOnlyHint =>
      'Імен тих, хто лайкнув, не бачить ніхто';

  @override
  String get likeOwnPhoto => 'Вподобати можна лише фото інших';

  @override
  String get likeFailed => 'Не вдалося — спробуй ще раз';

  @override
  String get notificationsTitle => 'Сповіщення';

  @override
  String get notificationsEmpty => 'Поки що тихо';

  @override
  String get notificationsMarkAllRead => 'Позначити прочитаними';

  @override
  String get notificationsBellTooltip => 'Сповіщення';

  @override
  String get notificationDayOpened => 'Відкрито нове завдання дня';

  @override
  String get notificationPhotosRevealed => 'Фото дня відкрились';

  @override
  String get notificationMyTurn => 'Твоя черга обирати завдання';

  @override
  String get notificationReminder => 'Сьогодні ще чекає завдання';

  @override
  String notificationComment(String name) {
    return '$name прокоментував(-ла) твоє фото';
  }

  @override
  String get notificationCommentAnonymous => 'Новий коментар до твого фото';

  @override
  String notificationLikes(int count) {
    return 'Твоє фото вподобали: $count';
  }

  @override
  String notificationPendingMember(String name) {
    return '$name чекає підтвердження';
  }

  @override
  String get notificationPendingMemberAnonymous =>
      'Новий учасник чекає підтвердження';

  @override
  String notificationComplaint(String name) {
    return 'Скарга: $name';
  }

  @override
  String get notificationComplaintAnonymous => 'Є нова скарга';

  @override
  String get notificationUnknown => 'Нова подія';

  @override
  String get liveToastDayOpened => 'Відкрито нове завдання дня';

  @override
  String get liveToastMyTurn => 'Тобі обирати завдання';

  @override
  String get liveToastComment => 'Новий коментар до твого фото';

  @override
  String get notifSettingsTitle => 'Сповіщення';

  @override
  String get notifSettingsTasks =>
      'Завдання: новий день, нагадування, моя черга';

  @override
  String get notifSettingsSocial => 'Лайки й коментарі до моїх фото';

  @override
  String get notifPushOn => 'Пуші на цьому пристрої увімкнено';

  @override
  String get notifPushOff => 'Отримувати пуші, коли застосунок закритий';

  @override
  String get notifPushEnable => 'Увімкнути';

  @override
  String get notifPushDenied =>
      'Сповіщення заблоковано — дозволь їх у налаштуваннях пристрою або браузера';

  @override
  String get notifPushUnsupported =>
      'Цей пристрій чи браузер не підтримує пуші';

  @override
  String get notifPushHomeScreen =>
      'На iPhone пуші працюють, якщо додати гру на головний екран';

  @override
  String get notifPushNotConfigured => 'Пуші для вебу ще не налаштовано';

  @override
  String get notifSettingsFailed => 'Не вдалося зберегти — спробуй ще раз';

  @override
  String get joinConsentText =>
      'Я погоджуюсь з правилами гри. Якщо я запрошую неповнолітніх, відповідаю за їхню участь. Організатор групи може будь-коли видалити фото чи учасника.';

  @override
  String get joinConsentPrivacy => 'Політика конфіденційності';

  @override
  String get joinConsentTerms => 'Умови';

  @override
  String get joinConsentRequired => 'Щоб приєднатися, потрібна згода';

  @override
  String get analyticsBannerText =>
      'Допомогти покращити гру? Ми збираємо лише безіменну статистику дій — без імен, текстів і фото.';

  @override
  String get analyticsBannerTextAds =>
      'Допомогти покращити гру? Ми збираємо безіменну статистику дій — без імен, текстів і фото — і рекламний ідентифікатор пристрою, щоб знати, яка наша реклама спрацювала. Персональної реклами немає.';

  @override
  String get analyticsAccept => 'Допомогти';

  @override
  String get analyticsDecline => 'Ні, дякую';

  @override
  String get analyticsSwitchTitle => 'Безіменна статистика використання';

  @override
  String get analyticsSwitchTitleAds => 'Статистика і вимірювання реклами';

  @override
  String get deleteMyData => 'Видалити мої дані';

  @override
  String get deleteMyDataTitle => 'Видалити мої дані?';

  @override
  String get deleteMyDataBody =>
      'Твої фото, коментарі й лайки буде видалено, а ти вийдеш із гри. Це не можна скасувати.';

  @override
  String get deleteMyDataFailed => 'Не вдалося видалити — спробуй ще раз';

  @override
  String get cancel => 'Скасувати';

  @override
  String get telegramConnectTitle => 'Telegram-чат групи';

  @override
  String telegramStepAdd(String bot) {
    return '1. Відкрий чат своєї групи в Telegram → «Додати учасників» → $bot.';
  }

  @override
  String telegramOpenBot(String bot) {
    return 'Відкрити $bot';
  }

  @override
  String get telegramStepSend =>
      '2. У чаті групи надішли команду /⁠connect КОД. Отримай код кнопкою нижче — команда вже буде з кодом.';

  @override
  String get telegramStepDone =>
      '3. Бот відповість у групі, що чат підключено, і далі писатиме туди, коли відкривається завдання дня й розкриваються фото.';

  @override
  String get telegramCopyCommand => 'Копіювати команду';

  @override
  String get telegramConnectButton => 'Отримати код';

  @override
  String get telegramConnectExpires => 'Код діє 15 хвилин і спрацює один раз.';

  @override
  String get telegramConnectFailed =>
      'Не вдалося отримати код — спробуй ще раз';

  @override
  String get telegramConnectUnavailable => 'Бот поки недоступний';

  @override
  String get groupDeleteButton => 'Видалити групу';

  @override
  String get groupDeleteTitle => 'Видалити групу?';

  @override
  String get groupDeleteBody =>
      'Група, фото, коментарі, бали й учасники будуть остаточно видалені через 24 години. До того часу видалення можна скасувати, а учасники побачать повідомлення.';

  @override
  String get groupDeleteConfirm => 'Видалити через 24 години';

  @override
  String groupDeletionBanner(String when) {
    return 'Групу буде видалено $when';
  }

  @override
  String groupEraseNotice(String when) {
    return 'Гру завершено. Фото й дані групи буде стерто $when. Збережи потрібні фото до цього часу.';
  }

  @override
  String get telegramLostTitle => 'Чат Telegram від\'єднано';

  @override
  String get telegramLostBody =>
      'Бота вилучили з чату або чат змінився, тож новини гри туди більше не йдуть. Підключи чат знову.';

  @override
  String get telegramLostRelink => 'Підключити знову';

  @override
  String groupEraseNoticeDraft(String when) {
    return 'Гра в цій групі так і не почалася. Групу буде стерто $when.';
  }

  @override
  String confirmTypeToDelete(String word) {
    return 'Щоб підтвердити, введи «$word»:';
  }

  @override
  String get confirmWord => 'ВИДАЛИТИ';

  @override
  String get commentDeleteTitle => 'Видалити коментар?';

  @override
  String get commentDeleteBody => 'Коментар зникне для всіх.';

  @override
  String memberRemoveTitle(String name) {
    return 'Вилучити $name з гри?';
  }

  @override
  String get memberRemoveBody =>
      'Фото, коментарі, лайки й бали цього учасника буде стерто.';

  @override
  String get memberRemoveConfirm => 'Вилучити з гри';

  @override
  String memberRejectTitle(String name) {
    return 'Відхилити заявку $name?';
  }

  @override
  String get memberRejectBody => 'Людина не потрапить у гру.';

  @override
  String get memberRejectConfirm => 'Відхилити заявку';

  @override
  String get photoHideTitle => 'Приховати фото?';

  @override
  String get photoHideBody => 'Фото зникне зі стрічки для всіх учасників.';

  @override
  String get photoHideConfirm => 'Приховати фото';

  @override
  String get signOutMemberTitle => 'Вийти з групи на цьому пристрої?';

  @override
  String get signOutMemberBody =>
      'Щоб повернутися, знадобляться твоє ім\'я і PIN.';

  @override
  String get signOutOrganizerTitle => 'Вийти з акаунта?';

  @override
  String get signOutOrganizerBody =>
      'Щоб повернутися, увійди знову через Google або Apple.';

  @override
  String get deleteMyDataConfirmLong => 'Видалити мої дані';

  @override
  String get fieldRequired => 'Заповни це поле';

  @override
  String fieldTooLong(int max) {
    return 'Задовго: до $max символів';
  }

  @override
  String get fieldInviteFormat => 'Це не схоже на посилання чи код запрошення';

  @override
  String get profileAccountTitle => 'Акаунт';

  @override
  String get profileDataTitle => 'Дані та конфіденційність';

  @override
  String get santaTitle => 'Тайний Санта';

  @override
  String get newVersionText => 'Вийшла нова версія гри.';

  @override
  String get newVersionReload => 'Оновити';

  @override
  String get santaOffMember =>
      'Організатор ще може запустити Тайного Санту — тоді тут з\'явиться запис.';

  @override
  String get santaOffOwner =>
      'Тайний Санта: кожен, хто захоче, дарує подарунок комусь із групи наосліп. Обери дату жеребкування — до неї учасники записуються й пишуть вішлисти.';

  @override
  String get santaEnable => 'Запустити Тайного Санту';

  @override
  String santaDrawnAt(String when) {
    return 'Жеребкування проведено: $when';
  }

  @override
  String get santaDrawnPlain => 'Жеребкування проведено';

  @override
  String santaDrawAt(String when) {
    return 'Жеребкування: $when';
  }

  @override
  String santaBudget(String budget) {
    return 'Бюджет: $budget';
  }

  @override
  String santaExchange(String date) {
    return 'Обмін подарунками: $date';
  }

  @override
  String santaParticipants(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Записалися $count людей',
      few: 'Записалися $count людини',
      one: 'Записалася $count людина',
      zero: 'Ще ніхто не записався',
    );
    return '$_temp0';
  }

  @override
  String get santaTooFew =>
      'На дату жеребкування записалося менше трьох людей. Перенеси дату, коли охочих стане більше.';

  @override
  String get santaWishlistLabel => 'Мій вішлист: що я хотів(ла) б отримати';

  @override
  String get santaJoin => 'Беру участь';

  @override
  String get santaSaveWishlist => 'Зберегти вішлист';

  @override
  String get santaLeave => 'Не беру участь';

  @override
  String santaYouGiveTo(String name) {
    return 'Ти даруєш: $name';
  }

  @override
  String santaTheirWishlist(String wishlist) {
    return 'Вішлист: $wishlist';
  }

  @override
  String santaHintsSent(int count) {
    return 'Твої підказки ($count з 3)';
  }

  @override
  String santaHintLabel(String name) {
    return 'Анонімна підказка для $name';
  }

  @override
  String get santaSendHint => 'Надіслати підказку';

  @override
  String get santaHintsReceived => 'Підказки від твого Санти';

  @override
  String santaRevealed(String name) {
    return 'Тобі дарував(ла): $name';
  }

  @override
  String get santaWaitDraw =>
      'Після жеребкування тут з\'явиться, кому ти даруєш.';

  @override
  String get santaNotIn => 'Ти не береш участі в цьому жеребкуванні.';

  @override
  String get santaDrawNow => 'Провести жеребкування зараз';

  @override
  String get santaDrawTitle => 'Провести жеребкування зараз?';

  @override
  String get santaDrawBody =>
      'Після жеребкування записатися чи вийти вже не можна.';

  @override
  String get santaDisable => 'Вимкнути Тайного Санту';

  @override
  String get santaDisableTitle => 'Вимкнути Тайного Санту?';

  @override
  String get santaDisableBody => 'Записи й вішлисти учасників буде стерто.';

  @override
  String get santaSettings => 'Налаштування';

  @override
  String get santaPickDrawDate => 'Дата жеребкування';

  @override
  String get santaPickExchange => 'Дата обміну';

  @override
  String get santaBudgetLabel => 'Бюджет (наприклад, до 500 грн)';

  @override
  String get santaSave => 'Зберегти';

  @override
  String get santaWho => 'Хто записався';

  @override
  String get santaFailTooFew =>
      'Для жеребкування потрібно щонайменше 3 учасники.';

  @override
  String get santaFailDrawn => 'Жеребкування вже відбулося.';

  @override
  String get notificationSantaDrawn =>
      'Тайний Санта: жеребкування відбулося — дізнайся, кому даруєш';

  @override
  String get notificationSantaHint => 'Твій Тайний Санта надіслав підказку';

  @override
  String get notificationSantaTooFew =>
      'Тайний Санта: замало учасників для жеребкування';

  @override
  String get notificationSantaCancelled =>
      'Тайного Санту скасовано: у колі лишилося замало людей';

  @override
  String get santaCreateSwitch => 'Тайний Санта в групі';

  @override
  String get santaCreateHint => 'Можна ввімкнути й пізніше в «Групі».';

  @override
  String get nudgeAction => 'Штурхнути тих, хто ще не виконав';

  @override
  String get nudgeUsed => 'Сьогодні ти вже штурхав(ла) — завтра знову';

  @override
  String nudgeSent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Штурхнуто $count учасників',
      few: 'Штурхнуто $count учасників',
      one: 'Штурхнуто $count учасника',
      zero: 'Усі вже виконали',
    );
    return '$_temp0';
  }

  @override
  String get notificationNudge =>
      'Тебе анонімно штурхнули: завдання дня ще чекає';

  @override
  String get prizesTitle => 'Призи';

  @override
  String get prizesSurprise =>
      'Призи — сюрприз: організатор покаже їх у фіналі 🎁';

  @override
  String prizesPlace(int place, String prize) {
    return '$place місце: $prize';
  }

  @override
  String prizesFastest(String prize) {
    return 'Найшвидший: $prize';
  }

  @override
  String prizesPopular(String prize) {
    return 'Найпопулярніше фото: $prize';
  }

  @override
  String prizesSympathy(String prize) {
    return 'Приз глядацьких симпатій: $prize';
  }

  @override
  String get prizesEdit => 'Призи';

  @override
  String get prizesEditTitle => 'Призи гри';

  @override
  String prizesPlaceLabel(int place) {
    return 'Приз за $place місце';
  }

  @override
  String get prizesFastestLabel => 'Номінація «Найшвидший»';

  @override
  String get prizesPopularLabel => 'Номінація «Найпопулярніше фото»';

  @override
  String get prizesSympathyLabel => 'Приз глядацьких симпатій';

  @override
  String get prizesShowNow => 'Показувати призи одразу';

  @override
  String get prizesShowNowHint =>
      'Вимкнено — учасники побачать призи лише у фіналі.';

  @override
  String get prizesNote =>
      'Гра лише показує призи: грошей не приймає і не видає.';

  @override
  String get prizesSaved => 'Призи збережено';

  @override
  String get meetingWaiting =>
      'Чекаємо на збори: організатор запустить рулетку учасників';

  @override
  String get meetingStartHint =>
      'Режим зборів: запусти рулетку — вона обере, хто відкриє сьогоднішнє завдання';

  @override
  String get meetingStart => 'Запустити рулетку учасників';

  @override
  String get meetingPicking => 'Рулетка обирає учасника…';

  @override
  String meetingPicked(String name) {
    return 'Сьогодні обирає $name';
  }

  @override
  String get modeMeeting => 'Збори';

  @override
  String get screenTitle => 'Великий екран';

  @override
  String get screenHint =>
      'Посилання лише для перегляду: відкрий його на телевізорі чи проєкторі — вхід не потрібен.';

  @override
  String get screenCreate => 'Отримати посилання для екрана';

  @override
  String get screenNew => 'Нове посилання (старе перестане працювати)';

  @override
  String get screenOff => 'Вимкнути посилання';

  @override
  String get screenLeaders => 'Лідери';

  @override
  String get screenGone =>
      'Організатор створив новий великий екран — відкрий нове посилання з «Панелі».';

  @override
  String screenNextDay(String when) {
    return 'Наступний день: $when';
  }

  @override
  String get screenDone => 'виконали завдання дня';

  @override
  String get feedFilterPopular => 'Найпопулярніші';

  @override
  String eventNewLeader(String name) {
    return '$name — тепер на 1-му місці!';
  }

  @override
  String get notifTelegramConnect => 'Нагадувати в Telegram';

  @override
  String get notifTelegramHint =>
      'Відкриється бот — натисни «Start», і особисті нагадування (твоя черга, вечірнє нагадування, штурхан) надходитимуть туди.';

  @override
  String get notifTelegramOn => 'Особисті нагадування надходять у Telegram';

  @override
  String get notifTelegramOff => 'Вимкнути';

  @override
  String get notifQuietHours =>
      'Тихі години 22:00–08:00 за часом групи: поза застосунком нічого не надсилаємо.';

  @override
  String get finalTitle => 'Підсумки гри';

  @override
  String get finalTop => 'Переможці';

  @override
  String get finalNoWinners => 'Цього разу ніхто не набрав балів.';

  @override
  String finalPoints(int points) {
    return '$points б.';
  }

  @override
  String get finalAwards => 'Номінації';

  @override
  String finalFastest(int count) {
    return 'Найшвидший: перше місце $count раз(и)';
  }

  @override
  String finalPopular(int likes, int day) {
    return 'Найпопулярніше фото: $likes лайків, день $day';
  }

  @override
  String finalSympathy(int fans) {
    return 'Приз глядацьких симпатій: $fans прихильників';
  }

  @override
  String get finalNoAwards => 'Номінацій цього разу немає.';

  @override
  String finalPrize(String prize) {
    return 'Приз: $prize';
  }

  @override
  String get finalCollage => 'Колаж';

  @override
  String get finalShare => 'Поділитися колажем';

  @override
  String get finalOpen => 'Підсумки гри';

  @override
  String get reportTitle => 'HR-звіт';

  @override
  String get reportPrivacy =>
      'Лише загальні числа групи — без імен і без того, хто що не виконав.';

  @override
  String get reportEngagement => 'Залучення';

  @override
  String reportEngagementLine(int played, int active, int joined) {
    return 'Виконали хоч одне завдання: $played з $active (приєдналося $joined)';
  }

  @override
  String get reportDays => 'Активність по днях';

  @override
  String get reportTasks => 'Рейтинг завдань';

  @override
  String get reportPopular => 'Найпопулярніші';

  @override
  String get reportSkipped => 'Найчастіше пропущені';

  @override
  String reportTaskLine(int done, int total, int likes) {
    return '$done з $total · ♥ $likes';
  }

  @override
  String get reportPdf => 'Завантажити PDF';

  @override
  String reportPdfDuration(int days) {
    return 'Тривалість гри: $days дн.';
  }

  @override
  String reportPdfDate(String date) {
    return 'Сформовано $date';
  }

  @override
  String reportPdfTaskLine(int done, int total, int likes) {
    return '$done з $total · лайків: $likes';
  }

  @override
  String reportPdfDayLikes(int count) {
    return 'лайків: $count';
  }

  @override
  String get reportCsv => 'Завантажити CSV';

  @override
  String get reportOpen => 'HR-звіт';

  @override
  String get groupLanguage => 'Мова групи';

  @override
  String get groupLanguageHint => 'Нею пишуть пуші, бот і сторінка запрошення.';

  @override
  String get languageUkrainian => 'Українська';

  @override
  String get languageEnglish => 'English';

  @override
  String get appLanguage => 'Мова';

  @override
  String get taskNotDone => 'Ще не виконано';

  @override
  String get profileAppearanceTitle => 'Вигляд';

  @override
  String get themeTitle => 'Тема';

  @override
  String get themeLight => 'Світла';

  @override
  String get themeDark => 'Темна';

  @override
  String get themeSystem => 'Авто';

  @override
  String get exportMyData => 'Завантажити мої дані (ZIP)';

  @override
  String get exportMyDataFailed =>
      'Не вдалося зібрати архів. Якщо ти організатор і не граєш, твоїх фото тут немає.';

  @override
  String get personalLinkUsed =>
      'Цим персональним посиланням уже скористалися. Попроси організатора про нове.';

  @override
  String get personalLinksTitle => 'Персональні посилання';

  @override
  String get personalLinksHint =>
      'Впиши імена — по одному в рядку. Кожен отримає своє посилання: відкриє його й одразу в грі під цим ім\'ям, без вигадування імені.';

  @override
  String get personalLinksNames => 'Імена учасників';

  @override
  String get personalLinksCreate => 'Створити посилання';

  @override
  String get personalLinksCopyAll => 'Копіювати всі';

  @override
  String get personalLinksOnce =>
      'Посилання показуються лише зараз і діють один раз — скопіюй їх.';

  @override
  String get personalLinksMade => 'Створені посилання';

  @override
  String get personalLinkJoined => 'приєднався(-лась)';

  @override
  String get personalLinkWaiting => 'ще не відкрито';

  @override
  String get avatarOwnPhoto => 'Своє фото';

  @override
  String get avatarTakeDown => 'Прибрати фото';

  @override
  String avatarTakeDownTitle(String name) {
    return 'Прибрати фото $name?';
  }

  @override
  String get avatarTakeDownBody =>
      'Замість фото будуть ініціали. Учасник зможе обрати інший аватар.';

  @override
  String photoOf(String name) {
    return 'Фото: $name';
  }

  @override
  String get groupDeletionCancel => 'Скасувати видалення';

  @override
  String get groupDeletionFailed => 'Не вдалося — спробуй ще раз';

  @override
  String get accountDeleteButton => 'Видалити акаунт';

  @override
  String get accountDeleteTitle => 'Видалити акаунт?';

  @override
  String get accountDeleteBody =>
      'Акаунт і всі твої групи буде видалено одразу й остаточно. Учасники втратять доступ.';

  @override
  String get accountDeleteGroups => 'Зникнуть групи:';

  @override
  String get accountDeleteNoGroups => 'Груп, які б зникли, немає.';

  @override
  String get accountDeleteConfirm => 'Видалити акаунт';

  @override
  String get accountDeleteFailed =>
      'Не вдалося видалити акаунт — спробуй ще раз';

  @override
  String get accountDeleteListFailed =>
      'Не вдалося завантажити твої групи — спробуй ще раз';

  @override
  String notificationRetention(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Через $days дн. дані групи буде видалено',
      one: 'Завтра дані групи буде видалено',
    );
    return '$_temp0';
  }

  @override
  String get modeRelay => 'Естафета';

  @override
  String get modeComeback => 'Шанс відігратися';

  @override
  String get modeVote => 'Голосування';

  @override
  String get modeSurprise => 'Раптова клітинка';

  @override
  String get modePairs => 'Парне завдання';

  @override
  String get modeAutoHint => 'Завдання відкривається щодня в заданий час';

  @override
  String get modeRouletteHint =>
      'Випадковий учасник крутить рулетку; не встиг за 3 год — крутить гра';

  @override
  String get modeMeetingHint =>
      'На зборах рулетка обирає учасника, і він відкриває день на великому екрані';

  @override
  String get modeRelayHint => 'Обирає той, хто першим виконав учорашнє';

  @override
  String get modeComebackHint => 'Обирає останній у рейтингу';

  @override
  String get modeVoteHint =>
      '3 закриті картки (видно лише категорію), група голосує до 10:00';

  @override
  String get modeSurpriseHint =>
      'Відкривається у випадковий момент до 18:00; перші 2 год — подвійні бали';

  @override
  String get modePairsHint => 'Гра поєднує двох, і ви виконуєте завдання разом';

  @override
  String get voteTitle => 'Голосування за завдання';

  @override
  String voteHint(String time) {
    return 'Видно лише категорію. Голосування до $time';
  }

  @override
  String voteCard(int number) {
    return 'Картка $number';
  }

  @override
  String get voteCustom => 'Своє завдання організатора';

  @override
  String voteTotal(int count) {
    return 'Проголосували: $count';
  }

  @override
  String get voteMine => 'Твій вибір';

  @override
  String get voteClose => 'Завершити голосування';

  @override
  String get voteClosedMessage => 'Голосування вже завершилось';

  @override
  String get surpriseWaiting =>
      'Раптова клітинка: сьогоднішні дверцята відкриються несподівано. Перші 2 години — подвійні бали!';

  @override
  String surpriseDouble(String time) {
    return 'Подвійні бали до $time';
  }

  @override
  String pairWith(String names) {
    return 'Твоя пара: $names';
  }

  @override
  String get relayMine => 'Учорашнє — найшвидше в тебе. Обирай сьогоднішнє!';

  @override
  String get comebackMine => 'Шанс відігратися: сьогодні обираєш ти!';

  @override
  String jokersTitle(int count) {
    return 'Джокери: $count';
  }

  @override
  String jokersNext(int days) {
    return 'Ще $days дн. поспіль — і новий джокер';
  }

  @override
  String get jokerSkip => 'Пропустити день';

  @override
  String get jokerDouble => 'Подвоїти день';

  @override
  String get jokerGift => 'Подарувати';

  @override
  String get jokerGiftTitle => 'Кому подарувати джокер?';

  @override
  String get jokerSkipped => 'Сьогодні пропущено джокером — день зараховано';

  @override
  String get jokerDoubled => 'Сьогодні подвоєно джокером';

  @override
  String get jokerNone => 'Джокерів немає';

  @override
  String get jokerUsedToday => 'Сьогодні джокер уже використано';

  @override
  String get jokerAlreadyDone => 'Фото вже надіслано — пропуск не потрібен';

  @override
  String get pointsKindDouble => 'Подвоєння';

  @override
  String get pointsKindSkip => 'Пропуск джокером';

  @override
  String get groupViewerNames => 'Показувати, хто переглянув';

  @override
  String get groupViewerNamesHint =>
      'Автор фото бачить імена тих, хто його відкрив; вимкнено — лише кількість. Організатор списків не бачить';

  @override
  String get accountTitle => 'Вхід з нового пристрою';

  @override
  String get accountHint =>
      'Прив\'яжи Google або Apple — і з іншого телефона чи комп\'ютера увійдеш без PIN.';

  @override
  String get accountLinkGoogle => 'Прив\'язати Google';

  @override
  String get accountLinkApple => 'Прив\'язати Apple';

  @override
  String get accountLinkedGoogle =>
      'Прив\'язано Google: вхід з нового пристрою без PIN';

  @override
  String get accountLinkedApple =>
      'Прив\'язано Apple: вхід з нового пристрою без PIN';

  @override
  String get accountUnlink => 'Відв\'язати';

  @override
  String get accountTaken =>
      'Цей акаунт уже прив\'язаний до іншого учасника гри';

  @override
  String get accountUnlinked =>
      'Цей акаунт не прив\'язаний до гри. Увійди з PIN і прив\'яжи його у вкладці «Я»';

  @override
  String get accountOrSignIn => 'або, якщо прив\'язував акаунт:';

  @override
  String reportDayLikes(int count) {
    return '❤ $count';
  }

  @override
  String reportAverageDay(String share) {
    return 'У середньому за день виконували $share';
  }

  @override
  String get reportDepartments => 'Відділи';

  @override
  String reportDepartmentLine(
    String name,
    String played,
    String average,
    int count,
  ) {
    return '$name: брали участь $played, у середньому за день $average ($count осіб)';
  }

  @override
  String reportDepartmentsHidden(int count) {
    return 'Ще $count відд. — менше 5 осіб, не показуємо, щоб нікого не вирізняти';
  }

  @override
  String reportPrevious(String name) {
    return 'Порівняно з «$name»';
  }

  @override
  String reportPreviousPlayed(String now, String before) {
    return 'Брали участь: $now зараз, $before тоді';
  }

  @override
  String reportPreviousAverage(String now, String before) {
    return 'У середньому за день: $now зараз, $before тоді';
  }

  @override
  String reportPreviousPhotos(int photos, int days) {
    return 'Тоді: $photos фото за $days дн.';
  }

  @override
  String get packLabel => 'Пакет завдань';

  @override
  String get packBase => 'Без пакета';

  @override
  String get packNewYear => 'Новий рік і Різдво';

  @override
  String get packWinter => 'Зима';

  @override
  String get packSpring => 'Весна';

  @override
  String get packSummer => 'Літо';

  @override
  String get packTeambuilding => 'Тімбілдинг';

  @override
  String get packBirthday => 'День народження команди';

  @override
  String get packHint =>
      'Завдання пакета йдуть першими; решту днів доповнять завдання обраних тем';

  @override
  String get photoCameraOnly => 'У цій грі — лише фото з камери';

  @override
  String get photoCameraOnlyWeb =>
      'Організатор просить фото з камери. Режим діє лише в застосунку; фото з галереї з сайту він побачить із позначкою.';

  @override
  String get photoOffRule => 'Не з камери, хоча гра — лише з камери';

  @override
  String get groupCameraOnly => 'Лише фото з камери';

  @override
  String get groupCameraOnlyHint =>
      'У застосунках iOS і Android не буде галереї; фото з галереї чи зняті раніше ти побачиш із позначкою. На сайті вибір не обмежується';

  @override
  String get finalVideoTitle => 'Фінальне відео';

  @override
  String get finalVideoHint =>
      '30–60 секунд: найпопулярніше фото кожного дня, топ-3 і логотип. Фото, які автори прибрали з фіналу, не потрапляють.';

  @override
  String get finalVideoMake => 'Зібрати відео';

  @override
  String get finalVideoRemake => 'Зібрати заново';

  @override
  String get finalVideoRendering => 'Збираємо відео — це до хвилини…';

  @override
  String finalVideoReady(int seconds, int photos) {
    return 'Готово: $seconds с, фото з $photos дн.';
  }

  @override
  String get finalVideoDownload => 'Завантажити відео';

  @override
  String get finalVideoBusy =>
      'Сервер саме збирає інше відео — спробуй за хвилину';

  @override
  String get photoHideFromFinal => 'Не показувати у фіналі';

  @override
  String get loadFailedTitle => 'Не вдалося завантажити';

  @override
  String get loadFailedBody =>
      'Перевір інтернет і спробуй ще раз. Твої фото й бали збережені на сервері.';

  @override
  String get loadFailedRetry => 'Спробувати ще раз';

  @override
  String get feedEmptyBody =>
      'Чужі фото відкриються, щойно ти надішлеш своє, а для всіх — о 9:00 через два дні після дня завдання.';

  @override
  String get feedEmptyAction => 'До завдання дня';

  @override
  String get feedFilteredEmpty => 'Нічого за цим фільтром';

  @override
  String get feedClearFilter => 'Скинути фільтр';

  @override
  String get ratingEmptyBody =>
      'Бали з\'являться після першого дня: за фото, швидкість, лайки й спільну мету.';

  @override
  String get ratingEmptyAction => 'Як нараховуються бали';

  @override
  String get notificationsEmptyBody =>
      'Тут з\'являться нагадування, лайки й коментарі до твоїх фото.';

  @override
  String get daysNoGameOwnerBody =>
      'Обери дату старту, тривалість і режим — і календар заповниться завданнями.';

  @override
  String get daysNoGamePlayerBody =>
      'Твій організатор ще готує гру. Ми повідомимо, коли відкриється перший день.';

  @override
  String get daysSetupAction => 'Налаштувати гру';

  @override
  String get helpPlayerTitle => 'Як грати';

  @override
  String get helpOrganizerTitle => 'Як вести гру';

  @override
  String get helpOpenPlayer => 'Як грати';

  @override
  String get helpOpenOrganizer => 'Як вести гру';

  @override
  String get helpDailyTitle => 'Щодня';

  @override
  String get helpDailyBody =>
      'Щодня відкривається одне завдання. Зроби фото й надішли його у вкладці «Календар».';

  @override
  String get helpPointsTitle => 'Бали';

  @override
  String get helpPointsBody =>
      'За фото дня — 10 балів. Перші троє отримують ще +5, +3 і +2. За кожен день запізнення — −2, але щонайменше 4 бали лишаються. За лайки — до +5. Якщо завдання виконали 80% групи, кожен, хто його зробив, отримує +3.';

  @override
  String get helpRevealTitle => 'Коли видно фото';

  @override
  String get helpRevealBody =>
      'Чужі фото розмиті, поки ти не надішлеш своє за цей день. Для всіх вони відкриваються о 9:00 через два дні після дня завдання.';

  @override
  String get helpJokersTitle => 'Джокери';

  @override
  String get helpJokersBody =>
      'За 3 дні поспіль, виконані вчасно, ти отримуєш джокера. Ним можна отримати за фото дня ще 10 базових балів (+10), пропустити день без втрати балів або подарувати іншому учаснику.';

  @override
  String get helpModesTitle => 'Режими гри';

  @override
  String get helpModesBody =>
      'Організатор обирає, як відкривається завдання: щодня в заданий час, рулеткою, на зборах, естафетою, голосуванням, раптово чи в парі. Що робити саме сьогодні — написано на картці дня.';

  @override
  String get helpSantaTitle => 'Тайний Санта';

  @override
  String get helpSantaBody =>
      'Якщо організатор увімкнув Санту, долучайся зі списком бажань. Після жеребкування побачиш, кому даруєш, і зможеш надіслати до трьох анонімних підказок. Хто дарував тобі, дізнаєшся в день обміну.';

  @override
  String get helpOrgStartTitle => 'Як почати';

  @override
  String get helpOrgStartBody =>
      'Створи групу й налаштуй гру: дата старту, тривалість, режим і категорії завдань. Поділися запрошенням — учасники входять без реєстрації.';

  @override
  String get helpOrgDuringTitle => 'Під час гри';

  @override
  String get helpOrgDuringBody =>
      'Стеж за прогресом дня й анонімно штурхай тих, хто ще не виконав. Розглядай скарги на фото. Призи й Тайного Санту налаштовуєш на вкладці «Група».';

  @override
  String get helpOrgFinalTitle => 'Фінал і звіт';

  @override
  String get helpOrgFinalBody =>
      'Після останнього дня всі бачать фінал: топ-3, номінації, призи й колаж. Ти можеш зробити відеоролик і завантажити HR-звіт — лише цифри групи, без імен.';

  @override
  String get repeatGameAction => 'Нова гра з цією командою';

  @override
  String get repeatGameHint =>
      'Ті самі налаштування, режим і пакет завдань. Фото й бали не переносяться: учасники приєднаються самі одним дотиком.';

  @override
  String get repeatGameName => 'Назва гри';

  @override
  String repeatGameStart(String date) {
    return 'Старт: $date';
  }

  @override
  String get repeatGameCreate => 'Створити гру';

  @override
  String nextGameTitle(String name) {
    return 'Нова гра: «$name»';
  }

  @override
  String get nextGameBody => 'Організатор запустив нову гру з вашою командою.';

  @override
  String get nextGameJoin => 'Приєднатися';

  @override
  String get nextGameConfirmBody =>
      'У нову гру перейдуть лише твоє ім\'я й аватар. Фото й бали лишаться в цій грі. Приєднуючись, ти погоджуєшся з умовами й політикою конфіденційності.';

  @override
  String get nextGameNameTaken =>
      'У новій грі вже є учасник із твоїм ім\'ям. Приєднайся за посиланням-запрошенням.';

  @override
  String get notificationNewGame =>
      'Організатор запустив нову гру з вашою командою';

  @override
  String get welcomeMember => 'Я вже учасник';

  @override
  String get memberSignInTitle => 'Увійти як учасник';

  @override
  String get memberSignInBody =>
      'Увійди тим Google або Apple, який ти прив\'язав у грі: покажемо твої групи.';

  @override
  String get memberPickGroup => 'Обери групу';

  @override
  String memberAsName(String name) {
    return 'Ти там: $name';
  }

  @override
  String get memberNoGroups =>
      'Цей акаунт не прив\'язаний у жодній групі. Попроси в організатора посилання-запрошення.';

  @override
  String get memberBack => 'На початок';

  @override
  String get sessionEnded =>
      'Сесія завершилась — увійди знову: за посиланням-запрошенням і PIN або через «Я вже учасник».';

  @override
  String photoViewedBy(int count) {
    return 'Переглянули: $count';
  }

  @override
  String get photoMore => 'Ще дії';

  @override
  String get organizerBack => 'Назад';

  @override
  String get organizerSignOut => 'Вийти з акаунта';

  @override
  String get toMyGroups => 'До своїх груп';

  @override
  String get signOutAndJoin => 'Вийти й приєднатися як учасник';

  @override
  String get feedFilters => 'Фільтри';

  @override
  String get feedOpenPhoto => 'Відкрити фото';

  @override
  String get webhookTitle => 'Новини гри в Slack або Teams';

  @override
  String get webhookSubtitle =>
      'Нове завдання, розкриті фото й нова гра — у канал вашої команди';

  @override
  String get webhookHowSlack =>
      'У Slack: Apps → Incoming Webhooks → Add to Slack → оберіть канал і скопіюйте Webhook URL.';

  @override
  String get webhookHowTeams =>
      'У Teams: канал → ⋯ → Workflows → «Post to a channel when a webhook request is received» → скопіюйте посилання.';

  @override
  String get webhookUrlLabel => 'Посилання вебхука';

  @override
  String get webhookSave => 'Підключити';

  @override
  String get webhookTest => 'Надіслати перевірку';

  @override
  String get webhookTestSent => 'Перевірку надіслано — подивіться в канал';

  @override
  String get webhookTestFailed => 'Не вдалося надіслати. Перевірте посилання';

  @override
  String get webhookChange => 'Змінити';

  @override
  String get webhookRemove => 'Вимкнути';

  @override
  String get webhookRemoveTitle => 'Вимкнути новини в канал?';

  @override
  String get webhookRemoveBody =>
      'Новини гри більше не надходитимуть у канал Slack чи Teams. Підключити знову можна будь-коли.';

  @override
  String get webhookErrInvalid =>
      'Це не посилання вхідного вебхука Slack чи Teams';

  @override
  String get webhookErrWrongKind =>
      'Це посилання іншого сервісу — оберіть його вгорі';

  @override
  String get webhookLostTitle => 'Новини в Slack/Teams вимкнено';

  @override
  String get webhookLostBody =>
      'Кілька спроб надіслати новини гри в канал не вдалися, тож ми їх вимкнули. Перевірте посилання вебхука й підключіть знову.';

  @override
  String get webhookLostAction => 'Налаштувати знову';

  @override
  String get commentReport => 'Поскаржитись';

  @override
  String get reportFailed => 'Не вдалося надіслати — спробуй ще раз';

  @override
  String get commentReasonInappropriate => 'Образливий або недоречний';

  @override
  String get blockMember => 'Заблокувати автора';

  @override
  String blockTitle(String name) {
    return 'Заблокувати учасника $name?';
  }

  @override
  String get blockBody =>
      'Ти більше не бачитимеш фото й коментарів цього учасника. Організатор дізнається про це, сам учасник — ні. Розблокувати можна у вкладці «Я».';

  @override
  String get blockConfirm => 'Заблокувати';

  @override
  String blockDone(String name) {
    return '$name заблоковано';
  }

  @override
  String get blockFailed => 'Не вдалося заблокувати — спробуй ще раз';

  @override
  String get blockedTitle => 'Заблоковані';

  @override
  String get blockedEmpty => 'Заблокованих немає';

  @override
  String get unblock => 'Розблокувати';

  @override
  String get complaintsPhotos => 'Фото';

  @override
  String get complaintsComments => 'Коментарі';

  @override
  String get complaintsMembers => 'Заблоковані учасники';

  @override
  String complaintsReportedBy(String names) {
    return 'Поскаржились: $names';
  }

  @override
  String complaintsBlockedBy(String names) {
    return 'Заблокували: $names';
  }
}
