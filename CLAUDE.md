# 日本語 — Japanese Learning App

A Flutter (Android/iOS) app for learning Japanese **kanji** and **vocabulary**
— their meanings and readings (furigana) — in a WaniKani-style spaced-repetition
flow. The defining difference: **meanings are graded semantically by an LLM**
instead of matched against a fixed list of strings, so synonyms and paraphrases
are accepted. Different from WaniKani, Kanji only require meaning, Vocabulary requires
meaning and furigana, so forget kun-yomi or on-yomi, only use the most used readings for words.

## Running

This project is pinned to Flutter **stable** via [fvm](https://fvm.app/).

```bash
fvm install            # if the pinned version isn't cached
fvm flutter pub get
fvm flutter run        # on an attached Android/iOS device or emulator
fvm flutter test       # unit + widget tests
fvm flutter analyze
```

## How it works

- **Lessons** introduce new subjects (character, meaning, readings, mnemonics).
- **Reviews** quiz you on each due subject's *meaning* (free text, graded
  semantically) and *reading* (rōmaji or kana, graded deterministically).
- An **SRS engine** moves items through Apprentice → Guru → Master → Enlightened
  → Burned and schedules the next review. Guru-ing all kanji in a level unlocks the next level.

### Lesson ordering & gating

- **Prerequisite gating:** a vocabulary word is locked until its component
  kanji have been learned.
- **Prioritisation:** a Lesson Planner orders available lessons by a curated
  lesson position (priority).

### Monetization

Levels 1–3 are free; further levels are gated behind a
subscription. The paywall offers monthly/yearly/lifetime
plans.

### Architeture

1. Feature-first with data/domain/presentation divisions, cross-cutting `core/` folder.
2. `flutter_riverpod` for state management.
3. Repository pattern for async data coming in and out of the application.
4. Data Sources for interfacing with storage, api, sensors, etc.
5. `presentation/components/` for reusable Widgets. `presentation/screens/` for screens, etc.
6. Prefer inline widgets and functions when possible, extract only when reusable or needed.

