/// The spaced-repetition stages an item moves through, WaniKani-style:
/// Apprentice → Guru → Master → Enlightened → Burned.
enum SrsStage {
  apprentice1(0, 'Apprentice I', Duration(hours: 4)),
  apprentice2(1, 'Apprentice II', Duration(hours: 8)),
  apprentice3(2, 'Apprentice III', Duration(days: 1)),
  apprentice4(3, 'Apprentice IV', Duration(days: 2)),
  guru1(4, 'Guru I', Duration(days: 7)),
  guru2(5, 'Guru II', Duration(days: 14)),
  master(6, 'Master', Duration(days: 30)),
  enlightened(7, 'Enlightened', Duration(days: 120)),
  burned(8, 'Burned', null);

  const SrsStage(this.position, this.label, this.defaultInterval);

  /// Ordinal position used for advancing/dropping between stages.
  final int position;
  final String label;

  /// The stock time until the next review after *passing* a review at this
  /// stage, before any user [SrsConfig] scaling. Null for [burned] (no further
  /// reviews). The engine reads scaled intervals via [SrsConfig.intervalFor].
  final Duration? defaultInterval;

  /// Broad grouping used for unlock logic and dashboard summaries.
  SrsCategory get category => switch (this) {
        apprentice1 ||
        apprentice2 ||
        apprentice3 ||
        apprentice4 =>
          SrsCategory.apprentice,
        guru1 || guru2 => SrsCategory.guru,
        master => SrsCategory.master,
        enlightened => SrsCategory.enlightened,
        burned => SrsCategory.burned,
      };

  /// An item is "passed" (counts toward level progression / unlocks) once it
  /// reaches Guru or beyond.
  bool get isPassed => position >= guru1.position;

  bool get isBurned => this == burned;

  static SrsStage fromPosition(int position) {
    final clamped = position.clamp(0, burned.position);
    return SrsStage.values.firstWhere((s) => s.position == clamped);
  }
}

enum SrsCategory { apprentice, guru, master, enlightened, burned }
