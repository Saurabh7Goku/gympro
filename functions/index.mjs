import { initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore, Timestamp } from 'firebase-admin/firestore';
import { getStorage } from 'firebase-admin/storage';
import { getMessaging } from 'firebase-admin/messaging';
import { HttpsError, onCall } from 'firebase-functions/v2/https';
import { onSchedule } from 'firebase-functions/v2/scheduler';
import { setGlobalOptions } from 'firebase-functions/v2';
import { logger } from 'firebase-functions';

initializeApp();
setGlobalOptions({ region: 'us-central1', maxInstances: 10 });

const db = getFirestore();
const auth = getAuth();
const deletionJobs = db.collection('accountDeletionJobs');
const weeklyReviewJobs = db.collection('weeklyReviewJobs');

export const requestAccountDeletion = onCall({ enforceAppCheck: true, timeoutSeconds: 30, maxInstances: 5 }, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in to request account deletion.');
  if (request.data?.confirmation !== 'DELETE') throw new HttpsError('invalid-argument', 'Explicit deletion confirmation is required.');

  const authTime = Number(request.auth.token.auth_time ?? 0);
  const ageSeconds = Math.floor(Date.now() / 1000) - authTime;
  if (authTime <= 0 || ageSeconds < 0 || ageSeconds > 300) {
    throw new HttpsError('failed-precondition', 'A recent sign-in is required before account deletion.');
  }

  const uid = request.auth.uid;
  const userRef = db.collection('users').doc(uid);
  const jobRef = deletionJobs.doc(uid);
  let alreadyPending = false;

  await db.runTransaction(async (transaction) => {
    const [userSnapshot, jobSnapshot] = await Promise.all([transaction.get(userRef), transaction.get(jobRef)]);
    if (!userSnapshot.exists) throw new HttpsError('not-found', 'The account profile no longer exists.');
    if (userSnapshot.get('deletionState') === 'pending') {
      alreadyPending = true;
      if (!jobSnapshot.exists) {
        transaction.set(jobRef, {
          uid,
          status: 'pending',
          attempts: 0,
          nextAttemptAt: Timestamp.now(),
          requestedAt: Timestamp.now(),
          updatedAt: Timestamp.now(),
        });
      }
      return;
    }
    transaction.update(userRef, {
      deletionState: 'pending',
      deletionRequestedAt: Timestamp.now(),
      updatedAt: Timestamp.now(),
    });
    transaction.set(jobRef, {
      uid,
      status: 'pending',
      attempts: 0,
      nextAttemptAt: Timestamp.now(),
      requestedAt: Timestamp.now(),
      updatedAt: Timestamp.now(),
    });
  });

  return { status: 'pending', requestId: uid, alreadyPending };
});

export const processAccountDeletionQueue = onSchedule({
  schedule: 'every 15 minutes',
  timeZone: 'Etc/UTC',
  timeoutSeconds: 540,
  memory: '1GiB',
  maxInstances: 1,
}, async () => {
  const now = Timestamp.now();
  const jobs = await deletionJobs.where('status', '==', 'pending').limit(50).get();
  for (const job of jobs.docs) {
    const nextAttemptAt = job.get('nextAttemptAt');
    if (nextAttemptAt instanceof Timestamp && nextAttemptAt.toMillis() > now.toMillis()) continue;
    await _processOneDeletion(job.ref, job.get('uid'));
  }
});

export const requestWeeklyReview = onCall({ enforceAppCheck: true, timeoutSeconds: 30, maxInstances: 5 }, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in to request a weekly review.');
  const userRef = db.collection('users').doc(request.auth.uid);
  const snapshot = await userRef.get();
  if (!snapshot.exists || snapshot.get('deletionState') === 'pending') throw new HttpsError('failed-precondition', 'This account cannot create a review right now.');
  const timezoneId = snapshot.get('profile.timezoneId') ?? 'Etc/UTC';
  const local = _localParts(new Date(), timezoneId);
  const endDate = local.date;
  const startDate = _mondayOf(endDate);
  const jobRef = weeklyReviewJobs.doc(`${request.auth.uid}_${startDate}`);
  await db.runTransaction(async (transaction) => {
    const existing = await transaction.get(jobRef);
    if (existing.exists) return;
    transaction.set(jobRef, {
      uid: request.auth.uid,
      weekStart: startDate,
      weekEnd: endDate,
      timezoneId,
      notify: false,
      status: 'pending',
      attempts: 0,
      requestedAt: Timestamp.now(),
      nextAttemptAt: Timestamp.now(),
    });
  });
  return { status: 'queued', weekStart: startDate };
});

export const createAndProcessWeeklyReviews = onSchedule({
  schedule: 'every 15 minutes',
  timeZone: 'Etc/UTC',
  timeoutSeconds: 540,
  memory: '1GiB',
  maxInstances: 1,
}, async () => {
  await _queueEligibleSundayReviews();
  const pending = await weeklyReviewJobs.where('status', '==', 'pending').limit(50).get();
  for (const job of pending.docs) {
    const nextAttemptAt = job.get('nextAttemptAt');
    if (nextAttemptAt instanceof Timestamp && nextAttemptAt.toMillis() > Date.now()) continue;
    await _processWeeklyReview(job.ref, job.data());
  }
});

async function _queueEligibleSundayReviews() {
  let cursor = null;
  let scanned = 0;
  while (scanned < 5000) {
    let query = db.collection('users').where('preferences.weeklyReviewEnabled', '==', true).limit(500);
    if (cursor) query = query.startAfter(cursor);
    const page = await query.get();
    if (page.empty) return;
    for (const user of page.docs) {
      scanned++;
      if (user.get('deletionState') === 'pending') continue;
      const timezoneId = user.get('profile.timezoneId') ?? 'Etc/UTC';
      let local;
      try { local = _localParts(new Date(), timezoneId); }
      catch (_) { logger.warn('Skipping weekly review with invalid timezone', { uid: user.id }); continue; }
      if (local.weekday !== 'Sun' || local.hour !== '09') continue;
      const weekStart = _mondayOf(local.date);
      const jobRef = weeklyReviewJobs.doc(`${user.id}_${weekStart}`);
      await db.runTransaction(async (transaction) => {
        const existing = await transaction.get(jobRef);
        if (existing.exists) return;
        transaction.set(jobRef, {
          uid: user.id,
          weekStart,
          weekEnd: local.date,
          timezoneId,
          notify: true,
          status: 'pending',
          attempts: 0,
          requestedAt: Timestamp.now(),
          nextAttemptAt: Timestamp.now(),
        });
      });
    }
    cursor = page.docs[page.docs.length - 1];
    if (page.docs.length < 500) return;
  }
  logger.warn('Weekly review scan reached its bounded account limit', { scanned });
}

async function _processWeeklyReview(jobRef, job) {
  const uid = job.uid;
  if (typeof uid !== 'string' || typeof job.weekStart !== 'string' || typeof job.weekEnd !== 'string') return;
  const now = Timestamp.now();
  const leaseUntil = Timestamp.fromMillis(now.toMillis() + 10 * 60 * 1000);
  let attempt = 0;
  const acquired = await db.runTransaction(async (transaction) => {
    const snapshot = await transaction.get(jobRef);
    if (!snapshot.exists || snapshot.get('status') === 'complete') return false;
    const lease = snapshot.get('leaseUntil');
    if (snapshot.get('status') === 'processing' && lease instanceof Timestamp && lease.toMillis() > now.toMillis()) return false;
    const nextAttemptAt = snapshot.get('nextAttemptAt');
    if (nextAttemptAt instanceof Timestamp && nextAttemptAt.toMillis() > now.toMillis()) return false;
    attempt = Number(snapshot.get('attempts') ?? 0) + 1;
    transaction.update(jobRef, { status: 'processing', attempts: attempt, leaseUntil, updatedAt: now });
    return true;
  });
  if (!acquired) return;

  try {
    const userRef = db.collection('users').doc(uid);
    const [workoutsSnapshot, cardioSnapshot, habitSnapshot] = await Promise.all([
      userRef.collection('workouts').where('payload.localDate', '>=', job.weekStart).where('payload.localDate', '<=', job.weekEnd).limit(250).get(),
      userRef.collection('cardioSessions').where('payload.localDate', '>=', job.weekStart).where('payload.localDate', '<=', job.weekEnd).limit(250).get(),
      userRef.collection('habitLogs').where('localDate', '>=', job.weekStart).where('localDate', '<=', job.weekEnd).limit(1000).get(),
    ]);
    const workouts = workoutsSnapshot.docs.map((doc) => doc.data().payload ?? {});
    const cardio = cardioSnapshot.docs.map((doc) => doc.data().payload ?? {});
    const habitCount = habitSnapshot.size;
    const setCount = workouts.reduce((count, workout) => count + (Array.isArray(workout.sets) ? workout.sets.length : 0), 0);
    const volumeKgReps = workouts.reduce((total, workout) => total + (Array.isArray(workout.sets)
      ? workout.sets.reduce((inner, set) => inner + Number(set.loadKg ?? 0) * Number(set.reps ?? 0), 0)
      : 0), 0);
    const cardioMinutes = Math.round(cardio.reduce((total, activity) => total + Number(activity.durationSeconds ?? 0), 0) / 60);
    const distanceKm = cardio.reduce((total, activity) => total + Number(activity.distanceKm ?? 0), 0);
    const wins = [];
    if (workouts.length > 0) wins.push(`You saved ${workouts.length} strength workout${workouts.length === 1 ? '' : 's'} and ${setCount} set${setCount === 1 ? '' : 's'}.`);
    if (cardio.length > 0) wins.push(`You logged ${cardio.length} cardio activit${cardio.length === 1 ? 'y' : 'ies'} across ${cardioMinutes} minutes${distanceKm > 0 ? ` and ${distanceKm.toFixed(1)} km` : ''}.`);
    if (habitCount > 0) wins.push(`You recorded ${habitCount} personal habit check-in${habitCount === 1 ? '' : 's'}.`);
    if (wins.length === 0) wins.push('No strength, cardio, or habit activity was logged for this week. This is a clear starting point; it does not imply anything about activity outside FitForge.');
    const tips = [
      'Choose a next-week schedule that fits the days and session lengths you selected.',
      'Record a working weight or activity effort so future comparisons use your own history.',
      'Use your readiness guidance and recovery needs when deciding whether to train.',
    ];
    const reviewRef = userRef.collection('insights').doc(`weekly_${job.weekStart}`);
    await db.runTransaction(async (transaction) => {
      const old = await transaction.get(reviewRef);
      const oldData = old.data();
      transaction.set(reviewRef, {
        schemaVersion: 1,
        createdAt: oldData?.createdAt ?? Timestamp.now(),
        updatedAt: Timestamp.now(),
        clientUpdatedAt: Timestamp.now(),
        revision: Number(oldData?.revision ?? -1) + 1,
        payload: {
          type: 'weeklyReview',
          status: 'ready',
          weekStart: job.weekStart,
          weekEnd: job.weekEnd,
          timezoneId: job.timezoneId ?? 'Etc/UTC',
          generatedAt: Timestamp.now(),
          wins,
          concerns: [],
          nextWeekFocus: workouts.length + cardio.length === 0 ? 'Start with an activity that fits your current readiness and schedule.' : 'Repeat the routines and activity patterns that worked for you, then adjust one thing at a time.',
          tips,
          stats: { strengthWorkouts: workouts.length, strengthSets: setCount, volumeKgReps: Math.round(volumeKgReps), cardioActivities: cardio.length, cardioMinutes, distanceKm: Number(distanceKm.toFixed(2)), habitCheckIns: habitCount },
          generation: 'deterministic-server-review-v1',
        },
      });
    });

    if (job.notify === true) await _sendWeeklyReviewNotification(userRef, job.weekStart);
    await jobRef.update({ status: 'complete', completedAt: Timestamp.now(), updatedAt: Timestamp.now(), leaseUntil: null, lastErrorCode: null });
  } catch (error) {
    const delayMinutes = Math.min(24 * 60, 15 * (2 ** Math.min(attempt - 1, 6)));
    const safeCode = typeof error?.code === 'string' ? error.code.slice(0, 80) : 'unknown';
    await jobRef.update({ status: 'pending', nextAttemptAt: Timestamp.fromMillis(Date.now() + delayMinutes * 60 * 1000), updatedAt: Timestamp.now(), leaseUntil: null, lastErrorCode: safeCode });
    logger.error('Weekly review will retry', { requestId: jobRef.id, attempt, errorCode: safeCode });
  }
}

async function _sendWeeklyReviewNotification(userRef, weekStart) {
  const devices = await userRef.collection('devices').get();
  const deviceDocs = devices.docs.filter((doc) => typeof doc.get('payload.fcmToken') === 'string');
  const tokens = deviceDocs.map((doc) => doc.get('payload.fcmToken')).slice(0, 500);
  if (tokens.length === 0) return;
  const response = await getMessaging().sendEachForMulticast({
    tokens,
    notification: { title: 'Your FitForge weekly review is ready', body: 'Review your saved training and activity summary.' },
    data: { route: '/insights', type: 'weekly_review', weekStart },
    android: { notification: { channelId: 'weekly_reviews', tag: `weekly_${weekStart}` } },
    apns: { headers: { 'apns-collapse-id': `weekly_${weekStart}` }, payload: { aps: { threadId: 'weekly_reviews' } } },
  });
  const invalid = [];
  response.responses.forEach((result, index) => {
    if (!result.success && ['messaging/registration-token-not-registered', 'messaging/invalid-registration-token'].includes(result.error?.code)) invalid.push(deviceDocs[index].ref);
  });
  await Promise.all(invalid.map((ref) => ref.delete()));
}

function _localParts(date, timezoneId) {
  const values = Object.fromEntries(new Intl.DateTimeFormat('en-CA', {
    timeZone: timezoneId,
    weekday: 'short', year: 'numeric', month: '2-digit', day: '2-digit',
    hour: '2-digit', minute: '2-digit', hourCycle: 'h23',
  }).formatToParts(date).map((part) => [part.type, part.value]));
  return { date: `${values.year}-${values.month}-${values.day}`, weekday: values.weekday, hour: values.hour, minute: values.minute };
}

function _mondayOf(dateString) {
  const date = new Date(`${dateString}T00:00:00Z`);
  const daysSinceMonday = (date.getUTCDay() + 6) % 7;
  date.setUTCDate(date.getUTCDate() - daysSinceMonday);
  return date.toISOString().slice(0, 10);
}

async function _processOneDeletion(jobRef, uid) {
  if (typeof uid !== 'string' || uid.length === 0) return;
  const now = Timestamp.now();
  const leaseUntil = Timestamp.fromMillis(now.toMillis() + 10 * 60 * 1000);
  let attempt = 0;

  const acquired = await db.runTransaction(async (transaction) => {
    const snapshot = await transaction.get(jobRef);
    if (!snapshot.exists || snapshot.get('status') === 'complete') return false;
    const currentLease = snapshot.get('leaseUntil');
    if (snapshot.get('status') === 'processing' && currentLease instanceof Timestamp && currentLease.toMillis() > now.toMillis()) return false;
    const scheduledAt = snapshot.get('nextAttemptAt');
    if (scheduledAt instanceof Timestamp && scheduledAt.toMillis() > now.toMillis()) return false;
    attempt = Number(snapshot.get('attempts') ?? 0) + 1;
    transaction.update(jobRef, { status: 'processing', attempts: attempt, leaseUntil, updatedAt: now });
    return true;
  });
  if (!acquired) return;

  try {
    const userRef = db.collection('users').doc(uid);
    const bucket = getStorage().bucket();
    await _deleteStoragePrefix(bucket, `users/${uid}/`);
    await db.recursiveDelete(userRef);
    try {
      await auth.deleteUser(uid);
    } catch (error) {
      if (error?.code !== 'auth/user-not-found') throw error;
    }
    await jobRef.update({ status: 'complete', completedAt: Timestamp.now(), updatedAt: Timestamp.now(), leaseUntil: null, lastErrorCode: null });
    logger.info('Account deletion completed', { requestId: jobRef.id, attempt });
  } catch (error) {
    const delayMinutes = Math.min(24 * 60, 15 * (2 ** Math.min(attempt - 1, 6)));
    const safeCode = typeof error?.code === 'string' ? error.code.slice(0, 80) : 'unknown';
    await jobRef.update({
      status: 'pending',
      nextAttemptAt: Timestamp.fromMillis(Date.now() + delayMinutes * 60 * 1000),
      updatedAt: Timestamp.now(),
      leaseUntil: null,
      lastErrorCode: safeCode,
    });
    logger.error('Account deletion will retry', { requestId: jobRef.id, attempt, errorCode: safeCode });
  }
}

async function _deleteStoragePrefix(bucket, prefix) {
  const [files] = await bucket.getFiles({ prefix });
  for (let start = 0; start < files.length; start += 100) {
    await Promise.all(files.slice(start, start + 100).map((file) => file.delete({ ignoreNotFound: true })));
  }
}
