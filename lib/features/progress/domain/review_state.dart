import 'package:equatable/equatable.dart';

import '../../../core/srs/srs_stage.dart';

/// Sentinel marking a [ReviewState.copyWith] argument as "not provided", so an
/// explicit `null` can clear a nullable field instead of being ignored.
const Object _unset = Object();

/// The learner's spaced-repetition state for a single subject.
///
/// A subject has a [ReviewState] once its lesson is complete ("learned"). The
/// [stage] and [availableAt] drive the review queue; the counters feed stats.
class ReviewState extends Equatable {
  const ReviewState({
    required this.subjectId,
    required this.stage,
    required this.startedAt,
    this.availableAt,
    this.passedAt,
    this.burnedAt,
    this.meaningCorrect = 0,
    this.meaningIncorrect = 0,
    this.readingCorrect = 0,
    this.readingIncorrect = 0,
  });

  final int subjectId;
  final SrsStage stage;

  /// When the lesson was completed and the item entered the SRS.
  final DateTime startedAt;

  /// When the item next becomes due. Null once [SrsStage.burned].
  final DateTime? availableAt;

  /// First time the item reached Guru (counts toward level progression).
  final DateTime? passedAt;
  final DateTime? burnedAt;

  final int meaningCorrect;
  final int meaningIncorrect;
  final int readingCorrect;
  final int readingIncorrect;

  bool get isBurned => stage.isBurned;
  bool get isPassed => stage.isPassed;

  bool isDue(DateTime now) =>
      !isBurned && availableAt != null && !availableAt!.isAfter(now);

  /// Nullable fields ([availableAt], [passedAt], [burnedAt]) accept an explicit
  /// `null` to clear them — a sentinel distinguishes "not provided" from
  /// "set to null", so e.g. burning an item can clear [availableAt].
  ReviewState copyWith({
    SrsStage? stage,
    Object? availableAt = _unset,
    Object? passedAt = _unset,
    Object? burnedAt = _unset,
    int? meaningCorrect,
    int? meaningIncorrect,
    int? readingCorrect,
    int? readingIncorrect,
  }) {
    return ReviewState(
      subjectId: subjectId,
      stage: stage ?? this.stage,
      startedAt: startedAt,
      availableAt:
          identical(availableAt, _unset) ? this.availableAt : availableAt as DateTime?,
      passedAt:
          identical(passedAt, _unset) ? this.passedAt : passedAt as DateTime?,
      burnedAt:
          identical(burnedAt, _unset) ? this.burnedAt : burnedAt as DateTime?,
      meaningCorrect: meaningCorrect ?? this.meaningCorrect,
      meaningIncorrect: meaningIncorrect ?? this.meaningIncorrect,
      readingCorrect: readingCorrect ?? this.readingCorrect,
      readingIncorrect: readingIncorrect ?? this.readingIncorrect,
    );
  }

  // --- Serialization (used by the local + sync data sources) ---

  Map<String, dynamic> toJson() => {
        'subjectId': subjectId,
        'stage': stage.position,
        'startedAt': startedAt.toIso8601String(),
        'availableAt': availableAt?.toIso8601String(),
        'passedAt': passedAt?.toIso8601String(),
        'burnedAt': burnedAt?.toIso8601String(),
        'meaningCorrect': meaningCorrect,
        'meaningIncorrect': meaningIncorrect,
        'readingCorrect': readingCorrect,
        'readingIncorrect': readingIncorrect,
      };

  factory ReviewState.fromJson(Map<String, dynamic> json) {
    DateTime? parse(Object? v) =>
        v == null ? null : DateTime.parse(v as String);
    return ReviewState(
      subjectId: json['subjectId'] as int,
      stage: SrsStage.fromPosition(json['stage'] as int),
      startedAt: DateTime.parse(json['startedAt'] as String),
      availableAt: parse(json['availableAt']),
      passedAt: parse(json['passedAt']),
      burnedAt: parse(json['burnedAt']),
      meaningCorrect: json['meaningCorrect'] as int? ?? 0,
      meaningIncorrect: json['meaningIncorrect'] as int? ?? 0,
      readingCorrect: json['readingCorrect'] as int? ?? 0,
      readingIncorrect: json['readingIncorrect'] as int? ?? 0,
    );
  }

  @override
  List<Object?> get props => [
        subjectId,
        stage,
        startedAt,
        availableAt,
        passedAt,
        burnedAt,
        meaningCorrect,
        meaningIncorrect,
        readingCorrect,
        readingIncorrect,
      ];
}
