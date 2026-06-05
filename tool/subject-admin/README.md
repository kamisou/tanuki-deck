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

## Config

- `GOOGLE_APPLICATION_CREDENTIALS` — path to the service-account key (required).
- `FIREBASE_PROJECT_ID` — defaults to `kamisou-japanese-srs-app`.
- `PORT` — defaults to `4000`.
