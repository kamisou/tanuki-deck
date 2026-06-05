import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/active_language.dart';
import '../../core/theme/app_theme.dart';
import '../../features/notes/application/note_providers.dart';
import '../../features/subjects/domain/subject.dart';
import '../../l10n/app_localizations.dart';

/// The warm "paper" accent of the personal note post-it — distinct from the
/// copper brand used for the authored mnemonic so the two read as different
/// kinds of content (authored vs. yours).
const Color _noteAccent = Color(0xFFE9B949);

/// The study extras shown for a [subject] during lessons and after a review is
/// answered: the authored **mnemonic** (read-only, hidden when the catalogue
/// hasn't filled one in yet) and the learner's own editable **post-it note**.
///
/// Self-contained — drop it into any subject surface; it reads the note from
/// [noteControllerProvider] and writes edits back through it.
class SubjectStudyNotes extends ConsumerWidget {
  const SubjectStudyNotes({super.key, required this.subject});

  final Subject subject;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final lang = resolveLanguageCode(Localizations.localeOf(context));
    final description = subject.descriptionFor(lang);
    final note = ref.watch(noteTextProvider(subject.id));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (description.isNotEmpty) ...[
          _Mnemonic(text: description),
          const SizedBox(height: 14),
        ],
        _NotePostIt(
          note: note,
          label: l10n.studyMyNoteLabel,
          emptyHint: l10n.studyNoteEmpty,
          onTap: () => _editNote(context),
        ),
      ],
    );
  }

  Future<void> _editNote(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _NoteEditorSheet(subject: subject),
    );
  }
}

/// The authored mnemonic block — copper-tinted to match the brand, read-only.
class _Mnemonic extends StatelessWidget {
  const _Mnemonic({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final fill = Color.alphaBlend(
      AppTheme.brand.withValues(alpha: 0.10),
      theme.colorScheme.surfaceContainer,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.brand.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.lightbulb_outline_rounded,
                  size: 16, color: AppTheme.brand),
              const SizedBox(width: 8),
              Text(
                l10n.studyMnemonicLabel,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: AppTheme.brand,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

/// The learner's personal note rendered as a tappable post-it. Shows the note
/// text, or a muted call-to-action when empty. Tapping opens the editor.
class _NotePostIt extends StatelessWidget {
  const _NotePostIt({
    required this.note,
    required this.label,
    required this.emptyHint,
    required this.onTap,
  });

  final String note;
  final String label;
  final String emptyHint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasNote = note.isNotEmpty;
    final fill = Color.alphaBlend(
      _noteAccent.withValues(alpha: hasNote ? 0.14 : 0.06),
      theme.colorScheme.surfaceContainer,
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _noteAccent.withValues(alpha: hasNote ? 0.5 : 0.3),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.push_pin_outlined,
                      size: 16, color: _noteAccent),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: _noteAccent,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    hasNote ? Icons.edit_outlined : Icons.add_rounded,
                    size: 18,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                hasNote ? note : emptyHint,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: hasNote
                      ? theme.colorScheme.onSurface
                      : theme.colorScheme.onSurfaceVariant,
                  height: 1.4,
                  fontStyle: hasNote ? FontStyle.normal : FontStyle.italic,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom-sheet editor for a subject's personal note. Pre-fills the current
/// text, saves through [noteControllerProvider], and surfaces save failures.
class _NoteEditorSheet extends ConsumerStatefulWidget {
  const _NoteEditorSheet({required this.subject});
  final Subject subject;

  @override
  ConsumerState<_NoteEditorSheet> createState() => _NoteEditorSheetState();
}

class _NoteEditorSheetState extends ConsumerState<_NoteEditorSheet> {
  late final TextEditingController _controller;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: ref.read(noteTextProvider(widget.subject.id)),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context)!;
    try {
      await ref
          .read(noteControllerProvider.notifier)
          .save(widget.subject.id, _controller.text);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.studyNoteSaveFailed)),
      );
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.push_pin_outlined,
                  size: 18, color: _noteAccent),
              const SizedBox(width: 8),
              Text(
                widget.subject.characters,
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.studyNoteEditTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            autofocus: true,
            enabled: !_saving,
            minLines: 3,
            maxLines: 8,
            maxLength: 1000,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: l10n.studyNoteHint,
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(l10n.commonSave),
            ),
          ),
        ],
      ),
    );
  }
}
