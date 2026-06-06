import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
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

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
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
    Locale('pt'),
  ];

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// No description provided for @commonContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get commonContinue;

  /// No description provided for @commonBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get commonBack;

  /// No description provided for @commonNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get commonNext;

  /// No description provided for @commonFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get commonFinish;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navLevels.
  ///
  /// In en, this message translates to:
  /// **'Levels'**
  String get navLevels;

  /// No description provided for @accountSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get accountSignOut;

  /// No description provided for @accountDeleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get accountDeleteAccount;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete account?'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountBody.
  ///
  /// In en, this message translates to:
  /// **'This permanently erases your account and all your learning progress. This cannot be undone.\n\nIf you have an active Google Play subscription, cancel it separately in Google Play — deleting your account is not a refund and does not stop future charges.'**
  String get deleteAccountBody;

  /// No description provided for @deleteAccountFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete your account. Please try again.'**
  String get deleteAccountFailed;

  /// No description provided for @dashboardLoadError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your dashboard. Check your connection and try again.'**
  String get dashboardLoadError;

  /// No description provided for @dashboardStreakAlive.
  ///
  /// In en, this message translates to:
  /// **'Keep the streak alive'**
  String get dashboardStreakAlive;

  /// No description provided for @dashboardStreakBuild.
  ///
  /// In en, this message translates to:
  /// **'Build your streak today'**
  String get dashboardStreakBuild;

  /// No description provided for @dashboardReviewsReady.
  ///
  /// In en, this message translates to:
  /// **'REVIEWS READY'**
  String get dashboardReviewsReady;

  /// No description provided for @dashboardAllCaughtUp.
  ///
  /// In en, this message translates to:
  /// **'ALL CAUGHT UP'**
  String get dashboardAllCaughtUp;

  /// No description provided for @dashboardItemsDueNow.
  ///
  /// In en, this message translates to:
  /// **'items due now'**
  String get dashboardItemsDueNow;

  /// No description provided for @dashboardNoReviewsDue.
  ///
  /// In en, this message translates to:
  /// **'No reviews due — check back soon.'**
  String get dashboardNoReviewsDue;

  /// No description provided for @dashboardStartSession.
  ///
  /// In en, this message translates to:
  /// **'Start session'**
  String get dashboardStartSession;

  /// No description provided for @dashboardLessonsUnlocked.
  ///
  /// In en, this message translates to:
  /// **'lessons unlocked'**
  String get dashboardLessonsUnlocked;

  /// No description provided for @dashboardToLevel.
  ///
  /// In en, this message translates to:
  /// **'To Level {level}'**
  String dashboardToLevel(int level);

  /// No description provided for @dashboardGuruEveryItem.
  ///
  /// In en, this message translates to:
  /// **'Guru every item'**
  String get dashboardGuruEveryItem;

  /// No description provided for @dashboardYourCollection.
  ///
  /// In en, this message translates to:
  /// **'YOUR COLLECTION'**
  String get dashboardYourCollection;

  /// No description provided for @dashboardItemsCount.
  ///
  /// In en, this message translates to:
  /// **'{total} items'**
  String dashboardItemsCount(int total);

  /// No description provided for @dashboardCompleteLessonToStart.
  ///
  /// In en, this message translates to:
  /// **'Complete a lesson to start your collection.'**
  String get dashboardCompleteLessonToStart;

  /// No description provided for @dashboardThisWeek.
  ///
  /// In en, this message translates to:
  /// **'THIS WEEK'**
  String get dashboardThisWeek;

  /// No description provided for @dashboardWeekReviews.
  ///
  /// In en, this message translates to:
  /// **'{count} reviews'**
  String dashboardWeekReviews(int count);

  /// No description provided for @dashboardUnlockLevel.
  ///
  /// In en, this message translates to:
  /// **'Unlock Level {level} and beyond'**
  String dashboardUnlockLevel(int level);

  /// No description provided for @dashboardFreeLevels.
  ///
  /// In en, this message translates to:
  /// **'Levels 1–{maxFree} are free. Subscribe to continue.'**
  String dashboardFreeLevels(int maxFree);

  /// No description provided for @lessonsTitle.
  ///
  /// In en, this message translates to:
  /// **'Lessons'**
  String get lessonsTitle;

  /// No description provided for @lessonsNoneAvailable.
  ///
  /// In en, this message translates to:
  /// **'No lessons available right now.'**
  String get lessonsNoneAvailable;

  /// No description provided for @lessonsNewKanji.
  ///
  /// In en, this message translates to:
  /// **'NEW KANJI'**
  String get lessonsNewKanji;

  /// No description provided for @lessonsNewVocabulary.
  ///
  /// In en, this message translates to:
  /// **'NEW VOCABULARY'**
  String get lessonsNewVocabulary;

  /// No description provided for @lessonsSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save your lessons. Check your connection and tap Finish again.'**
  String get lessonsSaveFailed;

  /// No description provided for @lessonsSaved.
  ///
  /// In en, this message translates to:
  /// **'Lessons added! They\'ll appear in reviews soon.'**
  String get lessonsSaved;

  /// No description provided for @lessonsDetailMeaning.
  ///
  /// In en, this message translates to:
  /// **'MEANING'**
  String get lessonsDetailMeaning;

  /// No description provided for @lessonsDetailReading.
  ///
  /// In en, this message translates to:
  /// **'READING'**
  String get lessonsDetailReading;

  /// No description provided for @lessonsQuizMeaningAndReading.
  ///
  /// In en, this message translates to:
  /// **'You\'ll be quizzed on meaning and reading.'**
  String get lessonsQuizMeaningAndReading;

  /// No description provided for @lessonsQuizMeaning.
  ///
  /// In en, this message translates to:
  /// **'You\'ll be quizzed on meaning.'**
  String get lessonsQuizMeaning;

  /// No description provided for @reviewsLeft.
  ///
  /// In en, this message translates to:
  /// **'{count} left'**
  String reviewsLeft(int count);

  /// No description provided for @reviewsTaskMeaning.
  ///
  /// In en, this message translates to:
  /// **'Meaning'**
  String get reviewsTaskMeaning;

  /// No description provided for @reviewsTaskReading.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get reviewsTaskReading;

  /// No description provided for @reviewsAnswerLabel.
  ///
  /// In en, this message translates to:
  /// **'ANSWER'**
  String get reviewsAnswerLabel;

  /// No description provided for @reviewsHintReturnsLater.
  ///
  /// In en, this message translates to:
  /// **'Item returns later this session · ↵ to continue'**
  String get reviewsHintReturnsLater;

  /// No description provided for @reviewsHintCorrect.
  ///
  /// In en, this message translates to:
  /// **'Correct · ↵ to continue'**
  String get reviewsHintCorrect;

  /// No description provided for @reviewsHintCheck.
  ///
  /// In en, this message translates to:
  /// **'Press ↵ to check'**
  String get reviewsHintCheck;

  /// No description provided for @reviewsFieldHintReading.
  ///
  /// In en, this message translates to:
  /// **'reading — kana or rōmaji'**
  String get reviewsFieldHintReading;

  /// No description provided for @reviewsFieldHintMeaning.
  ///
  /// In en, this message translates to:
  /// **'meaning in English'**
  String get reviewsFieldHintMeaning;

  /// No description provided for @reviewsGradingLabel.
  ///
  /// In en, this message translates to:
  /// **'Tanuki is grading your response…'**
  String get reviewsGradingLabel;

  /// No description provided for @reviewsSummaryComplete.
  ///
  /// In en, this message translates to:
  /// **'Session complete'**
  String get reviewsSummaryComplete;

  /// No description provided for @reviewsSummaryStats.
  ///
  /// In en, this message translates to:
  /// **'{count} items · {pct}% accuracy'**
  String reviewsSummaryStats(int count, int pct);

  /// No description provided for @reviewsBackToHome.
  ///
  /// In en, this message translates to:
  /// **'Back to home'**
  String get reviewsBackToHome;

  /// No description provided for @levelsTitle.
  ///
  /// In en, this message translates to:
  /// **'Levels'**
  String get levelsTitle;

  /// No description provided for @levelsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your levels. Check your connection and try again.'**
  String get levelsLoadError;

  /// No description provided for @levelsLevel.
  ///
  /// In en, this message translates to:
  /// **'Level {level}'**
  String levelsLevel(int level);

  /// No description provided for @levelsTagCurrent.
  ///
  /// In en, this message translates to:
  /// **'CURRENT'**
  String get levelsTagCurrent;

  /// No description provided for @levelsGuruProgress.
  ///
  /// In en, this message translates to:
  /// **'{gurued} of {total} items at Guru'**
  String levelsGuruProgress(int gurued, int total);

  /// No description provided for @levelsSectionKanji.
  ///
  /// In en, this message translates to:
  /// **'KANJI'**
  String get levelsSectionKanji;

  /// No description provided for @levelsSectionVocabulary.
  ///
  /// In en, this message translates to:
  /// **'VOCABULARY'**
  String get levelsSectionVocabulary;

  /// No description provided for @levelsHideLocked.
  ///
  /// In en, this message translates to:
  /// **'Hide locked'**
  String get levelsHideLocked;

  /// No description provided for @levelsLockedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} locked'**
  String levelsLockedCount(int count);

  /// No description provided for @levelsProSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tanuki Pro · unlock every level of kanji & vocab'**
  String get levelsProSubtitle;

  /// No description provided for @levelsCompletedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Completed · all {count} kanji at Guru'**
  String levelsCompletedSubtitle(int count);

  /// No description provided for @levelsUnlockSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Guru all Level {level} kanji to unlock'**
  String levelsUnlockSubtitle(int level);

  /// No description provided for @levelsCompletePrevious.
  ///
  /// In en, this message translates to:
  /// **'Complete the previous level'**
  String get levelsCompletePrevious;

  /// No description provided for @levelsAndMore.
  ///
  /// In en, this message translates to:
  /// **'I hear some rustling...'**
  String get levelsAndMore;

  /// No description provided for @levelsAndMoreSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tanuki Pro · more kanji and vocabulary are being scavenged! Keep tuned!'**
  String get levelsAndMoreSubtitle;

  /// No description provided for @levelsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No levels yet'**
  String get levelsEmptyTitle;

  /// No description provided for @levelsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'The kanji and vocabulary catalogue is on its way. Check back soon to start learning.'**
  String get levelsEmptyBody;

  /// No description provided for @paywallTitle.
  ///
  /// In en, this message translates to:
  /// **'Go Premium'**
  String get paywallTitle;

  /// No description provided for @paywallLoadError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load subscription details. Check your connection and try again.'**
  String get paywallLoadError;

  /// No description provided for @paywallHeadline.
  ///
  /// In en, this message translates to:
  /// **'Learn the whole language'**
  String get paywallHeadline;

  /// No description provided for @paywallBody.
  ///
  /// In en, this message translates to:
  /// **'Levels 1–3 are free. Subscribe to unlock every level, with LLM-graded meanings that accept your own words.'**
  String get paywallBody;

  /// No description provided for @paywallPricesError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load plan prices. Check your connection and try again.'**
  String get paywallPricesError;

  /// No description provided for @paywallPlanMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get paywallPlanMonthly;

  /// No description provided for @paywallPlanYearly.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get paywallPlanYearly;

  /// No description provided for @paywallPerMonth.
  ///
  /// In en, this message translates to:
  /// **'{price} / month'**
  String paywallPerMonth(String price);

  /// No description provided for @paywallPerYear.
  ///
  /// In en, this message translates to:
  /// **'{price} / year'**
  String paywallPerYear(String price);

  /// No description provided for @paywallBestValue.
  ///
  /// In en, this message translates to:
  /// **'Best value'**
  String get paywallBestValue;

  /// No description provided for @paywallRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore purchases'**
  String get paywallRestore;

  /// No description provided for @paywallPurchaseFailed.
  ///
  /// In en, this message translates to:
  /// **'Purchase failed: {error}'**
  String paywallPurchaseFailed(String error);

  /// No description provided for @paywallActive.
  ///
  /// In en, this message translates to:
  /// **'Subscription active — all levels unlocked!'**
  String get paywallActive;

  /// No description provided for @paywallSubscribedTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'re subscribed'**
  String get paywallSubscribedTitle;

  /// No description provided for @paywallPlanLine.
  ///
  /// In en, this message translates to:
  /// **'Plan: {plan} · all levels unlocked'**
  String paywallPlanLine(String plan);

  /// No description provided for @signInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to learn kanji & vocabulary and keep your progress in sync across devices.'**
  String get signInSubtitle;

  /// No description provided for @signInContinueGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get signInContinueGoogle;

  /// No description provided for @signInTerms.
  ///
  /// In en, this message translates to:
  /// **'By continuing you agree to our Terms & Privacy Policy.'**
  String get signInTerms;

  /// No description provided for @signInFailed.
  ///
  /// In en, this message translates to:
  /// **'Sign-in failed: {error}'**
  String signInFailed(String error);

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @profileAccountSection.
  ///
  /// In en, this message translates to:
  /// **'ACCOUNT'**
  String get profileAccountSection;

  /// No description provided for @profileTanukiPro.
  ///
  /// In en, this message translates to:
  /// **'Tanuki Pro'**
  String get profileTanukiPro;

  /// No description provided for @profileTanukiProSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Unlock every level'**
  String get profileTanukiProSubtitle;

  /// No description provided for @profileReviewSettingsSection.
  ///
  /// In en, this message translates to:
  /// **'REVIEW SETTINGS'**
  String get profileReviewSettingsSection;

  /// No description provided for @profileReviewSpeed.
  ///
  /// In en, this message translates to:
  /// **'Review speed'**
  String get profileReviewSpeed;

  /// No description provided for @profileReviewSpeedValue.
  ///
  /// In en, this message translates to:
  /// **'{percent}% of default intervals'**
  String profileReviewSpeedValue(int percent);

  /// No description provided for @profileReviewSpeedHint.
  ///
  /// In en, this message translates to:
  /// **'Lower reviews items more often; higher spaces them out.'**
  String get profileReviewSpeedHint;

  /// No description provided for @profileLapsePenalty.
  ///
  /// In en, this message translates to:
  /// **'Lapse penalty'**
  String get profileLapsePenalty;

  /// No description provided for @profileLapsePenaltyValue.
  ///
  /// In en, this message translates to:
  /// **'{factor}× stage drop at Guru+'**
  String profileLapsePenaltyValue(int factor);

  /// No description provided for @profileLapsePenaltyHint.
  ///
  /// In en, this message translates to:
  /// **'How far an item falls back when you answer it wrong at Guru or above.'**
  String get profileLapsePenaltyHint;

  /// No description provided for @profileResetDefaults.
  ///
  /// In en, this message translates to:
  /// **'Reset to defaults'**
  String get profileResetDefaults;

  /// No description provided for @profileResetDone.
  ///
  /// In en, this message translates to:
  /// **'Review settings reset to defaults.'**
  String get profileResetDone;

  /// No description provided for @profileLessonSettingsSection.
  ///
  /// In en, this message translates to:
  /// **'LESSON SETTINGS'**
  String get profileLessonSettingsSection;

  /// No description provided for @profileLessonBatchSize.
  ///
  /// In en, this message translates to:
  /// **'New per lesson'**
  String get profileLessonBatchSize;

  /// No description provided for @profileLessonBatchSizeValue.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 subject} other{{count} subjects}}'**
  String profileLessonBatchSizeValue(int count);

  /// No description provided for @profileLessonBatchSizeHint.
  ///
  /// In en, this message translates to:
  /// **'How many new subjects you take on in a single lesson batch.'**
  String get profileLessonBatchSizeHint;

  /// No description provided for @profileLessonResetDone.
  ///
  /// In en, this message translates to:
  /// **'Lesson settings reset to defaults.'**
  String get profileLessonResetDone;

  /// No description provided for @profileNotificationsSection.
  ///
  /// In en, this message translates to:
  /// **'NOTIFICATIONS'**
  String get profileNotificationsSection;

  /// No description provided for @profileNotifications.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get profileNotifications;

  /// No description provided for @profileNotificationsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Get nudged when there\'s something to study'**
  String get profileNotificationsSubtitle;

  /// No description provided for @profileNotifReviews.
  ///
  /// In en, this message translates to:
  /// **'Reviews ready'**
  String get profileNotifReviews;

  /// No description provided for @profileNotifReviewsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'When reviews become due'**
  String get profileNotifReviewsSubtitle;

  /// No description provided for @profileNotifLessons.
  ///
  /// In en, this message translates to:
  /// **'Lessons waiting'**
  String get profileNotifLessons;

  /// No description provided for @profileNotifLessonsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'When new lessons are available'**
  String get profileNotifLessonsSubtitle;

  /// No description provided for @notifReviewsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reviews are ready'**
  String get notifReviewsTitle;

  /// No description provided for @notifReviewsBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 review is waiting for you.} other{{count} reviews are waiting for you.}}'**
  String notifReviewsBody(int count);

  /// No description provided for @notifLessonsTitle.
  ///
  /// In en, this message translates to:
  /// **'New lessons await'**
  String get notifLessonsTitle;

  /// No description provided for @notifLessonsBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 lesson is ready to learn.} other{{count} lessons are ready to learn.}}'**
  String notifLessonsBody(int count);

  /// No description provided for @srsApprentice.
  ///
  /// In en, this message translates to:
  /// **'Apprentice'**
  String get srsApprentice;

  /// No description provided for @srsGuru.
  ///
  /// In en, this message translates to:
  /// **'Guru'**
  String get srsGuru;

  /// No description provided for @srsMaster.
  ///
  /// In en, this message translates to:
  /// **'Master'**
  String get srsMaster;

  /// No description provided for @srsEnlightened.
  ///
  /// In en, this message translates to:
  /// **'Enlightened'**
  String get srsEnlightened;

  /// No description provided for @srsBurned.
  ///
  /// In en, this message translates to:
  /// **'Burned'**
  String get srsBurned;

  /// No description provided for @subjectKanji.
  ///
  /// In en, this message translates to:
  /// **'Kanji'**
  String get subjectKanji;

  /// No description provided for @subjectVocabulary.
  ///
  /// In en, this message translates to:
  /// **'Vocabulary'**
  String get subjectVocabulary;

  /// No description provided for @studyMnemonicLabel.
  ///
  /// In en, this message translates to:
  /// **'MNEMONIC'**
  String get studyMnemonicLabel;

  /// No description provided for @studyMyNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'MY NOTE'**
  String get studyMyNoteLabel;

  /// No description provided for @studyNoteEmpty.
  ///
  /// In en, this message translates to:
  /// **'Tap to add your own note'**
  String get studyNoteEmpty;

  /// No description provided for @studyNoteEditTitle.
  ///
  /// In en, this message translates to:
  /// **'My note'**
  String get studyNoteEditTitle;

  /// No description provided for @studyNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Mnemonics, reminders, anything that helps you remember…'**
  String get studyNoteHint;

  /// No description provided for @studyNoteSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save your note. Check your connection and try again.'**
  String get studyNoteSaveFailed;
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
      <String>['en', 'pt'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
