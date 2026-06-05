# play-verifier — server-side Google Play subscription verification

A small Cloud Run service that makes subscription entitlement **authoritative on
the server** instead of trusting the app. It has two jobs:

| Endpoint | Caller | Purpose |
|----------|--------|---------|
| `POST /verify` | the Flutter app, right after a purchase/restore | Verifies a Play purchase token against the Google Play Developer API, derives the real plan + expiry, writes the entitlement to Firestore. Authenticated by the user's **Firebase ID token**. |
| `POST /pubsub/push` | Google Play, via Pub/Sub | Real-time Developer Notifications (RTDN): renewals, cancellations, grace periods, holds, refunds, expiries. Re-fetches the purchase and updates Firestore so entitlement stays correct even when the app is closed. Authenticated by a Google-signed **OIDC token**. |

The client (`lib/features/subscription`) only ever *reads* the entitlement
document; Firestore security rules forbid it from writing one, so a tampered app
cannot self-grant a subscription.

## Data flow

```
                 purchase token
   app  ──────────────────────────────►  POST /verify  ─┐
    ▲   (Authorization: Firebase ID JWT)                 │ androidpublisher
    │                                                     │ purchases.subscriptionsv2.get
    │   reads users/{uid}/subscription/current            ▼
    └──────────────────────────────────  Firestore  ◄── writes entitlement
                                              ▲
   Google Play ── RTDN ──► Pub/Sub topic ──► play-verifier POST /pubsub/push
                  (renew/cancel/refund…)      (re-fetches + rewrites entitlement)
```

Firestore documents (written only by this service via the Admin SDK):

- `users/{uid}/subscription/current` — the entitlement read model the app reads.
- `playPurchases/{sha256(purchaseToken)}` — purchaseToken → uid reverse map, so an
  RTDN (which carries only the token) can find the owning user.

## Deployed resources (project `kamisou-japanese-srs-app`)

All of the following were provisioned with `gcloud`:

- **Cloud Run service** `play-verifier` (region `southamerica-east1`), runtime
  service account `play-verifier@…` (has `roles/datastore.user`). URL:
  `https://play-verifier-746595624595.southamerica-east1.run.app`
- **Pub/Sub topic** `play-subscription-notifications` — Google Play's
  `google-play-developer-notifications@system.gserviceaccount.com` was granted
  `roles/pubsub.publisher` on it.
- **Pub/Sub push subscription** `play-subscription-push` → `…/pubsub/push`, using
  OIDC tokens minted as `pubsub-push-invoker@…`.
- **Firestore security rules** (`../../firestore.rules`) make the subscription doc
  read-only to clients.

### Environment variables

| Var | Value | Meaning |
|-----|-------|---------|
| `PACKAGE_NAME` | `br.com.kamis.japanese_srs` | Android app id passed to the Play API. |
| `PUSH_SERVICE_ACCOUNT` | `pubsub-push-invoker@…` | Identity the OIDC push token must match. |
| `PUSH_AUDIENCE` | the service URL | Expected `aud` claim of the push OIDC token. |

## ⚠️ Required one-time manual step (Play Console)

`gcloud` cannot grant Play Developer API access — you must do this in the
**Play Console** once, or every `/verify` call and RTDN fetch will fail with 403:

1. Play Console → **Users and permissions** → **Invite new user**.
2. Enter `play-verifier@kamisou-japanese-srs-app.iam.gserviceaccount.com`.
3. Grant account/app permissions: **View financial data, orders, and cancellation
   survey responses** and **Manage orders and subscriptions**.
4. (If not already linked) Play Console → **Setup → API access** → link the Google
   Cloud project `kamisou-japanese-srs-app`.

RTDN topic wiring (Play Console → **Monetization setup** → Real-time developer
notifications → `projects/kamisou-japanese-srs-app/topics/play-subscription-notifications`)
is already done.

## Redeploying

```bash
gcloud run deploy play-verifier \
  --source backend/play-verifier \
  --region southamerica-east1 \
  --project kamisou-japanese-srs-app \
  --service-account play-verifier@kamisou-japanese-srs-app.iam.gserviceaccount.com \
  --allow-unauthenticated
```

The service is public so the app can reach `/verify` with just a Firebase token;
`/pubsub/push` is protected in-process by verifying the OIDC token, so a public
URL is safe.

## Testing RTDN

Send a test notification from the Play Console (Monetization setup), or publish a
synthetic one:

```bash
gcloud pubsub topics publish play-subscription-notifications \
  --project kamisou-japanese-srs-app \
  --message '{"version":"1.0","packageName":"br.com.kamis.japanese_srs","testNotification":{"version":"1.0"}}'
# then check logs:
gcloud logging read 'resource.labels.service_name="play-verifier"' \
  --project kamisou-japanese-srs-app --freshness=5m --limit=10
```
