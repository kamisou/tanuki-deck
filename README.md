# 日本語 — Japanese Learning App

A Flutter (Android/iOS) app for learning Japanese **kanji** and **vocabulary**
in a WaniKani-style spaced-repetition flow. The defining difference: **meanings
are graded semantically by an LLM** (so synonyms and paraphrases are accepted),
while **readings (furigana)** are graded deterministically. Kanji are quizzed on
meaning only; vocabulary on meaning *and* reading.

## Architecture

Feature-first with `data` / `domain` / `presentation` (+ `application` for
Riverpod controllers) divisions, and a cross-cutting `core/`. State management is
`flutter_riverpod`; data flows through repositories over swappable data sources.

```
lib/
  core/                 SRS engine + stages, kana/rōmaji utils, Result, theme, router
  features/
    subjects/           Subject model (kanji/vocab) + catalogue source
    progress/           Per-subject SRS ReviewState + local/sync persistence
    grading/            MeaningGrader (LLM seam) + deterministic ReadingGrader
    lessons/            Lesson planner (gating/unlocks) + lesson session
    reviews/            Review session controller + quiz screen
    dashboard/          Home screen
    subscription/       Paywall + entitlement (levels 1–3 free)
  presentation/components/   Reusable widgets
```

### Core rules

- **SRS** (`core/srs`): Apprentice → Guru → Master → Enlightened → Burned, with
  WaniKani-style intervals and demotion penalties. Pure & unit-tested.
- **Level unlock**: Guru-ing *all kanji* in a level unlocks the next level.
- **Prerequisite gating**: a vocabulary word is locked until its component kanji
  have been learned.
- **Prioritisation**: available lessons are ordered by a curated `lessonPosition`.

## Stub seams (plug in later)

Everything external is behind an interface with an in-memory/no-op stub today.
Swap each by overriding its Riverpod provider in `ProviderScope` (see
`lib/main.dart`). The backend is **Firebase**; meaning grading now calls Gemini
via Firebase AI Logic (`FirebaseAiMeaningGrader`) for real.
W
### Firebase Emulators (development)

Start the suite and run the app against it — Auth and Firestore are routed to the
local emulators (ports in `firebase.json`):

```bash
firebase emulators:start
flutter run --dart-define=USE_FIREBASE_EMULATORS=true
```

On a physical device, point at your machine with
`--dart-define=FIREBASE_EMULATOR_HOST=<lan-ip>`. Firebase AI Logic has no
emulator, so meaning grading still hits the live Gemini backend.

| Concern | Interface | Stub | Intended backend |
| --- | --- | --- | --- |
| Kanji/vocab catalogue | `SubjectDataSource` | `StubSubjectDataSource` (seed data) | Firestore / bundled dataset |
| Progress sync | `ProgressSyncDataSource` | `NoopProgressSyncDataSource` | Firestore (per-user) |
| Progress storage | `ProgressLocalDataSource` | `InMemoryProgressLocalDataSource` | sqflite / Hive |
| **Meaning grading (LLM)** | `MeaningGrader` | _(none — live)_ `FirebaseAiMeaningGrader` | Firebase AI Logic / Gemini |
| Subscription | `SubscriptionDataSource` | `StubSubscriptionDataSource` | Store SDK + Firebase entitlement |

The reading grader (`ReadingGrader`) is deterministic and needs no backend.

## Tests

`fvm flutter test` covers the SRS engine, rōmaji→kana conversion, reading &
meaning grading, and lesson planner gating/unlocks.
