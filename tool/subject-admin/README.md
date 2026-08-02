# subject-admin

Admin-SDK tool that seeds/updates the `subjects` Firestore collection — the
kanji/vocabulary catalogue read by `FirestoreSubjectDataSource`. This is the
"local admin tool" referenced in `firestore.rules`: clients only ever get
read access to `subjects`, writes only happen out-of-band through here with
the Admin SDK (service account), bypassing security rules.

## Data source & attribution

`data/subjects.json` (1,680 kanji + 2,913 vocabulary words — nouns, verbs and
i-adjectives — across levels 1–50, each with `en` and `pt` meanings) is
generated from the **Kanjium** database by Uros Ozvatic, licensed
[CC BY-SA 4.0](http://creativecommons.org/licenses/by-sa/4.0/legalcode),
distributed via the `jisho` npm package (`kanjidb.sqlite`). Kanjium's data is
itself built primarily on the Electronic Dictionary Research and Development
Group's (EDRDG) EDICT and KANJIDIC projects, used in conformance with the
Group's licence, plus WaniKani-level tagging.

Per Kanjium's requested attribution:

> The pitch accent notation, verb particle data, phonetics, homonyms and
> other additions or modifications to EDICT, KANJIDIC or KRADFILE were
> provided by Uros Ozvatic through his free database.

`characters` / `meanings` (kanji) and `characters` / `readings` / `meanings`
(vocabulary) were extracted by `generate_from_jisho_db.py`; `pt` meanings
were then machine-translated from `en` by `translate_meanings.py` (see its
docstring for the quality tradeoff — spot checks/manual fixes welcome).
Levels are the WaniKani level tags baked into that database, used here purely
as a curated learning order (unrelated to WaniKani's own copyrighted lesson
content — no mnemonics or proprietary text were copied). `descriptions`
(study notes/mnemonics) are intentionally left empty; the app fills those in
lazily per `Subject.descriptions`.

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

# Also delete any Firestore subject whose id isn't in the data file, so the
# collection matches it exactly (use with care — this deletes documents):
node seed.js --key /path/to/service-account.json --prune
```

`seed.js` upserts (`set()`, full overwrite) every id in the data file in
batches of 400.

## Regenerating the catalogue

`generate_from_jisho_db.py` and `translate_meanings.py` are provided for
reproducibility / future extension (e.g. adding more levels or radicals).
Neither runs automatically: the first depends on the (large, third-party)
`kanjidb.sqlite` file, which isn't vendored into this repo, and the second
hits a public translation endpoint.

```bash
npm pack jisho              # downloads jisho-<version>.tgz
tar xzf jisho-*.tgz         # extracts package/data/kanjidb.sqlite
python3 generate_from_jisho_db.py package/data/kanjidb.sqlite data/subjects.json
python3 translate_meanings.py data/subjects.json data/subjects.json
```

`generate_from_jisho_db.py` is a **full regeneration**, not a merge — it
reassigns every id from scratch based on the dictionary's current contents,
so re-running it can shuffle ids around. `translate_meanings.py` caches
translated phrases in `translate_cache.json` (committed, so re-runs after
adding a few subjects don't re-translate everything), and preserves the
`en`/`pt` list ordering and length 1:1.
