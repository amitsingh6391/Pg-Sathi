/**
 * Push notifications to admins when an owner signs up or finishes onboarding.
 */
const functions = require('firebase-functions');
const admin = require('firebase-admin');

async function notifyAdmins(title, body, data = {}) {
  const db = admin.firestore();
  const adminsSnap = await db.collection('users').where('role', '==', 'admin').select().get();
  if (adminsSnap.empty) return;

  const tokenDocs = await Promise.all(
    adminsSnap.docs.map((d) => db.collection('fcm_tokens').doc(d.id).get())
  );
  const tokens = tokenDocs
    .filter((d) => d.exists && d.data().token)
    .map((d) => d.data().token);
  if (tokens.length === 0) return;

  const payload = { click_action: 'FLUTTER_NOTIFICATION_CLICK' };
  for (const [k, v] of Object.entries(data)) payload[k] = String(v);

  const result = await admin.messaging().sendEach(
    tokens.map((token) => ({
      token,
      notification: { title, body },
      data: payload,
      android: { priority: 'high', notification: { sound: 'default', channelId: 'default' } },
      apns: { payload: { aps: { sound: 'default' } }, headers: { 'apns-priority': '10' } },
    }))
  );
  console.log(`[adminNotify] ${title}: ${result.successCount}/${tokens.length} sent`);
}

/** A user becomes an owner (signed up / started onboarding). */
exports.notifyAdminOwnerSignedUp = functions.firestore
  .document('users/{userId}')
  .onWrite(async (change, context) => {
    const after = change.after.exists ? change.after.data() : null;
    const before = change.before.exists ? change.before.data() : null;
    if (!after || after.role !== 'owner' || (before && before.role === 'owner')) {
      return null;
    }
    const who = after.displayName || after.name || after.phone || context.params.userId;
    try {
      await notifyAdmins('New owner signed up', `${who} started onboarding as an owner.`, {
        type: 'admin_owner_signup',
        userId: context.params.userId,
      });
    } catch (e) {
      console.error('[adminNotify] signup failed:', e.message);
    }
    return null;
  });

/** An owner created a library (finished onboarding). */
exports.notifyAdminLibraryOnboarded = functions.firestore
  .document('libraries/{libraryId}')
  .onCreate(async (snap, context) => {
    const lib = snap.data();
    try {
      await notifyAdmins('Owner onboarded', `New library "${lib.name || 'Unnamed'}" was created.`, {
        type: 'admin_library_onboarded',
        libraryId: context.params.libraryId,
        ownerId: lib.ownerId || '',
      });
    } catch (e) {
      console.error('[adminNotify] onboarded failed:', e.message);
    }
    return null;
  });
