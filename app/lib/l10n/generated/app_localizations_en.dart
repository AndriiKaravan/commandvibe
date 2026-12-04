// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get welcomeTitle => 'A photo challenge for your people';

  @override
  String get welcomeBody =>
      'A new task every day; friends\' photos open once you have done it too.';

  @override
  String get organizerSignIn => 'I\'m the organizer';

  @override
  String get haveInvite => 'I have an invite link';

  @override
  String get signInWithGoogle => 'Sign in with Google';

  @override
  String get signInWithApple => 'Sign in with Apple';

  @override
  String get signInFailed => 'Could not sign in. Please try again.';

  @override
  String get openInBrowserHint =>
      'If sign-in does not open, open this page in your browser.';

  @override
  String get createGroupTitle => 'New group';

  @override
  String get groupNameLabel => 'Group name';

  @override
  String get playsTooLabel => 'I play too';

  @override
  String get approveNewLabel => 'Approve new members';

  @override
  String get createGroupAction => 'Create';

  @override
  String get inviteTitle => 'Invite players';

  @override
  String get inviteBody =>
      'Send this link to the group chat. Whoever opens it enters a name and is in.';

  @override
  String get shareInvite => 'Share link';

  @override
  String get copyInvite => 'Copy';

  @override
  String get copied => 'Copied';

  @override
  String get inviteQrTitle => 'Invite QR code';

  @override
  String get inviteQrCaption => 'Scan to join';

  @override
  String get inviteQrDownload => 'Download PNG';

  @override
  String get inviteQrFullscreen => 'Full screen';

  @override
  String get inviteQrClose => 'Close';

  @override
  String get toGroup => 'To the group';

  @override
  String joinTitle(String groupName) {
    return 'You\'re invited to \"$groupName\"';
  }

  @override
  String joinMembers(int count) {
    return 'Already playing: $count';
  }

  @override
  String get yourNameLabel => 'Your name or nickname';

  @override
  String get joinAction => 'Join the game';

  @override
  String get alreadyPlaying => 'I\'m already playing';

  @override
  String get telegramTaken =>
      'This Telegram account is already in the group under another name. Use \"I\'m already playing\" with that name and PIN.';

  @override
  String get telegramWelcomeTitle => 'Open the link from your group';

  @override
  String get telegramWelcomeBody =>
      'The app was opened from the bot menu, so it does not know your group yet. Open the invite link in the group chat, or paste the link or code below.';

  @override
  String get telegramInviteLabel => 'Invite link or code';

  @override
  String get nameTaken =>
      'This name is taken in the group. Pick another or tap \"I\'m already playing\".';

  @override
  String get inviteClosed =>
      'The organizer renewed the invite link — ask for the new one. If you already play, sign in with your account.';

  @override
  String get groupFull => 'The group is full.';

  @override
  String get invalidName => 'Enter a name up to 40 characters.';

  @override
  String get pendingApproval => 'Waiting for the organizer to approve you.';

  @override
  String get pinTitle => 'Pick a PIN';

  @override
  String get pinBody => '4 digits to sign in from another device.';

  @override
  String get pinLabel => 'PIN';

  @override
  String get pinSave => 'Save';

  @override
  String get pinSkip => 'Later';

  @override
  String get pinInvalid => 'The PIN is exactly 4 digits.';

  @override
  String get returningTitle => 'Back to the game';

  @override
  String get returningAction => 'Sign in';

  @override
  String wrongPin(int attemptsLeft) {
    return 'Wrong PIN. Attempts left: $attemptsLeft';
  }

  @override
  String pinLocked(int minutes) {
    return 'Too many attempts. Try again in $minutes min or ask the organizer to reset your PIN.';
  }

  @override
  String get noSuchLogin =>
      'No player with a PIN by that name. Check the name.';

  @override
  String get networkError => 'No connection to the server. Check the internet.';

  @override
  String get genericError => 'Something went wrong. Please try again.';

  @override
  String get membersTitle => 'Players';

  @override
  String get pendingMembers => 'Waiting for approval';

  @override
  String get approve => 'Approve';

  @override
  String get remove => 'Remove';

  @override
  String get you => 'you';

  @override
  String get signOut => 'Sign out';

  @override
  String get organizerOwnLink =>
      'You are signed in as an organizer. To play in this group, sign out of the organizer account.';

  @override
  String get groupCalendarButton => 'Game calendar';

  @override
  String get calendarTitle => 'Game calendar';

  @override
  String get gameSetupTitle => 'Game setup';

  @override
  String startDateLabel(String date) {
    return 'First day: $date';
  }

  @override
  String daysLabel(int count) {
    return 'Length: $count days';
  }

  @override
  String openTimeLabel(String time) {
    return 'Day opens at: $time';
  }

  @override
  String get modeLabel => 'How tasks are chosen';

  @override
  String get modeAuto => 'Automatic daily';

  @override
  String get modeRoulette => 'Roulette';

  @override
  String get categoriesLabel => 'Task topics';

  @override
  String get categoryHome => 'At home';

  @override
  String get categoryStreet => 'Outdoors';

  @override
  String get categoryOffice => 'Office';

  @override
  String get categoryCheap => 'Cheap';

  @override
  String get categoryKids => 'With kids';

  @override
  String get categoryWinter => 'Winter';

  @override
  String get categorySummer => 'Summer';

  @override
  String get categoryTeam => 'Team';

  @override
  String get categoryPair => 'Pairs';

  @override
  String get saveGame => 'Build the calendar';

  @override
  String get setupStartInPast => 'The first day cannot be in the past.';

  @override
  String get setupInvalidDays => 'The game lasts from 7 to 31 days.';

  @override
  String get setupNoCategories => 'Pick at least one topic.';

  @override
  String get setupGameStarted =>
      'The game has started, so the setup can no longer change.';

  @override
  String dayNumber(int number) {
    return 'Day $number';
  }

  @override
  String get dayOpenState => 'open';

  @override
  String get dayPickingState => 'roulette is choosing';

  @override
  String get otherTask => 'Another';

  @override
  String get pickTask => 'From catalog';

  @override
  String get ownTask => 'Own task';

  @override
  String get moveDayUp => 'Earlier';

  @override
  String get moveDayDown => 'Later';

  @override
  String get editDayOpened =>
      'This day has already opened and cannot be changed.';

  @override
  String get editNoMoreTasks => 'There are no new tasks left for these topics.';

  @override
  String get editTaskInGame => 'This task is already in the calendar.';

  @override
  String get calendarNotSetUp => 'The calendar is not set up yet.';

  @override
  String get setUpGame => 'Set up the game';

  @override
  String get changeSettings => 'Change settings';

  @override
  String get catalogSearchHint => 'Search tasks';

  @override
  String get catalogAllCategories => 'All topics';

  @override
  String get catalogNothingFound => 'Nothing found.';

  @override
  String get ownTaskTitle => 'Your own task';

  @override
  String get ownTaskNameLabel => 'Title';

  @override
  String get ownTaskDescriptionLabel => 'Description';

  @override
  String get ownTaskNameEnLabel => 'Title (English, optional)';

  @override
  String get ownTaskDescriptionEnLabel => 'Description (English, optional)';

  @override
  String get saveTask => 'Save';

  @override
  String get retry => 'Retry';

  @override
  String get todayTitle => 'Task of the day';

  @override
  String get todayNotConfigured => 'The game is not set up yet.';

  @override
  String todayBeforeStart(String when) {
    return 'The game starts $when';
  }

  @override
  String get todayWaitingMine => 'Your turn to spin the roulette!';

  @override
  String get todayWaitingOther =>
      'Another player spins the roulette. If they run out of time, the game spins it.';

  @override
  String todaySpinUntil(String time) {
    return 'Spin before $time';
  }

  @override
  String get todaySpin => 'Spin';

  @override
  String get todaySpinning => 'The roulette is spinning…';

  @override
  String get todayLoadingTask => 'Loading the task…';

  @override
  String get todayFinished => 'The game is over. Thanks for playing!';

  @override
  String get todayTurnOver => 'The roulette has already been spun.';

  @override
  String get photoSubmit => 'Submit';

  @override
  String get photoDone => 'Done';

  @override
  String get photoReplace => 'Change photo';

  @override
  String get photoFromCamera => 'Take a photo';

  @override
  String get photoFromGallery => 'Choose from gallery';

  @override
  String get photoUploading => 'Sending…';

  @override
  String get photoConfirmReplace =>
      'Replace the photo? The previous one will disappear';

  @override
  String get photoReplaceYes => 'Replace';

  @override
  String get photoCancel => 'Cancel';

  @override
  String get photoCaptionLabel => 'Caption (optional)';

  @override
  String get photoCaptionEdit => 'Edit caption';

  @override
  String get photoCaptionAdd => 'Add a caption';

  @override
  String get photoErrChanged => 'The photo has just changed — open it again';

  @override
  String get photoRetry => 'Try again';

  @override
  String get photoErrTooLarge =>
      'The photo is too big — take it again or pick a smaller one';

  @override
  String get photoErrHeic =>
      'HEIC isn\'t supported yet — take a photo with the camera or pick another';

  @override
  String get photoErrOneFile => 'Drop one file at a time';

  @override
  String get photoDropHint => 'Or drag a photo here';

  @override
  String get photoDropRelease => 'Release to upload';

  @override
  String get photoDropOff =>
      'Dragging is off: the group asks for camera photos.';

  @override
  String get photoErrInvalid => 'Couldn\'t read the photo — pick another';

  @override
  String get photoErrRevealPassed =>
      'This day\'s photos are already revealed — you can\'t replace yours';

  @override
  String get photoErrDayClosed => 'This day no longer accepts photos';

  @override
  String get photoErrHidden =>
      'Your photo was hidden by the organizer — you can\'t replace it';

  @override
  String get photoErrNetwork =>
      'Couldn\'t send — check your connection and try again';

  @override
  String get photoBlurTitle => 'Do the task to see it right away';

  @override
  String photoBlurReveal(String date, String time) {
    return 'or it opens on $date at $time';
  }

  @override
  String get photoLateHint => 'You can still do it — until the challenge ends';

  @override
  String get photoReport => 'Report';

  @override
  String get photoReasonInappropriate => 'Inappropriate photo';

  @override
  String get photoReasonNotTask => 'Not the task';

  @override
  String get photoReasonOther => 'Other';

  @override
  String get photoReported => 'Report sent';

  @override
  String get photoTakenEarlier => 'Taken before the task opened';

  @override
  String get photoSourceCamera => 'Taken with the camera';

  @override
  String get photoSourceGallery => 'From the gallery';

  @override
  String get photoHide => 'Hide';

  @override
  String get photoRestore => 'Restore';

  @override
  String get photoDismiss => 'Dismiss report';

  @override
  String get photoHiddenBadge => 'Hidden by the organizer';

  @override
  String photoOpenComplaints(int count) {
    return 'Reports: $count';
  }

  @override
  String get photoViewerFailed => 'Couldn\'t load the photo';

  @override
  String get complaintsTitle => 'Reports';

  @override
  String complaintsButton(int count) {
    return 'Reports ($count)';
  }

  @override
  String get complaintsEmpty => 'No reports';

  @override
  String complaintsDay(int day) {
    return 'Day $day';
  }

  @override
  String get photoOpen => 'Open photo';

  @override
  String get myGroupsTitle => 'My groups';

  @override
  String get myGroupsFailed => 'Couldn\'t load your groups';

  @override
  String get myGroupsRetry => 'Try again';

  @override
  String myGroupsMembers(int count) {
    return 'Members: $count';
  }

  @override
  String get groupStatusDraft => 'Setting up';

  @override
  String get groupStatusActive => 'In play';

  @override
  String get groupStatusFinished => 'Finished';

  @override
  String get groupInviteButton => 'Invite members';

  @override
  String get inviteResetTitle => 'Make a new link?';

  @override
  String get inviteRotateWarning =>
      'We\'ll create a new link and the old one will stop working. Members already in the group will need the new link to sign in again.';

  @override
  String get inviteRotateButton => 'Create a new link';

  @override
  String get inviteFailed => 'Couldn\'t create the link — try again';

  @override
  String get tabDays => 'Calendar';

  @override
  String get tabFeed => 'Feed';

  @override
  String get tabRating => 'Rating';

  @override
  String get tabMe => 'Me';

  @override
  String get tabPanel => 'Panel';

  @override
  String get tabPanelWide => 'Organizer panel';

  @override
  String get panelTitle => 'Organizer panel';

  @override
  String get panelStepInvite => '1. Invite the team';

  @override
  String panelStepInviteCaption(int count) {
    return '$count members';
  }

  @override
  String get panelStepCalendar => '2. Set up the calendar';

  @override
  String panelStepCalendarDone(int count) {
    return '$count days';
  }

  @override
  String get panelStepCalendarTodo => 'Not set up yet';

  @override
  String get panelStepPrizes => '3. Add prizes';

  @override
  String get panelStepPrizesDone => 'Prizes added';

  @override
  String get panelStepPrizesTodo => 'Not added yet';

  @override
  String get panelTabOverview => 'Overview and invites';

  @override
  String get panelTabSettings => 'Game settings';

  @override
  String get panelTabMembers => 'Members and links';

  @override
  String get panelTabSanta => 'Secret Santa';

  @override
  String get panelTabReports => 'Reports and moderation';

  @override
  String get panelCardInvite => 'Invite the team';

  @override
  String get panelCardInviteHint => 'Share the link to add your colleagues';

  @override
  String panelCardMembers(int count) {
    return 'Members ($count)';
  }

  @override
  String get panelDangerZone => 'Danger zone';

  @override
  String get panelCardGame => 'Game';

  @override
  String get panelCardSwitches => 'Display and photos';

  @override
  String get panelCardModeration => 'Complaints and moderation';

  @override
  String get panelCardReport => 'Report';

  @override
  String get santaSummaryOff => 'Not started';

  @override
  String get santaSummaryDone => 'The draw is done';

  @override
  String santaSummaryOpen(int count) {
    return 'Collecting players: $count';
  }

  @override
  String santaSummaryDraw(String date) {
    return 'Draw: $date';
  }

  @override
  String get santaOpen => 'Open';

  @override
  String get tabGroup => 'Group';

  @override
  String get tabMyProfile => 'My profile';

  @override
  String get feedFilterAllPhotos => 'All photos';

  @override
  String get daysToday => 'Today';

  @override
  String get daysProgressTitle => 'Your progress';

  @override
  String daysProgressDone(int done, int total) {
    return '$done of $total days done';
  }

  @override
  String daysProgressPlace(int rank) {
    return '$rank place in the rating';
  }

  @override
  String get daysInspectorTitle => 'Day inspector';

  @override
  String get viewerPrevious => 'Previous photo';

  @override
  String get viewerNext => 'Next photo';

  @override
  String shellDayOf(int day, int total) {
    return 'Day $day of $total';
  }

  @override
  String get shellManageGroup => 'Manage group';

  @override
  String get roleOrganizer => 'Organizer';

  @override
  String get roleMember => 'Player';

  @override
  String get avatarPickerTitle => 'Choose an avatar';

  @override
  String get avatarUseInitials => 'Initials only';

  @override
  String get avatarSaveFailed => 'Couldn\'t save — try again';

  @override
  String get progressTitle => 'Day progress';

  @override
  String progressCount(int done, int total) {
    return '$done of $total have done it';
  }

  @override
  String get progressGoalHint => 'Shared goal: 80% of the group';

  @override
  String get progressGoalReached => 'Shared goal reached!';

  @override
  String myPlaceTitle(int rank) {
    return 'You\'re #$rank';
  }

  @override
  String myPlaceGap(int rank, int points) {
    return '$points pts to #$rank';
  }

  @override
  String ratingYourPlace(int rank) {
    return 'Your place: $rank';
  }

  @override
  String get ratingTabLeaders => 'Leaderboard';

  @override
  String get ratingTabJournal => 'My points log';

  @override
  String get ratingColumnPlace => 'Place';

  @override
  String get ratingColumnMember => 'Member';

  @override
  String get ratingColumnPoints => 'Points';

  @override
  String get myPlaceLeader => 'You\'re in front';

  @override
  String pointsShort(int points) {
    return '$points pts';
  }

  @override
  String get eventsTitle => 'Events';

  @override
  String eventPhotoSent(String name) {
    return 'New photo from $name';
  }

  @override
  String eventDayOpened(int day) {
    return 'The task of day $day opened';
  }

  @override
  String eventPhotosRevealed(int day) {
    return 'Photos of day $day are revealed';
  }

  @override
  String daySheetTitle(int day) {
    return 'Day $day';
  }

  @override
  String get dayStateClosed => 'Still closed';

  @override
  String get dayStateOpen => 'Open';

  @override
  String get dayStateCanDo => 'You can still do it';

  @override
  String get dayStateDone => 'Done';

  @override
  String get dayStateRevealed => 'Photos revealed';

  @override
  String get daysPickHint =>
      'Pick a day in the calendar to see its task and photos here.';

  @override
  String get daysNoGame => 'The game isn\'t set up yet';

  @override
  String get feedEmpty => 'No photos yet';

  @override
  String get feedFilterMine => 'Mine';

  @override
  String get feedFilterDay => 'Day';

  @override
  String get feedFilterMember => 'Member';

  @override
  String feedDayTask(int day, String task) {
    return 'Day $day · $task';
  }

  @override
  String get ratingEmpty => 'No points yet';

  @override
  String profileDays(int done, int total) {
    return 'Days done: $done of $total';
  }

  @override
  String get profileChangeAvatar => 'Change avatar';

  @override
  String get profileChangePin => 'Change PIN';

  @override
  String get likeTooltip => 'Like';

  @override
  String get unlikeTooltip => 'Remove your like';

  @override
  String get likersTitle => 'Liked by';

  @override
  String get commentsTitle => 'Comments';

  @override
  String get commentsEmpty => 'No comments yet';

  @override
  String get commentHint => 'Write a comment…';

  @override
  String get commentSend => 'Send';

  @override
  String get commentDelete => 'Delete comment';

  @override
  String get commentMenu => 'Comment actions';

  @override
  String get commentEdit => 'Edit';

  @override
  String get commentEditTitle => 'Edit comment';

  @override
  String get commentSave => 'Save';

  @override
  String get commentEdited => 'edited';

  @override
  String get commentJustNow => 'just now';

  @override
  String commentMinutesAgo(int minutes) {
    return '$minutes min';
  }

  @override
  String commentYesterday(String time) {
    return 'yesterday $time';
  }

  @override
  String get commentDeleteShort => 'Delete';

  @override
  String get commentTooLong => 'At most 500 characters';

  @override
  String get commentEmpty => 'Write at least a word';

  @override
  String get commentFailed => 'Couldn\'t — try again';

  @override
  String get pointsJournalTitle => 'My points';

  @override
  String get pointsJournalEmpty => 'No points yet';

  @override
  String get pointsKindDone => 'Done';

  @override
  String pointsKindSpeed(int place) {
    return 'Speed · #$place';
  }

  @override
  String pointsKindLate(int days) {
    return 'Late · $days d';
  }

  @override
  String pointsKindSympathy(int count) {
    return 'Sympathy · likes: $count';
  }

  @override
  String get pointsKindGoal => 'Shared goal';

  @override
  String get pointsKindOther => 'Other';

  @override
  String pointsTotal(int points) {
    return 'Total: $points pts';
  }

  @override
  String profileFans(int count) {
    return 'Fans: $count';
  }

  @override
  String get profilePointsJournal => 'Points journal';

  @override
  String get groupLikesCountOnly => 'Show only the number of likes';

  @override
  String get groupLikesCountOnlyHint => 'Nobody sees who liked';

  @override
  String get likeOwnPhoto => 'You can only like other people\'s photos';

  @override
  String get likeFailed => 'Couldn\'t — try again';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsEmpty => 'All quiet for now';

  @override
  String get notificationsMarkAllRead => 'Mark all as read';

  @override
  String get notificationsBellTooltip => 'Notifications';

  @override
  String get notificationDayOpened => 'Today\'s task is open';

  @override
  String get notificationPhotosRevealed => 'The day\'s photos are revealed';

  @override
  String get notificationMyTurn => 'It\'s your turn to pick the task';

  @override
  String get notificationReminder => 'Today\'s task is still waiting';

  @override
  String notificationComment(String name) {
    return '$name commented on your photo';
  }

  @override
  String get notificationCommentAnonymous => 'New comment on your photo';

  @override
  String notificationLikes(int count) {
    return 'Your photo was liked by $count';
  }

  @override
  String notificationPendingMember(String name) {
    return '$name is waiting for approval';
  }

  @override
  String get notificationPendingMemberAnonymous =>
      'A new member is waiting for approval';

  @override
  String notificationComplaint(String name) {
    return 'Report: $name';
  }

  @override
  String get notificationComplaintAnonymous => 'There is a new report';

  @override
  String get notificationUnknown => 'New activity';

  @override
  String get liveToastDayOpened => 'Today\'s task is open';

  @override
  String get liveToastMyTurn => 'It\'s your turn to pick';

  @override
  String get liveToastComment => 'New comment on your photo';

  @override
  String get notifSettingsTitle => 'Notifications';

  @override
  String get notifSettingsTasks => 'Tasks: new day, reminder, my turn';

  @override
  String get notifSettingsSocial => 'Likes and comments on my photos';

  @override
  String get notifPushOn => 'Push is on for this device';

  @override
  String get notifPushOff => 'Get push when the app is closed';

  @override
  String get notifPushEnable => 'Turn on';

  @override
  String get notifPushDenied =>
      'Notifications are blocked — allow them in your device or browser settings';

  @override
  String get notifPushUnsupported =>
      'This device or browser cannot receive push';

  @override
  String get notifPushHomeScreen =>
      'On iPhone, push works once the game is added to the home screen';

  @override
  String get notifPushNotConfigured => 'Web push is not set up yet';

  @override
  String get notifSettingsFailed => 'Could not save — try again';

  @override
  String get joinConsentText =>
      'I agree to the rules of the game. If I invite minors, I am responsible for their participation. The group organizer can remove any photo or member at any time.';

  @override
  String get joinConsentPrivacy => 'Privacy policy';

  @override
  String get joinConsentTerms => 'Terms';

  @override
  String get joinConsentRequired => 'You need to agree to join';

  @override
  String get analyticsBannerText =>
      'Help improve the game? We only collect anonymous counts of actions — no names, texts or photos.';

  @override
  String get analyticsBannerTextAds =>
      'Help improve the game? We collect anonymous counts of actions — no names, texts or photos — and the device\'s advertising ID to learn which of our ads worked. No personalised ads.';

  @override
  String get analyticsAccept => 'Help out';

  @override
  String get analyticsDecline => 'No, thanks';

  @override
  String get analyticsSwitchTitle => 'Anonymous usage statistics';

  @override
  String get analyticsSwitchTitleAds => 'Usage statistics and ad measurement';

  @override
  String get deleteMyData => 'Delete my data';

  @override
  String get deleteMyDataTitle => 'Delete my data?';

  @override
  String get deleteMyDataBody =>
      'Your photos, comments and likes will be deleted and you will leave the game. This cannot be undone.';

  @override
  String get deleteMyDataFailed => 'Could not delete — try again';

  @override
  String get cancel => 'Cancel';

  @override
  String get telegramConnectTitle => 'Group Telegram chat';

  @override
  String telegramStepAdd(String bot) {
    return '1. Open your group chat in Telegram → “Add Members” → $bot.';
  }

  @override
  String telegramOpenBot(String bot) {
    return 'Open $bot';
  }

  @override
  String get telegramStepSend =>
      '2. In the group chat, send the command /⁠connect CODE. Get the code with the button below — the command comes with it filled in.';

  @override
  String get telegramStepDone =>
      '3. The bot will reply in the group that the chat is connected, and will post there when the day’s task opens and the photos are revealed.';

  @override
  String get telegramCopyCommand => 'Copy command';

  @override
  String get telegramConnectButton => 'Get a code';

  @override
  String get telegramConnectExpires =>
      'The code works once and expires in 15 minutes.';

  @override
  String get telegramConnectFailed => 'Could not get a code — try again';

  @override
  String get telegramConnectUnavailable => 'The bot is not available yet';

  @override
  String get groupDeleteButton => 'Delete group';

  @override
  String get groupDeleteTitle => 'Delete the group?';

  @override
  String get groupDeleteBody =>
      'The group, its photos, comments, points and members will be permanently deleted in 24 hours. Until then you can cancel, and members will see a notice.';

  @override
  String get groupDeleteConfirm => 'Delete in 24 hours';

  @override
  String groupDeletionBanner(String when) {
    return 'The group will be deleted $when';
  }

  @override
  String groupEraseNotice(String when) {
    return 'The game is over. The group\'s photos and data will be erased $when. Save the photos you want before then.';
  }

  @override
  String get telegramLostTitle => 'Telegram chat disconnected';

  @override
  String get telegramLostBody =>
      'The bot was removed from the chat or the chat changed, so game news no longer goes there. Connect the chat again.';

  @override
  String get telegramLostRelink => 'Connect again';

  @override
  String groupEraseNoticeDraft(String when) {
    return 'The game in this group never started. The group will be erased $when.';
  }

  @override
  String confirmTypeToDelete(String word) {
    return 'To confirm, type \"$word\":';
  }

  @override
  String get confirmWord => 'DELETE';

  @override
  String get commentDeleteTitle => 'Delete this comment?';

  @override
  String get commentDeleteBody => 'The comment disappears for everyone.';

  @override
  String memberRemoveTitle(String name) {
    return 'Remove $name from the game?';
  }

  @override
  String get memberRemoveBody =>
      'This member\'s photos, comments, likes and points will be erased.';

  @override
  String get memberRemoveConfirm => 'Remove from the game';

  @override
  String memberRejectTitle(String name) {
    return 'Decline $name\'s request?';
  }

  @override
  String get memberRejectBody => 'They will not get into the game.';

  @override
  String get memberRejectConfirm => 'Decline request';

  @override
  String get photoHideTitle => 'Hide this photo?';

  @override
  String get photoHideBody =>
      'The photo disappears from the feed for every member.';

  @override
  String get photoHideConfirm => 'Hide photo';

  @override
  String get signOutMemberTitle => 'Leave the group on this device?';

  @override
  String get signOutMemberBody =>
      'To come back you will need your name and PIN.';

  @override
  String get signOutOrganizerTitle => 'Sign out?';

  @override
  String get signOutOrganizerBody =>
      'To come back, sign in again with Google or Apple.';

  @override
  String get deleteMyDataConfirmLong => 'Delete my data';

  @override
  String get fieldRequired => 'Fill in this field';

  @override
  String fieldTooLong(int max) {
    return 'Too long: up to $max characters';
  }

  @override
  String get fieldInviteFormat =>
      'This does not look like an invite link or code';

  @override
  String get profileAccountTitle => 'Account';

  @override
  String get profileDataTitle => 'Data and privacy';

  @override
  String get santaTitle => 'Secret Santa';

  @override
  String get newVersionText => 'A new version of the game is out.';

  @override
  String get newVersionReload => 'Update';

  @override
  String get santaOffMember =>
      'The organizer can still start Secret Santa — then you can sign up here.';

  @override
  String get santaOffOwner =>
      'Secret Santa: whoever wants to gives a gift to someone in the group, blind. Pick a draw date; until then people sign up and write wishlists.';

  @override
  String get santaEnable => 'Start Secret Santa';

  @override
  String santaDrawnAt(String when) {
    return 'Draw held: $when';
  }

  @override
  String get santaDrawnPlain => 'Draw held';

  @override
  String santaDrawAt(String when) {
    return 'Draw: $when';
  }

  @override
  String santaBudget(String budget) {
    return 'Budget: $budget';
  }

  @override
  String santaExchange(String date) {
    return 'Gift exchange: $date';
  }

  @override
  String santaParticipants(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people signed up',
      one: '$count person signed up',
      zero: 'Nobody has signed up yet',
    );
    return '$_temp0';
  }

  @override
  String get santaTooFew =>
      'Fewer than three people had signed up by the draw date. Move the date once more people join.';

  @override
  String get santaWishlistLabel => 'My wishlist: what I would like to get';

  @override
  String get santaJoin => 'Count me in';

  @override
  String get santaSaveWishlist => 'Save wishlist';

  @override
  String get santaLeave => 'Count me out';

  @override
  String santaYouGiveTo(String name) {
    return 'You give to: $name';
  }

  @override
  String santaTheirWishlist(String wishlist) {
    return 'Wishlist: $wishlist';
  }

  @override
  String santaHintsSent(int count) {
    return 'Your hints ($count of 3)';
  }

  @override
  String santaHintLabel(String name) {
    return 'Anonymous hint for $name';
  }

  @override
  String get santaSendHint => 'Send hint';

  @override
  String get santaHintsReceived => 'Hints from your Santa';

  @override
  String santaRevealed(String name) {
    return 'Your Santa was: $name';
  }

  @override
  String get santaWaitDraw =>
      'After the draw you will see here who you give to.';

  @override
  String get santaNotIn => 'You are not part of this draw.';

  @override
  String get santaDrawNow => 'Draw names now';

  @override
  String get santaDrawTitle => 'Draw names now?';

  @override
  String get santaDrawBody => 'After the draw nobody can sign up or leave.';

  @override
  String get santaDisable => 'Turn Secret Santa off';

  @override
  String get santaDisableTitle => 'Turn Secret Santa off?';

  @override
  String get santaDisableBody => 'Sign-ups and wishlists will be erased.';

  @override
  String get santaSettings => 'Settings';

  @override
  String get santaPickDrawDate => 'Draw date';

  @override
  String get santaPickExchange => 'Exchange date';

  @override
  String get santaBudgetLabel => 'Budget (e.g. up to 20 €)';

  @override
  String get santaSave => 'Save';

  @override
  String get santaWho => 'Who signed up';

  @override
  String get santaFailTooFew => 'A draw needs at least 3 people.';

  @override
  String get santaFailDrawn => 'The names have already been drawn.';

  @override
  String get notificationSantaDrawn =>
      'Secret Santa: names are drawn — see who you give to';

  @override
  String get notificationSantaHint => 'Your Secret Santa sent a hint';

  @override
  String get notificationSantaTooFew =>
      'Secret Santa: too few people for the draw';

  @override
  String get notificationSantaCancelled =>
      'Secret Santa is cancelled: too few people are left in the circle';

  @override
  String get santaCreateSwitch => 'Secret Santa in the group';

  @override
  String get santaCreateHint => 'You can also turn it on later under Group.';

  @override
  String get nudgeAction => 'Nudge those who have not done it';

  @override
  String get nudgeUsed => 'You already nudged today — again tomorrow';

  @override
  String nudgeSent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nudged $count players',
      one: 'Nudged $count player',
      zero: 'Everyone has done it',
    );
    return '$_temp0';
  }

  @override
  String get notificationNudge =>
      'Someone nudged you: today\'s task is still waiting';

  @override
  String get prizesTitle => 'Prizes';

  @override
  String get prizesSurprise =>
      'The prizes are a surprise: the organizer reveals them in the final 🎁';

  @override
  String prizesPlace(int place, String prize) {
    return 'Place $place: $prize';
  }

  @override
  String prizesFastest(String prize) {
    return 'Fastest: $prize';
  }

  @override
  String prizesPopular(String prize) {
    return 'Most popular photo: $prize';
  }

  @override
  String prizesSympathy(String prize) {
    return 'Audience award: $prize';
  }

  @override
  String get prizesEdit => 'Prizes';

  @override
  String get prizesEditTitle => 'Game prizes';

  @override
  String prizesPlaceLabel(int place) {
    return 'Prize for place $place';
  }

  @override
  String get prizesFastestLabel => 'Award \"Fastest\"';

  @override
  String get prizesPopularLabel => 'Award \"Most popular photo\"';

  @override
  String get prizesSympathyLabel => 'Audience award';

  @override
  String get prizesShowNow => 'Show the prizes now';

  @override
  String get prizesShowNowHint =>
      'Off: players see the prizes only in the final.';

  @override
  String get prizesNote =>
      'The game only shows prizes: it neither takes nor pays money.';

  @override
  String get prizesSaved => 'Prizes saved';

  @override
  String get meetingWaiting =>
      'Waiting for the meeting: the organizer will start the people wheel';

  @override
  String get meetingStartHint =>
      'Meeting mode: start the wheel; it picks who opens today\'s task';

  @override
  String get meetingStart => 'Start the people wheel';

  @override
  String get meetingPicking => 'The wheel is picking a player…';

  @override
  String meetingPicked(String name) {
    return '$name picks today';
  }

  @override
  String get modeMeeting => 'Meeting';

  @override
  String get screenTitle => 'Big screen';

  @override
  String get screenHint =>
      'A view-only link: open it on a TV or projector, no sign-in needed.';

  @override
  String get screenCreate => 'Get a link for the screen';

  @override
  String get screenNew => 'New link (the old one stops working)';

  @override
  String get screenOff => 'Turn the link off';

  @override
  String get screenLeaders => 'Leaders';

  @override
  String get screenGone =>
      'The organizer made a new big screen — open the new link from the Panel.';

  @override
  String screenNextDay(String when) {
    return 'Next day: $when';
  }

  @override
  String get screenDone => 'have done today\'s task';

  @override
  String get feedFilterPopular => 'Most liked';

  @override
  String eventNewLeader(String name) {
    return '$name takes first place!';
  }

  @override
  String get notifTelegramConnect => 'Remind me in Telegram';

  @override
  String get notifTelegramHint =>
      'The bot opens — press Start, and personal reminders (your turn, the evening reminder, a nudge) will go there.';

  @override
  String get notifTelegramOn => 'Personal reminders go to Telegram';

  @override
  String get notifTelegramOff => 'Turn off';

  @override
  String get notifQuietHours =>
      'Quiet hours 22:00–08:00 group time: nothing is sent outside the app.';

  @override
  String get finalTitle => 'Game results';

  @override
  String get finalTop => 'Winners';

  @override
  String get finalNoWinners => 'Nobody scored this time.';

  @override
  String finalPoints(int points) {
    return '$points pts';
  }

  @override
  String get finalAwards => 'Awards';

  @override
  String finalFastest(int count) {
    return 'Fastest: first place $count times';
  }

  @override
  String finalPopular(int likes, int day) {
    return 'Most popular photo: $likes likes, day $day';
  }

  @override
  String finalSympathy(int fans) {
    return 'Audience award: $fans fans';
  }

  @override
  String get finalNoAwards => 'No awards this time.';

  @override
  String finalPrize(String prize) {
    return 'Prize: $prize';
  }

  @override
  String get finalCollage => 'Collage';

  @override
  String get finalShare => 'Share the collage';

  @override
  String get finalOpen => 'Game results';

  @override
  String get reportTitle => 'HR report';

  @override
  String get reportPrivacy =>
      'Group numbers only — no names and nothing about who did not do what.';

  @override
  String get reportEngagement => 'Engagement';

  @override
  String reportEngagementLine(int played, int active, int joined) {
    return 'Did at least one task: $played of $active ($joined joined)';
  }

  @override
  String get reportDays => 'Activity by day';

  @override
  String get reportTasks => 'Task rating';

  @override
  String get reportPopular => 'Most popular';

  @override
  String get reportSkipped => 'Most often skipped';

  @override
  String reportTaskLine(int done, int total, int likes) {
    return '$done of $total · ♥ $likes';
  }

  @override
  String get reportPdf => 'Download PDF';

  @override
  String reportPdfDuration(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '$days day',
    );
    return 'Game length: $_temp0';
  }

  @override
  String reportPdfDate(String date) {
    return 'Generated $date';
  }

  @override
  String reportPdfTaskLine(int done, int total, int likes) {
    return '$done of $total · likes: $likes';
  }

  @override
  String reportPdfDayLikes(int count) {
    return 'likes: $count';
  }

  @override
  String get reportCsv => 'Download CSV';

  @override
  String get reportOpen => 'HR report';

  @override
  String get groupLanguage => 'Group language';

  @override
  String get groupLanguageHint => 'Pushes, the bot and the invite page use it.';

  @override
  String get languageUkrainian => 'Українська';

  @override
  String get languageEnglish => 'English';

  @override
  String get appLanguage => 'Language';

  @override
  String get taskNotDone => 'Not done yet';

  @override
  String get profileAppearanceTitle => 'Appearance';

  @override
  String get themeTitle => 'Theme';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeSystem => 'Auto';

  @override
  String get exportMyData => 'Download my data (ZIP)';

  @override
  String get exportMyDataFailed =>
      'Could not build the archive. An organizer who does not play has no photos here.';

  @override
  String get personalLinkUsed =>
      'This personal link has already been used. Ask the organizer for a new one.';

  @override
  String get personalLinksTitle => 'Personal links';

  @override
  String get personalLinksHint =>
      'Write the names, one per line. Each gets a link of their own: open it and you are in the game under that name.';

  @override
  String get personalLinksNames => 'Player names';

  @override
  String get personalLinksCreate => 'Make the links';

  @override
  String get personalLinksCopyAll => 'Copy all';

  @override
  String get personalLinksOnce =>
      'The links are shown only now and work once — copy them.';

  @override
  String get personalLinksMade => 'Links made';

  @override
  String get personalLinkJoined => 'joined';

  @override
  String get personalLinkWaiting => 'not opened yet';

  @override
  String get avatarOwnPhoto => 'My own photo';

  @override
  String get avatarTakeDown => 'Take the photo down';

  @override
  String avatarTakeDownTitle(String name) {
    return 'Take down $name\'s photo?';
  }

  @override
  String get avatarTakeDownBody =>
      'Initials will show instead. The player can choose another avatar.';

  @override
  String photoOf(String name) {
    return 'Photo: $name';
  }

  @override
  String get groupDeletionCancel => 'Cancel deletion';

  @override
  String get groupDeletionFailed => 'That did not work — try again';

  @override
  String get accountDeleteButton => 'Delete account';

  @override
  String get accountDeleteTitle => 'Delete your account?';

  @override
  String get accountDeleteBody =>
      'Your account and all your groups will be deleted at once and for good. Members will lose access.';

  @override
  String get accountDeleteGroups => 'These groups will disappear:';

  @override
  String get accountDeleteNoGroups => 'No groups would disappear.';

  @override
  String get accountDeleteConfirm => 'Delete account';

  @override
  String get accountDeleteFailed => 'Could not delete the account — try again';

  @override
  String get accountDeleteListFailed =>
      'Could not load your groups — try again';

  @override
  String notificationRetention(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'In $days days the group\'s data will be deleted',
      one: 'Tomorrow the group\'s data will be deleted',
    );
    return '$_temp0';
  }

  @override
  String get modeRelay => 'Relay';

  @override
  String get modeComeback => 'Comeback';

  @override
  String get modeVote => 'Vote';

  @override
  String get modeSurprise => 'Surprise door';

  @override
  String get modePairs => 'Pair task';

  @override
  String get modeAutoHint => 'The task opens every day at the set time';

  @override
  String get modeRouletteHint =>
      'A random player spins the wheel; after 3 hours the game spins';

  @override
  String get modeMeetingHint =>
      'At a meeting the wheel picks a player, who opens the day on the big screen';

  @override
  String get modeRelayHint => 'Whoever finished yesterday\'s task first picks';

  @override
  String get modeComebackHint => 'The last in the rating picks';

  @override
  String get modeVoteHint =>
      '3 closed cards (only the category shows); the group votes until 10:00';

  @override
  String get modeSurpriseHint =>
      'Opens at a random moment before 18:00; the first 2 hours give double points';

  @override
  String get modePairsHint =>
      'The game pairs people up and you do the task together';

  @override
  String get voteTitle => 'Vote for the task';

  @override
  String voteHint(String time) {
    return 'Only the category shows. Voting until $time';
  }

  @override
  String voteCard(int number) {
    return 'Card $number';
  }

  @override
  String get voteCustom => 'The organizer\'s own task';

  @override
  String voteTotal(int count) {
    return 'Voted: $count';
  }

  @override
  String get voteMine => 'Your pick';

  @override
  String get voteClose => 'End the vote';

  @override
  String get voteClosedMessage => 'The vote is over';

  @override
  String get surpriseWaiting =>
      'Surprise door: today\'s door opens without warning. The first 2 hours give double points!';

  @override
  String surpriseDouble(String time) {
    return 'Double points until $time';
  }

  @override
  String pairWith(String names) {
    return 'Your partner: $names';
  }

  @override
  String get relayMine => 'You were first yesterday — pick today\'s task!';

  @override
  String get comebackMine => 'Your comeback: you pick today!';

  @override
  String jokersTitle(int count) {
    return 'Jokers: $count';
  }

  @override
  String jokersNext(int days) {
    return '$days more days in a row for a new joker';
  }

  @override
  String get jokerSkip => 'Skip the day';

  @override
  String get jokerDouble => 'Double the day';

  @override
  String get jokerGift => 'Give away';

  @override
  String get jokerGiftTitle => 'Who gets your joker?';

  @override
  String get jokerSkipped => 'Today is skipped with a joker and counts as done';

  @override
  String get jokerDoubled => 'Today is doubled with a joker';

  @override
  String get jokerNone => 'No jokers';

  @override
  String get jokerUsedToday => 'A joker is already used today';

  @override
  String get jokerAlreadyDone => 'The photo is sent: no skip needed';

  @override
  String get pointsKindDouble => 'Double';

  @override
  String get pointsKindSkip => 'Joker skip';

  @override
  String get groupViewerNames => 'Show who viewed';

  @override
  String get groupViewerNamesHint =>
      'The author sees the names of those who opened the photo; off — only the count. The organizer never sees the lists';

  @override
  String get accountTitle => 'Sign in from a new device';

  @override
  String get accountHint =>
      'Link Google or Apple and sign in from another phone or computer without the PIN.';

  @override
  String get accountLinkGoogle => 'Link Google';

  @override
  String get accountLinkApple => 'Link Apple';

  @override
  String get accountLinkedGoogle =>
      'Google linked: sign in from a new device without the PIN';

  @override
  String get accountLinkedApple =>
      'Apple linked: sign in from a new device without the PIN';

  @override
  String get accountUnlink => 'Unlink';

  @override
  String get accountTaken =>
      'This account is already linked to another player of the game';

  @override
  String get accountUnlinked =>
      'This account is not linked to the game. Sign in with the PIN and link it on the Me tab';

  @override
  String get accountOrSignIn => 'or, if you linked an account:';

  @override
  String reportDayLikes(int count) {
    return '❤ $count';
  }

  @override
  String reportAverageDay(String share) {
    return 'On an average day $share did the task';
  }

  @override
  String get reportDepartments => 'Departments';

  @override
  String reportDepartmentLine(
    String name,
    String played,
    String average,
    int count,
  ) {
    return '$name: took part $played, average day $average ($count people)';
  }

  @override
  String reportDepartmentsHidden(int count) {
    return '$count more departments have fewer than 5 people and are left out so no one is singled out';
  }

  @override
  String reportPrevious(String name) {
    return 'Compared with “$name”';
  }

  @override
  String reportPreviousPlayed(String now, String before) {
    return 'Took part: $now now, $before then';
  }

  @override
  String reportPreviousAverage(String now, String before) {
    return 'Average day: $now now, $before then';
  }

  @override
  String reportPreviousPhotos(int photos, int days) {
    return 'Then: $photos photos in $days days';
  }

  @override
  String get packLabel => 'Task pack';

  @override
  String get packBase => 'No pack';

  @override
  String get packNewYear => 'New Year and Christmas';

  @override
  String get packWinter => 'Winter';

  @override
  String get packSpring => 'Spring';

  @override
  String get packSummer => 'Summer';

  @override
  String get packTeambuilding => 'Teambuilding';

  @override
  String get packBirthday => 'Team birthday';

  @override
  String get packHint =>
      'The pack\'s tasks come first; the chosen themes fill the remaining days';

  @override
  String get photoCameraOnly => 'This game takes camera photos only';

  @override
  String get photoCameraOnlyWeb =>
      'The organizer asks for camera photos. The rule works only in the app; a gallery photo from the website will reach them marked.';

  @override
  String get photoOffRule => 'Not from the camera in a camera-only game';

  @override
  String get groupCameraOnly => 'Camera photos only';

  @override
  String get groupCameraOnlyHint =>
      'The iOS and Android apps offer no gallery; gallery or earlier photos reach you marked. The website cannot limit the choice';

  @override
  String get finalVideoTitle => 'Final video';

  @override
  String get finalVideoHint =>
      '30–60 seconds: the most liked photo of each day, the top three and the logo. Photos their authors took out of the final stay out.';

  @override
  String get finalVideoMake => 'Make the video';

  @override
  String get finalVideoRemake => 'Make it again';

  @override
  String get finalVideoRendering => 'Making the video, up to a minute…';

  @override
  String finalVideoReady(int seconds, int photos) {
    return 'Ready: $seconds s, photos from $photos days';
  }

  @override
  String get finalVideoDownload => 'Download the video';

  @override
  String get finalVideoBusy =>
      'The server is making another video; try again in a minute';

  @override
  String get photoHideFromFinal => 'Keep out of the final';

  @override
  String get loadFailedTitle => 'Couldn\'t load';

  @override
  String get loadFailedBody =>
      'Check your internet and try again. Your photos and points are safe on the server.';

  @override
  String get loadFailedRetry => 'Try again';

  @override
  String get feedEmptyBody =>
      'Other players\' photos open once you send yours, and for everyone at 9:00 two days after the task\'s day.';

  @override
  String get feedEmptyAction => 'Go to today\'s task';

  @override
  String get feedFilteredEmpty => 'Nothing for this filter';

  @override
  String get feedClearFilter => 'Clear filter';

  @override
  String get ratingEmptyBody =>
      'Points appear after the first day: for the photo, speed, likes and the shared goal.';

  @override
  String get ratingEmptyAction => 'How points work';

  @override
  String get notificationsEmptyBody =>
      'Reminders, likes and comments on your photos will show up here.';

  @override
  String get daysNoGameOwnerBody =>
      'Pick the start date, length and mode, and the calendar fills with tasks.';

  @override
  String get daysNoGamePlayerBody =>
      'Your organizer is still preparing the game. We\'ll let you know when the first day opens.';

  @override
  String get daysSetupAction => 'Set up the game';

  @override
  String get helpPlayerTitle => 'How to play';

  @override
  String get helpOrganizerTitle => 'How to run the game';

  @override
  String get helpOpenPlayer => 'How to play';

  @override
  String get helpOpenOrganizer => 'How to run the game';

  @override
  String get helpDailyTitle => 'Every day';

  @override
  String get helpDailyBody =>
      'One task opens each day. Take a photo and send it on the Calendar tab.';

  @override
  String get helpPointsTitle => 'Points';

  @override
  String get helpPointsBody =>
      'A photo of the day earns 10 points. The first three get another +5, +3 and +2. Each day late costs −2, but at least 4 points stay. Likes add up to +5. If 80% of the group did the task, everyone who did it gets +3.';

  @override
  String get helpRevealTitle => 'When photos show';

  @override
  String get helpRevealBody =>
      'Other players\' photos stay blurred until you send yours for that day. For everyone they open at 9:00 two days after the task\'s day.';

  @override
  String get helpJokersTitle => 'Jokers';

  @override
  String get helpJokersBody =>
      '3 days in a row done on time earn you a joker. Use it to get the photo\'s 10 base points again (+10), skip a day without losing points, or give it to another player.';

  @override
  String get helpModesTitle => 'Game modes';

  @override
  String get helpModesBody =>
      'The organizer picks how the task opens: daily at a set time, by roulette, at a meeting, as a relay, by vote, as a surprise or in pairs. What to do today is written on the day\'s card.';

  @override
  String get helpSantaTitle => 'Secret Santa';

  @override
  String get helpSantaBody =>
      'If the organizer switched Santa on, join with a wishlist. After the draw you\'ll see who you give to and can send up to three anonymous hints. Who gave to you is revealed on the exchange day.';

  @override
  String get helpOrgStartTitle => 'Getting started';

  @override
  String get helpOrgStartBody =>
      'Create a group and set up the game: start date, length, mode and task categories. Share the invite — players join without signing up.';

  @override
  String get helpOrgDuringTitle => 'During the game';

  @override
  String get helpOrgDuringBody =>
      'Follow the day\'s progress and nudge those who haven\'t done it yet, anonymously. Review complaints about photos. Prizes and Secret Santa are on the Group tab.';

  @override
  String get helpOrgFinalTitle => 'Final and report';

  @override
  String get helpOrgFinalBody =>
      'After the last day everyone sees the final: top three, nominations, prizes and a collage. You can make a video and download the HR report — group numbers only, no names.';

  @override
  String get repeatGameAction => 'New game with this team';

  @override
  String get repeatGameHint =>
      'The same settings, mode and task pack. Photos and points don\'t carry over: players join in one tap themselves.';

  @override
  String get repeatGameName => 'Game name';

  @override
  String repeatGameStart(String date) {
    return 'Starts: $date';
  }

  @override
  String get repeatGameCreate => 'Create game';

  @override
  String nextGameTitle(String name) {
    return 'New game: «$name»';
  }

  @override
  String get nextGameBody => 'The organizer started a new game with your team.';

  @override
  String get nextGameJoin => 'Join';

  @override
  String get nextGameConfirmBody =>
      'Only your name and avatar go to the new game. Photos and points stay in this one. By joining you agree to the terms and the privacy policy.';

  @override
  String get nextGameNameTaken =>
      'Someone in the new game already has your name. Join with the invite link.';

  @override
  String get notificationNewGame =>
      'The organizer started a new game with your team';

  @override
  String get welcomeMember => 'I\'m already playing';

  @override
  String get memberSignInTitle => 'Sign in as a player';

  @override
  String get memberSignInBody =>
      'Sign in with the Google or Apple account you linked in the game: we\'ll show your groups.';

  @override
  String get memberPickGroup => 'Choose a group';

  @override
  String memberAsName(String name) {
    return 'You are $name there';
  }

  @override
  String get memberNoGroups =>
      'This account is not linked in any group. Ask the organizer for an invite link.';

  @override
  String get memberBack => 'Back to the start';

  @override
  String get sessionEnded =>
      'Your session has ended — sign in again: with the invite link and your PIN, or with “I\'m already playing”.';

  @override
  String photoViewedBy(int count) {
    return 'Viewed by $count';
  }

  @override
  String get photoMore => 'More actions';

  @override
  String get organizerBack => 'Back';

  @override
  String get organizerSignOut => 'Sign out';

  @override
  String get toMyGroups => 'To my groups';

  @override
  String get signOutAndJoin => 'Sign out and join as a player';

  @override
  String get feedFilters => 'Filters';

  @override
  String get feedOpenPhoto => 'Open the photo';

  @override
  String get webhookTitle => 'Game news in Slack or Teams';

  @override
  String get webhookSubtitle =>
      'A new task, revealed photos and a new game — in your team\'s channel';

  @override
  String get webhookHowSlack =>
      'In Slack: Apps → Incoming Webhooks → Add to Slack → pick a channel and copy the Webhook URL.';

  @override
  String get webhookHowTeams =>
      'In Teams: channel → ⋯ → Workflows → “Post to a channel when a webhook request is received” → copy the link.';

  @override
  String get webhookUrlLabel => 'Webhook link';

  @override
  String get webhookSave => 'Connect';

  @override
  String get webhookTest => 'Send a test';

  @override
  String get webhookTestSent => 'Test sent — look in the channel';

  @override
  String get webhookTestFailed => 'Could not send. Check the link';

  @override
  String get webhookChange => 'Change';

  @override
  String get webhookRemove => 'Turn off';

  @override
  String get webhookRemoveTitle => 'Turn off news in the channel?';

  @override
  String get webhookRemoveBody =>
      'Game news will stop going to the Slack or Teams channel. You can connect it again any time.';

  @override
  String get webhookErrInvalid =>
      'This is not a Slack or Teams incoming-webhook link';

  @override
  String get webhookErrWrongKind =>
      'This link belongs to the other service — choose it above';

  @override
  String get webhookLostTitle => 'News in Slack/Teams turned off';

  @override
  String get webhookLostBody =>
      'Several tries to send game news to the channel failed, so we turned it off. Check the webhook link and connect again.';

  @override
  String get webhookLostAction => 'Set up again';

  @override
  String get commentReport => 'Report';

  @override
  String get reportFailed => 'Could not send — try again';

  @override
  String get commentReasonInappropriate => 'Offensive or inappropriate';

  @override
  String get blockMember => 'Block the author';

  @override
  String blockTitle(String name) {
    return 'Block $name?';
  }

  @override
  String get blockBody =>
      'You will no longer see this member\'s photos and comments. The organizer is told; the member is not. You can unblock in the \"Me\" tab.';

  @override
  String get blockConfirm => 'Block';

  @override
  String blockDone(String name) {
    return '$name is blocked';
  }

  @override
  String get blockFailed => 'Could not block — try again';

  @override
  String get blockedTitle => 'Blocked members';

  @override
  String get blockedEmpty => 'You have not blocked anyone';

  @override
  String get unblock => 'Unblock';

  @override
  String get complaintsPhotos => 'Photos';

  @override
  String get complaintsComments => 'Comments';

  @override
  String get complaintsMembers => 'Blocked members';

  @override
  String complaintsReportedBy(String names) {
    return 'Reported by: $names';
  }

  @override
  String complaintsBlockedBy(String names) {
    return 'Blocked by: $names';
  }
}
