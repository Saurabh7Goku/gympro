// The athlete's joints and the lifting sequence. Pure maths, so it runs in the
// browser and in the script that sculpts the body.
export const BONES = ['hips', 'spine', 'chest', 'neck', 'head', 'armL', 'foreL', 'armR', 'foreR', 'thighL', 'shinL', 'footL', 'thighR', 'shinR', 'footR'];
const ARM = .29, FORE = .335, THIGH = .435, SHIN = .405, ANKLE = .085, A = Math.sin(.72), C = Math.cos(.72);

/** Joint positions in the pose the body is sculpted in, in metres. */
export const rest = { hips: [0, .95, 0], spine: [0, 1.06, 0], chest: [0, 1.22, 0], neck: [0, 1.48, -.004], head: [0, 1.58, .01] };
for (const [k, s] of [['L', 1], ['R', -1]]) {
  rest['arm' + k] = [s * .188, 1.425, 0]; rest['fore' + k] = [s * (.188 + ARM * A), 1.425 - ARM * C, 0]; rest['grip' + k] = [s * (.188 + (ARM + FORE) * A), 1.425 - (ARM + FORE) * C, 0];
  rest['thigh' + k] = [s * .095, .925, 0]; rest['shin' + k] = [s * .108, .49, 0]; rest['foot' + k] = [s * .115, ANKLE, 0];
}

const add = (a, b, k = 1) => [a[0] + b[0] * k, a[1] + b[1] * k, a[2] + b[2] * k], sub = (a, b) => add(a, b, -1), dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2], cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
const unit = (a) => { const l = Math.hypot(...a) || 1; return [a[0] / l, a[1] / l, a[2] / l]; }, tilt = ([x, y, z], a) => [x, y * Math.cos(a) - z * Math.sin(a), y * Math.sin(a) + z * Math.cos(a)];

/** A turn as three axes: along the limb, and towards the side it bends to. */
const frame = (dir, pole) => { const y = unit(add([0, 0, 0], dir, -1)), x = unit(cross(y, pole)), z = cross(x, y); return [x, y, z]; };
function reach(from, to, l1, l2, pole) {
  const d = sub(to, from), n = Math.hypot(...d), r = Math.min(Math.max(n, Math.abs(l1 - l2) + .02), l1 + l2 - .0006), u = unit(d), p = unit(add(pole, u, -dot(pole, u)));
  const a = (l1 * l1 - l2 * l2 + r * r) / (2 * r), mid = add(add(from, u, a), p, Math.sqrt(Math.max(0, l1 * l1 - a * a)));
  return [mid, add(from, u, r), p];
}

// What a pose says. Hands and feet are solved from it, so they stay put.
//  hy hz    hips            lean round   torso and how much the back curves   look  head
//  by bz    bar             hold         1 when the hands are on the bar      grip  half the hand spacing
//  ex ey ez where the elbows point       zL zR  feet, front to back           tL tR  heel lift    w  stance   shrug
const base = { hy: .93, hz: 0, lean: 0, round: 0, look: 0, by: .2255, bz: .12, hold: 0, grip: .27, ex: .35, ey: 0, ez: -1, zL: 0, zR: 0, tL: 0, tR: 0, w: .14, shrug: 0 };
const pose = (o) => ({ ...base, ...o });
const stand = pose({}), down = pose({ hy: .6, hz: -.3, lean: .88, round: .06, look: -.5, hold: 1 }), hang = pose({ hy: .925, hz: -.01, by: .815, bz: .125, hold: 1 });
const load = pose({ hy: .84, hz: -.13, lean: .5, look: -.2, by: .72, bz: .115, hold: 1 }), pull = pose({ hy: .935, hz: .02, lean: -.08, by: 1.2, bz: .14, hold: 1, ex: 1, ey: .75, ez: -.25, shrug: 1, tL: .3, tR: .3, w: .15 });
const catchIt = pose({ hy: .8, hz: -.05, lean: .06, by: 1.315, bz: .14, hold: 1, ex: .8, ey: -.85, ez: .25, w: .18 }), rack = pose({ hy: .918, hz: -.005, by: 1.45, bz: .138, hold: 1, ex: .5, ey: -.35, ez: 1, w: .18 });
const squat = pose({ ...rack, hy: .5, hz: -.17, lean: .34, look: -.2, by: 1.008, bz: .125 }), top = pose({ ...rack, by: 2.045, bz: -.005, ex: 1, ey: 0, ez: .35, shrug: 1, look: .04, grip: .31, w: .16 });
const rising = pose({ ...rack, by: 1.75, bz: .145, look: -.22, ex: .9, ey: -.1, ez: .8, grip: .29, w: .17 }), behind = pose({ ...top, by: 1.76, bz: -.115, look: .3, lean: .05, ex: 1, ey: -.2, ez: -.1, grip: .34, shrug: .5 });
const split = pose({ hy: .845, hz: 0, lean: .07, by: 1.415, bz: -.098, hold: 1, grip: .36, ex: .8, ey: -1, ez: -.55, zL: .34, zR: -.36, tR: .62, w: .12 }), lunge = pose({ ...split, hy: .535, hz: .02, lean: .1, by: 1.105, bz: -.093, tR: .95 });
const step1 = pose({ ...top, hy: .925, by: 1.5, bz: -.1, grip: .35, ex: .9, ey: -.8, ez: -.4, shrug: 0, lean: .06, w: .14 });

/** The sequence. Whole numbers are the page's sections. */
const KEYS = [[-.2, stand], [.28, stand], [.6, down], [.74, down], [1, hang], [1.4, hang], [1.5, load], [1.63, pull], [1.77, catchIt], [1.89, rack], [2, rack], [2.45, rack], [2.62, rising], [2.8, top], [3, top], [3.4, top], [3.52, behind], [3.64, step1], [3.82, split], [4, split], [4.36, split], [4.52, step1], [4.66, behind], [4.84, top], [5.3, top]];
/** What each section repeats: the far end of the rep, and how long one takes. */
const REPS = [null, [hang, down, 3.6], [rack, squat, 3.5], [top, rack, 3.2, rising], [split, lunge, 3.4], null];
export const LIFTS = [['Barbell complex', 'One bar, five lifts, no rest'], ['Deadlift', 'Back, glutes and hamstrings'], ['Front squat', 'Quads and glutes'], ['Overhead press', 'Shoulders and triceps'], ['Split squat', 'Quads, glutes and calves'], ['Lockout', 'Everything']];
/** Muscles at work in each section: back, glutes, hamstrings, quads, shoulders, triceps, calves, abs. */
export const WORK = [[0, 0, 0, 0, 0, 0, 0, 0], [1, 1, 1, 0, 0, 0, 0, 0], [0, 1, 0, 1, 0, 0, 0, 0], [0, 0, 0, 0, 1, 1, 0, 0], [0, 1, 0, 1, 0, 0, 1, 0], [0, 0, 0, 0, 0, 0, 0, 0]];

// A curve through every key with no sudden changes of speed and no overshoot,
// so feet never sink through the floor.
const NAMES = Object.keys(base), T = KEYS.map((k) => k[0]), LAST = KEYS.length - 1;
const SLOPE = Object.fromEntries(NAMES.map((n) => {
  const y = KEYS.map((k) => k[1][n]), d = y.slice(1).map((v, i) => (v - y[i]) / (T[i + 1] - T[i]));
  return [n, y.map((_, i) => { if (i === 0 || i === LAST || d[i - 1] * d[i] <= 0) return 0; const a = T[i] - T[i - 1], b = T[i + 1] - T[i], p = 2 * b + a, q = b + 2 * a; return (p + q) / (p / d[i - 1] + q / d[i]); })];
}));
const smooth = (x, a, b) => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * t * (t * (t * 6 - 15) + 10); };

/** The pose at [u] along the page, with the reps at [phase]. */
export function poseAt(u, phase, out = {}) {
  const x = Math.min(T[LAST], Math.max(T[0], u)); let i = 0; while (i < LAST - 1 && x > T[i + 1]) i++;
  const h = T[i + 1] - T[i], t = (x - T[i]) / h, t2 = t * t, t3 = t2 * t, a = 2 * t3 - 3 * t2 + 1, b = t3 - 2 * t2 + t, c = 3 * t2 - 2 * t3, d = t3 - t2;
  for (const n of NAMES) out[n] = a * KEYS[i][1][n] + b * h * SLOPE[n][i] + c * KEYS[i + 1][1][n] + d * h * SLOPE[n][i + 1];
  const s = Math.round(u), rep = REPS[s];
  if (rep) {
    const on = 1 - smooth(Math.abs(u - s), s === 3 ? .16 : .12, s === 3 ? .34 : .34), r = (1 - Math.cos(phase)) / 2 * on, [from, to, , via] = rep;
    for (const n of NAMES) { out[n] += via ? (2 * r * (1 - r) * (via[n] - (from[n] + to[n]) / 2) * 1.1 + r * (to[n] - from[n])) : r * (to[n] - from[n]); }
  }
  return out;
}
export const period = (u) => REPS[Math.round(u)]?.[2] ?? 3.5;

/** Where every bone is for a pose: a point and three axes each. */
export function solve(p, breath = 0) {
  const o = {}, hips = [0, p.hy, p.hz], r0 = p.lean * .82, r1 = p.lean * .96 + p.round, r2 = p.lean * 1.08 + p.round * 1.6 - breath * .012, r3 = r2 * .72 + p.look * .5, r4 = r2 * .45 + p.look;
  const up = (a) => [[1, 0, 0], tilt([0, 1, 0], a), tilt([0, 0, 1], a)], from = (a, j, k, ang) => add(a, tilt(sub(rest[k], rest[j]), ang));
  o.hips = [hips, up(r0)]; const spine = from(hips, 'hips', 'spine', r0); o.spine = [spine, up(r1)]; const chest = from(spine, 'spine', 'chest', r1); o.chest = [chest, up(r2)];
  const neck = from(chest, 'chest', 'neck', r2); o.neck = [neck, up(r3)]; o.head = [from(neck, 'neck', 'head', r3), up(r4)];
  for (const [k, s] of [['L', 1], ['R', -1]]) {
    const sh = add(from(chest, 'chest', 'arm' + k, r2), tilt([-s * .012 * p.shrug, .04 * p.shrug + breath * .004, 0], r2));
    const free = add(sh, tilt([s * .13, -.6, .06], p.lean * .25)), bar = [s * p.grip, p.by, p.bz], hold = smooth(p.hold, 0, 1), hand = add(free, sub(bar, free), hold);
    const [el, gr, pole] = reach(sh, hand, ARM, FORE, [s * p.ex, p.ey, p.ez]); o['arm' + k] = [sh, frame(sub(el, sh), pole.map((v) => -v))]; o['fore' + k] = [el, frame(sub(gr, el), pole.map((v) => -v))];
    const hip = from(hips, 'hips', 'thigh' + k, r0), lift = p['t' + k], z = p['z' + k], ball = [s * p.w, .012, z + .115], ank = add(ball, tilt([0, ANKLE - .012, -.115], lift * 1.02));
    const toe = .16 + Math.abs(p.w - .12) * 2.2, [kn, an, kp] = reach(hip, ank, THIGH, SHIN, [s * toe, 0, 1]); o['thigh' + k] = [hip, frame(sub(kn, hip), kp)]; o['shin' + k] = [kn, frame(sub(an, kn), kp)];
    const c = Math.cos(toe * .7), q = Math.sin(toe * .7) * s, f = up(lift * 1.02).map(([x, y, zz]) => [x * c + zz * q, y, -x * q + zz * c]); o['foot' + k] = [an, f];
  }
  return o;
}
/** The same description of the sculpted pose, which the skin is bound to. */
export function bind() {
  const id = [[1, 0, 0], [0, 1, 0], [0, 0, 1]], o = {};
  for (const b of BONES) o[b] = [rest[b], id];
  for (const k of ['L', 'R']) { o['arm' + k][1] = frame(sub(rest['fore' + k], rest['arm' + k]), [0, 0, 1]); o['fore' + k][1] = frame(sub(rest['grip' + k], rest['fore' + k]), [0, 0, 1]); o['thigh' + k][1] = frame(sub(rest['shin' + k], rest['thigh' + k]), [0, 0, 1]); o['shin' + k][1] = frame(sub(rest['foot' + k], rest['shin' + k]), [0, 0, 1]); }
  return o;
}
