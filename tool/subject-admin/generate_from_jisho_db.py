#!/usr/bin/env python3
"""Regenerates data/subjects.json from the `jisho` npm package's bundled
kanji dictionary (KANJIDIC2-derived, with WaniKani level tags).

Existing entries in data/subjects.json are treated as authoritative and never
modified or re-created — a live project may already have user progress keyed
to those ids. Their kanji feed into the character→id map (so newly generated
vocabulary that uses e.g. 人 or 一 points at the *existing* subject instead of
a duplicate), and their (characters, reading) pairs are skipped if the
dictionary would otherwise regenerate them. New subjects get fresh ids
starting after the highest id already in use (at least NEW_ID_START).

Not run automatically — this is provided so the catalogue can be regenerated
or extended later (e.g. more levels, or a `pt` pass). To use it:

    npm pack jisho          # downloads jisho-<version>.tgz into cwd
    tar xzf jisho-*.tgz     # extracts package/data/kanjidb.sqlite
    python3 generate_from_jisho_db.py package/data/kanjidb.sqlite data/subjects.json

See README.md for the data source and licensing.
"""
import json
import re
import sqlite3
import sys
from collections import OrderedDict

NEW_ID_START = 1000

BRACKET_RE = re.compile(r"\[[^\]]*\]")
BRACE_RE = re.compile(r"\{[^}]*\}")
WS_RE = re.compile(r"\s+")


def clean_meanings(raw: str, max_items: int = 6) -> list[str]:
    """Strips JMdict-style `[part of speech]` / `{sense number}` annotations
    and splits the remaining `;`-separated senses into a deduped list."""
    if not raw:
        return []
    text = BRACKET_RE.sub("", raw)
    text = BRACE_RE.sub("", text)
    out: list[str] = []
    seen = set()
    for part in text.split(";"):
        part = WS_RE.sub(" ", part).strip(" ,")
        if not part or part.lower() in seen:
            continue
        seen.add(part.lower())
        out.append(part)
        if len(out) >= max_items:
            break
    return out


def kanji_meanings(compact: str | None, meaning: str | None) -> list[str]:
    cleaned = clean_meanings(compact or meaning or "")
    if cleaned:
        return cleaned
    return clean_meanings(meaning or "") or ([meaning] if meaning else [])


def main() -> None:
    if len(sys.argv) != 3:
        print(__doc__)
        sys.exit(1)
    db_path, out_path = sys.argv[1], sys.argv[2]

    con = sqlite3.connect(db_path)
    cur = con.cursor()

    # ---- Seed from whatever's already in out_path (see module docstring) --
    try:
        with open(out_path, "r", encoding="utf-8") as f:
            existing = json.load(f)
    except FileNotFoundError:
        existing = {}

    subjects = OrderedDict()
    char_to_id: dict[str, int] = {}
    seen_word_reading: set[tuple[str, str]] = set()
    max_existing_id = 0
    for doc_id, data in existing.items():
        sid = int(doc_id)
        max_existing_id = max(max_existing_id, sid)
        subjects[sid] = data
        if data["type"] == "kanji":
            char_to_id[data["characters"]] = sid
        else:
            for reading in data.get("readings", [""]):
                seen_word_reading.add((data["characters"], reading))

    next_new_id = max(NEW_ID_START, max_existing_id + 1)

    # ---- Kanji: one subject per WaniKani-leveled character ----------------
    cur.execute(
        """
        select kanji, meaning, compact_meaning, frequency, wanikani
        from kanjidict
        where typeof(wanikani) = 'integer'
        """
    )
    kanji_rows = cur.fetchall()

    def kanji_sort_key(row):
        kanji, _meaning, _compact, freq, level = row
        freq_rank = freq if isinstance(freq, int) else 99999
        return (level, freq_rank, kanji)

    kanji_rows.sort(key=kanji_sort_key)

    for kanji, meaning, compact, _freq, level in kanji_rows:
        if kanji in char_to_id:
            continue  # already seeded, or a duplicate row
        meanings = kanji_meanings(compact, meaning)
        if not meanings:
            continue
        sid = next_new_id
        next_new_id += 1
        char_to_id[kanji] = sid
        subjects[sid] = {
            "type": "kanji",
            "level": level,
            "characters": kanji,
            "meanings": {"en": meanings},
        }

    # ---- Vocabulary: multi-kanji jukugo compounds --------------------------
    cur.execute(
        """
        select jukugo, reading, meaning, wanikani
        from jukugo
        where typeof(wanikani) = 'integer'
        """
    )
    vocab_rows = cur.fetchall()

    # jukugo has one row per component kanji of the same word; dedupe by (word, reading)
    seen_vocab: dict[tuple[str, str], tuple[str, str, str, int]] = {}
    for word, reading, meaning, level in vocab_rows:
        key = (word, reading)
        if key not in seen_vocab:
            seen_vocab[key] = (word, reading, meaning, level)

    vocab_items = sorted(seen_vocab.items(), key=lambda item: (item[1][3], item[0][0]))

    for (word, reading), (_w, _r, meaning, level) in vocab_items:
        if (word, reading) in seen_word_reading:
            continue  # already seeded
        if len(word) < 2:
            continue
        component_ids = [char_to_id.get(ch) for ch in word]
        if any(c is None for c in component_ids):
            continue  # word contains a character we didn't seed as a kanji subject
        meanings = clean_meanings(meaning)
        if not meanings:
            continue
        seen_word_reading.add((word, reading))

        word_level = max(level, max(subjects[c]["level"] for c in component_ids))
        sid = next_new_id
        next_new_id += 1
        subjects[sid] = {
            "type": "vocabulary",
            "level": word_level,
            "characters": word,
            "meanings": {"en": meanings},
            "readings": [reading],
            "componentSubjectIds": sorted(set(component_ids)),
        }

    with open(out_path, "w", encoding="utf-8") as f:
        json.dump(subjects, f, ensure_ascii=False, indent=1)
    print(f"wrote {len(subjects)} subjects to {out_path} ({len(existing)} pre-existing preserved)")


if __name__ == "__main__":
    main()
