/// Deterministic helpers for reading (furigana) grading.
///
/// Readings are stored as hiragana. A learner may type either kana directly or
/// Hepburn rōmaji; both are normalised to a canonical hiragana string so they
/// can be compared exactly. This is intentionally deterministic — only *meaning*
/// is graded semantically by the LLM, readings are not.
library;

/// Katakana → hiragana for the common syllabary block, so input typed in
/// katakana still matches a hiragana reading.
String katakanaToHiragana(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    // Katakana block 0x30A1..0x30F6 maps onto hiragana by -0x60. Everything
    // else (including the prolonged sound mark 0x30FC) passes through unchanged.
    if (rune >= 0x30A1 && rune <= 0x30F6) {
      buffer.writeCharCode(rune - 0x60);
    } else {
      buffer.writeCharCode(rune);
    }
  }
  return buffer.toString();
}

/// Whether [input] looks like rōmaji (ASCII latin letters) rather than kana.
/// The apostrophe is allowed so syllabic-n disambiguation like `shin'ya`
/// routes through the rōmaji converter.
bool _isRomaji(String input) =>
    input.isNotEmpty && RegExp(r"^[a-zA-Z\s'-]+$").hasMatch(input);

/// Normalise a learner's reading answer to canonical hiragana for comparison.
///
/// Handles pure rōmaji, pure kana, *and* mixed input (e.g. the live-converted
/// field can leave a trailing rōmaji cluster like `かn`): katakana is folded to
/// hiragana first, then any remaining latin is run through the rōmaji converter
/// so a leftover `n`/`shi` etc. still resolves.
String normalizeReading(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return '';
  if (_isRomaji(trimmed)) {
    return romajiToHiragana(trimmed.toLowerCase());
  }
  return romajiToHiragana(katakanaToHiragana(trimmed).toLowerCase());
}

/// Live conversion for a reading input field: converts every *complete* rōmaji
/// syllable to hiragana while leaving a trailing incomplete consonant cluster
/// (including a lone `n`) as latin, so typing `na` yields `な` rather than the
/// `n` collapsing to `ん` prematurely. Existing kana is preserved.
String convertRomajiToKanaLive(String text) {
  // Only the tail being typed is latin; earlier text is already kana.
  final match = RegExp(r'[A-Za-z]+$').firstMatch(text);
  if (match == null) return text;

  final head = text.substring(0, match.start);
  final romaji = match.group(0)!.toLowerCase();

  // Hold back a trailing run of consonants (no vowel yet) as still-incomplete.
  final pendingMatch =
      RegExp(r'[bcdfghjklmnpqrstvwxyz]+$').firstMatch(romaji);
  final pending = pendingMatch != null ? romaji.substring(pendingMatch.start) : '';
  final convertible =
      pendingMatch != null ? romaji.substring(0, pendingMatch.start) : romaji;

  final kana = convertible.isEmpty ? '' : romajiToHiragana(convertible);
  return '$head$kana$pending';
}

/// Longest-match Hepburn rōmaji → hiragana converter. Handles digraphs,
/// geminate consonants (small っ) and syllabic ん. Best-effort: unknown
/// sequences are passed through unchanged.
String romajiToHiragana(String input) {
  final s = input.toLowerCase().replaceAll(RegExp(r'[\s-]'), '');
  final buffer = StringBuffer();
  var i = 0;
  while (i < s.length) {
    // Geminate consonant: doubled consonant (not vowel, not 'n') → small tsu.
    if (i + 1 < s.length &&
        s[i] == s[i + 1] &&
        !'aeiou'.contains(s[i]) &&
        s[i] != 'n') {
      buffer.write('っ');
      i += 1;
      continue;
    }

    // Syllabic n: 'n' not followed by a vowel or 'y', or written "n'".
    if (s[i] == 'n') {
      final next = i + 1 < s.length ? s[i + 1] : '';
      if (next == "'") {
        buffer.write('ん');
        i += 2;
        continue;
      }
      if (next.isEmpty || !'aeiouy'.contains(next)) {
        buffer.write('ん');
        i += 1;
        continue;
      }
    }

    // Try 3-char, then 2-char, then 1-char syllables.
    String? matched;
    for (final len in [3, 2, 1]) {
      if (i + len <= s.length) {
        final candidate = s.substring(i, i + len);
        final kana = _romajiTable[candidate];
        if (kana != null) {
          buffer.write(kana);
          matched = candidate;
          i += len;
          break;
        }
      }
    }
    if (matched == null) {
      // Unknown char — keep it so mismatches are visible rather than silently dropped.
      buffer.write(s[i]);
      i += 1;
    }
  }
  return buffer.toString();
}

const Map<String, String> _romajiTable = {
  // Vowels
  'a': 'あ', 'i': 'い', 'u': 'う', 'e': 'え', 'o': 'お',
  // K
  'ka': 'か', 'ki': 'き', 'ku': 'く', 'ke': 'け', 'ko': 'こ',
  'kya': 'きゃ', 'kyu': 'きゅ', 'kyo': 'きょ',
  // G
  'ga': 'が', 'gi': 'ぎ', 'gu': 'ぐ', 'ge': 'げ', 'go': 'ご',
  'gya': 'ぎゃ', 'gyu': 'ぎゅ', 'gyo': 'ぎょ',
  // S
  'sa': 'さ', 'shi': 'し', 'si': 'し', 'su': 'す', 'se': 'せ', 'so': 'そ',
  'sha': 'しゃ', 'shu': 'しゅ', 'sho': 'しょ',
  // Z
  'za': 'ざ', 'ji': 'じ', 'zi': 'じ', 'zu': 'ず', 'ze': 'ぜ', 'zo': 'ぞ',
  'ja': 'じゃ', 'ju': 'じゅ', 'jo': 'じょ', 'jya': 'じゃ', 'jyu': 'じゅ', 'jyo': 'じょ',
  // T
  'ta': 'た', 'chi': 'ち', 'ti': 'ち', 'tsu': 'つ', 'tu': 'つ', 'te': 'て', 'to': 'と',
  'cha': 'ちゃ', 'chu': 'ちゅ', 'cho': 'ちょ',
  // D
  'da': 'だ', 'di': 'ぢ', 'du': 'づ', 'de': 'で', 'do': 'ど',
  // N (syllables)
  'na': 'な', 'ni': 'に', 'nu': 'ぬ', 'ne': 'ね', 'no': 'の',
  'nya': 'にゃ', 'nyu': 'にゅ', 'nyo': 'にょ',
  // H
  'ha': 'は', 'hi': 'ひ', 'fu': 'ふ', 'hu': 'ふ', 'he': 'へ', 'ho': 'ほ',
  'hya': 'ひゃ', 'hyu': 'ひゅ', 'hyo': 'ひょ',
  // B
  'ba': 'ば', 'bi': 'び', 'bu': 'ぶ', 'be': 'べ', 'bo': 'ぼ',
  'bya': 'びゃ', 'byu': 'びゅ', 'byo': 'びょ',
  // P
  'pa': 'ぱ', 'pi': 'ぴ', 'pu': 'ぷ', 'pe': 'ぺ', 'po': 'ぽ',
  'pya': 'ぴゃ', 'pyu': 'ぴゅ', 'pyo': 'ぴょ',
  // M
  'ma': 'ま', 'mi': 'み', 'mu': 'む', 'me': 'め', 'mo': 'も',
  'mya': 'みゃ', 'myu': 'みゅ', 'myo': 'みょ',
  // Y
  'ya': 'や', 'yu': 'ゆ', 'yo': 'よ',
  // R
  'ra': 'ら', 'ri': 'り', 'ru': 'る', 're': 'れ', 'ro': 'ろ',
  'rya': 'りゃ', 'ryu': 'りゅ', 'ryo': 'りょ',
  // W
  'wa': 'わ', 'wo': 'を', 'wi': 'ゐ', 'we': 'ゑ',
  'n': 'ん',
};
