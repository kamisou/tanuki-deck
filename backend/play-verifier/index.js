'use strict';

/**
 * Play subscription verifier (Cloud Run).
 *
 * Two responsibilities, both authoritative — the client is never trusted to
 * decide entitlement:
 *
 *   POST /verify        Called by the app right after a purchase/restore. Auth
 *                       is the caller's Firebase ID token (Bearer). Replays the
 *                       Play purchase token against the Google Play Developer
 *                       API, derives the real plan + expiry, and writes the
 *                       entitlement to Firestore. Returns the authoritative
 *                       status to the client.
 *
 *   POST /pubsub/push   Push endpoint for Google Play Real-time Developer
 *                       Notifications (RTDN), delivered via Pub/Sub. Keeps the
 *                       entitlement fresh for renewals, cancellations, grace
 *                       periods, holds, refunds and expiries that happen while
 *                       the app is closed. Authenticated by the OIDC token the
 *                       push subscription attaches (verified here).
 *
 * Firestore layout (only this service / Admin SDK writes these; client reads
 * its own entitlement, guarded by security rules):
 *
 *   users/{uid}/subscription/current          the entitlement read model
 *   playPurchases/{sha256(purchaseToken)}     purchaseToken -> uid reverse map,
 *                                             so an RTDN (which carries only the
 *                                             token) can find the owning user.
 */

const crypto = require('crypto');
const express = require('express');
const admin = require('firebase-admin');
const { google } = require('googleapis');
const { OAuth2Client } = require('google-auth-library');

// --- Configuration (overridable via env on the Cloud Run service) ----------

const PACKAGE_NAME = process.env.PACKAGE_NAME || 'br.com.kamis.japanese_srs';

// The service account email Pub/Sub signs its OIDC push token as. Only requests
// bearing a valid Google-signed token for this identity are accepted on
// /pubsub/push.
const PUSH_SERVICE_ACCOUNT =
    process.env.PUSH_SERVICE_ACCOUNT ||
    `pubsub-push-invoker@${process.env.GOOGLE_CLOUD_PROJECT || ''}.iam.gserviceaccount.com`;

// The audience the push subscription mints its OIDC token for. Defaults to this
// service's own URL (Cloud Run sets neither automatically), so it is set
// explicitly at deploy time.
const PUSH_AUDIENCE = process.env.PUSH_AUDIENCE || '';

// --- Clients ---------------------------------------------------------------

admin.initializeApp();
const db = admin.firestore();

// Application Default Credentials on Cloud Run resolve to the service's runtime
// service account (play-verifier), which must be granted access in the Play
// Console for this call to succeed.
const androidPublisher = google.androidpublisher({
  version: 'v3',
  auth: new google.auth.GoogleAuth({
    scopes: ['https://www.googleapis.com/auth/androidpublisher'],
  }),
});

const oidcVerifier = new OAuth2Client();

const app = express();
app.use(express.json());

// --- Helpers ---------------------------------------------------------------

const tokenKey = (token) =>
    crypto.createHash('sha256').update(token).digest('hex');

/**
 * Maps a Play base plan id to the app's plan enum name. Base plans are named
 * `monthly` / `yearly` in the Play Console (see subscription_providers.dart);
 * anything else is treated as no recognised plan.
 */
function planFromBasePlanId(basePlanId) {
  switch (basePlanId) {
    case 'monthly':
      return 'monthly';
    case 'yearly':
      return 'yearly';
    default:
      return 'none';
  }
}

/**
 * Reduces a SubscriptionPurchaseV2 to the fields the app cares about.
 * https://developers.google.com/android-publisher/api-ref/rest/v3/purchases.subscriptionsv2
 */
function interpretPurchase(purchase) {
  const state = purchase.subscriptionState;
  // ACTIVE and IN_GRACE_PERIOD keep the user entitled; everything else
  // (on hold, paused, cancelled-but-expired, expired, pending) does not.
  const entitled =
      state === 'SUBSCRIPTION_STATE_ACTIVE' ||
      state === 'SUBSCRIPTION_STATE_IN_GRACE_PERIOD';

  const lineItems = purchase.lineItems || [];
  // The line item that grants access carries the expiry + the base plan.
  let expiresAt = null;
  let basePlanId = null;
  for (const item of lineItems) {
    if (item.expiryTime) {
      const t = new Date(item.expiryTime);
      if (!expiresAt || t > expiresAt) expiresAt = t;
    }
    const bp = item.offerDetails && item.offerDetails.basePlanId;
    if (bp) basePlanId = bp;
  }

  const plan = entitled ? planFromBasePlanId(basePlanId) : 'none';

  return {
    plan,
    expiresAt,
    entitled,
    state: state || 'SUBSCRIPTION_STATE_UNSPECIFIED',
    autoRenewing: Boolean(
        lineItems.some(
            (i) => i.autoRenewingPlan && i.autoRenewingPlan.autoRenewEnabled)),
    latestOrderId: purchase.latestOrderId || null,
  };
}

/** Fetches the current state of a subscription purchase from Google Play. */
function getPurchase(purchaseToken) {
  return androidPublisher.purchases.subscriptionsv2
      .get({ packageName: PACKAGE_NAME, token: purchaseToken })
      .then((res) => res.data);
}

/**
 * Writes the authoritative entitlement for [uid] and the reverse
 * purchaseToken -> uid map. Mirrors FirestoreEntitlementVerifier's document
 * shape (plan name + expiresAt Timestamp) so the existing client read path is
 * unchanged.
 */
async function writeEntitlement({ uid, purchaseToken, productId, info, source }) {
  const expiresTs = info.expiresAt
      ? admin.firestore.Timestamp.fromDate(info.expiresAt)
      : null;

  const batch = db.batch();
  batch.set(
      db.collection('users').doc(uid).collection('subscription').doc('current'),
      {
        plan: info.plan,
        expiresAt: expiresTs,
        subscriptionState: info.state,
        autoRenewing: info.autoRenewing,
        latestOrderId: info.latestOrderId,
        productId: productId || null,
        purchaseToken,
        source,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      },
      { merge: true });

  batch.set(
      db.collection('playPurchases').doc(tokenKey(purchaseToken)),
      {
        uid,
        purchaseToken,
        productId: productId || null,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      },
      { merge: true });

  await batch.commit();
}

function entitlementResponse(info) {
  return {
    plan: info.plan,
    expiresAt: info.expiresAt ? info.expiresAt.toISOString() : null,
    isActive: info.entitled && info.plan !== 'none',
    subscriptionState: info.state,
  };
}

// --- POST /verify ----------------------------------------------------------

app.post('/verify', async (req, res) => {
  // Authenticate the caller with their Firebase ID token.
  const authz = req.get('Authorization') || '';
  const idToken = authz.startsWith('Bearer ') ? authz.slice(7) : null;
  if (!idToken) {
    return res.status(401).json({ error: 'Missing Firebase ID token.' });
  }

  let uid;
  try {
    uid = (await admin.auth().verifyIdToken(idToken)).uid;
  } catch (e) {
    console.warn('verify: bad ID token:', e.message);
    return res.status(401).json({ error: 'Invalid Firebase ID token.' });
  }

  const { purchaseToken, productId } = req.body || {};
  if (!purchaseToken || typeof purchaseToken !== 'string') {
    return res.status(400).json({ error: 'purchaseToken is required.' });
  }

  try {
    const purchase = await getPurchase(purchaseToken);
    const info = interpretPurchase(purchase);
    await writeEntitlement({
      uid,
      purchaseToken,
      productId,
      info,
      source: 'verify',
    });
    return res.status(200).json(entitlementResponse(info));
  } catch (e) {
    const code = e.code || (e.response && e.response.status);
    // 400/404/410 from Play mean the token is invalid/refunded/expired — that
    // is a definitive "not entitled", not a server fault.
    if (code === 400 || code === 404 || code === 410) {
      console.warn('verify: Play rejected token for', uid, '-', e.message);
      return res.status(200).json({
        plan: 'none',
        expiresAt: null,
        isActive: false,
        subscriptionState: 'SUBSCRIPTION_STATE_EXPIRED',
      });
    }
    console.error('verify: error for', uid, '-', e);
    return res.status(502).json({ error: 'Verification failed upstream.' });
  }
});

// --- POST /pubsub/push (RTDN) ---------------------------------------------

/** Verifies the OIDC token Pub/Sub attaches to push requests. */
async function authenticatePush(req) {
  if (!PUSH_AUDIENCE) return true; // No audience configured -> skip (dev only).
  const authz = req.get('Authorization') || '';
  const token = authz.startsWith('Bearer ') ? authz.slice(7) : null;
  if (!token) return false;
  try {
    const ticket = await oidcVerifier.verifyIdToken({
      idToken: token,
      audience: PUSH_AUDIENCE,
    });
    const payload = ticket.getPayload();
    return (
        payload &&
        payload.email_verified === true &&
        payload.email === PUSH_SERVICE_ACCOUNT);
  } catch (e) {
    console.warn('push: OIDC verification failed:', e.message);
    return false;
  }
}

app.post('/pubsub/push', async (req, res) => {
  if (!(await authenticatePush(req))) {
    return res.status(401).send('Unauthorized');
  }

  const message = req.body && req.body.message;
  if (!message || !message.data) {
    // Malformed: ack so Pub/Sub stops redelivering.
    return res.status(204).end();
  }

  let notification;
  try {
    notification = JSON.parse(
        Buffer.from(message.data, 'base64').toString('utf8'));
  } catch (e) {
    console.warn('push: undecodable message:', e.message);
    return res.status(204).end();
  }

  // Test notifications (sent from the Play Console) carry no purchase.
  if (notification.testNotification) {
    console.log('push: test notification received:', notification.testNotification);
    return res.status(204).end();
  }

  const sub = notification.subscriptionNotification;
  if (!sub || !sub.purchaseToken) {
    // Voided/one-time/other notification types we don't model — ack and move on.
    return res.status(204).end();
  }

  const purchaseToken = sub.purchaseToken;
  try {
    const mapDoc =
        await db.collection('playPurchases').doc(tokenKey(purchaseToken)).get();
    if (!mapDoc.exists) {
      // No user mapped yet (RTDN can race the first /verify). The /verify call
      // is the source of truth at purchase time and will write the mapping;
      // later lifecycle events will then resolve. Ack to avoid a retry storm.
      console.warn('push: no uid for purchaseToken (will be set by /verify)');
      return res.status(204).end();
    }
    const { uid } = mapDoc.data();

    const purchase = await getPurchase(purchaseToken);
    const info = interpretPurchase(purchase);
    await writeEntitlement({
      uid,
      purchaseToken,
      productId: sub.subscriptionId,
      info,
      source: `rtdn:${sub.notificationType}`,
    });
    console.log(
        `push: updated ${uid} -> ${info.plan}/${info.state} ` +
        `(type ${sub.notificationType})`);
    return res.status(204).end();
  } catch (e) {
    // Transient (network / 5xx from Play): return 5xx so Pub/Sub redelivers.
    console.error('push: error handling notification:', e);
    return res.status(500).send('Retry');
  }
});

// --- Health ----------------------------------------------------------------

app.get('/', (_req, res) => res.status(200).send('play-verifier ok'));

const port = process.env.PORT || 8080;
app.listen(port, () => console.log(`play-verifier listening on :${port}`));
