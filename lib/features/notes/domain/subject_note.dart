import 'package:equatable/equatable.dart';

/// A learner's private, free-form note attached to a single subject — their own
/// mnemonics and reminders, kept separate from the authored [Subject]
/// description. Stored per user, never shared.
class SubjectNote extends Equatable {
  const SubjectNote({
    required this.subjectId,
    required this.text,
    required this.updatedAt,
  });

  /// The [Subject.id] this note belongs to (also the storage document key).
  final int subjectId;

  /// The note body as typed by the learner. Always non-empty: an empty note is
  /// represented by the *absence* of a [SubjectNote] (it is deleted instead).
  final String text;

  /// When the note was last edited.
  final DateTime updatedAt;

  @override
  List<Object?> get props => [subjectId, text, updatedAt];
}
