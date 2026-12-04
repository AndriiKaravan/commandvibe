import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_uk.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('uk'),
  ];

  /// No description provided for @welcomeTitle.
  ///
  /// In uk, this message translates to:
  /// **'Фото-челендж для своїх'**
  String get welcomeTitle;

  /// No description provided for @welcomeBody.
  ///
  /// In uk, this message translates to:
  /// **'Щодня нове завдання, фото друзів відкриваються, коли виконаєш і ти.'**
  String get welcomeBody;

  /// No description provided for @organizerSignIn.
  ///
  /// In uk, this message translates to:
  /// **'Я організатор'**
  String get organizerSignIn;

  /// No description provided for @haveInvite.
  ///
  /// In uk, this message translates to:
  /// **'У мене є посилання-запрошення'**
  String get haveInvite;

  /// No description provided for @signInWithGoogle.
  ///
  /// In uk, this message translates to:
  /// **'Увійти через Google'**
  String get signInWithGoogle;

  /// No description provided for @signInWithApple.
  ///
  /// In uk, this message translates to:
  /// **'Увійти через Apple'**
  String get signInWithApple;

  /// No description provided for @signInFailed.
  ///
  /// In uk, this message translates to:
  /// **'Не вдалося увійти. Спробуй ще раз.'**
  String get signInFailed;

  /// No description provided for @openInBrowserHint.
  ///
  /// In uk, this message translates to:
  /// **'Якщо вхід не відкривається, відкрий сторінку у браузері.'**
  String get openInBrowserHint;

  /// No description provided for @createGroupTitle.
  ///
  /// In uk, this message translates to:
  /// **'Нова група'**
  String get createGroupTitle;

  /// No description provided for @groupNameLabel.
  ///
  /// In uk, this message translates to:
  /// **'Назва групи'**
  String get groupNameLabel;

  /// No description provided for @playsTooLabel.
  ///
  /// In uk, this message translates to:
  /// **'Я теж граю'**
  String get playsTooLabel;

  /// No description provided for @approveNewLabel.
  ///
  /// In uk, this message translates to:
  /// **'Підтверджувати нових учасників'**
  String get approveNewLabel;

  /// No description provided for @createGroupAction.
  ///
  /// In uk, this message translates to:
  /// **'Створити'**
  String get createGroupAction;

  /// No description provided for @inviteTitle.
  ///
  /// In uk, this message translates to:
  /// **'Запроси учасників'**
  String get inviteTitle;

  /// No description provided for @inviteBody.
  ///
  /// In uk, this message translates to:
  /// **'Надішли це посилання в чат групи. Хто відкриє — вводить ім\'я і вже в грі.'**
  String get inviteBody;

  /// No description provided for @shareInvite.
  ///
  /// In uk, this message translates to:
  /// **'Поділитися посиланням'**
  String get shareInvite;

  /// No description provided for @copyInvite.
  ///
  /// In uk, this message translates to:
  /// **'Скопіювати'**
  String get copyInvite;

  /// No description provided for @copied.
  ///
  /// In uk, this message translates to:
  /// **'Скопійовано'**
  String get copied;

  /// No description provided for @inviteQrTitle.
  ///
  /// In uk, this message translates to:
  /// **'QR-код запрошення'**
  String get inviteQrTitle;

  /// No description provided for @inviteQrCaption.
  ///
  /// In uk, this message translates to:
  /// **'Скануй, щоб приєднатися'**
  String get inviteQrCaption;

  /// No description provided for @inviteQrDownload.
  ///
  /// In uk, this message translates to:
  /// **'Завантажити PNG'**
  String get inviteQrDownload;

  /// No description provided for @inviteQrFullscreen.
  ///
  /// In uk, this message translates to:
  /// **'На весь екран'**
  String get inviteQrFullscreen;

  /// No description provided for @inviteQrClose.
  ///
  /// In uk, this message translates to:
  /// **'Закрити'**
  String get inviteQrClose;

  /// No description provided for @toGroup.
  ///
  /// In uk, this message translates to:
  /// **'До групи'**
  String get toGroup;

  /// No description provided for @joinTitle.
  ///
  /// In uk, this message translates to:
  /// **'Вас запросили в «{groupName}»'**
  String joinTitle(String groupName);

  /// No description provided for @joinMembers.
  ///
  /// In uk, this message translates to:
  /// **'Уже в грі: {count}'**
  String joinMembers(int count);

  /// No description provided for @yourNameLabel.
  ///
  /// In uk, this message translates to:
  /// **'Твоє ім\'я або нікнейм'**
  String get yourNameLabel;

  /// No description provided for @joinAction.
  ///
  /// In uk, this message translates to:
  /// **'Увійти в гру'**
  String get joinAction;

  /// No description provided for @alreadyPlaying.
  ///
  /// In uk, this message translates to:
  /// **'Я вже в грі'**
  String get alreadyPlaying;

  /// No description provided for @telegramTaken.
  ///
  /// In uk, this message translates to:
  /// **'Цей Telegram уже в групі під іншим ім\'ям. Увійди через «Я вже в грі» з тим ім\'ям і PIN.'**
  String get telegramTaken;

  /// No description provided for @telegramWelcomeTitle.
  ///
  /// In uk, this message translates to:
  /// **'Відкрий посилання з групи'**
  String get telegramWelcomeTitle;

  /// No description provided for @telegramWelcomeBody.
  ///
  /// In uk, this message translates to:
  /// **'Застосунок відкрито з меню бота, тож він ще не знає твоєї групи. Відкрий посилання-запрошення в чаті групи або встав посилання чи код нижче.'**
  String get telegramWelcomeBody;

  /// No description provided for @telegramInviteLabel.
  ///
  /// In uk, this message translates to:
  /// **'Посилання або код запрошення'**
  String get telegramInviteLabel;

  /// No description provided for @nameTaken.
  ///
  /// In uk, this message translates to:
  /// **'Таке ім\'я вже є в групі. Обери інше або натисни «Я вже в грі».'**
  String get nameTaken;

  /// No description provided for @inviteClosed.
  ///
  /// In uk, this message translates to:
  /// **'Організатор оновив посилання-запрошення — попроси нове. Якщо ти вже учасник, увійди через свій акаунт.'**
  String get inviteClosed;

  /// No description provided for @groupFull.
  ///
  /// In uk, this message translates to:
  /// **'У групі вже немає місць.'**
  String get groupFull;

  /// No description provided for @invalidName.
  ///
  /// In uk, this message translates to:
  /// **'Введи ім\'я до 40 символів.'**
  String get invalidName;

  /// No description provided for @pendingApproval.
  ///
  /// In uk, this message translates to:
  /// **'Чекаємо підтвердження організатора.'**
  String get pendingApproval;

  /// No description provided for @pinTitle.
  ///
  /// In uk, this message translates to:
  /// **'Придумай PIN'**
  String get pinTitle;

  /// No description provided for @pinBody.
  ///
  /// In uk, this message translates to:
  /// **'4 цифри, щоб увійти з іншого пристрою.'**
  String get pinBody;

  /// No description provided for @pinLabel.
  ///
  /// In uk, this message translates to:
  /// **'PIN'**
  String get pinLabel;

  /// No description provided for @pinSave.
  ///
  /// In uk, this message translates to:
  /// **'Зберегти'**
  String get pinSave;

  /// No description provided for @pinSkip.
  ///
  /// In uk, this message translates to:
  /// **'Пізніше'**
  String get pinSkip;

  /// No description provided for @pinInvalid.
  ///
  /// In uk, this message translates to:
  /// **'PIN — рівно 4 цифри.'**
  String get pinInvalid;

  /// No description provided for @returningTitle.
  ///
  /// In uk, this message translates to:
  /// **'Повернення в гру'**
  String get returningTitle;

  /// No description provided for @returningAction.
  ///
  /// In uk, this message translates to:
  /// **'Увійти'**
  String get returningAction;

  /// No description provided for @wrongPin.
  ///
  /// In uk, this message translates to:
  /// **'Невірний PIN. Лишилось спроб: {attemptsLeft}'**
  String wrongPin(int attemptsLeft);

  /// No description provided for @pinLocked.
  ///
  /// In uk, this message translates to:
  /// **'Забагато спроб. Спробуй через {minutes} хв або попроси організатора скинути PIN.'**
  String pinLocked(int minutes);

  /// No description provided for @noSuchLogin.
  ///
  /// In uk, this message translates to:
  /// **'Не знайшли такого гравця з PIN. Перевір ім\'я.'**
  String get noSuchLogin;

  /// No description provided for @networkError.
  ///
  /// In uk, this message translates to:
  /// **'Немає зв\'язку з сервером. Перевір інтернет.'**
  String get networkError;

  /// No description provided for @genericError.
  ///
  /// In uk, this message translates to:
  /// **'Щось пішло не так. Спробуй ще раз.'**
  String get genericError;

  /// No description provided for @membersTitle.
  ///
  /// In uk, this message translates to:
  /// **'Учасники'**
  String get membersTitle;

  /// No description provided for @pendingMembers.
  ///
  /// In uk, this message translates to:
  /// **'Чекають підтвердження'**
  String get pendingMembers;

  /// No description provided for @approve.
  ///
  /// In uk, this message translates to:
  /// **'Підтвердити'**
  String get approve;

  /// No description provided for @remove.
  ///
  /// In uk, this message translates to:
  /// **'Вилучити'**
  String get remove;

  /// No description provided for @you.
  ///
  /// In uk, this message translates to:
  /// **'ти'**
  String get you;

  /// No description provided for @signOut.
  ///
  /// In uk, this message translates to:
  /// **'Вийти'**
  String get signOut;

  /// No description provided for @organizerOwnLink.
  ///
  /// In uk, this message translates to:
  /// **'Ти увійшов як організатор. Щоб грати в цій групі як учасник, вийди з акаунта організатора.'**
  String get organizerOwnLink;

  /// No description provided for @groupCalendarButton.
  ///
  /// In uk, this message translates to:
  /// **'Календар гри'**
  String get groupCalendarButton;

  /// No description provided for @calendarTitle.
  ///
  /// In uk, this message translates to:
  /// **'Календар гри'**
  String get calendarTitle;

  /// No description provided for @gameSetupTitle.
  ///
  /// In uk, this message translates to:
  /// **'Налаштування гри'**
  String get gameSetupTitle;

  /// No description provided for @startDateLabel.
  ///
  /// In uk, this message translates to:
  /// **'Перший день: {date}'**
  String startDateLabel(String date);

  /// No description provided for @daysLabel.
  ///
  /// In uk, this message translates to:
  /// **'Тривалість: {count} дн.'**
  String daysLabel(int count);

  /// No description provided for @openTimeLabel.
  ///
  /// In uk, this message translates to:
  /// **'Час відкриття дня: {time}'**
  String openTimeLabel(String time);

  /// No description provided for @modeLabel.
  ///
  /// In uk, this message translates to:
  /// **'Як обираємо завдання'**
  String get modeLabel;

  /// No description provided for @modeAuto.
  ///
  /// In uk, this message translates to:
  /// **'Авто щодня'**
  String get modeAuto;

  /// No description provided for @modeRoulette.
  ///
  /// In uk, this message translates to:
  /// **'Рулетка'**
  String get modeRoulette;

  /// No description provided for @categoriesLabel.
  ///
  /// In uk, this message translates to:
  /// **'Теми завдань'**
  String get categoriesLabel;

  /// No description provided for @categoryHome.
  ///
  /// In uk, this message translates to:
  /// **'Вдома'**
  String get categoryHome;

  /// No description provided for @categoryStreet.
  ///
  /// In uk, this message translates to:
  /// **'Вулиця'**
  String get categoryStreet;

  /// No description provided for @categoryOffice.
  ///
  /// In uk, this message translates to:
  /// **'Офіс'**
  String get categoryOffice;

  /// No description provided for @categoryCheap.
  ///
  /// In uk, this message translates to:
  /// **'Дешево'**
  String get categoryCheap;

  /// No description provided for @categoryKids.
  ///
  /// In uk, this message translates to:
  /// **'З дітьми'**
  String get categoryKids;

  /// No description provided for @categoryWinter.
  ///
  /// In uk, this message translates to:
  /// **'Зима'**
  String get categoryWinter;

  /// No description provided for @categorySummer.
  ///
  /// In uk, this message translates to:
  /// **'Літо'**
  String get categorySummer;

  /// No description provided for @categoryTeam.
  ///
  /// In uk, this message translates to:
  /// **'Командне'**
  String get categoryTeam;

  /// No description provided for @categoryPair.
  ///
  /// In uk, this message translates to:
  /// **'Парне'**
  String get categoryPair;

  /// No description provided for @saveGame.
  ///
  /// In uk, this message translates to:
  /// **'Скласти календар'**
  String get saveGame;

  /// No description provided for @setupStartInPast.
  ///
  /// In uk, this message translates to:
  /// **'Перший день не може бути в минулому.'**
  String get setupStartInPast;

  /// No description provided for @setupInvalidDays.
  ///
  /// In uk, this message translates to:
  /// **'Тривалість — від 7 до 31 дня.'**
  String get setupInvalidDays;

  /// No description provided for @setupNoCategories.
  ///
  /// In uk, this message translates to:
  /// **'Обери хоча б одну тему.'**
  String get setupNoCategories;

  /// No description provided for @setupGameStarted.
  ///
  /// In uk, this message translates to:
  /// **'Гра вже почалась — налаштування змінити не можна.'**
  String get setupGameStarted;

  /// No description provided for @dayNumber.
  ///
  /// In uk, this message translates to:
  /// **'День {number}'**
  String dayNumber(int number);

  /// No description provided for @dayOpenState.
  ///
  /// In uk, this message translates to:
  /// **'відкрито'**
  String get dayOpenState;

  /// No description provided for @dayPickingState.
  ///
  /// In uk, this message translates to:
  /// **'обирає рулетка'**
  String get dayPickingState;

  /// No description provided for @otherTask.
  ///
  /// In uk, this message translates to:
  /// **'Інше'**
  String get otherTask;

  /// No description provided for @pickTask.
  ///
  /// In uk, this message translates to:
  /// **'З каталогу'**
  String get pickTask;

  /// No description provided for @ownTask.
  ///
  /// In uk, this message translates to:
  /// **'Своє'**
  String get ownTask;

  /// No description provided for @moveDayUp.
  ///
  /// In uk, this message translates to:
  /// **'Вище'**
  String get moveDayUp;

  /// No description provided for @moveDayDown.
  ///
  /// In uk, this message translates to:
  /// **'Нижче'**
  String get moveDayDown;

  /// No description provided for @editDayOpened.
  ///
  /// In uk, this message translates to:
  /// **'Цей день уже відкрився — змінити його не можна.'**
  String get editDayOpened;

  /// No description provided for @editNoMoreTasks.
  ///
  /// In uk, this message translates to:
  /// **'Більше немає нових завдань для цих тем.'**
  String get editNoMoreTasks;

  /// No description provided for @editTaskInGame.
  ///
  /// In uk, this message translates to:
  /// **'Це завдання вже є в календарі.'**
  String get editTaskInGame;

  /// No description provided for @calendarNotSetUp.
  ///
  /// In uk, this message translates to:
  /// **'Календар ще не складено.'**
  String get calendarNotSetUp;

  /// No description provided for @setUpGame.
  ///
  /// In uk, this message translates to:
  /// **'Налаштувати гру'**
  String get setUpGame;

  /// No description provided for @changeSettings.
  ///
  /// In uk, this message translates to:
  /// **'Змінити налаштування'**
  String get changeSettings;

  /// No description provided for @catalogSearchHint.
  ///
  /// In uk, this message translates to:
  /// **'Пошук завдання'**
  String get catalogSearchHint;

  /// No description provided for @catalogAllCategories.
  ///
  /// In uk, this message translates to:
  /// **'Усі теми'**
  String get catalogAllCategories;

  /// No description provided for @catalogNothingFound.
  ///
  /// In uk, this message translates to:
  /// **'Нічого не знайдено.'**
  String get catalogNothingFound;

  /// No description provided for @ownTaskTitle.
  ///
  /// In uk, this message translates to:
  /// **'Своє завдання'**
  String get ownTaskTitle;

  /// No description provided for @ownTaskNameLabel.
  ///
  /// In uk, this message translates to:
  /// **'Назва'**
  String get ownTaskNameLabel;

  /// No description provided for @ownTaskDescriptionLabel.
  ///
  /// In uk, this message translates to:
  /// **'Опис'**
  String get ownTaskDescriptionLabel;

  /// No description provided for @ownTaskNameEnLabel.
  ///
  /// In uk, this message translates to:
  /// **'Title (англійською, за бажанням)'**
  String get ownTaskNameEnLabel;

  /// No description provided for @ownTaskDescriptionEnLabel.
  ///
  /// In uk, this message translates to:
  /// **'Description (англійською, за бажанням)'**
  String get ownTaskDescriptionEnLabel;

  /// No description provided for @saveTask.
  ///
  /// In uk, this message translates to:
  /// **'Зберегти'**
  String get saveTask;

  /// No description provided for @retry.
  ///
  /// In uk, this message translates to:
  /// **'Повторити'**
  String get retry;

  /// No description provided for @todayTitle.
  ///
  /// In uk, this message translates to:
  /// **'Завдання дня'**
  String get todayTitle;

  /// No description provided for @todayNotConfigured.
  ///
  /// In uk, this message translates to:
  /// **'Гру ще не налаштовано.'**
  String get todayNotConfigured;

  /// No description provided for @todayBeforeStart.
  ///
  /// In uk, this message translates to:
  /// **'Гра починається {when}'**
  String todayBeforeStart(String when);

  /// No description provided for @todayWaitingMine.
  ///
  /// In uk, this message translates to:
  /// **'Твоя черга крутити рулетку!'**
  String get todayWaitingMine;

  /// No description provided for @todayWaitingOther.
  ///
  /// In uk, this message translates to:
  /// **'Рулетку крутить інший гравець. Якщо не встигне, крутне гра.'**
  String get todayWaitingOther;

  /// No description provided for @todaySpinUntil.
  ///
  /// In uk, this message translates to:
  /// **'Крутити до {time}'**
  String todaySpinUntil(String time);

  /// No description provided for @todaySpin.
  ///
  /// In uk, this message translates to:
  /// **'Крутити'**
  String get todaySpin;

  /// No description provided for @todaySpinning.
  ///
  /// In uk, this message translates to:
  /// **'Рулетка крутиться…'**
  String get todaySpinning;

  /// No description provided for @todayLoadingTask.
  ///
  /// In uk, this message translates to:
  /// **'Завантажуємо завдання…'**
  String get todayLoadingTask;

  /// No description provided for @todayFinished.
  ///
  /// In uk, this message translates to:
  /// **'Гру завершено. Дякуємо за гру!'**
  String get todayFinished;

  /// No description provided for @todayTurnOver.
  ///
  /// In uk, this message translates to:
  /// **'Рулетку вже крутнули.'**
  String get todayTurnOver;

  /// No description provided for @photoSubmit.
  ///
  /// In uk, this message translates to:
  /// **'Виконати'**
  String get photoSubmit;

  /// No description provided for @photoDone.
  ///
  /// In uk, this message translates to:
  /// **'Виконано'**
  String get photoDone;

  /// No description provided for @photoReplace.
  ///
  /// In uk, this message translates to:
  /// **'Змінити фото'**
  String get photoReplace;

  /// No description provided for @photoFromCamera.
  ///
  /// In uk, this message translates to:
  /// **'Зняти'**
  String get photoFromCamera;

  /// No description provided for @photoFromGallery.
  ///
  /// In uk, this message translates to:
  /// **'Обрати з галереї'**
  String get photoFromGallery;

  /// No description provided for @photoUploading.
  ///
  /// In uk, this message translates to:
  /// **'Надсилаємо…'**
  String get photoUploading;

  /// No description provided for @photoConfirmReplace.
  ///
  /// In uk, this message translates to:
  /// **'Замінити фото? Попереднє зникне'**
  String get photoConfirmReplace;

  /// No description provided for @photoReplaceYes.
  ///
  /// In uk, this message translates to:
  /// **'Замінити'**
  String get photoReplaceYes;

  /// No description provided for @photoCancel.
  ///
  /// In uk, this message translates to:
  /// **'Скасувати'**
  String get photoCancel;

  /// No description provided for @photoCaptionLabel.
  ///
  /// In uk, this message translates to:
  /// **'Підпис (необов\'язково)'**
  String get photoCaptionLabel;

  /// No description provided for @photoCaptionEdit.
  ///
  /// In uk, this message translates to:
  /// **'Змінити підпис'**
  String get photoCaptionEdit;

  /// No description provided for @photoCaptionAdd.
  ///
  /// In uk, this message translates to:
  /// **'Додати підпис'**
  String get photoCaptionAdd;

  /// No description provided for @photoErrChanged.
  ///
  /// In uk, this message translates to:
  /// **'Фото щойно змінилось — відкрий його ще раз'**
  String get photoErrChanged;

  /// No description provided for @photoRetry.
  ///
  /// In uk, this message translates to:
  /// **'Спробувати ще раз'**
  String get photoRetry;

  /// No description provided for @photoErrTooLarge.
  ///
  /// In uk, this message translates to:
  /// **'Фото завелике — зніми ще раз або обери менше'**
  String get photoErrTooLarge;

  /// No description provided for @photoErrHeic.
  ///
  /// In uk, this message translates to:
  /// **'Формат HEIC поки не підтримується — зніми фото камерою або обери інше'**
  String get photoErrHeic;

  /// No description provided for @photoErrOneFile.
  ///
  /// In uk, this message translates to:
  /// **'Перетягни один файл за раз'**
  String get photoErrOneFile;

  /// No description provided for @photoDropHint.
  ///
  /// In uk, this message translates to:
  /// **'Або перетягни фото сюди'**
  String get photoDropHint;

  /// No description provided for @photoDropRelease.
  ///
  /// In uk, this message translates to:
  /// **'Відпусти, щоб завантажити'**
  String get photoDropRelease;

  /// No description provided for @photoDropOff.
  ///
  /// In uk, this message translates to:
  /// **'Перетягування вимкнене: група просить фото з камери.'**
  String get photoDropOff;

  /// No description provided for @photoErrInvalid.
  ///
  /// In uk, this message translates to:
  /// **'Не вдалося прочитати фото — обери інше'**
  String get photoErrInvalid;

  /// No description provided for @photoErrRevealPassed.
  ///
  /// In uk, this message translates to:
  /// **'Фото цього дня вже відкрились — замінити не можна'**
  String get photoErrRevealPassed;

  /// No description provided for @photoErrDayClosed.
  ///
  /// In uk, this message translates to:
  /// **'Цей день уже не приймає фото'**
  String get photoErrDayClosed;

  /// No description provided for @photoErrHidden.
  ///
  /// In uk, this message translates to:
  /// **'Твоє фото приховав організатор — замінити не можна'**
  String get photoErrHidden;

  /// No description provided for @photoErrNetwork.
  ///
  /// In uk, this message translates to:
  /// **'Не вдалося надіслати — перевір з\'єднання і спробуй ще раз'**
  String get photoErrNetwork;

  /// No description provided for @photoBlurTitle.
  ///
  /// In uk, this message translates to:
  /// **'Виконай завдання — і побач одразу'**
  String get photoBlurTitle;

  /// No description provided for @photoBlurReveal.
  ///
  /// In uk, this message translates to:
  /// **'або відкриється {date} о {time}'**
  String photoBlurReveal(String date, String time);

  /// No description provided for @photoLateHint.
  ///
  /// In uk, this message translates to:
  /// **'Ще можна виконати — до кінця челенджу'**
  String get photoLateHint;

  /// No description provided for @photoReport.
  ///
  /// In uk, this message translates to:
  /// **'Поскаржитись'**
  String get photoReport;

  /// No description provided for @photoReasonInappropriate.
  ///
  /// In uk, this message translates to:
  /// **'Недоречне фото'**
  String get photoReasonInappropriate;

  /// No description provided for @photoReasonNotTask.
  ///
  /// In uk, this message translates to:
  /// **'Не за завданням'**
  String get photoReasonNotTask;

  /// No description provided for @photoReasonOther.
  ///
  /// In uk, this message translates to:
  /// **'Інше'**
  String get photoReasonOther;

  /// No description provided for @photoReported.
  ///
  /// In uk, this message translates to:
  /// **'Скаргу надіслано'**
  String get photoReported;

  /// No description provided for @photoTakenEarlier.
  ///
  /// In uk, this message translates to:
  /// **'Знято раніше, ніж відкрито завдання'**
  String get photoTakenEarlier;

  /// No description provided for @photoSourceCamera.
  ///
  /// In uk, this message translates to:
  /// **'Знято камерою'**
  String get photoSourceCamera;

  /// No description provided for @photoSourceGallery.
  ///
  /// In uk, this message translates to:
  /// **'З галереї'**
  String get photoSourceGallery;

  /// No description provided for @photoHide.
  ///
  /// In uk, this message translates to:
  /// **'Приховати'**
  String get photoHide;

  /// No description provided for @photoRestore.
  ///
  /// In uk, this message translates to:
  /// **'Повернути'**
  String get photoRestore;

  /// No description provided for @photoDismiss.
  ///
  /// In uk, this message translates to:
  /// **'Відхилити скаргу'**
  String get photoDismiss;

  /// No description provided for @photoHiddenBadge.
  ///
  /// In uk, this message translates to:
  /// **'Приховано організатором'**
  String get photoHiddenBadge;

  /// No description provided for @photoOpenComplaints.
  ///
  /// In uk, this message translates to:
  /// **'Скарг: {count}'**
  String photoOpenComplaints(int count);

  /// No description provided for @photoViewerFailed.
  ///
  /// In uk, this message translates to:
  /// **'Не вдалося завантажити фото'**
  String get photoViewerFailed;

  /// No description provided for @complaintsTitle.
  ///
  /// In uk, this message translates to:
  /// **'Скарги'**
  String get complaintsTitle;

  /// No description provided for @complaintsButton.
  ///
  /// In uk, this message translates to:
  /// **'Скарги ({count})'**
  String complaintsButton(int count);

  /// No description provided for @complaintsEmpty.
  ///
  /// In uk, this message translates to:
  /// **'Скарг немає'**
  String get complaintsEmpty;

  /// No description provided for @complaintsDay.
  ///
  /// In uk, this message translates to:
  /// **'День {day}'**
  String complaintsDay(int day);

  /// No description provided for @photoOpen.
  ///
  /// In uk, this message translates to:
  /// **'Відкрити фото'**
  String get photoOpen;

  /// No description provided for @myGroupsTitle.
  ///
  /// In uk, this message translates to:
  /// **'Мої групи'**
  String get myGroupsTitle;

  /// No description provided for @myGroupsFailed.
  ///
  /// In uk, this message translates to:
  /// **'Не вдалося завантажити групи'**
  String get myGroupsFailed;

  /// No description provided for @myGroupsRetry.
  ///
  /// In uk, this message translates to:
  /// **'Спробувати ще раз'**
  String get myGroupsRetry;

  /// No description provided for @myGroupsMembers.
  ///
  /// In uk, this message translates to:
  /// **'Учасників: {count}'**
  String myGroupsMembers(int count);

  /// No description provided for @groupStatusDraft.
  ///
  /// In uk, this message translates to:
  /// **'Налаштування'**
  String get groupStatusDraft;

  /// No description provided for @groupStatusActive.
  ///
  /// In uk, this message translates to:
  /// **'Гра триває'**
  String get groupStatusActive;

  /// No description provided for @groupStatusFinished.
  ///
  /// In uk, this message translates to:
  /// **'Завершено'**
  String get groupStatusFinished;

  /// No description provided for @groupInviteButton.
  ///
  /// In uk, this message translates to:
  /// **'Запросити учасників'**
  String get groupInviteButton;

  /// No description provided for @inviteResetTitle.
  ///
  /// In uk, this message translates to:
  /// **'Скинути посилання?'**
  String get inviteResetTitle;

  /// No description provided for @inviteRotateWarning.
  ///
  /// In uk, this message translates to:
  /// **'Створимо нове посилання, а старе перестане діяти. Учасники, які вже в групі, зможуть увійти знову лише за новим посиланням.'**
  String get inviteRotateWarning;

  /// No description provided for @inviteRotateButton.
  ///
  /// In uk, this message translates to:
  /// **'Створити нове посилання'**
  String get inviteRotateButton;

  /// No description provided for @inviteFailed.
  ///
  /// In uk, this message translates to:
  /// **'Не вдалося створити посилання — спробуй ще раз'**
  String get inviteFailed;

  /// No description provided for @tabDays.
  ///
  /// In uk, this message translates to:
  /// **'Календар'**
  String get tabDays;

  /// No description provided for @tabFeed.
  ///
  /// In uk, this message translates to:
  /// **'Стрічка'**
  String get tabFeed;

  /// No description provided for @tabRating.
  ///
  /// In uk, this message translates to:
  /// **'Рейтинг'**
  String get tabRating;

  /// No description provided for @tabMe.
  ///
  /// In uk, this message translates to:
  /// **'Я'**
  String get tabMe;

  /// No description provided for @tabPanel.
  ///
  /// In uk, this message translates to:
  /// **'Панель'**
  String get tabPanel;

  /// No description provided for @tabPanelWide.
  ///
  /// In uk, this message translates to:
  /// **'Панель організатора'**
  String get tabPanelWide;

  /// No description provided for @panelTitle.
  ///
  /// In uk, this message translates to:
  /// **'Панель організатора'**
  String get panelTitle;

  /// No description provided for @panelStepInvite.
  ///
  /// In uk, this message translates to:
  /// **'1. Запросіть команду'**
  String get panelStepInvite;

  /// No description provided for @panelStepInviteCaption.
  ///
  /// In uk, this message translates to:
  /// **'{count} учасників'**
  String panelStepInviteCaption(int count);

  /// No description provided for @panelStepCalendar.
  ///
  /// In uk, this message translates to:
  /// **'2. Налаштуйте календар'**
  String get panelStepCalendar;

  /// No description provided for @panelStepCalendarDone.
  ///
  /// In uk, this message translates to:
  /// **'{count} днів'**
  String panelStepCalendarDone(int count);

  /// No description provided for @panelStepCalendarTodo.
  ///
  /// In uk, this message translates to:
  /// **'Ще не налаштовано'**
  String get panelStepCalendarTodo;

  /// No description provided for @panelStepPrizes.
  ///
  /// In uk, this message translates to:
  /// **'3. Додайте призи'**
  String get panelStepPrizes;

  /// No description provided for @panelStepPrizesDone.
  ///
  /// In uk, this message translates to:
  /// **'Призи додано'**
  String get panelStepPrizesDone;

  /// No description provided for @panelStepPrizesTodo.
  ///
  /// In uk, this message translates to:
  /// **'Ще не додано'**
  String get panelStepPrizesTodo;

  /// No description provided for @panelTabOverview.
  ///
  /// In uk, this message translates to:
  /// **'Огляд та запрошення'**
  String get panelTabOverview;

  /// No description provided for @panelTabSettings.
  ///
  /// In uk, this message translates to:
  /// **'Налаштування гри'**
  String get panelTabSettings;

  /// No description provided for @panelTabMembers.
  ///
  /// In uk, this message translates to:
  /// **'Учасники та посилання'**
  String get panelTabMembers;

  /// No description provided for @panelTabSanta.
  ///
  /// In uk, this message translates to:
  /// **'Таємний Санта'**
  String get panelTabSanta;

  /// No description provided for @panelTabReports.
  ///
  /// In uk, this message translates to:
  /// **'Звіти та модерація'**
  String get panelTabReports;

  /// No description provided for @panelCardInvite.
  ///
  /// In uk, this message translates to:
  /// **'Запросити команду'**
  String get panelCardInvite;

  /// No description provided for @panelCardInviteHint.
  ///
  /// In uk, this message translates to:
  /// **'Поділіться посиланням, щоб додати колег'**
  String get panelCardInviteHint;

  /// No description provided for @panelCardMembers.
  ///
  /// In uk, this message translates to:
  /// **'Учасники ({count})'**
  String panelCardMembers(int count);

  /// No description provided for @panelDangerZone.
  ///
  /// In uk, this message translates to:
  /// **'Небезпечна зона'**
  String get panelDangerZone;

  /// No description provided for @panelCardGame.
  ///
  /// In uk, this message translates to:
  /// **'Гра'**
  String get panelCardGame;

  /// No description provided for @panelCardSwitches.
  ///
  /// In uk, this message translates to:
  /// **'Показ і фото'**
  String get panelCardSwitches;

  /// No description provided for @panelCardModeration.
  ///
  /// In uk, this message translates to:
  /// **'Скарги та модерація'**
  String get panelCardModeration;

  /// No description provided for @panelCardReport.
  ///
  /// In uk, this message translates to:
  /// **'Звіт'**
  String get panelCardReport;

  /// No description provided for @santaSummaryOff.
  ///
  /// In uk, this message translates to:
  /// **'Не запущено'**
  String get santaSummaryOff;

  /// No description provided for @santaSummaryDone.
  ///
  /// In uk, this message translates to:
  /// **'Жеребкування проведено'**
  String get santaSummaryDone;

  /// No description provided for @santaSummaryOpen.
  ///
  /// In uk, this message translates to:
  /// **'Збір учасників: {count}'**
  String santaSummaryOpen(int count);

  /// No description provided for @santaSummaryDraw.
  ///
  /// In uk, this message translates to:
  /// **'Жеребкування: {date}'**
  String santaSummaryDraw(String date);

  /// No description provided for @santaOpen.
  ///
  /// In uk, this message translates to:
  /// **'Відкрити'**
  String get santaOpen;

  /// No description provided for @tabGroup.
  ///
  /// In uk, this message translates to:
  /// **'Група'**
  String get tabGroup;

  /// No description provided for @tabMyProfile.
  ///
  /// In uk, this message translates to:
  /// **'Мій профіль'**
  String get tabMyProfile;

  /// No description provided for @feedFilterAllPhotos.
  ///
  /// In uk, this message translates to:
  /// **'Усі фото'**
  String get feedFilterAllPhotos;

  /// No description provided for @daysToday.
  ///
  /// In uk, this message translates to:
  /// **'Сьогодні'**
  String get daysToday;

  /// No description provided for @daysProgressTitle.
  ///
  /// In uk, this message translates to:
  /// **'Ваш прогрес'**
  String get daysProgressTitle;

  /// No description provided for @daysProgressDone.
  ///
  /// In uk, this message translates to:
  /// **'{done} з {total} днів виконано'**
  String daysProgressDone(int done, int total);

  /// No description provided for @daysProgressPlace.
  ///
  /// In uk, this message translates to:
  /// **'{rank}-е місце в рейтингу'**
  String daysProgressPlace(int rank);

  /// No description provided for @daysInspectorTitle.
  ///
  /// In uk, this message translates to:
  /// **'Інспектор дня'**
  String get daysInspectorTitle;

  /// No description provided for @viewerPrevious.
  ///
  /// In uk, this message translates to:
  /// **'Попереднє фото'**
  String get viewerPrevious;

  /// No description provided for @viewerNext.
  ///
  /// In uk, this message translates to:
  /// **'Наступне фото'**
  String get viewerNext;

  /// No description provided for @shellDayOf.
  ///
  /// In uk, this message translates to:
  /// **'День {day} з {total}'**
  String shellDayOf(int day, int total);

  /// No description provided for @shellManageGroup.
  ///
  /// In uk, this message translates to:
  /// **'Керування групою'**
  String get shellManageGroup;

  /// No description provided for @roleOrganizer.
  ///
  /// In uk, this message translates to:
  /// **'Організатор'**
  String get roleOrganizer;

  /// No description provided for @roleMember.
  ///
  /// In uk, this message translates to:
  /// **'Учасник'**
  String get roleMember;

  /// No description provided for @avatarPickerTitle.
  ///
  /// In uk, this message translates to:
  /// **'Обери аватар'**
  String get avatarPickerTitle;

  /// No description provided for @avatarUseInitials.
  ///
  /// In uk, this message translates to:
  /// **'Лише ініціали'**
  String get avatarUseInitials;

  /// No description provided for @avatarSaveFailed.
  ///
  /// In uk, this message translates to:
  /// **'Не вдалося зберегти — спробуй ще раз'**
  String get avatarSaveFailed;

  /// No description provided for @progressTitle.
  ///
  /// In uk, this message translates to:
  /// **'Хід дня'**
  String get progressTitle;

  /// No description provided for @progressCount.
  ///
  /// In uk, this message translates to:
  /// **'{done} з {total} уже виконали'**
  String progressCount(int done, int total);

  /// No description provided for @progressGoalHint.
  ///
  /// In uk, this message translates to:
  /// **'Спільна ціль — 80% групи'**
  String get progressGoalHint;

  /// No description provided for @progressGoalReached.
  ///
  /// In uk, this message translates to:
  /// **'Спільна ціль досягнута!'**
  String get progressGoalReached;

  /// No description provided for @myPlaceTitle.
  ///
  /// In uk, this message translates to:
  /// **'Ти {rank}-й'**
  String myPlaceTitle(int rank);

  /// No description provided for @myPlaceGap.
  ///
  /// In uk, this message translates to:
  /// **'до {rank}-го — {points} б.'**
  String myPlaceGap(int rank, int points);

  /// No description provided for @ratingYourPlace.
  ///
  /// In uk, this message translates to:
  /// **'Ваше місце: {rank}'**
  String ratingYourPlace(int rank);

  /// No description provided for @ratingTabLeaders.
  ///
  /// In uk, this message translates to:
  /// **'Таблиця лідерів'**
  String get ratingTabLeaders;

  /// No description provided for @ratingTabJournal.
  ///
  /// In uk, this message translates to:
  /// **'Мій журнал балів'**
  String get ratingTabJournal;

  /// No description provided for @ratingColumnPlace.
  ///
  /// In uk, this message translates to:
  /// **'Місце'**
  String get ratingColumnPlace;

  /// No description provided for @ratingColumnMember.
  ///
  /// In uk, this message translates to:
  /// **'Учасник'**
  String get ratingColumnMember;

  /// No description provided for @ratingColumnPoints.
  ///
  /// In uk, this message translates to:
  /// **'Бали'**
  String get ratingColumnPoints;

  /// No description provided for @myPlaceLeader.
  ///
  /// In uk, this message translates to:
  /// **'Ти попереду всіх'**
  String get myPlaceLeader;

  /// No description provided for @pointsShort.
  ///
  /// In uk, this message translates to:
  /// **'{points} б.'**
  String pointsShort(int points);

  /// No description provided for @eventsTitle.
  ///
  /// In uk, this message translates to:
  /// **'Події'**
  String get eventsTitle;

  /// No description provided for @eventPhotoSent.
  ///
  /// In uk, this message translates to:
  /// **'Нове фото: {name}'**
  String eventPhotoSent(String name);

  /// No description provided for @eventDayOpened.
  ///
  /// In uk, this message translates to:
  /// **'Відкрилось завдання дня {day}'**
  String eventDayOpened(int day);

  /// No description provided for @eventPhotosRevealed.
  ///
  /// In uk, this message translates to:
  /// **'Фото дня {day} відкрились'**
  String eventPhotosRevealed(int day);

  /// No description provided for @daySheetTitle.
  ///
  /// In uk, this message translates to:
  /// **'День {day}'**
  String daySheetTitle(int day);

  /// No description provided for @dayStateClosed.
  ///
  /// In uk, this message translates to:
  /// **'Ще зачинено'**
  String get dayStateClosed;

  /// No description provided for @dayStateOpen.
  ///
  /// In uk, this message translates to:
  /// **'Відкрито'**
  String get dayStateOpen;

  /// No description provided for @dayStateCanDo.
  ///
  /// In uk, this message translates to:
  /// **'Ще можна виконати'**
  String get dayStateCanDo;

  /// No description provided for @dayStateDone.
  ///
  /// In uk, this message translates to:
  /// **'Виконано'**
  String get dayStateDone;

  /// No description provided for @dayStateRevealed.
  ///
  /// In uk, this message translates to:
  /// **'Фото відкрито'**
  String get dayStateRevealed;

  /// No description provided for @daysPickHint.
  ///
  /// In uk, this message translates to:
  /// **'Обери день у календарі — тут з\'являться завдання й фото.'**
  String get daysPickHint;

  /// No description provided for @daysNoGame.
  ///
  /// In uk, this message translates to:
  /// **'Гру ще не налаштовано'**
  String get daysNoGame;

  /// No description provided for @feedEmpty.
  ///
  /// In uk, this message translates to:
  /// **'Поки немає фото'**
  String get feedEmpty;

  /// No description provided for @feedFilterMine.
  ///
  /// In uk, this message translates to:
  /// **'Мої'**
  String get feedFilterMine;

  /// No description provided for @feedFilterDay.
  ///
  /// In uk, this message translates to:
  /// **'День'**
  String get feedFilterDay;

  /// No description provided for @feedFilterMember.
  ///
  /// In uk, this message translates to:
  /// **'Учасник'**
  String get feedFilterMember;

  /// No description provided for @feedDayTask.
  ///
  /// In uk, this message translates to:
  /// **'День {day} · {task}'**
  String feedDayTask(int day, String task);

  /// No description provided for @ratingEmpty.
  ///
  /// In uk, this message translates to:
  /// **'Поки немає балів'**
  String get ratingEmpty;

  /// No description provided for @profileDays.
  ///
  /// In uk, this message translates to:
  /// **'Виконано днів: {done} з {total}'**
  String profileDays(int done, int total);

  /// No description provided for @profileChangeAvatar.
  ///
  /// In uk, this message translates to:
  /// **'Змінити аватар'**
  String get profileChangeAvatar;

  /// No description provided for @profileChangePin.
  ///
  /// In uk, this message translates to:
  /// **'Змінити PIN'**
  String get profileChangePin;

  /// No description provided for @likeTooltip.
  ///
  /// In uk, this message translates to:
  /// **'Вподобати'**
  String get likeTooltip;

  /// No description provided for @unlikeTooltip.
  ///
  /// In uk, this message translates to:
  /// **'Прибрати вподобання'**
  String get unlikeTooltip;

  /// No description provided for @likersTitle.
  ///
  /// In uk, this message translates to:
  /// **'Вподобали'**
  String get likersTitle;

  /// No description provided for @commentsTitle.
  ///
  /// In uk, this message translates to:
  /// **'Коментарі'**
  String get commentsTitle;

  /// No description provided for @commentsEmpty.
  ///
  /// In uk, this message translates to:
  /// **'Поки без коментарів'**
  String get commentsEmpty;

  /// No description provided for @commentHint.
  ///
  /// In uk, this message translates to:
  /// **'Напиши коментар…'**
  String get commentHint;

  /// No description provided for @commentSend.
  ///
  /// In uk, this message translates to:
  /// **'Надіслати'**
  String get commentSend;

  /// No description provided for @commentDelete.
  ///
  /// In uk, this message translates to:
  /// **'Видалити коментар'**
  String get commentDelete;

  /// No description provided for @commentMenu.
  ///
  /// In uk, this message translates to:
  /// **'Дії з коментарем'**
  String get commentMenu;

  /// No description provided for @commentEdit.
  ///
  /// In uk, this message translates to:
  /// **'Редагувати'**
  String get commentEdit;

  /// No description provided for @commentEditTitle.
  ///
  /// In uk, this message translates to:
  /// **'Редагувати коментар'**
  String get commentEditTitle;

  /// No description provided for @commentSave.
  ///
  /// In uk, this message translates to:
  /// **'Зберегти'**
  String get commentSave;

  /// No description provided for @commentEdited.
  ///
  /// In uk, this message translates to:
  /// **'змінено'**
  String get commentEdited;

  /// No description provided for @commentJustNow.
  ///
  /// In uk, this message translates to:
  /// **'щойно'**
  String get commentJustNow;

  /// No description provided for @commentMinutesAgo.
  ///
  /// In uk, this message translates to:
  /// **'{minutes} хв'**
  String commentMinutesAgo(int minutes);

  /// No description provided for @commentYesterday.
  ///
  /// In uk, this message translates to:
  /// **'вчора {time}'**
  String commentYesterday(String time);

  /// No description provided for @commentDeleteShort.
  ///
  /// In uk, this message translates to:
  /// **'Видалити'**
  String get commentDeleteShort;

  /// No description provided for @commentTooLong.
  ///
  /// In uk, this message translates to:
  /// **'Не більше 500 символів'**
  String get commentTooLong;

  /// No description provided for @commentEmpty.
  ///
  /// In uk, this message translates to:
  /// **'Напиши хоч слово'**
  String get commentEmpty;

  /// No description provided for @commentFailed.
  ///
  /// In uk, this message translates to:
  /// **'Не вдалося — спробуй ще раз'**
  String get commentFailed;

  /// No description provided for @pointsJournalTitle.
  ///
  /// In uk, this message translates to:
  /// **'Мої бали'**
  String get pointsJournalTitle;

  /// No description provided for @pointsJournalEmpty.
  ///
  /// In uk, this message translates to:
  /// **'Поки без балів'**
  String get pointsJournalEmpty;

  /// No description provided for @pointsKindDone.
  ///
  /// In uk, this message translates to:
  /// **'Виконано'**
  String get pointsKindDone;

  /// No description provided for @pointsKindSpeed.
  ///
  /// In uk, this message translates to:
  /// **'Швидкість · {place}-й'**
  String pointsKindSpeed(int place);

  /// No description provided for @pointsKindLate.
  ///
  /// In uk, this message translates to:
  /// **'Пізно · {days} дн.'**
  String pointsKindLate(int days);

  /// No description provided for @pointsKindSympathy.
  ///
  /// In uk, this message translates to:
  /// **'Симпатії · лайків: {count}'**
  String pointsKindSympathy(int count);

  /// No description provided for @pointsKindGoal.
  ///
  /// In uk, this message translates to:
  /// **'Спільна ціль'**
  String get pointsKindGoal;

  /// No description provided for @pointsKindOther.
  ///
  /// In uk, this message translates to:
  /// **'Інше'**
  String get pointsKindOther;

  /// No description provided for @pointsTotal.
  ///
  /// In uk, this message translates to:
  /// **'Разом: {points} б.'**
  String pointsTotal(int points);

  /// No description provided for @profileFans.
  ///
  /// In uk, this message translates to:
  /// **'Прихильників: {count}'**
  String profileFans(int count);

  /// No description provided for @profilePointsJournal.
  ///
  /// In uk, this message translates to:
  /// **'Журнал балів'**
  String get profilePointsJournal;

  /// No description provided for @groupLikesCountOnly.
  ///
  /// In uk, this message translates to:
  /// **'Лише кількість лайків'**
  String get groupLikesCountOnly;

  /// No description provided for @groupLikesCountOnlyHint.
  ///
  /// In uk, this message translates to:
  /// **'Імен тих, хто лайкнув, не бачить ніхто'**
  String get groupLikesCountOnlyHint;

  /// No description provided for @likeOwnPhoto.
  ///
  /// In uk, this message translates to:
  /// **'Вподобати можна лише фото інших'**
  String get likeOwnPhoto;

  /// No description provided for @likeFailed.
  ///
  /// In uk, this message translates to:
  /// **'Не вдалося — спробуй ще раз'**
  String get likeFailed;

  /// No description provided for @notificationsTitle.
  ///
  /// In uk, this message translates to:
  /// **'Сповіщення'**
  String get notificationsTitle;

  /// No description provided for @notificationsEmpty.
  ///
  /// In uk, this message translates to:
  /// **'Поки що тихо'**
  String get notificationsEmpty;

  /// No description provided for @notificationsMarkAllRead.
  ///
  /// In uk, this message translates to:
  /// **'Позначити прочитаними'**
  String get notificationsMarkAllRead;

  /// No description provided for @notificationsBellTooltip.
  ///
  /// In uk, this message translates to:
  /// **'Сповіщення'**
  String get notificationsBellTooltip;

  /// No description provided for @notificationDayOpened.
  ///
  /// In uk, this message translates to:
  /// **'Відкрито нове завдання дня'**
  String get notificationDayOpened;

  /// No description provided for @notificationPhotosRevealed.
  ///
  /// In uk, this message translates to:
  /// **'Фото дня відкрились'**
  String get notificationPhotosRevealed;

  /// No description provided for @notificationMyTurn.
  ///
  /// In uk, this message translates to:
  /// **'Твоя черга обирати завдання'**
  String get notificationMyTurn;

  /// No description provided for @notificationReminder.
  ///
  /// In uk, this message translates to:
  /// **'Сьогодні ще чекає завдання'**
  String get notificationReminder;

  /// No description provided for @notificationComment.
  ///
  /// In uk, this message translates to:
  /// **'{name} прокоментував(-ла) твоє фото'**
  String notificationComment(String name);

  /// No description provided for @notificationCommentAnonymous.
  ///
  /// In uk, this message translates to:
  /// **'Новий коментар до твого фото'**
  String get notificationCommentAnonymous;

  /// No description provided for @notificationLikes.
  ///
  /// In uk, this message translates to:
  /// **'Твоє фото вподобали: {count}'**
  String notificationLikes(int count);

  /// No description provided for @notificationPendingMember.
  ///
  /// In uk, this message translates to:
  /// **'{name} чекає підтвердження'**
  String notificationPendingMember(String name);

  /// No description provided for @notificationPendingMemberAnonymous.
  ///
  /// In uk, this message translates to:
  /// **'Новий учасник чекає підтвердження'**
  String get notificationPendingMemberAnonymous;

  /// No description provided for @notificationComplaint.
  ///
  /// In uk, this message translates to:
  /// **'Скарга: {name}'**
  String notificationComplaint(String name);

  /// No description provided for @notificationComplaintAnonymous.
  ///
  /// In uk, this message translates to:
  /// **'Є нова скарга'**
  String get notificationComplaintAnonymous;

  /// No description provided for @notificationUnknown.
  ///
  /// In uk, this message translates to:
  /// **'Нова подія'**
  String get notificationUnknown;

  /// No description provided for @liveToastDayOpened.
  ///
  /// In uk, this message translates to:
  /// **'Відкрито нове завдання дня'**
  String get liveToastDayOpened;

  /// No description provided for @liveToastMyTurn.
  ///
  /// In uk, this message translates to:
  /// **'Тобі обирати завдання'**
  String get liveToastMyTurn;

  /// No description provided for @liveToastComment.
  ///
  /// In uk, this message translates to:
  /// **'Новий коментар до твого фото'**
  String get liveToastComment;

  /// No description provided for @notifSettingsTitle.
  ///
  /// In uk, this message translates to:
  /// **'Сповіщення'**
  String get notifSettingsTitle;

  /// No description provided for @notifSettingsTasks.
  ///
  /// In uk, this message translates to:
  /// **'Завдання: новий день, нагадування, моя черга'**
  String get notifSettingsTasks;

  /// No description provided for @notifSettingsSocial.
  ///
  /// In uk, this message translates to:
  /// **'Лайки й коментарі до моїх фото'**
  String get notifSettingsSocial;

  /// No description provided for @notifPushOn.
  ///
  /// In uk, this message translates to:
  /// **'Пуші на цьому пристрої увімкнено'**
  String get notifPushOn;

  /// No description provided for @notifPushOff.
  ///
  /// In uk, this message translates to:
  /// **'Отримувати пуші, коли застосунок закритий'**
  String get notifPushOff;

  /// No description provided for @notifPushEnable.
  ///
  /// In uk, this message translates to:
  /// **'Увімкнути'**
  String get notifPushEnable;

  /// No description provided for @notifPushDenied.
  ///
  /// In uk, this message translates to:
  /// **'Сповіщення заблоковано — дозволь їх у налаштуваннях пристрою або браузера'**
  String get notifPushDenied;

  /// No description provided for @notifPushUnsupported.
  ///
  /// In uk, this message translates to:
  /// **'Цей пристрій чи браузер не підтримує пуші'**
  String get notifPushUnsupported;

  /// No description provided for @notifPushHomeScreen.
  ///
  /// In uk, this message translates to:
  /// **'На iPhone пуші працюють, якщо додати гру на головний екран'**
  String get notifPushHomeScreen;

  /// No description provided for @notifPushNotConfigured.
  ///
  /// In uk, this message translates to:
  /// **'Пуші для вебу ще не налаштовано'**
  String get notifPushNotConfigured;

  /// No description provided for @notifSettingsFailed.
  ///
  /// In uk, this message translates to:
  /// **'Не вдалося зберегти — спробуй ще раз'**
  String get notifSettingsFailed;

  /// No description provided for @joinConsentText.
  ///
  /// In uk, this message translates to:
  /// **'Я погоджуюсь з правилами гри. Якщо я запрошую неповнолітніх, відповідаю за їхню участь. Організатор групи може будь-коли видалити фото чи учасника.'**
  String get joinConsentText;

  /// No description provided for @joinConsentPrivacy.
  ///
  /// In uk, this message translates to:
  /// **'Політика конфіденційності'**
  String get joinConsentPrivacy;

  /// No description provided for @joinConsentTerms.
  ///
  /// In uk, this message translates to:
  /// **'Умови'**
  String get joinConsentTerms;

  /// No description provided for @joinConsentRequired.
  ///
  /// In uk, this message translates to:
  /// **'Щоб приєднатися, потрібна згода'**
  String get joinConsentRequired;

  /// No description provided for @analyticsBannerText.
  ///
  /// In uk, this message translates to:
  /// **'Допомогти покращити гру? Ми збираємо лише безіменну статистику дій — без імен, текстів і фото.'**
  String get analyticsBannerText;

  /// No description provided for @analyticsBannerTextAds.
  ///
  /// In uk, this message translates to:
  /// **'Допомогти покращити гру? Ми збираємо безіменну статистику дій — без імен, текстів і фото — і рекламний ідентифікатор пристрою, щоб знати, яка наша реклама спрацювала. Персональної реклами немає.'**
  String get analyticsBannerTextAds;

  /// No description provided for @analyticsAccept.
  ///
  /// In uk, this message translates to:
  /// **'Допомогти'**
  String get analyticsAccept;

  /// No description provided for @analyticsDecline.
  ///
  /// In uk, this message translates to:
  /// **'Ні, дякую'**
  String get analyticsDecline;

  /// No description provided for @analyticsSwitchTitle.
  ///
  /// In uk, this message translates to:
  /// **'Безіменна статистика використання'**
  String get analyticsSwitchTitle;

  /// No description provided for @analyticsSwitchTitleAds.
  ///
  /// In uk, this message translates to:
  /// **'Статистика і вимірювання реклами'**
  String get analyticsSwitchTitleAds;

  /// No description provided for @deleteMyData.
  ///
  /// In uk, this message translates to:
  /// **'Видалити мої дані'**
  String get deleteMyData;

  /// No description provided for @deleteMyDataTitle.
  ///
  /// In uk, this message translates to:
  /// **'Видалити мої дані?'**
  String get deleteMyDataTitle;

  /// No description provided for @deleteMyDataBody.
  ///
  /// In uk, this message translates to:
  /// **'Твої фото, коментарі й лайки буде видалено, а ти вийдеш із гри. Це не можна скасувати.'**
  String get deleteMyDataBody;

  /// No description provided for @deleteMyDataFailed.
  ///
  /// In uk, this message translates to:
  /// **'Не вдалося видалити — спробуй ще раз'**
  String get deleteMyDataFailed;

  /// No description provided for @cancel.
  ///
  /// In uk, this message translates to:
  /// **'Скасувати'**
  String get cancel;

  /// No description provided for @telegramConnectTitle.
  ///
  /// In uk, this message translates to:
  /// **'Telegram-чат групи'**
  String get telegramConnectTitle;

  /// No description provided for @telegramStepAdd.
  ///
  /// In uk, this message translates to:
  /// **'1. Відкрий чат своєї групи в Telegram → «Додати учасників» → {bot}.'**
  String telegramStepAdd(String bot);

  /// No description provided for @telegramOpenBot.
  ///
  /// In uk, this message translates to:
  /// **'Відкрити {bot}'**
  String telegramOpenBot(String bot);

  /// No description provided for @telegramStepSend.
  ///
  /// In uk, this message translates to:
  /// **'2. У чаті групи надішли команду /⁠connect КОД. Отримай код кнопкою нижче — команда вже буде з кодом.'**
  String get telegramStepSend;

  /// No description provided for @telegramStepDone.
  ///
  /// In uk, this message translates to:
  /// **'3. Бот відповість у групі, що чат підключено, і далі писатиме туди, коли відкривається завдання дня й розкриваються фото.'**
  String get telegramStepDone;

  /// No description provided for @telegramCopyCommand.
  ///
  /// In uk, this message translates to:
  /// **'Копіювати команду'**
  String get telegramCopyCommand;

  /// No description provided for @telegramConnectButton.
  ///
  /// In uk, this message translates to:
  /// **'Отримати код'**
  String get telegramConnectButton;

  /// No description provided for @telegramConnectExpires.
  ///
  /// In uk, this message translates to:
  /// **'Код діє 15 хвилин і спрацює один раз.'**
  String get telegramConnectExpires;

  /// No description provided for @telegramConnectFailed.
  ///
  /// In uk, this message translates to:
  /// **'Не вдалося отримати код — спробуй ще раз'**
  String get telegramConnectFailed;

  /// No description provided for @telegramConnectUnavailable.
  ///
  /// In uk, this message translates to:
  /// **'Бот поки недоступний'**
  String get telegramConnectUnavailable;

  /// No description provided for @groupDeleteButton.
  ///
  /// In uk, this message translates to:
  /// **'Видалити групу'**
  String get groupDeleteButton;

  /// No description provided for @groupDeleteTitle.
  ///
  /// In uk, this message translates to:
  /// **'Видалити групу?'**
  String get groupDeleteTitle;

  /// No description provided for @groupDeleteBody.
  ///
  /// In uk, this message translates to:
  /// **'Група, фото, коментарі, бали й учасники будуть остаточно видалені через 24 години. До того часу видалення можна скасувати, а учасники побачать повідомлення.'**
  String get groupDeleteBody;

  /// No description provided for @groupDeleteConfirm.
  ///
  /// In uk, this message translates to:
  /// **'Видалити через 24 години'**
  String get groupDeleteConfirm;

  /// No description provided for @groupDeletionBanner.
  ///
  /// In uk, this message translates to:
  /// **'Групу буде видалено {when}'**
  String groupDeletionBanner(String when);

  /// No description provided for @groupEraseNotice.
  ///
  /// In uk, this message translates to:
  /// **'Гру завершено. Фото й дані групи буде стерто {when}. Збережи потрібні фото до цього часу.'**
  String groupEraseNotice(String when);

  /// No description provided for @telegramLostTitle.
  ///
  /// In uk, this message translates to:
  /// **'Чат Telegram від\'єднано'**
  String get telegramLostTitle;

  /// No description provided for @telegramLostBody.
  ///
  /// In uk, this message translates to:
  /// **'Бота вилучили з чату або чат змінився, тож новини гри туди більше не йдуть. Підключи чат знову.'**
  String get telegramLostBody;

  /// No description provided for @telegramLostRelink.
  ///
  /// In uk, this message translates to:
  /// **'Підключити знову'**
  String get telegramLostRelink;

  /// No description provided for @groupEraseNoticeDraft.
  ///
  /// In uk, this message translates to:
  /// **'Гра в цій групі так і не почалася. Групу буде стерто {when}.'**
  String groupEraseNoticeDraft(String when);

  /// No description provided for @confirmTypeToDelete.
  ///
  /// In uk, this message translates to:
  /// **'Щоб підтвердити, введи «{word}»:'**
  String confirmTypeToDelete(String word);

  /// No description provided for @confirmWord.
  ///
  /// In uk, this message translates to:
  /// **'ВИДАЛИТИ'**
  String get confirmWord;

  /// No description provided for @commentDeleteTitle.
  ///
  /// In uk, this message translates to:
  /// **'Видалити коментар?'**
  String get commentDeleteTitle;

  /// No description provided for @commentDeleteBody.
  ///
  /// In uk, this message translates to:
  /// **'Коментар зникне для всіх.'**
  String get commentDeleteBody;

  /// No description provided for @memberRemoveTitle.
  ///
  /// In uk, this message translates to:
  /// **'Вилучити {name} з гри?'**
  String memberRemoveTitle(String name);

  /// No description provided for @memberRemoveBody.
  ///
  /// In uk, this message translates to:
  /// **'Фото, коментарі, лайки й бали цього учасника буде стерто.'**
  String get memberRemoveBody;

  /// No description provided for @memberRemoveConfirm.
  ///
  /// In uk, this message translates to:
  /// **'Вилучити з гри'**
  String get memberRemoveConfirm;

  /// No description provided for @memberRejectTitle.
  ///
  /// In uk, this message translates to:
  /// **'Відхилити заявку {name}?'**
  String memberRejectTitle(String name);

  /// No description provided for @memberRejectBody.
  ///
  /// In uk, this message translates to:
  /// **'Людина не потрапить у гру.'**
  String get memberRejectBody;

  /// No description provided for @memberRejectConfirm.
  ///
  /// In uk, this message translates to:
  /// **'Відхилити заявку'**
  String get memberRejectConfirm;

  /// No description provided for @photoHideTitle.
  ///
  /// In uk, this message translates to:
  /// **'Приховати фото?'**
  String get photoHideTitle;

  /// No description provided for @photoHideBody.
  ///
  /// In uk, this message translates to:
  /// **'Фото зникне зі стрічки для всіх учасників.'**
  String get photoHideBody;

  /// No description provided for @photoHideConfirm.
  ///
  /// In uk, this message translates to:
  /// **'Приховати фото'**
  String get photoHideConfirm;

  /// No description provided for @signOutMemberTitle.
  ///
  /// In uk, this message translates to:
  /// **'Вийти з групи на цьому пристрої?'**
  String get signOutMemberTitle;

  /// No description provided for @signOutMemberBody.
  ///
  /// In uk, this message translates to:
  /// **'Щоб повернутися, знадобляться твоє ім\'я і PIN.'**
  String get signOutMemberBody;

  /// No description provided for @signOutOrganizerTitle.
  ///
  /// In uk, this message translates to:
  /// **'Вийти з акаунта?'**
  String get signOutOrganizerTitle;

  /// No description provided for @signOutOrganizerBody.
  ///
  /// In uk, this message translates to:
  /// **'Щоб повернутися, увійди знову через Google або Apple.'**
  String get signOutOrganizerBody;

  /// No description provided for @deleteMyDataConfirmLong.
  ///
  /// In uk, this message translates to:
  /// **'Видалити мої дані'**
  String get deleteMyDataConfirmLong;

  /// No description provided for @fieldRequired.
  ///
  /// In uk, this message translates to:
  /// **'Заповни це поле'**
  String get fieldRequired;

  /// No description provided for @fieldTooLong.
  ///
  /// In uk, this message translates to:
  /// **'Задовго: до {max} символів'**
  String fieldTooLong(int max);

  /// No description provided for @fieldInviteFormat.
  ///
  /// In uk, this message translates to:
  /// **'Це не схоже на посилання чи код запрошення'**
  String get fieldInviteFormat;

  /// No description provided for @profileAccountTitle.
  ///
  /// In uk, this message translates to:
  /// **'Акаунт'**
  String get profileAccountTitle;

  /// No description provided for @profileDataTitle.
  ///
  /// In uk, this message translates to:
  /// **'Дані та конфіденційність'**
  String get profileDataTitle;

  /// No description provided for @santaTitle.
  ///
  /// In uk, this message translates to:
  /// **'Тайний Санта'**
  String get santaTitle;

  /// No description provided for @newVersionText.
  ///
  /// In uk, this message translates to:
  /// **'Вийшла нова версія гри.'**
  String get newVersionText;

  /// No description provided for @newVersionReload.
  ///
  /// In uk, this message translates to:
  /// **'Оновити'**
  String get newVersionReload;

  /// No description provided for @santaOffMember.
  ///
  /// In uk, this message translates to:
  /// **'Організатор ще може запустити Тайного Санту — тоді тут з\'явиться запис.'**
  String get santaOffMember;

  /// No description provided for @santaOffOwner.
  ///
  /// In uk, this message translates to:
  /// **'Тайний Санта: кожен, хто захоче, дарує подарунок комусь із групи наосліп. Обери дату жеребкування — до неї учасники записуються й пишуть вішлисти.'**
  String get santaOffOwner;

  /// No description provided for @santaEnable.
  ///
  /// In uk, this message translates to:
  /// **'Запустити Тайного Санту'**
  String get santaEnable;

  /// No description provided for @santaDrawnAt.
  ///
  /// In uk, this message translates to:
  /// **'Жеребкування проведено: {when}'**
  String santaDrawnAt(String when);

  /// No description provided for @santaDrawnPlain.
  ///
  /// In uk, this message translates to:
  /// **'Жеребкування проведено'**
  String get santaDrawnPlain;

  /// No description provided for @santaDrawAt.
  ///
  /// In uk, this message translates to:
  /// **'Жеребкування: {when}'**
  String santaDrawAt(String when);

  /// No description provided for @santaBudget.
  ///
  /// In uk, this message translates to:
  /// **'Бюджет: {budget}'**
  String santaBudget(String budget);

  /// No description provided for @santaExchange.
  ///
  /// In uk, this message translates to:
  /// **'Обмін подарунками: {date}'**
  String santaExchange(String date);

  /// No description provided for @santaParticipants.
  ///
  /// In uk, this message translates to:
  /// **'{count, plural, =0{Ще ніхто не записався} one{Записалася {count} людина} few{Записалися {count} людини} other{Записалися {count} людей}}'**
  String santaParticipants(int count);

  /// No description provided for @santaTooFew.
  ///
  /// In uk, this message translates to:
  /// **'На дату жеребкування записалося менше трьох людей. Перенеси дату, коли охочих стане більше.'**
  String get santaTooFew;

  /// No description provided for @santaWishlistLabel.
  ///
  /// In uk, this message translates to:
  /// **'Мій вішлист: що я хотів(ла) б отримати'**
  String get santaWishlistLabel;

  /// No description provided for @santaJoin.
  ///
  /// In uk, this message translates to:
  /// **'Беру участь'**
  String get santaJoin;

  /// No description provided for @santaSaveWishlist.
  ///
  /// In uk, this message translates to:
  /// **'Зберегти вішлист'**
  String get santaSaveWishlist;

  /// No description provided for @santaLeave.
  ///
  /// In uk, this message translates to:
  /// **'Не беру участь'**
  String get santaLeave;

  /// No description provided for @santaYouGiveTo.
  ///
  /// In uk, this message translates to:
  /// **'Ти даруєш: {name}'**
  String santaYouGiveTo(String name);

  /// No description provided for @santaTheirWishlist.
  ///
  /// In uk, this message translates to:
  /// **'Вішлист: {wishlist}'**
  String santaTheirWishlist(String wishlist);

  /// No description provided for @santaHintsSent.
  ///
  /// In uk, this message translates to:
  /// **'Твої підказки ({count} з 3)'**
  String santaHintsSent(int count);

  /// No description provided for @santaHintLabel.
  ///
  /// In uk, this message translates to:
  /// **'Анонімна підказка для {name}'**
  String santaHintLabel(String name);

  /// No description provided for @santaSendHint.
  ///
  /// In uk, this message translates to:
  /// **'Надіслати підказку'**
  String get santaSendHint;

  /// No description provided for @santaHintsReceived.
  ///
  /// In uk, this message translates to:
  /// **'Підказки від твого Санти'**
  String get santaHintsReceived;

  /// No description provided for @santaRevealed.
  ///
  /// In uk, this message translates to:
  /// **'Тобі дарував(ла): {name}'**
  String santaRevealed(String name);

  /// No description provided for @santaWaitDraw.
  ///
  /// In uk, this message translates to:
  /// **'Після жеребкування тут з\'явиться, кому ти даруєш.'**
  String get santaWaitDraw;

  /// No description provided for @santaNotIn.
  ///
  /// In uk, this message translates to:
  /// **'Ти не береш участі в цьому жеребкуванні.'**
  String get santaNotIn;

  /// No description provided for @santaDrawNow.
  ///
  /// In uk, this message translates to:
  /// **'Провести жеребкування зараз'**
  String get santaDrawNow;

  /// No description provided for @santaDrawTitle.
  ///
  /// In uk, this message translates to:
  /// **'Провести жеребкування зараз?'**
  String get santaDrawTitle;

  /// No description provided for @santaDrawBody.
  ///
  /// In uk, this message translates to:
  /// **'Після жеребкування записатися чи вийти вже не можна.'**
  String get santaDrawBody;

  /// No description provided for @santaDisable.
  ///
  /// In uk, this message translates to:
  /// **'Вимкнути Тайного Санту'**
  String get santaDisable;

  /// No description provided for @santaDisableTitle.
  ///
  /// In uk, this message translates to:
  /// **'Вимкнути Тайного Санту?'**
  String get santaDisableTitle;

  /// No description provided for @santaDisableBody.
  ///
  /// In uk, this message translates to:
  /// **'Записи й вішлисти учасників буде стерто.'**
  String get santaDisableBody;

  /// No description provided for @santaSettings.
  ///
  /// In uk, this message translates to:
  /// **'Налаштування'**
  String get santaSettings;

  /// No description provided for @santaPickDrawDate.
  ///
  /// In uk, this message translates to:
  /// **'Дата жеребкування'**
  String get santaPickDrawDate;

  /// No description provided for @santaPickExchange.
  ///
  /// In uk, this message translates to:
  /// **'Дата обміну'**
  String get santaPickExchange;

  /// No description provided for @santaBudgetLabel.
  ///
  /// In uk, this message translates to:
  /// **'Бюджет (наприклад, до 500 грн)'**
  String get santaBudgetLabel;

  /// No description provided for @santaSave.
  ///
  /// In uk, this message translates to:
  /// **'Зберегти'**
  String get santaSave;

  /// No description provided for @santaWho.
  ///
  /// In uk, this message translates to:
  /// **'Хто записався'**
  String get santaWho;

  /// No description provided for @santaFailTooFew.
  ///
  /// In uk, this message translates to:
  /// **'Для жеребкування потрібно щонайменше 3 учасники.'**
  String get santaFailTooFew;

  /// No description provided for @santaFailDrawn.
  ///
  /// In uk, this message translates to:
  /// **'Жеребкування вже відбулося.'**
  String get santaFailDrawn;

  /// No description provided for @notificationSantaDrawn.
  ///
  /// In uk, this message translates to:
  /// **'Тайний Санта: жеребкування відбулося — дізнайся, кому даруєш'**
  String get notificationSantaDrawn;

  /// No description provided for @notificationSantaHint.
  ///
  /// In uk, this message translates to:
  /// **'Твій Тайний Санта надіслав підказку'**
  String get notificationSantaHint;

  /// No description provided for @notificationSantaTooFew.
  ///
  /// In uk, this message translates to:
  /// **'Тайний Санта: замало учасників для жеребкування'**
  String get notificationSantaTooFew;

  /// No description provided for @notificationSantaCancelled.
  ///
  /// In uk, this message translates to:
  /// **'Тайного Санту скасовано: у колі лишилося замало людей'**
  String get notificationSantaCancelled;

  /// No description provided for @santaCreateSwitch.
  ///
  /// In uk, this message translates to:
  /// **'Тайний Санта в групі'**
  String get santaCreateSwitch;

  /// No description provided for @santaCreateHint.
  ///
  /// In uk, this message translates to:
  /// **'Можна ввімкнути й пізніше в «Групі».'**
  String get santaCreateHint;

  /// No description provided for @nudgeAction.
  ///
  /// In uk, this message translates to:
  /// **'Штурхнути тих, хто ще не виконав'**
  String get nudgeAction;

  /// No description provided for @nudgeUsed.
  ///
  /// In uk, this message translates to:
  /// **'Сьогодні ти вже штурхав(ла) — завтра знову'**
  String get nudgeUsed;

  /// No description provided for @nudgeSent.
  ///
  /// In uk, this message translates to:
  /// **'{count, plural, =0{Усі вже виконали} one{Штурхнуто {count} учасника} few{Штурхнуто {count} учасників} other{Штурхнуто {count} учасників}}'**
  String nudgeSent(int count);

  /// No description provided for @notificationNudge.
  ///
  /// In uk, this message translates to:
  /// **'Тебе анонімно штурхнули: завдання дня ще чекає'**
  String get notificationNudge;

  /// No description provided for @prizesTitle.
  ///
  /// In uk, this message translates to:
  /// **'Призи'**
  String get prizesTitle;

  /// No description provided for @prizesSurprise.
  ///
  /// In uk, this message translates to:
  /// **'Призи — сюрприз: організатор покаже їх у фіналі 🎁'**
  String get prizesSurprise;

  /// No description provided for @prizesPlace.
  ///
  /// In uk, this message translates to:
  /// **'{place} місце: {prize}'**
  String prizesPlace(int place, String prize);

  /// No description provided for @prizesFastest.
  ///
  /// In uk, this message translates to:
  /// **'Найшвидший: {prize}'**
  String prizesFastest(String prize);

  /// No description provided for @prizesPopular.
  ///
  /// In uk, this message translates to:
  /// **'Найпопулярніше фото: {prize}'**
  String prizesPopular(String prize);

  /// No description provided for @prizesSympathy.
  ///
  /// In uk, this message translates to:
  /// **'Приз глядацьких симпатій: {prize}'**
  String prizesSympathy(String prize);

  /// No description provided for @prizesEdit.
  ///
  /// In uk, this message translates to:
  /// **'Призи'**
  String get prizesEdit;

  /// No description provided for @prizesEditTitle.
  ///
  /// In uk, this message translates to:
  /// **'Призи гри'**
  String get prizesEditTitle;

  /// No description provided for @prizesPlaceLabel.
  ///
  /// In uk, this message translates to:
  /// **'Приз за {place} місце'**
  String prizesPlaceLabel(int place);

  /// No description provided for @prizesFastestLabel.
  ///
  /// In uk, this message translates to:
  /// **'Номінація «Найшвидший»'**
  String get prizesFastestLabel;

  /// No description provided for @prizesPopularLabel.
  ///
  /// In uk, this message translates to:
  /// **'Номінація «Найпопулярніше фото»'**
  String get prizesPopularLabel;

  /// No description provided for @prizesSympathyLabel.
  ///
  /// In uk, this message translates to:
  /// **'Приз глядацьких симпатій'**
  String get prizesSympathyLabel;

  /// No description provided for @prizesShowNow.
  ///
  /// In uk, this message translates to:
  /// **'Показувати призи одразу'**
  String get prizesShowNow;

  /// No description provided for @prizesShowNowHint.
  ///
  /// In uk, this message translates to:
  /// **'Вимкнено — учасники побачать призи лише у фіналі.'**
  String get prizesShowNowHint;

  /// No description provided for @prizesNote.
  ///
  /// In uk, this message translates to:
  /// **'Гра лише показує призи: грошей не приймає і не видає.'**
  String get prizesNote;

  /// No description provided for @prizesSaved.
  ///
  /// In uk, this message translates to:
  /// **'Призи збережено'**
  String get prizesSaved;

  /// No description provided for @meetingWaiting.
  ///
  /// In uk, this message translates to:
  /// **'Чекаємо на збори: організатор запустить рулетку учасників'**
  String get meetingWaiting;

  /// No description provided for @meetingStartHint.
  ///
  /// In uk, this message translates to:
  /// **'Режим зборів: запусти рулетку — вона обере, хто відкриє сьогоднішнє завдання'**
  String get meetingStartHint;

  /// No description provided for @meetingStart.
  ///
  /// In uk, this message translates to:
  /// **'Запустити рулетку учасників'**
  String get meetingStart;

  /// No description provided for @meetingPicking.
  ///
  /// In uk, this message translates to:
  /// **'Рулетка обирає учасника…'**
  String get meetingPicking;

  /// No description provided for @meetingPicked.
  ///
  /// In uk, this message translates to:
  /// **'Сьогодні обирає {name}'**
  String meetingPicked(String name);

  /// No description provided for @modeMeeting.
  ///
  /// In uk, this message translates to:
  /// **'Збори'**
  String get modeMeeting;

  /// No description provided for @screenTitle.
  ///
  /// In uk, this message translates to:
  /// **'Великий екран'**
  String get screenTitle;

  /// No description provided for @screenHint.
  ///
  /// In uk, this message translates to:
  /// **'Посилання лише для перегляду: відкрий його на телевізорі чи проєкторі — вхід не потрібен.'**
  String get screenHint;

  /// No description provided for @screenCreate.
  ///
  /// In uk, this message translates to:
  /// **'Отримати посилання для екрана'**
  String get screenCreate;

  /// No description provided for @screenNew.
  ///
  /// In uk, this message translates to:
  /// **'Нове посилання (старе перестане працювати)'**
  String get screenNew;

  /// No description provided for @screenOff.
  ///
  /// In uk, this message translates to:
  /// **'Вимкнути посилання'**
  String get screenOff;

  /// No description provided for @screenLeaders.
  ///
  /// In uk, this message translates to:
  /// **'Лідери'**
  String get screenLeaders;

  /// No description provided for @screenGone.
  ///
  /// In uk, this message translates to:
  /// **'Організатор створив новий великий екран — відкрий нове посилання з «Панелі».'**
  String get screenGone;

  /// No description provided for @screenNextDay.
  ///
  /// In uk, this message translates to:
  /// **'Наступний день: {when}'**
  String screenNextDay(String when);

  /// No description provided for @screenDone.
  ///
  /// In uk, this message translates to:
  /// **'виконали завдання дня'**
  String get screenDone;

  /// No description provided for @feedFilterPopular.
  ///
  /// In uk, this message translates to:
  /// **'Найпопулярніші'**
  String get feedFilterPopular;

  /// No description provided for @eventNewLeader.
  ///
  /// In uk, this message translates to:
  /// **'{name} — тепер на 1-му місці!'**
  String eventNewLeader(String name);

  /// No description provided for @notifTelegramConnect.
  ///
  /// In uk, this message translates to:
  /// **'Нагадувати в Telegram'**
  String get notifTelegramConnect;

  /// No description provided for @notifTelegramHint.
  ///
  /// In uk, this message translates to:
  /// **'Відкриється бот — натисни «Start», і особисті нагадування (твоя черга, вечірнє нагадування, штурхан) надходитимуть туди.'**
  String get notifTelegramHint;

  /// No description provided for @notifTelegramOn.
  ///
  /// In uk, this message translates to:
  /// **'Особисті нагадування надходять у Telegram'**
  String get notifTelegramOn;

  /// No description provided for @notifTelegramOff.
  ///
  /// In uk, this message translates to:
  /// **'Вимкнути'**
  String get notifTelegramOff;

  /// No description provided for @notifQuietHours.
  ///
  /// In uk, this message translates to:
  /// **'Тихі години 22:00–08:00 за часом групи: поза застосунком нічого не надсилаємо.'**
  String get notifQuietHours;

  /// No description provided for @finalTitle.
  ///
  /// In uk, this message translates to:
  /// **'Підсумки гри'**
  String get finalTitle;

  /// No description provided for @finalTop.
  ///
  /// In uk, this message translates to:
  /// **'Переможці'**
  String get finalTop;

  /// No description provided for @finalNoWinners.
  ///
  /// In uk, this message translates to:
  /// **'Цього разу ніхто не набрав балів.'**
  String get finalNoWinners;

  /// No description provided for @finalPoints.
  ///
  /// In uk, this message translates to:
  /// **'{points} б.'**
  String finalPoints(int points);

  /// No description provided for @finalAwards.
  ///
  /// In uk, this message translates to:
  /// **'Номінації'**
  String get finalAwards;

  /// No description provided for @finalFastest.
  ///
  /// In uk, this message translates to:
  /// **'Найшвидший: перше місце {count} раз(и)'**
  String finalFastest(int count);

  /// No description provided for @finalPopular.
  ///
  /// In uk, this message translates to:
  /// **'Найпопулярніше фото: {likes} лайків, день {day}'**
  String finalPopular(int likes, int day);

  /// No description provided for @finalSympathy.
  ///
  /// In uk, this message translates to:
  /// **'Приз глядацьких симпатій: {fans} прихильників'**
  String finalSympathy(int fans);

  /// No description provided for @finalNoAwards.
  ///
  /// In uk, this message translates to:
  /// **'Номінацій цього разу немає.'**
  String get finalNoAwards;

  /// No description provided for @finalPrize.
  ///
  /// In uk, this message translates to:
  /// **'Приз: {prize}'**
  String finalPrize(String prize);

  /// No description provided for @finalCollage.
  ///
  /// In uk, this message translates to:
  /// **'Колаж'**
  String get finalCollage;

  /// No description provided for @finalShare.
  ///
  /// In uk, this message translates to:
  /// **'Поділитися колажем'**
  String get finalShare;

  /// No description provided for @finalOpen.
  ///
  /// In uk, this message translates to:
  /// **'Підсумки гри'**
  String get finalOpen;

  /// No description provided for @reportTitle.
  ///
  /// In uk, this message translates to:
  /// **'HR-звіт'**
  String get reportTitle;

  /// No description provided for @reportPrivacy.
  ///
  /// In uk, this message translates to:
  /// **'Лише загальні числа групи — без імен і без того, хто що не виконав.'**
  String get reportPrivacy;

  /// No description provided for @reportEngagement.
  ///
  /// In uk, this message translates to:
  /// **'Залучення'**
  String get reportEngagement;

  /// No description provided for @reportEngagementLine.
  ///
  /// In uk, this message translates to:
  /// **'Виконали хоч одне завдання: {played} з {active} (приєдналося {joined})'**
  String reportEngagementLine(int played, int active, int joined);

  /// No description provided for @reportDays.
  ///
  /// In uk, this message translates to:
  /// **'Активність по днях'**
  String get reportDays;

  /// No description provided for @reportTasks.
  ///
  /// In uk, this message translates to:
  /// **'Рейтинг завдань'**
  String get reportTasks;

  /// No description provided for @reportPopular.
  ///
  /// In uk, this message translates to:
  /// **'Найпопулярніші'**
  String get reportPopular;

  /// No description provided for @reportSkipped.
  ///
  /// In uk, this message translates to:
  /// **'Найчастіше пропущені'**
  String get reportSkipped;

  /// No description provided for @reportTaskLine.
  ///
  /// In uk, this message translates to:
  /// **'{done} з {total} · ♥ {likes}'**
  String reportTaskLine(int done, int total, int likes);

  /// No description provided for @reportPdf.
  ///
  /// In uk, this message translates to:
  /// **'Завантажити PDF'**
  String get reportPdf;

  /// No description provided for @reportPdfDuration.
  ///
  /// In uk, this message translates to:
  /// **'Тривалість гри: {days} дн.'**
  String reportPdfDuration(int days);

  /// No description provided for @reportPdfDate.
  ///
  /// In uk, this message translates to:
  /// **'Сформовано {date}'**
  String reportPdfDate(String date);

  /// No description provided for @reportPdfTaskLine.
  ///
  /// In uk, this message translates to:
  /// **'{done} з {total} · лайків: {likes}'**
  String reportPdfTaskLine(int done, int total, int likes);

  /// No description provided for @reportPdfDayLikes.
  ///
  /// In uk, this message translates to:
  /// **'лайків: {count}'**
  String reportPdfDayLikes(int count);

  /// No description provided for @reportCsv.
  ///
  /// In uk, this message translates to:
  /// **'Завантажити CSV'**
  String get reportCsv;

  /// No description provided for @reportOpen.
  ///
  /// In uk, this message translates to:
  /// **'HR-звіт'**
  String get reportOpen;

  /// No description provided for @groupLanguage.
  ///
  /// In uk, this message translates to:
  /// **'Мова групи'**
  String get groupLanguage;

  /// No description provided for @groupLanguageHint.
  ///
  /// In uk, this message translates to:
  /// **'Нею пишуть пуші, бот і сторінка запрошення.'**
  String get groupLanguageHint;

  /// No description provided for @languageUkrainian.
  ///
  /// In uk, this message translates to:
  /// **'Українська'**
  String get languageUkrainian;

  /// No description provided for @languageEnglish.
  ///
  /// In uk, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @appLanguage.
  ///
  /// In uk, this message translates to:
  /// **'Мова'**
  String get appLanguage;

  /// No description provided for @taskNotDone.
  ///
  /// In uk, this message translates to:
  /// **'Ще не виконано'**
  String get taskNotDone;

  /// No description provided for @profileAppearanceTitle.
  ///
  /// In uk, this message translates to:
  /// **'Вигляд'**
  String get profileAppearanceTitle;

  /// No description provided for @themeTitle.
  ///
  /// In uk, this message translates to:
  /// **'Тема'**
  String get themeTitle;

  /// No description provided for @themeLight.
  ///
  /// In uk, this message translates to:
  /// **'Світла'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In uk, this message translates to:
  /// **'Темна'**
  String get themeDark;

  /// No description provided for @themeSystem.
  ///
  /// In uk, this message translates to:
  /// **'Авто'**
  String get themeSystem;

  /// No description provided for @exportMyData.
  ///
  /// In uk, this message translates to:
  /// **'Завантажити мої дані (ZIP)'**
  String get exportMyData;

  /// No description provided for @exportMyDataFailed.
  ///
  /// In uk, this message translates to:
  /// **'Не вдалося зібрати архів. Якщо ти організатор і не граєш, твоїх фото тут немає.'**
  String get exportMyDataFailed;

  /// No description provided for @personalLinkUsed.
  ///
  /// In uk, this message translates to:
  /// **'Цим персональним посиланням уже скористалися. Попроси організатора про нове.'**
  String get personalLinkUsed;

  /// No description provided for @personalLinksTitle.
  ///
  /// In uk, this message translates to:
  /// **'Персональні посилання'**
  String get personalLinksTitle;

  /// No description provided for @personalLinksHint.
  ///
  /// In uk, this message translates to:
  /// **'Впиши імена — по одному в рядку. Кожен отримає своє посилання: відкриє його й одразу в грі під цим ім\'ям, без вигадування імені.'**
  String get personalLinksHint;

  /// No description provided for @personalLinksNames.
  ///
  /// In uk, this message translates to:
  /// **'Імена учасників'**
  String get personalLinksNames;

  /// No description provided for @personalLinksCreate.
  ///
  /// In uk, this message translates to:
  /// **'Створити посилання'**
  String get personalLinksCreate;

  /// No description provided for @personalLinksCopyAll.
  ///
  /// In uk, this message translates to:
  /// **'Копіювати всі'**
  String get personalLinksCopyAll;

  /// No description provided for @personalLinksOnce.
  ///
  /// In uk, this message translates to:
  /// **'Посилання показуються лише зараз і діють один раз — скопіюй їх.'**
  String get personalLinksOnce;

  /// No description provided for @personalLinksMade.
  ///
  /// In uk, this message translates to:
  /// **'Створені посилання'**
  String get personalLinksMade;

  /// No description provided for @personalLinkJoined.
  ///
  /// In uk, this message translates to:
  /// **'приєднався(-лась)'**
  String get personalLinkJoined;

  /// No description provided for @personalLinkWaiting.
  ///
  /// In uk, this message translates to:
  /// **'ще не відкрито'**
  String get personalLinkWaiting;

  /// No description provided for @avatarOwnPhoto.
  ///
  /// In uk, this message translates to:
  /// **'Своє фото'**
  String get avatarOwnPhoto;

  /// No description provided for @avatarTakeDown.
  ///
  /// In uk, this message translates to:
  /// **'Прибрати фото'**
  String get avatarTakeDown;

  /// No description provided for @avatarTakeDownTitle.
  ///
  /// In uk, this message translates to:
  /// **'Прибрати фото {name}?'**
  String avatarTakeDownTitle(String name);

  /// No description provided for @avatarTakeDownBody.
  ///
  /// In uk, this message translates to:
  /// **'Замість фото будуть ініціали. Учасник зможе обрати інший аватар.'**
  String get avatarTakeDownBody;

  /// No description provided for @photoOf.
  ///
  /// In uk, this message translates to:
  /// **'Фото: {name}'**
  String photoOf(String name);

  /// No description provided for @groupDeletionCancel.
  ///
  /// In uk, this message translates to:
  /// **'Скасувати видалення'**
  String get groupDeletionCancel;

  /// No description provided for @groupDeletionFailed.
  ///
  /// In uk, this message translates to:
  /// **'Не вдалося — спробуй ще раз'**
  String get groupDeletionFailed;

  /// No description provided for @accountDeleteButton.
  ///
  /// In uk, this message translates to:
  /// **'Видалити акаунт'**
  String get accountDeleteButton;

  /// No description provided for @accountDeleteTitle.
  ///
  /// In uk, this message translates to:
  /// **'Видалити акаунт?'**
  String get accountDeleteTitle;

  /// No description provided for @accountDeleteBody.
  ///
  /// In uk, this message translates to:
  /// **'Акаунт і всі твої групи буде видалено одразу й остаточно. Учасники втратять доступ.'**
  String get accountDeleteBody;

  /// No description provided for @accountDeleteGroups.
  ///
  /// In uk, this message translates to:
  /// **'Зникнуть групи:'**
  String get accountDeleteGroups;

  /// No description provided for @accountDeleteNoGroups.
  ///
  /// In uk, this message translates to:
  /// **'Груп, які б зникли, немає.'**
  String get accountDeleteNoGroups;

  /// No description provided for @accountDeleteConfirm.
  ///
  /// In uk, this message translates to:
  /// **'Видалити акаунт'**
  String get accountDeleteConfirm;

  /// No description provided for @accountDeleteFailed.
  ///
  /// In uk, this message translates to:
  /// **'Не вдалося видалити акаунт — спробуй ще раз'**
  String get accountDeleteFailed;

  /// No description provided for @accountDeleteListFailed.
  ///
  /// In uk, this message translates to:
  /// **'Не вдалося завантажити твої групи — спробуй ще раз'**
  String get accountDeleteListFailed;

  /// No description provided for @notificationRetention.
  ///
  /// In uk, this message translates to:
  /// **'{days, plural, =1{Завтра дані групи буде видалено} other{Через {days} дн. дані групи буде видалено}}'**
  String notificationRetention(int days);

  /// No description provided for @modeRelay.
  ///
  /// In uk, this message translates to:
  /// **'Естафета'**
  String get modeRelay;

  /// No description provided for @modeComeback.
  ///
  /// In uk, this message translates to:
  /// **'Шанс відігратися'**
  String get modeComeback;

  /// No description provided for @modeVote.
  ///
  /// In uk, this message translates to:
  /// **'Голосування'**
  String get modeVote;

  /// No description provided for @modeSurprise.
  ///
  /// In uk, this message translates to:
  /// **'Раптова клітинка'**
  String get modeSurprise;

  /// No description provided for @modePairs.
  ///
  /// In uk, this message translates to:
  /// **'Парне завдання'**
  String get modePairs;

  /// No description provided for @modeAutoHint.
  ///
  /// In uk, this message translates to:
  /// **'Завдання відкривається щодня в заданий час'**
  String get modeAutoHint;

  /// No description provided for @modeRouletteHint.
  ///
  /// In uk, this message translates to:
  /// **'Випадковий учасник крутить рулетку; не встиг за 3 год — крутить гра'**
  String get modeRouletteHint;

  /// No description provided for @modeMeetingHint.
  ///
  /// In uk, this message translates to:
  /// **'На зборах рулетка обирає учасника, і він відкриває день на великому екрані'**
  String get modeMeetingHint;

  /// No description provided for @modeRelayHint.
  ///
  /// In uk, this message translates to:
  /// **'Обирає той, хто першим виконав учорашнє'**
  String get modeRelayHint;

  /// No description provided for @modeComebackHint.
  ///
  /// In uk, this message translates to:
  /// **'Обирає останній у рейтингу'**
  String get modeComebackHint;

  /// No description provided for @modeVoteHint.
  ///
  /// In uk, this message translates to:
  /// **'3 закриті картки (видно лише категорію), група голосує до 10:00'**
  String get modeVoteHint;

  /// No description provided for @modeSurpriseHint.
  ///
  /// In uk, this message translates to:
  /// **'Відкривається у випадковий момент до 18:00; перші 2 год — подвійні бали'**
  String get modeSurpriseHint;

  /// No description provided for @modePairsHint.
  ///
  /// In uk, this message translates to:
  /// **'Гра поєднує двох, і ви виконуєте завдання разом'**
  String get modePairsHint;

  /// No description provided for @voteTitle.
  ///
  /// In uk, this message translates to:
  /// **'Голосування за завдання'**
  String get voteTitle;

  /// No description provided for @voteHint.
  ///
  /// In uk, this message translates to:
  /// **'Видно лише категорію. Голосування до {time}'**
  String voteHint(String time);

  /// No description provided for @voteCard.
  ///
  /// In uk, this message translates to:
  /// **'Картка {number}'**
  String voteCard(int number);

  /// No description provided for @voteCustom.
  ///
  /// In uk, this message translates to:
  /// **'Своє завдання організатора'**
  String get voteCustom;

  /// No description provided for @voteTotal.
  ///
  /// In uk, this message translates to:
  /// **'Проголосували: {count}'**
  String voteTotal(int count);

  /// No description provided for @voteMine.
  ///
  /// In uk, this message translates to:
  /// **'Твій вибір'**
  String get voteMine;

  /// No description provided for @voteClose.
  ///
  /// In uk, this message translates to:
  /// **'Завершити голосування'**
  String get voteClose;

  /// No description provided for @voteClosedMessage.
  ///
  /// In uk, this message translates to:
  /// **'Голосування вже завершилось'**
  String get voteClosedMessage;

  /// No description provided for @surpriseWaiting.
  ///
  /// In uk, this message translates to:
  /// **'Раптова клітинка: сьогоднішні дверцята відкриються несподівано. Перші 2 години — подвійні бали!'**
  String get surpriseWaiting;

  /// No description provided for @surpriseDouble.
  ///
  /// In uk, this message translates to:
  /// **'Подвійні бали до {time}'**
  String surpriseDouble(String time);

  /// No description provided for @pairWith.
  ///
  /// In uk, this message translates to:
  /// **'Твоя пара: {names}'**
  String pairWith(String names);

  /// No description provided for @relayMine.
  ///
  /// In uk, this message translates to:
  /// **'Учорашнє — найшвидше в тебе. Обирай сьогоднішнє!'**
  String get relayMine;

  /// No description provided for @comebackMine.
  ///
  /// In uk, this message translates to:
  /// **'Шанс відігратися: сьогодні обираєш ти!'**
  String get comebackMine;

  /// No description provided for @jokersTitle.
  ///
  /// In uk, this message translates to:
  /// **'Джокери: {count}'**
  String jokersTitle(int count);

  /// No description provided for @jokersNext.
  ///
  /// In uk, this message translates to:
  /// **'Ще {days} дн. поспіль — і новий джокер'**
  String jokersNext(int days);

  /// No description provided for @jokerSkip.
  ///
  /// In uk, this message translates to:
  /// **'Пропустити день'**
  String get jokerSkip;

  /// No description provided for @jokerDouble.
  ///
  /// In uk, this message translates to:
  /// **'Подвоїти день'**
  String get jokerDouble;

  /// No description provided for @jokerGift.
  ///
  /// In uk, this message translates to:
  /// **'Подарувати'**
  String get jokerGift;

  /// No description provided for @jokerGiftTitle.
  ///
  /// In uk, this message translates to:
  /// **'Кому подарувати джокер?'**
  String get jokerGiftTitle;

  /// No description provided for @jokerSkipped.
  ///
  /// In uk, this message translates to:
  /// **'Сьогодні пропущено джокером — день зараховано'**
  String get jokerSkipped;

  /// No description provided for @jokerDoubled.
  ///
  /// In uk, this message translates to:
  /// **'Сьогодні подвоєно джокером'**
  String get jokerDoubled;

  /// No description provided for @jokerNone.
  ///
  /// In uk, this message translates to:
  /// **'Джокерів немає'**
  String get jokerNone;

  /// No description provided for @jokerUsedToday.
  ///
  /// In uk, this message translates to:
  /// **'Сьогодні джокер уже використано'**
  String get jokerUsedToday;

  /// No description provided for @jokerAlreadyDone.
  ///
  /// In uk, this message translates to:
  /// **'Фото вже надіслано — пропуск не потрібен'**
  String get jokerAlreadyDone;

  /// No description provided for @pointsKindDouble.
  ///
  /// In uk, this message translates to:
  /// **'Подвоєння'**
  String get pointsKindDouble;

  /// No description provided for @pointsKindSkip.
  ///
  /// In uk, this message translates to:
  /// **'Пропуск джокером'**
  String get pointsKindSkip;

  /// No description provided for @groupViewerNames.
  ///
  /// In uk, this message translates to:
  /// **'Показувати, хто переглянув'**
  String get groupViewerNames;

  /// No description provided for @groupViewerNamesHint.
  ///
  /// In uk, this message translates to:
  /// **'Автор фото бачить імена тих, хто його відкрив; вимкнено — лише кількість. Організатор списків не бачить'**
  String get groupViewerNamesHint;

  /// No description provided for @accountTitle.
  ///
  /// In uk, this message translates to:
  /// **'Вхід з нового пристрою'**
  String get accountTitle;

  /// No description provided for @accountHint.
  ///
  /// In uk, this message translates to:
  /// **'Прив\'яжи Google або Apple — і з іншого телефона чи комп\'ютера увійдеш без PIN.'**
  String get accountHint;

  /// No description provided for @accountLinkGoogle.
  ///
  /// In uk, this message translates to:
  /// **'Прив\'язати Google'**
  String get accountLinkGoogle;

  /// No description provided for @accountLinkApple.
  ///
  /// In uk, this message translates to:
  /// **'Прив\'язати Apple'**
  String get accountLinkApple;

  /// No description provided for @accountLinkedGoogle.
  ///
  /// In uk, this message translates to:
  /// **'Прив\'язано Google: вхід з нового пристрою без PIN'**
  String get accountLinkedGoogle;

  /// No description provided for @accountLinkedApple.
  ///
  /// In uk, this message translates to:
  /// **'Прив\'язано Apple: вхід з нового пристрою без PIN'**
  String get accountLinkedApple;

  /// No description provided for @accountUnlink.
  ///
  /// In uk, this message translates to:
  /// **'Відв\'язати'**
  String get accountUnlink;

  /// No description provided for @accountTaken.
  ///
  /// In uk, this message translates to:
  /// **'Цей акаунт уже прив\'язаний до іншого учасника гри'**
  String get accountTaken;

  /// No description provided for @accountUnlinked.
  ///
  /// In uk, this message translates to:
  /// **'Цей акаунт не прив\'язаний до гри. Увійди з PIN і прив\'яжи його у вкладці «Я»'**
  String get accountUnlinked;

  /// No description provided for @accountOrSignIn.
  ///
  /// In uk, this message translates to:
  /// **'або, якщо прив\'язував акаунт:'**
  String get accountOrSignIn;

  /// No description provided for @reportDayLikes.
  ///
  /// In uk, this message translates to:
  /// **'❤ {count}'**
  String reportDayLikes(int count);

  /// No description provided for @reportAverageDay.
  ///
  /// In uk, this message translates to:
  /// **'У середньому за день виконували {share}'**
  String reportAverageDay(String share);

  /// No description provided for @reportDepartments.
  ///
  /// In uk, this message translates to:
  /// **'Відділи'**
  String get reportDepartments;

  /// No description provided for @reportDepartmentLine.
  ///
  /// In uk, this message translates to:
  /// **'{name}: брали участь {played}, у середньому за день {average} ({count} осіб)'**
  String reportDepartmentLine(
    String name,
    String played,
    String average,
    int count,
  );

  /// No description provided for @reportDepartmentsHidden.
  ///
  /// In uk, this message translates to:
  /// **'Ще {count} відд. — менше 5 осіб, не показуємо, щоб нікого не вирізняти'**
  String reportDepartmentsHidden(int count);

  /// No description provided for @reportPrevious.
  ///
  /// In uk, this message translates to:
  /// **'Порівняно з «{name}»'**
  String reportPrevious(String name);

  /// No description provided for @reportPreviousPlayed.
  ///
  /// In uk, this message translates to:
  /// **'Брали участь: {now} зараз, {before} тоді'**
  String reportPreviousPlayed(String now, String before);

  /// No description provided for @reportPreviousAverage.
  ///
  /// In uk, this message translates to:
  /// **'У середньому за день: {now} зараз, {before} тоді'**
  String reportPreviousAverage(String now, String before);

  /// No description provided for @reportPreviousPhotos.
  ///
  /// In uk, this message translates to:
  /// **'Тоді: {photos} фото за {days} дн.'**
  String reportPreviousPhotos(int photos, int days);

  /// No description provided for @packLabel.
  ///
  /// In uk, this message translates to:
  /// **'Пакет завдань'**
  String get packLabel;

  /// No description provided for @packBase.
  ///
  /// In uk, this message translates to:
  /// **'Без пакета'**
  String get packBase;

  /// No description provided for @packNewYear.
  ///
  /// In uk, this message translates to:
  /// **'Новий рік і Різдво'**
  String get packNewYear;

  /// No description provided for @packWinter.
  ///
  /// In uk, this message translates to:
  /// **'Зима'**
  String get packWinter;

  /// No description provided for @packSpring.
  ///
  /// In uk, this message translates to:
  /// **'Весна'**
  String get packSpring;

  /// No description provided for @packSummer.
  ///
  /// In uk, this message translates to:
  /// **'Літо'**
  String get packSummer;

  /// No description provided for @packTeambuilding.
  ///
  /// In uk, this message translates to:
  /// **'Тімбілдинг'**
  String get packTeambuilding;

  /// No description provided for @packBirthday.
  ///
  /// In uk, this message translates to:
  /// **'День народження команди'**
  String get packBirthday;

  /// No description provided for @packHint.
  ///
  /// In uk, this message translates to:
  /// **'Завдання пакета йдуть першими; решту днів доповнять завдання обраних тем'**
  String get packHint;

  /// No description provided for @photoCameraOnly.
  ///
  /// In uk, this message translates to:
  /// **'У цій грі — лише фото з камери'**
  String get photoCameraOnly;

  /// No description provided for @photoCameraOnlyWeb.
  ///
  /// In uk, this message translates to:
  /// **'Організатор просить фото з камери. Режим діє лише в застосунку; фото з галереї з сайту він побачить із позначкою.'**
  String get photoCameraOnlyWeb;

  /// No description provided for @photoOffRule.
  ///
  /// In uk, this message translates to:
  /// **'Не з камери, хоча гра — лише з камери'**
  String get photoOffRule;

  /// No description provided for @groupCameraOnly.
  ///
  /// In uk, this message translates to:
  /// **'Лише фото з камери'**
  String get groupCameraOnly;

  /// No description provided for @groupCameraOnlyHint.
  ///
  /// In uk, this message translates to:
  /// **'У застосунках iOS і Android не буде галереї; фото з галереї чи зняті раніше ти побачиш із позначкою. На сайті вибір не обмежується'**
  String get groupCameraOnlyHint;

  /// No description provided for @finalVideoTitle.
  ///
  /// In uk, this message translates to:
  /// **'Фінальне відео'**
  String get finalVideoTitle;

  /// No description provided for @finalVideoHint.
  ///
  /// In uk, this message translates to:
  /// **'30–60 секунд: найпопулярніше фото кожного дня, топ-3 і логотип. Фото, які автори прибрали з фіналу, не потрапляють.'**
  String get finalVideoHint;

  /// No description provided for @finalVideoMake.
  ///
  /// In uk, this message translates to:
  /// **'Зібрати відео'**
  String get finalVideoMake;

  /// No description provided for @finalVideoRemake.
  ///
  /// In uk, this message translates to:
  /// **'Зібрати заново'**
  String get finalVideoRemake;

  /// No description provided for @finalVideoRendering.
  ///
  /// In uk, this message translates to:
  /// **'Збираємо відео — це до хвилини…'**
  String get finalVideoRendering;

  /// No description provided for @finalVideoReady.
  ///
  /// In uk, this message translates to:
  /// **'Готово: {seconds} с, фото з {photos} дн.'**
  String finalVideoReady(int seconds, int photos);

  /// No description provided for @finalVideoDownload.
  ///
  /// In uk, this message translates to:
  /// **'Завантажити відео'**
  String get finalVideoDownload;

  /// No description provided for @finalVideoBusy.
  ///
  /// In uk, this message translates to:
  /// **'Сервер саме збирає інше відео — спробуй за хвилину'**
  String get finalVideoBusy;

  /// No description provided for @photoHideFromFinal.
  ///
  /// In uk, this message translates to:
  /// **'Не показувати у фіналі'**
  String get photoHideFromFinal;

  /// No description provided for @loadFailedTitle.
  ///
  /// In uk, this message translates to:
  /// **'Не вдалося завантажити'**
  String get loadFailedTitle;

  /// No description provided for @loadFailedBody.
  ///
  /// In uk, this message translates to:
  /// **'Перевір інтернет і спробуй ще раз. Твої фото й бали збережені на сервері.'**
  String get loadFailedBody;

  /// No description provided for @loadFailedRetry.
  ///
  /// In uk, this message translates to:
  /// **'Спробувати ще раз'**
  String get loadFailedRetry;

  /// No description provided for @feedEmptyBody.
  ///
  /// In uk, this message translates to:
  /// **'Чужі фото відкриються, щойно ти надішлеш своє, а для всіх — о 9:00 через два дні після дня завдання.'**
  String get feedEmptyBody;

  /// No description provided for @feedEmptyAction.
  ///
  /// In uk, this message translates to:
  /// **'До завдання дня'**
  String get feedEmptyAction;

  /// No description provided for @feedFilteredEmpty.
  ///
  /// In uk, this message translates to:
  /// **'Нічого за цим фільтром'**
  String get feedFilteredEmpty;

  /// No description provided for @feedClearFilter.
  ///
  /// In uk, this message translates to:
  /// **'Скинути фільтр'**
  String get feedClearFilter;

  /// No description provided for @ratingEmptyBody.
  ///
  /// In uk, this message translates to:
  /// **'Бали з\'являться після першого дня: за фото, швидкість, лайки й спільну мету.'**
  String get ratingEmptyBody;

  /// No description provided for @ratingEmptyAction.
  ///
  /// In uk, this message translates to:
  /// **'Як нараховуються бали'**
  String get ratingEmptyAction;

  /// No description provided for @notificationsEmptyBody.
  ///
  /// In uk, this message translates to:
  /// **'Тут з\'являться нагадування, лайки й коментарі до твоїх фото.'**
  String get notificationsEmptyBody;

  /// No description provided for @daysNoGameOwnerBody.
  ///
  /// In uk, this message translates to:
  /// **'Обери дату старту, тривалість і режим — і календар заповниться завданнями.'**
  String get daysNoGameOwnerBody;

  /// No description provided for @daysNoGamePlayerBody.
  ///
  /// In uk, this message translates to:
  /// **'Твій організатор ще готує гру. Ми повідомимо, коли відкриється перший день.'**
  String get daysNoGamePlayerBody;

  /// No description provided for @daysSetupAction.
  ///
  /// In uk, this message translates to:
  /// **'Налаштувати гру'**
  String get daysSetupAction;

  /// No description provided for @helpPlayerTitle.
  ///
  /// In uk, this message translates to:
  /// **'Як грати'**
  String get helpPlayerTitle;

  /// No description provided for @helpOrganizerTitle.
  ///
  /// In uk, this message translates to:
  /// **'Як вести гру'**
  String get helpOrganizerTitle;

  /// No description provided for @helpOpenPlayer.
  ///
  /// In uk, this message translates to:
  /// **'Як грати'**
  String get helpOpenPlayer;

  /// No description provided for @helpOpenOrganizer.
  ///
  /// In uk, this message translates to:
  /// **'Як вести гру'**
  String get helpOpenOrganizer;

  /// No description provided for @helpDailyTitle.
  ///
  /// In uk, this message translates to:
  /// **'Щодня'**
  String get helpDailyTitle;

  /// No description provided for @helpDailyBody.
  ///
  /// In uk, this message translates to:
  /// **'Щодня відкривається одне завдання. Зроби фото й надішли його у вкладці «Календар».'**
  String get helpDailyBody;

  /// No description provided for @helpPointsTitle.
  ///
  /// In uk, this message translates to:
  /// **'Бали'**
  String get helpPointsTitle;

  /// No description provided for @helpPointsBody.
  ///
  /// In uk, this message translates to:
  /// **'За фото дня — 10 балів. Перші троє отримують ще +5, +3 і +2. За кожен день запізнення — −2, але щонайменше 4 бали лишаються. За лайки — до +5. Якщо завдання виконали 80% групи, кожен, хто його зробив, отримує +3.'**
  String get helpPointsBody;

  /// No description provided for @helpRevealTitle.
  ///
  /// In uk, this message translates to:
  /// **'Коли видно фото'**
  String get helpRevealTitle;

  /// No description provided for @helpRevealBody.
  ///
  /// In uk, this message translates to:
  /// **'Чужі фото розмиті, поки ти не надішлеш своє за цей день. Для всіх вони відкриваються о 9:00 через два дні після дня завдання.'**
  String get helpRevealBody;

  /// No description provided for @helpJokersTitle.
  ///
  /// In uk, this message translates to:
  /// **'Джокери'**
  String get helpJokersTitle;

  /// No description provided for @helpJokersBody.
  ///
  /// In uk, this message translates to:
  /// **'За 3 дні поспіль, виконані вчасно, ти отримуєш джокера. Ним можна отримати за фото дня ще 10 базових балів (+10), пропустити день без втрати балів або подарувати іншому учаснику.'**
  String get helpJokersBody;

  /// No description provided for @helpModesTitle.
  ///
  /// In uk, this message translates to:
  /// **'Режими гри'**
  String get helpModesTitle;

  /// No description provided for @helpModesBody.
  ///
  /// In uk, this message translates to:
  /// **'Організатор обирає, як відкривається завдання: щодня в заданий час, рулеткою, на зборах, естафетою, голосуванням, раптово чи в парі. Що робити саме сьогодні — написано на картці дня.'**
  String get helpModesBody;

  /// No description provided for @helpSantaTitle.
  ///
  /// In uk, this message translates to:
  /// **'Тайний Санта'**
  String get helpSantaTitle;

  /// No description provided for @helpSantaBody.
  ///
  /// In uk, this message translates to:
  /// **'Якщо організатор увімкнув Санту, долучайся зі списком бажань. Після жеребкування побачиш, кому даруєш, і зможеш надіслати до трьох анонімних підказок. Хто дарував тобі, дізнаєшся в день обміну.'**
  String get helpSantaBody;

  /// No description provided for @helpOrgStartTitle.
  ///
  /// In uk, this message translates to:
  /// **'Як почати'**
  String get helpOrgStartTitle;

  /// No description provided for @helpOrgStartBody.
  ///
  /// In uk, this message translates to:
  /// **'Створи групу й налаштуй гру: дата старту, тривалість, режим і категорії завдань. Поділися запрошенням — учасники входять без реєстрації.'**
  String get helpOrgStartBody;

  /// No description provided for @helpOrgDuringTitle.
  ///
  /// In uk, this message translates to:
  /// **'Під час гри'**
  String get helpOrgDuringTitle;

  /// No description provided for @helpOrgDuringBody.
  ///
  /// In uk, this message translates to:
  /// **'Стеж за прогресом дня й анонімно штурхай тих, хто ще не виконав. Розглядай скарги на фото. Призи й Тайного Санту налаштовуєш на вкладці «Група».'**
  String get helpOrgDuringBody;

  /// No description provided for @helpOrgFinalTitle.
  ///
  /// In uk, this message translates to:
  /// **'Фінал і звіт'**
  String get helpOrgFinalTitle;

  /// No description provided for @helpOrgFinalBody.
  ///
  /// In uk, this message translates to:
  /// **'Після останнього дня всі бачать фінал: топ-3, номінації, призи й колаж. Ти можеш зробити відеоролик і завантажити HR-звіт — лише цифри групи, без імен.'**
  String get helpOrgFinalBody;

  /// No description provided for @repeatGameAction.
  ///
  /// In uk, this message translates to:
  /// **'Нова гра з цією командою'**
  String get repeatGameAction;

  /// No description provided for @repeatGameHint.
  ///
  /// In uk, this message translates to:
  /// **'Ті самі налаштування, режим і пакет завдань. Фото й бали не переносяться: учасники приєднаються самі одним дотиком.'**
  String get repeatGameHint;

  /// No description provided for @repeatGameName.
  ///
  /// In uk, this message translates to:
  /// **'Назва гри'**
  String get repeatGameName;

  /// No description provided for @repeatGameStart.
  ///
  /// In uk, this message translates to:
  /// **'Старт: {date}'**
  String repeatGameStart(String date);

  /// No description provided for @repeatGameCreate.
  ///
  /// In uk, this message translates to:
  /// **'Створити гру'**
  String get repeatGameCreate;

  /// No description provided for @nextGameTitle.
  ///
  /// In uk, this message translates to:
  /// **'Нова гра: «{name}»'**
  String nextGameTitle(String name);

  /// No description provided for @nextGameBody.
  ///
  /// In uk, this message translates to:
  /// **'Організатор запустив нову гру з вашою командою.'**
  String get nextGameBody;

  /// No description provided for @nextGameJoin.
  ///
  /// In uk, this message translates to:
  /// **'Приєднатися'**
  String get nextGameJoin;

  /// No description provided for @nextGameConfirmBody.
  ///
  /// In uk, this message translates to:
  /// **'У нову гру перейдуть лише твоє ім\'я й аватар. Фото й бали лишаться в цій грі. Приєднуючись, ти погоджуєшся з умовами й політикою конфіденційності.'**
  String get nextGameConfirmBody;

  /// No description provided for @nextGameNameTaken.
  ///
  /// In uk, this message translates to:
  /// **'У новій грі вже є учасник із твоїм ім\'ям. Приєднайся за посиланням-запрошенням.'**
  String get nextGameNameTaken;

  /// No description provided for @notificationNewGame.
  ///
  /// In uk, this message translates to:
  /// **'Організатор запустив нову гру з вашою командою'**
  String get notificationNewGame;

  /// No description provided for @welcomeMember.
  ///
  /// In uk, this message translates to:
  /// **'Я вже учасник'**
  String get welcomeMember;

  /// No description provided for @memberSignInTitle.
  ///
  /// In uk, this message translates to:
  /// **'Увійти як учасник'**
  String get memberSignInTitle;

  /// No description provided for @memberSignInBody.
  ///
  /// In uk, this message translates to:
  /// **'Увійди тим Google або Apple, який ти прив\'язав у грі: покажемо твої групи.'**
  String get memberSignInBody;

  /// No description provided for @memberPickGroup.
  ///
  /// In uk, this message translates to:
  /// **'Обери групу'**
  String get memberPickGroup;

  /// No description provided for @memberAsName.
  ///
  /// In uk, this message translates to:
  /// **'Ти там: {name}'**
  String memberAsName(String name);

  /// No description provided for @memberNoGroups.
  ///
  /// In uk, this message translates to:
  /// **'Цей акаунт не прив\'язаний у жодній групі. Попроси в організатора посилання-запрошення.'**
  String get memberNoGroups;

  /// No description provided for @memberBack.
  ///
  /// In uk, this message translates to:
  /// **'На початок'**
  String get memberBack;

  /// No description provided for @sessionEnded.
  ///
  /// In uk, this message translates to:
  /// **'Сесія завершилась — увійди знову: за посиланням-запрошенням і PIN або через «Я вже учасник».'**
  String get sessionEnded;

  /// No description provided for @photoViewedBy.
  ///
  /// In uk, this message translates to:
  /// **'Переглянули: {count}'**
  String photoViewedBy(int count);

  /// No description provided for @photoMore.
  ///
  /// In uk, this message translates to:
  /// **'Ще дії'**
  String get photoMore;

  /// No description provided for @organizerBack.
  ///
  /// In uk, this message translates to:
  /// **'Назад'**
  String get organizerBack;

  /// No description provided for @organizerSignOut.
  ///
  /// In uk, this message translates to:
  /// **'Вийти з акаунта'**
  String get organizerSignOut;

  /// No description provided for @toMyGroups.
  ///
  /// In uk, this message translates to:
  /// **'До своїх груп'**
  String get toMyGroups;

  /// No description provided for @signOutAndJoin.
  ///
  /// In uk, this message translates to:
  /// **'Вийти й приєднатися як учасник'**
  String get signOutAndJoin;

  /// No description provided for @feedFilters.
  ///
  /// In uk, this message translates to:
  /// **'Фільтри'**
  String get feedFilters;

  /// No description provided for @feedOpenPhoto.
  ///
  /// In uk, this message translates to:
  /// **'Відкрити фото'**
  String get feedOpenPhoto;

  /// No description provided for @webhookTitle.
  ///
  /// In uk, this message translates to:
  /// **'Новини гри в Slack або Teams'**
  String get webhookTitle;

  /// No description provided for @webhookSubtitle.
  ///
  /// In uk, this message translates to:
  /// **'Нове завдання, розкриті фото й нова гра — у канал вашої команди'**
  String get webhookSubtitle;

  /// No description provided for @webhookHowSlack.
  ///
  /// In uk, this message translates to:
  /// **'У Slack: Apps → Incoming Webhooks → Add to Slack → оберіть канал і скопіюйте Webhook URL.'**
  String get webhookHowSlack;

  /// No description provided for @webhookHowTeams.
  ///
  /// In uk, this message translates to:
  /// **'У Teams: канал → ⋯ → Workflows → «Post to a channel when a webhook request is received» → скопіюйте посилання.'**
  String get webhookHowTeams;

  /// No description provided for @webhookUrlLabel.
  ///
  /// In uk, this message translates to:
  /// **'Посилання вебхука'**
  String get webhookUrlLabel;

  /// No description provided for @webhookSave.
  ///
  /// In uk, this message translates to:
  /// **'Підключити'**
  String get webhookSave;

  /// No description provided for @webhookTest.
  ///
  /// In uk, this message translates to:
  /// **'Надіслати перевірку'**
  String get webhookTest;

  /// No description provided for @webhookTestSent.
  ///
  /// In uk, this message translates to:
  /// **'Перевірку надіслано — подивіться в канал'**
  String get webhookTestSent;

  /// No description provided for @webhookTestFailed.
  ///
  /// In uk, this message translates to:
  /// **'Не вдалося надіслати. Перевірте посилання'**
  String get webhookTestFailed;

  /// No description provided for @webhookChange.
  ///
  /// In uk, this message translates to:
  /// **'Змінити'**
  String get webhookChange;

  /// No description provided for @webhookRemove.
  ///
  /// In uk, this message translates to:
  /// **'Вимкнути'**
  String get webhookRemove;

  /// No description provided for @webhookRemoveTitle.
  ///
  /// In uk, this message translates to:
  /// **'Вимкнути новини в канал?'**
  String get webhookRemoveTitle;

  /// No description provided for @webhookRemoveBody.
  ///
  /// In uk, this message translates to:
  /// **'Новини гри більше не надходитимуть у канал Slack чи Teams. Підключити знову можна будь-коли.'**
  String get webhookRemoveBody;

  /// No description provided for @webhookErrInvalid.
  ///
  /// In uk, this message translates to:
  /// **'Це не посилання вхідного вебхука Slack чи Teams'**
  String get webhookErrInvalid;

  /// No description provided for @webhookErrWrongKind.
  ///
  /// In uk, this message translates to:
  /// **'Це посилання іншого сервісу — оберіть його вгорі'**
  String get webhookErrWrongKind;

  /// No description provided for @webhookLostTitle.
  ///
  /// In uk, this message translates to:
  /// **'Новини в Slack/Teams вимкнено'**
  String get webhookLostTitle;

  /// No description provided for @webhookLostBody.
  ///
  /// In uk, this message translates to:
  /// **'Кілька спроб надіслати новини гри в канал не вдалися, тож ми їх вимкнули. Перевірте посилання вебхука й підключіть знову.'**
  String get webhookLostBody;

  /// No description provided for @webhookLostAction.
  ///
  /// In uk, this message translates to:
  /// **'Налаштувати знову'**
  String get webhookLostAction;

  /// No description provided for @commentReport.
  ///
  /// In uk, this message translates to:
  /// **'Поскаржитись'**
  String get commentReport;

  /// No description provided for @reportFailed.
  ///
  /// In uk, this message translates to:
  /// **'Не вдалося надіслати — спробуй ще раз'**
  String get reportFailed;

  /// No description provided for @commentReasonInappropriate.
  ///
  /// In uk, this message translates to:
  /// **'Образливий або недоречний'**
  String get commentReasonInappropriate;

  /// No description provided for @blockMember.
  ///
  /// In uk, this message translates to:
  /// **'Заблокувати автора'**
  String get blockMember;

  /// No description provided for @blockTitle.
  ///
  /// In uk, this message translates to:
  /// **'Заблокувати учасника {name}?'**
  String blockTitle(String name);

  /// No description provided for @blockBody.
  ///
  /// In uk, this message translates to:
  /// **'Ти більше не бачитимеш фото й коментарів цього учасника. Організатор дізнається про це, сам учасник — ні. Розблокувати можна у вкладці «Я».'**
  String get blockBody;

  /// No description provided for @blockConfirm.
  ///
  /// In uk, this message translates to:
  /// **'Заблокувати'**
  String get blockConfirm;

  /// No description provided for @blockDone.
  ///
  /// In uk, this message translates to:
  /// **'{name} заблоковано'**
  String blockDone(String name);

  /// No description provided for @blockFailed.
  ///
  /// In uk, this message translates to:
  /// **'Не вдалося заблокувати — спробуй ще раз'**
  String get blockFailed;

  /// No description provided for @blockedTitle.
  ///
  /// In uk, this message translates to:
  /// **'Заблоковані'**
  String get blockedTitle;

  /// No description provided for @blockedEmpty.
  ///
  /// In uk, this message translates to:
  /// **'Заблокованих немає'**
  String get blockedEmpty;

  /// No description provided for @unblock.
  ///
  /// In uk, this message translates to:
  /// **'Розблокувати'**
  String get unblock;

  /// No description provided for @complaintsPhotos.
  ///
  /// In uk, this message translates to:
  /// **'Фото'**
  String get complaintsPhotos;

  /// No description provided for @complaintsComments.
  ///
  /// In uk, this message translates to:
  /// **'Коментарі'**
  String get complaintsComments;

  /// No description provided for @complaintsMembers.
  ///
  /// In uk, this message translates to:
  /// **'Заблоковані учасники'**
  String get complaintsMembers;

  /// No description provided for @complaintsReportedBy.
  ///
  /// In uk, this message translates to:
  /// **'Поскаржились: {names}'**
  String complaintsReportedBy(String names);

  /// No description provided for @complaintsBlockedBy.
  ///
  /// In uk, this message translates to:
  /// **'Заблокували: {names}'**
  String complaintsBlockedBy(String names);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'uk'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'uk':
      return AppLocalizationsUk();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
