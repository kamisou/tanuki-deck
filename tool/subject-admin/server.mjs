// Local catalogue authoring server.
//
// Serves the quick-entry form (index.html) and writes subjects straight to
// Cloud Firestore through the Firebase Admin SDK, which runs with full project
// privileges and bypasses security rules. That is why the `subjects` collection
// can stay read-only to every client: authoring happens here, off the device.
//
// Run:
//   export GOOGLE_APPLICATION_CREDENTIALS=/path/to/serviceAccount.json
//   npm install && npm start
//   open http://localhost:4000
//
// The service-account key is a full-project secret — keep it OFF the repo and
// out of any client. Never deploy this server anywhere public.

import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';

import { initializeApp, applicationDefault } from 'firebase-admin/app';
import { getFirestore, Timestamp } from 'firebase-admin/firestore';
import { getAuth } from 'firebase-admin/auth';

const __dirname = dirname(fileURLToPath(import.meta.url));
const PORT = Number(process.env.PORT) || 4000;
const PROJECT_ID = process.env.FIREBASE_PROJECT_ID || 'kamisou-japanese-srs-app';
const COLLECTION = 'subjects';

if (!process.env.GOOGLE_APPLICATION_CREDENTIALS) {
  console.error(
    '\n  GOOGLE_APPLICATION_CREDENTIALS is not set.\n' +
      '  Point it at your service-account key JSON and try again, e.g.:\n\n' +
      '    export GOOGLE_APPLICATION_CREDENTIALS=/path/to/serviceAccount.json\n',
  );
  process.exit(1);
}

initializeApp({ credential: applicationDefault(), projectId: PROJECT_ID });
const db = getFirestore();
const auth = getAuth();

const SUBJECT_TYPES = new Set(['kanji', 'vocabulary']);

// SrsStage.burned position — burned items have no further reviews (availableAt
// is null) and must stay untouched when advancing reviews.
const BURNED_STAGE = 8;

// SRS stages, mirroring lib/core/srs/srs_stage.dart. `interval` is the default
// time until the next review after landing on this stage, in milliseconds;
// burned has none. Position is the index in this array.
const SRS_STAGES = [
  { label: 'Apprentice I', interval: 4 * 60 * 60 * 1000 },
  { label: 'Apprentice II', interval: 8 * 60 * 60 * 1000 },
  { label: 'Apprentice III', interval: 24 * 60 * 60 * 1000 },
  { label: 'Apprentice IV', interval: 2 * 24 * 60 * 60 * 1000 },
  { label: 'Guru I', interval: 7 * 24 * 60 * 60 * 1000 },
  { label: 'Guru II', interval: 14 * 24 * 60 * 60 * 1000 },
  { label: 'Master', interval: 30 * 24 * 60 * 60 * 1000 },
  { label: 'Enlightened', interval: 120 * 24 * 60 * 60 * 1000 },
  { label: 'Burned', interval: null },
];

// Position at and beyond which an item is "passed" (Guru I), matching
// SrsStage.isPassed.
const PASSED_STAGE = 4;

/** Resolves a UID or email to a Firebase Auth UID, validating it exists. */
async function resolveUserId(identifier) {
  const id = String(identifier ?? '').trim();
  if (!id) {
    const err = new Error('user (uid or email) is required');
    err.statusCode = 400;
    throw err;
  }
  try {
    const record = id.includes('@')
      ? await auth.getUserByEmail(id)
      : await auth.getUser(id);
    return record.uid;
  } catch (cause) {
    const err = new Error(`no user found for "${id}"`);
    err.statusCode = 404;
    throw err;
  }
}

/**
 * Makes every non-burned progress item for a user due right now by setting its
 * `availableAt` to the current time. Burned items (stage 8, no `availableAt`)
 * are skipped. Writes are chunked to respect Firestore's 500-write batch cap.
 */
async function advanceReviews(userId) {
  const progress = db.collection('users').doc(userId).collection('progress');
  const snap = await progress.get();
  const now = Timestamp.now();

  const pending = snap.docs.filter((d) => {
    const data = d.data();
    return data.stage !== BURNED_STAGE && data.availableAt != null;
  });

  for (let i = 0; i < pending.length; i += 500) {
    const batch = db.batch();
    for (const d of pending.slice(i, i + 500)) {
      batch.update(d.ref, { availableAt: now });
    }
    await batch.commit();
  }

  return { advanced: pending.length, total: snap.size };
}

/**
 * Returns the user's progress docs joined with each subject's characters/type
 * so the editor can show what it is changing. Sorted by subject id.
 */
async function listProgress(userId) {
  const [progressSnap, subjectsSnap] = await Promise.all([
    db.collection('users').doc(userId).collection('progress').get(),
    db.collection(COLLECTION).get(),
  ]);

  const subjects = new Map();
  subjectsSnap.forEach((d) => {
    const data = d.data();
    subjects.set(Number.parseInt(d.id, 10), {
      characters: data.characters ?? '',
      type: data.type ?? '',
      level: data.level ?? null,
    });
  });

  const toMillis = (ts) => (ts ? ts.toMillis() : null);

  return progressSnap.docs
    .map((d) => {
      const p = d.data();
      const subject = subjects.get(p.subjectId) ?? {};
      return {
        subjectId: p.subjectId,
        characters: subject.characters ?? '',
        type: subject.type ?? '',
        level: subject.level ?? null,
        stage: p.stage ?? 0,
        startedAt: toMillis(p.startedAt),
        availableAt: toMillis(p.availableAt),
        passedAt: toMillis(p.passedAt),
        burnedAt: toMillis(p.burnedAt),
      };
    })
    .sort((a, b) => a.subjectId - b.subjectId);
}

/**
 * Moves one progress doc to a chosen SRS stage, recomputing the derived
 * scheduling fields the way the app does:
 *   - availableAt: null when burned; otherwise now (dueNow) or now + the new
 *     stage's default interval.
 *   - passedAt / burnedAt: set lazily on first reaching that state and then
 *     preserved (matches ProgressController), cleared when leaving it.
 * `startedAt` and the answer counters are left untouched.
 */
async function setProgressStage({ userId, subjectId, stage, dueNow }) {
  const id = Number(subjectId);
  if (!Number.isInteger(id) || id <= 0) {
    const err = new Error('subjectId must be a positive integer');
    err.statusCode = 400;
    throw err;
  }
  if (!Number.isInteger(stage) || stage < 0 || stage > BURNED_STAGE) {
    const err = new Error(`stage must be an integer 0–${BURNED_STAGE}`);
    err.statusCode = 400;
    throw err;
  }

  const ref = db
    .collection('users')
    .doc(userId)
    .collection('progress')
    .doc(String(id));
  const existing = await ref.get();
  if (!existing.exists) {
    const err = new Error(`no progress for subject ${id} (not yet learned)`);
    err.statusCode = 404;
    throw err;
  }
  const data = existing.data();

  const now = Timestamp.now();
  const isBurned = stage === BURNED_STAGE;
  const isPassed = stage >= PASSED_STAGE;

  let availableAt;
  if (isBurned) {
    availableAt = null;
  } else if (dueNow) {
    availableAt = now;
  } else {
    availableAt = Timestamp.fromMillis(now.toMillis() + SRS_STAGES[stage].interval);
  }

  const update = {
    stage,
    availableAt,
    passedAt: isPassed ? data.passedAt ?? now : null,
    burnedAt: isBurned ? data.burnedAt ?? now : null,
  };
  await ref.update(update);

  return {
    subjectId: id,
    stage,
    availableAt: availableAt ? availableAt.toMillis() : null,
  };
}

/** Parses and validates a posted subject, returning a clean Firestore doc. */
function buildDoc(input) {
  const errors = [];

  const id = Number(input.id);
  if (!Number.isInteger(id) || id <= 0) errors.push('id must be a positive integer');

  const type = String(input.type ?? '');
  if (!SUBJECT_TYPES.has(type)) errors.push("type must be 'kanji' or 'vocabulary'");

  const level = Number(input.level);
  if (!Number.isInteger(level) || level < 1) errors.push('level must be an integer >= 1');

  const characters = String(input.characters ?? '').trim();
  if (!characters) errors.push('characters is required');

  const meanings = {};
  for (const [lang, list] of Object.entries(input.meanings ?? {})) {
    const cleaned = (Array.isArray(list) ? list : [])
      .map((s) => String(s).trim())
      .filter(Boolean);
    if (cleaned.length) meanings[lang] = cleaned;
  }
  if (!meanings.en?.length) errors.push('at least one English meaning is required');

  // Optional study notes (mnemonics) keyed by language, like meanings but a
  // single free-form string each. Filled in lazily, so absent is normal.
  const descriptions = {};
  for (const [lang, text] of Object.entries(input.descriptions ?? {})) {
    const cleaned = String(text ?? '').trim();
    if (cleaned) descriptions[lang] = cleaned;
  }

  const readings = (Array.isArray(input.readings) ? input.readings : [])
    .map((s) => String(s).trim())
    .filter(Boolean);

  const componentSubjectIds = (
    Array.isArray(input.componentSubjectIds) ? input.componentSubjectIds : []
  )
    .map((n) => Number(n))
    .filter((n) => Number.isInteger(n) && n > 0);

  if (errors.length) {
    const err = new Error(errors.join('; '));
    err.statusCode = 400;
    throw err;
  }

  // Kanji are meaning-only; readings/components belong to vocabulary. Only
  // persist non-empty arrays so the catalogue docs stay tidy.
  const doc = { type, level, characters, meanings };
  if (Object.keys(descriptions).length) doc.descriptions = descriptions;
  if (type === 'vocabulary') {
    if (readings.length) doc.readings = readings;
    if (componentSubjectIds.length) doc.componentSubjectIds = componentSubjectIds;
  }
  return { id, doc };
}

/** Highest numeric document id currently in the collection, or 0 if empty. */
async function maxId() {
  const snap = await db.collection(COLLECTION).get();
  let max = 0;
  snap.forEach((d) => {
    const n = Number.parseInt(d.id, 10);
    if (Number.isInteger(n) && n > max) max = n;
  });
  return max;
}

function sendJson(res, status, body) {
  const payload = JSON.stringify(body);
  res.writeHead(status, {
    'content-type': 'application/json; charset=utf-8',
    'cache-control': 'no-store',
  });
  res.end(payload);
}

async function readBody(req) {
  const chunks = [];
  for await (const chunk of req) chunks.push(chunk);
  if (!chunks.length) return {};
  return JSON.parse(Buffer.concat(chunks).toString('utf8'));
}

const server = createServer(async (req, res) => {
  try {
    const url = new URL(req.url, `http://localhost:${PORT}`);

    if (req.method === 'GET' && url.pathname === '/') {
      const html = await readFile(join(__dirname, 'index.html'));
      res.writeHead(200, { 'content-type': 'text/html; charset=utf-8' });
      res.end(html);
      return;
    }

    if (req.method === 'GET' && url.pathname === '/api/next-id') {
      sendJson(res, 200, { nextId: (await maxId()) + 1 });
      return;
    }

    if (req.method === 'GET' && url.pathname === '/api/subjects') {
      const snap = await db.collection(COLLECTION).get();
      const subjects = snap.docs
        .map((d) => {
          const data = d.data();
          return {
            id: Number.parseInt(d.id, 10),
            characters: data.characters ?? '',
            type: data.type ?? '',
            level: data.level ?? null,
          };
        })
        .sort((a, b) => a.id - b.id);
      sendJson(res, 200, { subjects });
      return;
    }

    if (req.method === 'POST' && url.pathname === '/api/subjects') {
      const input = await readBody(req);
      const { id, doc } = buildDoc(input);

      const ref = db.collection(COLLECTION).doc(String(id));
      const existing = await ref.get();
      if (existing.exists && input.overwrite !== true) {
        sendJson(res, 409, {
          error: `subject ${id} already exists`,
          existing: existing.data(),
        });
        return;
      }

      await ref.set(doc);
      sendJson(res, 200, {
        id,
        characters: doc.characters,
        overwritten: existing.exists,
        nextId: (await maxId()) + 1,
      });
      return;
    }

    if (req.method === 'GET' && url.pathname === '/api/progress') {
      const userId = await resolveUserId(url.searchParams.get('user'));
      const progress = await listProgress(userId);
      sendJson(res, 200, { userId, stages: SRS_STAGES, progress });
      return;
    }

    if (req.method === 'POST' && url.pathname === '/api/progress') {
      const input = await readBody(req);
      const userId = await resolveUserId(input.user);
      const result = await setProgressStage({
        userId,
        subjectId: input.subjectId,
        stage: Number(input.stage),
        dueNow: input.dueNow === true,
      });
      sendJson(res, 200, { userId, ...result });
      return;
    }

    if (req.method === 'POST' && url.pathname === '/api/advance-reviews') {
      const input = await readBody(req);
      const userId = await resolveUserId(input.user);
      const { advanced, total } = await advanceReviews(userId);
      sendJson(res, 200, { userId, advanced, total });
      return;
    }

    sendJson(res, 404, { error: 'not found' });
  } catch (err) {
    const status = err.statusCode ?? 500;
    if (status >= 500) console.error(err);
    sendJson(res, status, { error: err.message ?? 'internal error' });
  }
});

server.listen(PORT, () => {
  console.log(`\n  Subject admin → http://localhost:${PORT}`);
  console.log(`  Project: ${PROJECT_ID}  ·  collection: ${COLLECTION}\n`);
});
