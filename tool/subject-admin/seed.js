#!/usr/bin/env node
// Seeds/updates the `subjects` Firestore collection from a JSON catalogue.
//
// Usage:
//   node seed.js --key /path/to/service-account.json [--data data/subjects.json] [--dry-run] [--prune]
//
// The data file must be a JSON object keyed by subject id (matching the
// Firestore doc id, see lib/features/subjects/data/firestore_subject_data_source.dart):
//   {
//     "1": {
//       "type": "kanji" | "vocabulary",
//       "level": 1,
//       "characters": "人",
//       "meanings": { "en": ["person", "human being"] },
//       "readings": ["ひとり"],            // vocabulary only
//       "componentSubjectIds": [1, 2]      // vocabulary only
//     },
//     ...
//   }
//
// Writes are `set()` (full overwrite per doc, no merge) so the collection
// always matches the data file exactly for the ids it contains. By default,
// existing subjects whose ids are absent from the data file are left
// untouched; pass --prune to delete them too, making the collection match
// the data file exactly (use with care — this is a real delete).

const fs = require('fs');
const path = require('path');

function parseArgs(argv) {
  const args = { data: path.join(__dirname, 'data', 'subjects.json'), dryRun: false };
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    if (a === '--key') args.key = argv[++i];
    else if (a === '--data') args.data = argv[++i];
    else if (a === '--dry-run') args.dryRun = true;
    else if (a === '--prune') args.prune = true;
    else if (a === '--help' || a === '-h') args.help = true;
  }
  return args;
}

function usageAndExit(code) {
  console.log(
    'Usage: node seed.js --key /path/to/service-account.json [--data data/subjects.json] [--dry-run]\n' +
      'Alternatively set GOOGLE_APPLICATION_CREDENTIALS instead of --key.'
  );
  process.exit(code);
}

async function main() {
  const args = parseArgs(process.argv.slice(2));
  if (args.help) usageAndExit(0);

  const subjects = JSON.parse(fs.readFileSync(args.data, 'utf8'));
  const ids = Object.keys(subjects);

  console.log(`Loaded ${ids.length} subjects from ${args.data}`);
  validate(subjects, ids);

  if (args.dryRun) {
    console.log('Dry run: no writes performed.');
    return;
  }

  if (!args.key && !process.env.GOOGLE_APPLICATION_CREDENTIALS) {
    console.error('Missing credentials: pass --key <service-account.json> or set GOOGLE_APPLICATION_CREDENTIALS.\n');
    usageAndExit(1);
  }

  const admin = require('firebase-admin');
  const credential = args.key
    ? admin.credential.cert(JSON.parse(fs.readFileSync(args.key, 'utf8')))
    : admin.credential.applicationDefault();
  admin.initializeApp({ credential });

  const db = admin.firestore();
  const collection = db.collection('subjects');
  const BATCH_SIZE = 400; // headroom under Firestore's 500-write batch limit
  let written = 0;
  for (let i = 0; i < ids.length; i += BATCH_SIZE) {
    const batch = db.batch();
    for (const id of ids.slice(i, i + BATCH_SIZE)) {
      batch.set(collection.doc(id), subjects[id]);
    }
    await batch.commit();
    written += Math.min(BATCH_SIZE, ids.length - i);
    console.log(`  ${written}/${ids.length} written`);
  }

  if (args.prune) {
    const idSet = new Set(ids);
    const snapshot = await collection.get();
    const staleDocs = snapshot.docs.filter((d) => !idSet.has(d.id));
    console.log(`Pruning ${staleDocs.length} stale doc(s) not present in the data file...`);
    for (let i = 0; i < staleDocs.length; i += BATCH_SIZE) {
      const batch = db.batch();
      for (const doc of staleDocs.slice(i, i + BATCH_SIZE)) {
        batch.delete(doc.ref);
      }
      await batch.commit();
    }
  }

  console.log('Done.');
}

function validate(subjects, ids) {
  const idSet = new Set(ids);
  let errors = 0;
  for (const id of ids) {
    const s = subjects[id];
    if (!['kanji', 'vocabulary'].includes(s.type)) {
      console.error(`  [${id}] invalid type: ${s.type}`);
      errors++;
    }
    if (!s.meanings || !Object.values(s.meanings).some((list) => list.length > 0)) {
      console.error(`  [${id}] ${s.characters}: no meanings`);
      errors++;
    }
    if (s.type === 'vocabulary') {
      for (const componentId of s.componentSubjectIds || []) {
        if (!idSet.has(String(componentId))) {
          console.error(`  [${id}] ${s.characters}: missing component subject ${componentId}`);
          errors++;
        }
      }
    }
  }
  if (errors > 0) {
    throw new Error(`${errors} validation error(s) found, aborting.`);
  }
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
