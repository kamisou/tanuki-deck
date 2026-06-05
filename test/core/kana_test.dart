import 'package:flutter_test/flutter_test.dart';
import 'package:japanese_learning_app/core/kana/kana.dart';

void main() {
  group('romajiToHiragana', () {
    test('basic syllables', () {
      expect(romajiToHiragana('nihon'), 'にほん');
      expect(romajiToHiragana('yama'), 'やま');
      expect(romajiToHiragana('mizu'), 'みず');
    });

    test('long vowels and digraphs', () {
      expect(romajiToHiragana('toukyou'), 'とうきょう');
      expect(romajiToHiragana('kyou'), 'きょう');
    });

    test('geminate consonant → small tsu', () {
      expect(romajiToHiragana('gakkou'), 'がっこう');
      expect(romajiToHiragana('kissaten'), 'きっさてん');
    });

    test('syllabic n', () {
      expect(romajiToHiragana('senpai'), 'せんぱい');
      expect(romajiToHiragana('shinbun'), 'しんぶん');
    });

    test("apostrophe disambiguates syllabic n", () {
      expect(romajiToHiragana("shin'ya"), 'しんや');
    });

    test('alternate romanisations', () {
      expect(romajiToHiragana('si'), 'し');
      expect(romajiToHiragana('shi'), 'し');
      expect(romajiToHiragana('tu'), 'つ');
      expect(romajiToHiragana('tsu'), 'つ');
    });
  });

  group('normalizeReading', () {
    test('passes kana through, converting katakana to hiragana', () {
      expect(normalizeReading('にほん'), 'にほん');
      expect(normalizeReading('ニホン'), 'にほん');
    });

    test('converts romaji input', () {
      expect(normalizeReading('Nihon'), 'にほん');
      expect(normalizeReading('  kawa '), 'かわ');
    });

    test('routes apostrophe-disambiguated romaji through the converter', () {
      expect(normalizeReading("shin'ya"), 'しんや');
    });

    test('does not gemination-collapse repeated kana (regression: いつつ)', () {
      expect(normalizeReading('いつつ'), 'いつつ');
      expect(normalizeReading('みっつ'), 'みっつ');
      expect(normalizeReading('はっぱ'), 'はっぱ');
    });
  });
}
