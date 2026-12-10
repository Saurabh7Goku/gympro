import fs from 'node:fs/promises';
import process from 'node:process';
import { applicationDefault, initializeApp } from 'firebase-admin/app';
import { FieldValue, getFirestore } from 'firebase-admin/firestore';

const args = process.argv.slice(2);
const inputIndex = args.indexOf('--input');
if (inputIndex < 0 || !args[inputIndex + 1]) {
  throw new Error('Usage: node functions/scripts/seed_exercises.mjs --input assets/exercises/catalogue.v1.json');
}

const inputPath = args[inputIndex + 1];
const bundle = JSON.parse(await fs.readFile(inputPath, 'utf8'));
if (bundle.schemaVersion !== 1 || !Array.isArray(bundle.exercises)) throw new Error('Expected a schemaVersion 1 exercise bundle.');
if (bundle.exercises.length < 300) throw new Error(`Refusing to seed ${bundle.exercises.length} exercises; the approved release requires at least 300.`);

const ids = new Set();
const licensePattern = /^(?:CC BY-SA (?:3\.0|4\.0)|CC0 1\.0)$/;
const requiredJoints = [
  'head', 'neck', 'leftShoulder', 'rightShoulder', 'leftElbow', 'rightElbow',
  'leftWrist', 'rightWrist', 'leftHip', 'rightHip', 'leftKnee', 'rightKnee',
  'leftAnkle', 'rightAnkle', 'leftToe', 'rightToe',
];

function validPoint(point) {
  return Array.isArray(point) && point.length === 2 && point.every((value) => Number.isFinite(value) && value >= 0 && value <= 1);
}

function validateTechniqueAnimation(item) {
  const animation = item.techniqueAnimation;
  if (!animation || animation.schemaVersion !== 1 || animation.status !== 'approved') {
    throw new Error(`${item.id} needs an approved techniqueAnimation.v1 record.`);
  }
  if (!['side', 'front'].includes(animation.view) || !Number.isFinite(animation.cycleSeconds) || animation.cycleSeconds < 1 || animation.cycleSeconds > 12) {
    throw new Error(`${item.id} has an invalid animation view or cycle duration.`);
  }
  if (!Array.isArray(animation.frames) || animation.frames.length < 3 || animation.frames.length > 8) {
    throw new Error(`${item.id} animation needs 3–8 reviewed motion checkpoints.`);
  }
  const review = animation.review;
  let referenceUrl;
  try { referenceUrl = new URL(review?.referenceUrl); } catch { referenceUrl = null; }
  if (!review || typeof review.reviewerId !== 'string' || !review.reviewerId.trim() ||
      typeof review.qualifications !== 'string' || !review.qualifications.trim() ||
      typeof review.reviewedAt !== 'string' || !/T.*(?:Z|[+-]\d{2}:\d{2})$/.test(review.reviewedAt) || !Number.isFinite(Date.parse(review.reviewedAt)) || Date.parse(review.reviewedAt) > Date.now() ||
      referenceUrl?.protocol !== 'https:' || !referenceUrl.hostname) {
    throw new Error(`${item.id} animation needs reviewer identity, qualifications, date, and an HTTPS technique reference.`);
  }
  if (typeof animation.attribution !== 'string' || !animation.attribution.trim() ||
      typeof animation.license !== 'string' || !licensePattern.test(animation.license)) {
    throw new Error(`${item.id} animation needs attribution and an approved redistribution license.`);
  }
  let equipmentTypes = null;
  for (const [index, frame] of animation.frames.entries()) {
    if (typeof frame.label !== 'string' || !frame.label.trim() || typeof frame.cue !== 'string' || !frame.cue.trim() || !frame.joints || typeof frame.joints !== 'object') {
      throw new Error(`${item.id} animation frame ${index + 1} needs a label, cue, and joints.`);
    }
    for (const joint of requiredJoints) {
      if (!validPoint(frame.joints[joint])) throw new Error(`${item.id} animation frame ${index + 1} has an invalid ${joint} coordinate.`);
    }
    if (frame.equipment !== undefined && !Array.isArray(frame.equipment)) throw new Error(`${item.id} animation frame ${index + 1} equipment must be an array.`);
    const currentEquipment = (frame.equipment ?? []).map((stroke) => {
      if (!stroke || typeof stroke !== 'object' || !['barbell', 'dumbbell', 'cable', 'band'].includes(stroke.type) || !validPoint(stroke.start) || !validPoint(stroke.end)) {
        throw new Error(`${item.id} animation frame ${index + 1} has invalid equipment coordinates.`);
      }
      return stroke.type;
    });
    if (equipmentTypes === null) equipmentTypes = currentEquipment;
    else if (JSON.stringify(currentEquipment) !== JSON.stringify(equipmentTypes)) throw new Error(`${item.id} animation equipment must be consistent across frames.`);
  }
}

for (const item of bundle.exercises) {
  if (!item.id || ids.has(item.id)) throw new Error(`Missing or duplicate exercise id: ${item.id ?? '(empty)'}`);
  ids.add(item.id);
  for (const field of ['name', 'primaryMuscle', 'movementPattern', 'difficulty', 'trackingType', 'source', 'license', 'attribution']) {
    if (typeof item[field] !== 'string' || item[field].trim() === '') throw new Error(`${item.id} is missing ${field}.`);
  }
  if (!licensePattern.test(item.license)) throw new Error(`${item.id} uses an unapproved or unreviewed license: ${item.license}`);
  if (item.qualityReviewed !== true) throw new Error(`${item.id} has not been reviewed.`);
  if (!Array.isArray(item.instructions) || item.instructions.length < 2) throw new Error(`${item.id} needs at least two reviewed instruction steps.`);
  for (const key of ['aliases', 'secondaryMuscles', 'equipment', 'instructions', 'commonMistakes', 'tips', 'cautions', 'alternatives']) {
    if (!Array.isArray(item[key])) throw new Error(`${item.id}.${key} must be an array.`);
  }
  validateTechniqueAnimation(item);
}
for (const item of bundle.exercises) {
  for (const alternative of item.alternatives) {
    if (!ids.has(alternative)) throw new Error(`${item.id} references unknown alternative ${alternative}.`);
  }
}

initializeApp({ credential: applicationDefault() });
const db = getFirestore();
let batch = db.batch();
let operations = 0;
for (const item of bundle.exercises) {
  const ref = db.collection('exercises').doc(item.id);
  batch.set(ref, {...item, importedAt: FieldValue.serverTimestamp()}, {merge: true});
  operations++;
  if (operations === 450) { await batch.commit(); batch = db.batch(); operations = 0; }
}
if (operations) await batch.commit();
await db.collection('catalogueVersions').doc(bundle.catalogueVersion).set({
  schemaVersion: 1,
  importedAt: FieldValue.serverTimestamp(),
  exerciseCount: bundle.exercises.length,
  sourceManifest: bundle.provenance,
});
console.log(`Imported ${bundle.exercises.length} reviewed catalogue entries.`);
