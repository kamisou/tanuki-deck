/// Deterministic helpers for reading (furigana) grading.
///
/// Readings are stored as hiragana. A learner may type either kana directly or
/// Hepburn rōmaji; both are normalised to a canonical hiragana string so they
/// can be compared exactly. This is intentionally deterministic — only *meaning*
/// is graded semantically by the LLM, readings are not.
///
/// The actual transliteration is delegated to [`kana_kit`](https://pub.dev/packages/kana_kit),
/// a battle-tested Dart port of WanaKana, rather than a hand-rolled table. The
/// previous in-house converter mis-fired its geminate-consonant rule on repeated
/// *kana* (e.g. `いつつ` → `いっつ`), which the library does not.
library;

import 'package:kana_kit/kana_kit.dart';

const _kana = KanaKit();

/// Katakana → hiragana for the common syllabary block, so input typed (or
/// stored) in katakana still matches a hiragana reading.
String katakanaToHiragana(String input) => _kana.toHiragana(input);

/// Normalise a learner's reading answer to canonical hiragana for comparison.
///
/// Handles pure rōmaji, pure kana, katakana, *and* mixed input (e.g. the
/// live-converted field can leave a trailing rōmaji cluster like `かn`):
/// [KanaKit.toHiragana] folds katakana to hiragana and runs any latin through
/// the Hepburn converter, so a leftover `n`/`shi` etc. still resolves.
String normalizeReading(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return '';
  return _kana.toHiragana(trimmed);
}

/// Live conversion for a reading input field: converts every *complete* rōmaji
/// syllable to hiragana while leaving a trailing incomplete consonant cluster
/// (including a lone `n`) as latin, so typing `na` yields `な` rather than the
/// `n` collapsing to `ん` prematurely. Existing kana is preserved.
String convertRomajiToKanaLive(String text) {
  final match = RegExp(r'[A-Za-z]+$').firstMatch(text);
  if (match == null) return text;

  final head = text.substring(0, match.start);
  final romaji = match.group(0)!.toLowerCase();

  final pendingMatch =
      RegExp(r'[bcdfghjklmnpqrstvwxyz]+$').firstMatch(romaji);
  final pending = pendingMatch != null ? romaji.substring(pendingMatch.start) : '';
  final convertible =
      pendingMatch != null ? romaji.substring(0, pendingMatch.start) : romaji;

  final kana = convertible.isEmpty ? '' : _kana.toHiragana(convertible);
  return '$head$kana$pending';
}

/// Hepburn rōmaji → hiragana. Thin wrapper over [KanaKit.toHiragana]; retained
/// as a named helper for readability and tests.
String romajiToHiragana(String input) => _kana.toHiragana(input);
