#!/usr/bin/env python3
"""Regenerates data/subjects.json from scratch from the `jisho` npm package's
bundled kanji dictionary (KANJIDIC2/EDICT-derived, with WaniKani level tags):
kanji from `kanjidict`, noun-compound vocabulary from `jukugo`, and verb/
i-adjective vocabulary from `edict`.

This is a full regeneration, not a merge — re-running it reassigns ids from
scratch based on the current dictionary contents. See README.md for the data
source, licensing and how `pt` meanings are added afterwards.

Usage:
    npm pack jisho          # downloads jisho-<version>.tgz into cwd
    tar xzf jisho-*.tgz     # extracts package/data/kanjidb.sqlite
    python3 generate_from_jisho_db.py package/data/kanjidb.sqlite data/subjects.json
    python3 translate_meanings.py data/subjects.json data/subjects.json
"""
import json
import re
import sqlite3
import sys
from collections import OrderedDict

BRACKET_RE = re.compile(r"\[[^\]]*\]")
BRACE_RE = re.compile(r"\{[^}]*\}")
WS_RE = re.compile(r"\s+")


def is_kanji(ch: str) -> bool:
    cp = ord(ch)
    return 0x4E00 <= cp <= 0x9FFF or 0x3400 <= cp <= 0x4DBF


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

    # ---- Kanji: one subject per WaniKani-leveled character ----------------
    cur.execute(
        """
        select kanji, meaning, compact_meaning, frequency, wanikani
        from kanjidict where typeof(wanikani) = 'integer'
        """
    )
    kanji_rows = cur.fetchall()

    def kanji_sort_key(row):
        kanji, _meaning, _compact, freq, level = row
        freq_rank = freq if isinstance(freq, int) else 99999
        return (level, freq_rank, kanji)

    kanji_rows.sort(key=kanji_sort_key)

    subjects = OrderedDict()
    char_to_id: dict[str, int] = {}
    next_id = 1
    for kanji, meaning, compact, _freq, level in kanji_rows:
        if kanji in char_to_id:
            continue
        meanings = kanji_meanings(compact, meaning)
        if not meanings:
            continue
        sid = next_id
        next_id += 1
        char_to_id[kanji] = sid
        subjects[sid] = {
            "type": "kanji",
            "level": level,
            "characters": kanji,
            "meanings": {"en": meanings},
        }

    # ---- Vocabulary: jukugo (noun compounds) + edict (verbs/i-adjectives) --
    cur.execute(
        "select jukugo, reading, meaning, wanikani from jukugo where typeof(wanikani) = 'integer'"
    )
    jukugo_rows = cur.fetchall()

    cur.execute(
        """
        select okurigana, reading, meaning, wanikani from edict
        where typeof(wanikani) = 'integer' and type in ('v1','v5','v5i','vz','vsi','adji')
        """
    )
    edict_rows = cur.fetchall()

    # both tables can have more than one row per word (e.g. one per component
    # kanji, or homograph readings); dedupe by (word, reading)
    seen_vocab: dict[tuple[str, str], tuple[str, str, str, int]] = {}
    for word, reading, meaning, level in [*jukugo_rows, *edict_rows]:
        key = (word, reading)
        if key not in seen_vocab:
            seen_vocab[key] = (word, reading, meaning, level)

    vocab_items = sorted(seen_vocab.items(), key=lambda item: (item[1][3], item[0][0]))

    for (word, reading), (_w, _r, meaning, level) in vocab_items:
        kanji_chars = [ch for ch in word if is_kanji(ch)]
        if not kanji_chars:
            continue
        component_ids = [char_to_id.get(ch) for ch in kanji_chars]
        if any(c is None for c in component_ids):
            continue  # word contains a character we didn't seed as a kanji subject
        meanings = clean_meanings(meaning)
        if not meanings:
            continue

        word_level = max(level, max(subjects[c]["level"] for c in component_ids))
        sid = next_id
        next_id += 1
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
    print(f"wrote {len(subjects)} subjects to {out_path}")


if __name__ == "__main__":
    main()
