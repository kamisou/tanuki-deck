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
import { getFirestore } from 'firebase-admin/firestore';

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

const SUBJECT_TYPES = new Set(['kanji', 'vocabulary']);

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
