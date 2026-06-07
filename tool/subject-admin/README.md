# Subject Admin

A tiny **local** tool for rapidly adding kanji/vocabulary to the Firestore
`subjects` catalogue. It serves a quick-entry form and writes through the
Firebase **Admin SDK**, which bypasses security rules — so the `subjects`
collection stays read-only to every app client.

> ⚠️ Runs with full project privileges. Use it only on your machine, never
> deploy it, and never commit the service-account key.

## Setup

1. **Get a service-account key**
   Firebase console → Project settings → *Service accounts* → *Generate new
   private key*. Save the JSON somewhere outside this repo.

2. **Point the Admin SDK at it**

   ```bash
   export GOOGLE_APPLICATION_CREDENTIALS=/path/to/serviceAccount.json
   # Windows PowerShell:
   #   $env:GOOGLE_APPLICATION_CREDENTIALS = "C:\path\to\serviceAccount.json"
   ```

3. **Install & run**

   ```bash
   cd tool/subject-admin
   npm install
   npm start
   ```

4. Open <http://localhost:4000>.

## Using it

- Pick **kanji** or **vocabulary**. Reading/component fields appear only for
  vocabulary (kanji are graded on meaning only).
- The **ID** field is pre-filled with the next free id and auto-advances after
  each save; override it to edit an existing subject.
- **Meanings** and **readings** are comma-separated. English meaning is
  required; Portuguese is optional.
- *Add & next* saves and clears the form (keeping type & level) so you can keep
  typing entries back-to-back.

Re-using an existing id returns a `409` unless you intend to overwrite. The doc
shape written matches what the app's `FirestoreSubjectDataSource` reads.

### Editing progress

The **Edit progress** section loads a user's learned subjects (by UID or email)
and lets you move any one to a different SRS stage:

- Pick a **stage** (Apprentice I … Burned) and hit **Save** per row.
- **Due now** schedules the next review for right now; left unchecked, the next
  review is set to *now + the new stage's default interval* (Burned has none).
- `passedAt` / `burnedAt` are set the first time the item reaches Guru / Burned
  and preserved afterwards, and `startedAt` plus the answer counters are left
  untouched — mirroring the app's `ProgressController`.

Only subjects the user has already learned (i.e. with an existing
`users/{uid}/progress/{subjectId}` doc) show up; saving a stage to a subject
with no progress doc returns `404`.

## Config

- `GOOGLE_APPLICATION_CREDENTIALS` — path to the service-account key (required).
- `FIREBASE_PROJECT_ID` — defaults to `kamisou-japanese-srs-app`.
- `PORT` — defaults to `4000`.
