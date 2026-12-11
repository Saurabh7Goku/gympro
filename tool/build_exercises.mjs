// Builds assets/exercises/library.json from free-exercise-db records and wger clips.
// Usage: node tool/build_exercises.mjs <free-exercise-db dist/exercises.json> <photo dir> <clip dir> <clip metadata json>
import fs from 'fs';
import { MOVES, OWN } from './moves_map.mjs';
const [,, src, photoDir, clipDir, clipMeta] = process.argv;
const raw = JSON.parse(fs.readFileSync(src));
const clips = JSON.parse(fs.readFileSync(clipMeta));

// wger exercise id -> free-exercise-db id. Only the same movement is paired.
const CLIP = {
  12: 'Thigh_Adductor', 73: 'Barbell_Bench_Press_-_Medium_Grip', 75: 'Dumbbell_Bench_Press',
  81: 'One-Arm_Dumbbell_Row', 82: 'Seated_Bent-Over_Rear_Delt_Raise', 83: 'Bent_Over_Barbell_Row', 91: 'Barbell_Curl',
  92: 'Dumbbell_Bicep_Curl', 95: 'Standing_Biceps_Cable_Curl', 161: 'Bent-Arm_Dumbbell_Pullover', 184: 'Barbell_Deadlift',
  194: 'Dips_-_Chest_Version', 205: 'Dumbbell_Lunges', 211: 'Standing_Dumbbell_Triceps_Extension', 222: 'Face_Pull',
  238: 'Dumbbell_Flyes', 246: 'EZ-Bar_Skullcrusher', 256: 'Front_Dumbbell_Raise', 257: 'Front_Barbell_Squat',
  272: 'Hammer_Curls', 275: 'Cable_Hammer_Curls_-_Rope_Attachment', 294: 'Barbell_Hip_Thrust', 348: 'Side_Lateral_Raise',
  355: 'Wide-Grip_Lat_Pulldown', 365: 'Lying_Leg_Curls', 366: 'Seated_Leg_Curl', 367: 'Standing_Leg_Curl', 371: 'Leg_Press',
  380: 'Leverage_Iso_Row', 465: 'Preacher_Curl', 475: 'Pullups', 507: 'Stiff-Legged_Dumbbell_Deadlift', 512: 'Seated_Cable_Rows',
  537: 'Incline_Dumbbell_Press', 538: 'Barbell_Incline_Bench_Press_-_Medium_Grip', 543: 'Machine_Shoulder_Military_Press',
  566: 'Seated_Barbell_Military_Press', 567: 'Dumbbell_Shoulder_Press', 572: 'Dumbbell_Shrug',
  584: 'One_Arm_Dumbbell_Preacher_Curl', 590: 'Seated_Calf_Raise', 615: 'Barbell_Squat', 622: 'Standing_Calf_Raises',
  630: 'Sumo_Deadlift', 655: 'Tricep_Dumbbell_Kickback', 659: 'Triceps_Overhead_Extension_with_Rope', 687: 'Standing_Military_Press',
  693: 'Upright_Barbell_Row', 802: 'Barbell_Walking_Lunge', 1192: 'Dumbbell_Alternate_Bicep_Curl', 1270: 'Low_Cable_Crossover',
  1480: 'Lying_Dumbbell_Tricep_Extension', 1513: 'Cable_Rope_Overhead_Triceps_Extension',
  1593: 'Smith_Single-Leg_Split_Squat', 1660: 'Incline_Cable_Chest_Press', 1690: 'Incline_Cable_Flye', 1691: 'Cable_Crossover',
  1694: 'Machine_Bench_Press', 1706: 'Split_Squat_with_Dumbbells', 1726: 'Straight-Arm_Pulldown', 1731: 'Front_Cable_Raise',
  1747: 'Smith_Machine_Squat', 1748: 'Thigh_Abductor', 1773: 'Leverage_Incline_Chest_Press', 1775: 'Reverse_Machine_Flyes',
  1900: 'Triceps_Pushdown_-_Rope_Attachment',
  2669: 'Bent_Over_Two-Dumbbell_Row',
};
const moveFor = Object.fromEntries(Object.entries(MOVES).flatMap(([k, ids]) => ids.split(' ').map(id => [id, k])));

const GROUP = { abdominals: 'core', chest: 'chest', lats: 'back', 'middle back': 'back', 'lower back': 'back', traps: 'back',
  shoulders: 'shoulders', biceps: 'biceps', triceps: 'triceps', forearms: 'forearms', glutes: 'glutes', quadriceps: 'quads',
  hamstrings: 'hamstrings', calves: 'calves', adductors: 'hips', abductors: 'hips', neck: 'neck' };
const EQUIP = { 'body only': 'Bodyweight', machine: 'Machine', dumbbell: 'Dumbbell', barbell: 'Barbell', cable: 'Cable',
  kettlebells: 'Kettlebell', bands: 'Band', 'medicine ball': 'Medicine ball', 'exercise ball': 'Stability ball',
  'e-z curl bar': 'EZ bar', 'foam roll': 'Foam roller', other: 'Other' };

// First match wins, so specific families come before broad ones.
const FAMILY = [
  ['roll', e => e.equipment === 'foam roll'],
  ['stretch', e => e.category === 'stretching'],
  ['cardio', e => e.category === 'cardio'],
  ['power', e => e.category === 'olympic weightlifting' || /\b(snatch|clean|jerk|swing|push press)\b/i.test(e.name)],
  ['jump', e => e.category === 'plyometrics'],
  ['carry', e => /walk(?!ing lunge)|carry|yoke|sled|drag(?! curl)|tire|stone|log lift|keg|conan/i.test(e.name) && !/lunge/i.test(e.name)],
  ['neck', e => e.primaryMuscles[0] === 'neck'],
  ['wrist', e => e.primaryMuscles[0] === 'forearms'],
  ['pushup', e => /push-?\s?ups?/i.test(e.name)],
  ['plank', e => /plank|rollout|roll-?out|bird|dead bug|hollow|ab wheel|bridge(?!.*barbell)/i.test(e.name) && e.primaryMuscles[0] === 'abdominals'],
  ['twist', e => e.primaryMuscles[0] === 'abdominals' && /twist|oblique|side|russian|wood|rotation|windmill|bicycle/i.test(e.name)],
  ['legraise', e => e.primaryMuscles[0] === 'abdominals' && /leg|knee|hip|pike|reverse crunch|flutter|scissor/i.test(e.name)],
  ['crunch', e => e.primaryMuscles[0] === 'abdominals'],
  ['thrust', e => /thrust|glute bridge|butt lift|hip raise|hip lift/i.test(e.name)],
  ['hinge', e => /deadlift|good morning|pull[- ]through|hyperextension|back extension|rack pull|stiff|superman/i.test(e.name)],
  ['lunge', e => /lunge|split squat|step-?up|side split/i.test(e.name)],
  ['legpress', e => /leg press/i.test(e.name) && e.primaryMuscles[0] !== 'calves'],
  ['calf', e => e.primaryMuscles[0] === 'calves'],
  ['squat', e => /squat/i.test(e.name)],
  ['legext', e => /leg extension/i.test(e.name)],
  ['legcurl', e => e.primaryMuscles[0] === 'hamstrings'],
  ['hipside', e => ['adductors', 'abductors'].includes(e.primaryMuscles[0])],
  ['glute', e => e.primaryMuscles[0] === 'glutes'],
  ['squat', e => e.primaryMuscles[0] === 'quadriceps'],
  ['dip', e => /\bdips?\b/i.test(e.name)],
  ['shrug', e => /shrug|upright/i.test(e.name) || e.primaryMuscles[0] === 'traps'],
  ['pullover', e => /pullover|straight-arm/i.test(e.name)],
  ['fly', e => e.primaryMuscles[0] === 'chest' && /fly|flye|butterfly|crossover|iron cross/i.test(e.name)],
  ['bench', e => e.primaryMuscles[0] === 'chest' || (/bench press|floor press/i.test(e.name))],
  ['triceps', e => e.primaryMuscles[0] === 'triceps'],
  ['curl', e => e.primaryMuscles[0] === 'biceps'],
  ['rear', e => e.primaryMuscles[0] === 'shoulders' && /rear|reverse|face pull|external|internal|cuban|rotation|bent/i.test(e.name)],
  ['raise', e => e.primaryMuscles[0] === 'shoulders' && /raise|lateral|front|laterals|scaption|circles/i.test(e.name)],
  ['ohp', e => e.primaryMuscles[0] === 'shoulders'],
  ['pulldown', e => /pulldown|pull-?\s?ups?|pullups|chin/i.test(e.name)],
  ['row', e => ['lats', 'middle back'].includes(e.primaryMuscles[0])],
  ['hinge', e => e.primaryMuscles[0] === 'lower back'],
  ['general', () => true],
];

const POPULAR = ['Barbell_Squat','Barbell_Bench_Press_-_Medium_Grip','Barbell_Deadlift','Standing_Military_Press','Pullups','Bent_Over_Barbell_Row',
  'Pushups','Plank','Dumbbell_Bench_Press','Wide-Grip_Lat_Pulldown','Seated_Cable_Rows','Dumbbell_Shoulder_Press','Side_Lateral_Raise',
  'Barbell_Curl','Triceps_Pushdown','Leg_Press','Romanian_Deadlift','Lying_Leg_Curls','Leg_Extensions','Standing_Calf_Raises','Barbell_Hip_Thrust',
  'Dumbbell_Lunges','Bodyweight_Squat','Crunches','Hanging_Leg_Raise','Goblet_Squat','Face_Pull','Hammer_Curls','Dips_-_Chest_Version',
  'One-Arm_Dumbbell_Row','Incline_Dumbbell_Press','Dumbbell_Flyes','Russian_Twist','Mountain_Climbers','Cable_Crossover','Preacher_Curl',
  'Hyperextensions_Back_Extensions','Dumbbell_Shrug','Seated_Calf_Raise','Thigh_Abductor','Thigh_Adductor','Seated_Palm-Up_Barbell_Wrist_Curl'];

const byId = new Map(raw.map(e => [e.id, e]));
const clipFor = {};
for (const [w, id] of Object.entries(CLIP)) {
  if (!byId.has(id)) { console.warn('no exercise for clip', w, clips[w]?.name, id); continue; }
  if (!fs.existsSync(`${clipDir}/${w}.mp4`)) { console.warn('clip file missing', w); continue; }
  clipFor[id] = +w;
}
for (const p of POPULAR) if (!byId.has(p)) console.warn('popular id not found', p);

const clean = s => s.replace(/\s+/g, ' ').replace(/^\d+[.)]\s*/, '')
  // Asides about other pages, figures or stances that are not part of this app.
  .replace(/\s*\((?:note|see)[^)]*\)\.?/gi, '').replace(/\bTip:\s*/g, '').trim();
// Long paragraphs become short steps, broken only between sentences.
const split = s => {
  const out = [];
  for (const x of s.match(/[^.!?]+(?:[.!?]+(?=\s|$)|[.!?][^\s]*)*\s*/g) || [s]) {
    const last = out.length - 1;
    if (last >= 0 && (out[last] + x).trim().length <= 190) out[last] += x; else out.push(x);
  }
  return out.map(x => x.trim()).filter(x => /[a-z]/i.test(x));
};
const out = [];
for (const e of raw) {
  // Every exercise must have real motion to show.
  if (!moveFor[e.id] && !clipFor[e.id]) continue;
  if (!fs.existsSync(`${photoDir}/${e.id}.webp`)) { console.warn('no photo', e.id); continue; }
  const steps = e.instructions.map(clean).filter(s => s && !/^(tips?|variations?|caution|note):?/i.test(s)).flatMap(split);
  if (!steps.length) continue;
  const timed = /plank|hold|stretch|isometric|wall sit/i.test(e.name) || ['stretching', 'cardio'].includes(e.category) || e.equipment === 'foam roll';
  const pop = POPULAR.indexOf(e.id);
  const rec = { id: e.id, n: e.name.replace(/ - Medium Grip$/, '').replace(/^Pullups$/, 'Pull-ups').replace(/^Pushups$/, 'Push-ups').replace(/^Side Bridge$/, 'Side plank').replace(/^Air Bike$/, 'Bicycle crunch').replace(/^One-Arm Kettlebell Swings$/, 'Kettlebell swing'), g: GROUP[e.primaryMuscles[0]] || 'core',
    p: e.primaryMuscles, s: e.secondaryMuscles, eq: EQUIP[e.equipment] || 'Other', l: e.level, c: e.category,
    f: FAMILY.find(([, t]) => t(e))[0], st: steps };
  if (e.equipment == null) rec.eq = timed || ['plyometrics', 'stretching', 'cardio'].includes(e.category) ? 'Bodyweight' : 'Other';
  if (timed) rec.t = 1;
  if (clipFor[e.id]) rec.v = clipFor[e.id];
  if (moveFor[e.id]) rec.m = moveFor[e.id];
  if (pop >= 0) rec.r = pop;
  out.push(rec);
}
for (const e of OWN) {
  out.push({ id: e.id, n: e.n, g: GROUP[e.p[0]], p: e.p, s: e.s, eq: e.eq, l: e.l, c: e.c, f: e.f, st: e.st, ...(e.t ? { t: 1 } : {}), m: moveFor[e.id], x: 1 });
}
out.sort((a, b) => (a.r ?? 999) - (b.r ?? 999) || (b.v ? 1 : 0) - (a.v ? 1 : 0) || a.n.localeCompare(b.n));
fs.writeFileSync(new URL('../assets/exercises/library.json', import.meta.url), JSON.stringify({ version: 3, exercises: out }));
const count = k => out.reduce((m, e) => (m[e[k]] = (m[e[k]] || 0) + 1, m), {});
console.log(out.length, 'exercises,', out.filter(e => e.v).length, 'with clips'); console.log(count('g'), count('f'), count('eq'));
