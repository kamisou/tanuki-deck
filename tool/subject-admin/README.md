# subject-admin

Admin-SDK tool that seeds/updates the `subjects` Firestore collection — the
kanji/vocabulary catalogue read by `FirestoreSubjectDataSource`. This is the
"local admin tool" referenced in `firestore.rules`: clients only ever get
read access to `subjects`, writes only happen out-of-band through here with
the Admin SDK (service account), bypassing security rules.

## Data source & attribution

`data/subjects.json` (1,680 kanji + 2,171 vocabulary words, levels 1–50) is
mostly generated from the **Kanjium** database by Uros Ozvatic, licensed
[CC BY-SA 4.0](http://creativecommons.org/licenses/by-sa/4.0/legalcode),
distributed via the `jisho` npm package (`kanjidb.sqlite`). Kanjium's data is
itself built primarily on the Electronic Dictionary Research and Development
Group's (EDRDG) EDICT and KANJIDIC projects, used in conformance with the
Group's licence, plus WaniKani-level tagging. 14 of the entries (ids 1–14)
predate this generation pass, were hand-authored with `en`+`pt` meanings, and
were left untouched — see "Regenerating the catalogue" below for how new
content is merged in around them without colliding ids or duplicate subjects.

Per Kanjium's requested attribution:

> The pitch accent notation, verb particle data, phonetics, homonyms and
> other additions or modifications to EDICT, KANJIDIC or KRADFILE were
> provided by Uros Ozvatic through his free database.

Only `characters` / `meanings` (kanji) and `characters` / `readings` /
`meanings` (vocabulary) were extracted — see `generate_from_jisho_db.py`.
Levels are the WaniKani level tags baked into that database (used here purely
as a curated learning order, unrelated to WaniKani's own copyrighted lesson
content — no mnemonics or proprietary text were copied). `descriptions`
(study notes/mnemonics) are intentionally left empty; the app fills those in
lazily per `Subject.descriptions`. Only `en` meanings are populated; `pt` is
left for a future pass (the app falls back to `en` when absent).

## Usage

```bash
cd tool/subject-admin
npm install

# Dry run: validates data/subjects.json (types, non-empty meanings, that
# every vocabulary componentSubjectIds id resolves) without writing.
node seed.js --dry-run

# Seed the real project (or point --key at any service account you have):
node seed.js --key /path/to/service-account.json

# Or via GOOGLE_APPLICATION_CREDENTIALS:
GOOGLE_APPLICATION_CREDENTIALS=/path/to/service-account.json node seed.js
```

`seed.js` upserts (`set()`, full overwrite) every id in the data file in
batches of 400. It never deletes — if you ever need to remove a subject that
no longer belongs, delete its Firestore doc manually.

## Regenerating the catalogue

`generate_from_jisho_db.py` is provided for reproducibility / future
extension (e.g. adding more levels, radicals, or a `pt` meanings pass). It is
not run automatically since it depends on the (large, third-party)
`kanjidb.sqlite` file, which isn't vendored into this repo:

```bash
npm pack jisho              # downloads jisho-<version>.tgz
tar xzf jisho-*.tgz         # extracts package/data/kanjidb.sqlite
python3 generate_from_jisho_db.py package/data/kanjidb.sqlite data/subjects.json
```

It treats whatever is already in `data/subjects.json` as authoritative:
existing entries are never modified, moved, or re-created (their kanji still
feed the character→id lookup so new vocabulary can reference them), and new
subjects are appended with fresh ids. Safe to re-run to pick up dictionary
updates or extend coverage — it's additive only.
