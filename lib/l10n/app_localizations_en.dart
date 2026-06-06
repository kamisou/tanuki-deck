// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonContinue => 'Continue';

  @override
  String get commonBack => 'Back';

  @override
  String get commonNext => 'Next';

  @override
  String get commonFinish => 'Finish';

  @override
  String get commonSave => 'Save';

  @override
  String get navHome => 'Home';

  @override
  String get navLevels => 'Levels';

  @override
  String get accountSignOut => 'Sign out';

  @override
  String get accountDeleteAccount => 'Delete account';

  @override
  String get deleteAccountTitle => 'Delete account?';

  @override
  String get deleteAccountBody =>
      'This permanently erases your account and all your learning progress. This cannot be undone.\n\nIf you have an active Google Play subscription, cancel it separately in Google Play — deleting your account is not a refund and does not stop future charges.';

  @override
  String get deleteAccountFailed =>
      'Couldn\'t delete your account. Please try again.';

  @override
  String get dashboardLoadError =>
      'Couldn\'t load your dashboard. Check your connection and try again.';

  @override
  String get dashboardStreakAlive => 'Keep the streak alive';

  @override
  String get dashboardStreakBuild => 'Build your streak today';

  @override
  String get dashboardReviewsReady => 'REVIEWS READY';

  @override
  String get dashboardAllCaughtUp => 'ALL CAUGHT UP';

  @override
  String get dashboardItemsDueNow => 'items due now';

  @override
  String get dashboardNoReviewsDue => 'No reviews due — check back soon.';

  @override
  String get dashboardStartSession => 'Start session';

  @override
  String get dashboardLessonsUnlocked => 'lessons unlocked';

  @override
  String dashboardToLevel(int level) {
    return 'To Level $level';
  }

  @override
  String get dashboardGuruEveryItem => 'Guru every item';

  @override
  String get dashboardYourCollection => 'YOUR COLLECTION';

  @override
  String dashboardItemsCount(int total) {
    return '$total items';
  }

  @override
  String get dashboardCompleteLessonToStart =>
      'Complete a lesson to start your collection.';

  @override
  String get dashboardThisWeek => 'THIS WEEK';

  @override
  String dashboardWeekReviews(int count) {
    return '$count reviews';
  }

  @override
  String dashboardUnlockLevel(int level) {
    return 'Unlock Level $level and beyond';
  }

  @override
  String dashboardFreeLevels(int maxFree) {
    return 'Levels 1–$maxFree are free. Subscribe to continue.';
  }

  @override
  String get lessonsTitle => 'Lessons';

  @override
  String get lessonsNoneAvailable => 'No lessons available right now.';

  @override
  String get lessonsNewKanji => 'NEW KANJI';

  @override
  String get lessonsNewVocabulary => 'NEW VOCABULARY';

  @override
  String get lessonsSaveFailed =>
      'Couldn\'t save your lessons. Check your connection and tap Finish again.';

  @override
  String get lessonsSaved => 'Lessons added! They\'ll appear in reviews soon.';

  @override
  String get lessonsDetailMeaning => 'MEANING';

  @override
  String get lessonsDetailReading => 'READING';

  @override
  String get lessonsQuizMeaningAndReading =>
      'You\'ll be quizzed on meaning and reading.';

  @override
  String get lessonsQuizMeaning => 'You\'ll be quizzed on meaning.';

  @override
  String reviewsLeft(int count) {
    return '$count left';
  }

  @override
  String get reviewsTaskMeaning => 'Meaning';

  @override
  String get reviewsTaskReading => 'Reading';

  @override
  String get reviewsAnswerLabel => 'ANSWER';

  @override
  String get reviewsHintReturnsLater =>
      'Item returns later this session · ↵ to continue';

  @override
  String get reviewsHintCorrect => 'Correct · ↵ to continue';

  @override
  String get reviewsHintCheck => 'Press ↵ to check';

  @override
  String get reviewsFieldHintReading => 'reading — kana or rōmaji';

  @override
  String get reviewsFieldHintMeaning => 'meaning in English';

  @override
  String get reviewsGradingLabel => 'Tanuki is grading your response…';

  @override
  String get reviewsSummaryComplete => 'Session complete';

  @override
  String reviewsSummaryStats(int count, int pct) {
    return '$count items · $pct% accuracy';
  }

  @override
  String get reviewsBackToHome => 'Back to home';

  @override
  String get levelsTitle => 'Levels';

  @override
  String get levelsLoadError =>
      'Couldn\'t load your levels. Check your connection and try again.';

  @override
  String levelsLevel(int level) {
    return 'Level $level';
  }

  @override
  String get levelsTagCurrent => 'CURRENT';

  @override
  String levelsGuruProgress(int gurued, int total) {
    return '$gurued of $total items at Guru';
  }

  @override
  String get levelsSectionKanji => 'KANJI';

  @override
  String get levelsSectionVocabulary => 'VOCABULARY';

  @override
  String get levelsHideLocked => 'Hide locked';

  @override
  String levelsLockedCount(int count) {
    return '$count locked';
  }

  @override
  String get levelsProSubtitle =>
      'Tanuki Pro · unlock every level of kanji & vocab';

  @override
  String levelsCompletedSubtitle(int count) {
    return 'Completed · all $count kanji at Guru';
  }

  @override
  String levelsUnlockSubtitle(int level) {
    return 'Guru all Level $level kanji to unlock';
  }

  @override
  String get levelsCompletePrevious => 'Complete the previous level';

  @override
  String get levelsAndMore => 'I hear some rustling...';

  @override
  String get levelsAndMoreSubtitle =>
      'Tanuki Pro · more kanji and vocabulary are being scavenged! Keep tuned!';

  @override
  String get levelsEmptyTitle => 'No levels yet';

  @override
  String get levelsEmptyBody =>
      'The kanji and vocabulary catalogue is on its way. Check back soon to start learning.';

  @override
  String get paywallTitle => 'Go Premium';

  @override
  String get paywallLoadError =>
      'Couldn\'t load subscription details. Check your connection and try again.';

  @override
  String get paywallHeadline => 'Learn the whole language';

  @override
  String get paywallBody =>
      'Levels 1–3 are free. Subscribe to unlock every level, with LLM-graded meanings that accept your own words.';

  @override
  String get paywallPricesError =>
      'Couldn\'t load plan prices. Check your connection and try again.';

  @override
  String get paywallPlanMonthly => 'Monthly';

  @override
  String get paywallPlanYearly => 'Yearly';

  @override
  String paywallPerMonth(String price) {
    return '$price / month';
  }

  @override
  String paywallPerYear(String price) {
    return '$price / year';
  }

  @override
  String get paywallBestValue => 'Best value';

  @override
  String get paywallRestore => 'Restore purchases';

  @override
  String paywallPurchaseFailed(String error) {
    return 'Purchase failed: $error';
  }

  @override
  String get paywallActive => 'Subscription active — all levels unlocked!';

  @override
  String get paywallSubscribedTitle => 'You\'re subscribed';

  @override
  String paywallPlanLine(String plan) {
    return 'Plan: $plan · all levels unlocked';
  }

  @override
  String get signInSubtitle =>
      'Sign in to learn kanji & vocabulary and keep your progress in sync across devices.';

  @override
  String get signInContinueGoogle => 'Continue with Google';

  @override
  String get signInTerms =>
      'By continuing you agree to our Terms & Privacy Policy.';

  @override
  String signInFailed(String error) {
    return 'Sign-in failed: $error';
  }

  @override
  String get profileTitle => 'Profile';

  @override
  String get profileAccountSection => 'ACCOUNT';

  @override
  String get profileTanukiPro => 'Tanuki Pro';

  @override
  String get profileTanukiProSubtitle => 'Unlock every level';

  @override
  String get profileReviewSettingsSection => 'REVIEW SETTINGS';

  @override
  String get profileReviewSpeed => 'Review speed';

  @override
  String profileReviewSpeedValue(int percent) {
    return '$percent% of default intervals';
  }

  @override
  String get profileReviewSpeedHint =>
      'Lower reviews items more often; higher spaces them out.';

  @override
  String get profileLapsePenalty => 'Lapse penalty';

  @override
  String profileLapsePenaltyValue(int factor) {
    return '$factor× stage drop at Guru+';
  }

  @override
  String get profileLapsePenaltyHint =>
      'How far an item falls back when you answer it wrong at Guru or above.';

  @override
  String get profileResetDefaults => 'Reset to defaults';

  @override
  String get profileResetDone => 'Review settings reset to defaults.';

  @override
  String get profileLessonSettingsSection => 'LESSON SETTINGS';

  @override
  String get profileLessonBatchSize => 'New per lesson';

  @override
  String profileLessonBatchSizeValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count subjects',
      one: '1 subject',
    );
    return '$_temp0';
  }

  @override
  String get profileLessonBatchSizeHint =>
      'How many new subjects you take on in a single lesson batch.';

  @override
  String get profileLessonResetDone => 'Lesson settings reset to defaults.';

  @override
  String get profileNotificationsSection => 'NOTIFICATIONS';

  @override
  String get profileNotifications => 'Reminders';

  @override
  String get profileNotificationsSubtitle =>
      'Get nudged when there\'s something to study';

  @override
  String get profileNotifReviews => 'Reviews ready';

  @override
  String get profileNotifReviewsSubtitle => 'When reviews become due';

  @override
  String get profileNotifLessons => 'Lessons waiting';

  @override
  String get profileNotifLessonsSubtitle => 'When new lessons are available';

  @override
  String get notifReviewsTitle => 'Reviews are ready';

  @override
  String notifReviewsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reviews are waiting for you.',
      one: '1 review is waiting for you.',
    );
    return '$_temp0';
  }

  @override
  String get notifLessonsTitle => 'New lessons await';

  @override
  String notifLessonsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lessons are ready to learn.',
      one: '1 lesson is ready to learn.',
    );
    return '$_temp0';
  }

  @override
  String get srsApprentice => 'Apprentice';

  @override
  String get srsGuru => 'Guru';

  @override
  String get srsMaster => 'Master';

  @override
  String get srsEnlightened => 'Enlightened';

  @override
  String get srsBurned => 'Burned';

  @override
  String get subjectKanji => 'Kanji';

  @override
  String get subjectVocabulary => 'Vocabulary';

  @override
  String get studyMnemonicLabel => 'MNEMONIC';

  @override
  String get studyMyNoteLabel => 'MY NOTE';

  @override
  String get studyNoteEmpty => 'Tap to add your own note';

  @override
  String get studyNoteEditTitle => 'My note';

  @override
  String get studyNoteHint =>
      'Mnemonics, reminders, anything that helps you remember…';

  @override
  String get studyNoteSaveFailed =>
      'Couldn\'t save your note. Check your connection and try again.';
}
