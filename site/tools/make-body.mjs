// Sculpts the athlete and saves a skinned mesh: node tools/make-body.mjs
// The body is a blend of simple volumes in a rest pose (arms out at an angle).
// Each volume belongs to a bone, and that is also where the skin weights come from.
import { writeFileSync } from 'node:fs';
import { BONES, rest } from '../src/rig.js';

const STEP = Number(process.argv[2] ?? .0105), B = Object.fromEntries(BONES.map((b, i) => [b, i]));
const { min, max, sqrt, hypot, exp, abs } = Math, J = rest;
const mix = (a, b, t) => a.map((v, i) => v + (b[i] - v) * t), add = (a, b) => a.map((v, i) => v + b[i]);

function ball([cx, cy, cz], [rx, ry, rz]) { // ellipsoid
  return (x, y, z) => { const a = x - cx, b = y - cy, c = z - cz, k0 = hypot(a / rx, b / ry, c / rz), k1 = hypot(a / (rx * rx), b / (ry * ry), c / (rz * rz)); return k1 < 1e-9 ? -min(rx, ry, rz) : k0 * (k0 - 1) / k1; };
}
function cone(a, b, r1, r2, flat = 1) { // a capsule that tapers; flat squashes it front to back
  const ba = [b[0] - a[0], b[1] - a[1], (b[2] - a[2]) / flat], l2 = ba[0] ** 2 + ba[1] ** 2 + ba[2] ** 2, rr = r1 - r2, a2 = l2 - rr * rr, il2 = 1 / l2;
  return (x, y, z) => {
    const pa = [x - a[0], y - a[1], (z - a[2]) / flat], yy = pa[0] * ba[0] + pa[1] * ba[1] + pa[2] * ba[2], zz = yy - l2;
    const q = [pa[0] * l2 - ba[0] * yy, pa[1] * l2 - ba[1] * yy, pa[2] * l2 - ba[2] * yy], x2 = q[0] ** 2 + q[1] ** 2 + q[2] ** 2, y2 = yy * yy * l2, z2 = zz * zz * l2, k = Math.sign(rr) * rr * rr * x2;
    let d; if (Math.sign(zz) * a2 * z2 > k) d = sqrt(x2 + z2) * il2 - r2; else if (Math.sign(yy) * a2 * y2 < k) d = sqrt(x2 + y2) * il2 - r1; else d = (sqrt(x2 * a2 * il2) + yy * rr) * il2 - r1;
    return d * min(1, flat);
  };
}
/** Two volumes that thicken a limb: along a to b, at t, pushed out by o. */
const on = (a, b, t, o, r) => ball(add(mix(a, b, t), o), r);

const trunk = [
  ['hips', ball([0, .965, 0], [.158, .105, .108])], ['hips', ball([.072, .915, -.052], [.09, .092, .085])], ['hips', ball([-.072, .915, -.052], [.09, .092, .085])],
  ['spine', cone([0, 1.0, .002], [0, 1.2, .004], .132, .14, .74)],
  ['chest', ball([0, 1.31, -.004], [.172, .165, .116])], ['chest', ball([.078, 1.352, .07], [.092, .066, .05])], ['chest', ball([-.078, 1.352, .07], [.092, .066, .05])],
  ['chest', ball([.118, 1.285, -.045], [.07, .13, .066])], ['chest', ball([-.118, 1.285, -.045], [.07, .13, .066])],
  ['chest', cone([.14, 1.438, -.018], [.02, 1.515, -.016], .046, .05)], ['chest', cone([-.14, 1.438, -.018], [-.02, 1.515, -.016], .046, .05)],
  ['neck', cone([0, 1.47, -.006], [0, 1.585, .012], .058, .052)],
  ['head', ball([0, 1.69, .016], [.076, .1, .094])], ['head', ball([0, 1.632, .042], [.054, .05, .056])], ['head', ball([0, 1.668, .108], [.011, .02, .014])],
  ['head', ball([.077, 1.672, .012], [.012, .024, .018])], ['head', ball([-.077, 1.672, .012], [.012, .024, .018])],
  ['head', ball([0, 1.715, -.006], [.086, .092, .1])],
];
const limbs = [];
for (const s of [1, -1]) {
  const k = s > 0 ? 'L' : 'R', sh = J['arm' + k], el = J['fore' + k], gr = J['grip' + k], hip = J['thigh' + k], kn = J['shin' + k], an = J['foot' + k], wr = mix(el, gr, .79);
  limbs.push([
    ['arm' + k, ball(add(sh, [s * .008, -.004, 0]), [.071, .077, .07])], ['arm' + k, cone(sh, el, .052, .041)], ['arm' + k, on(sh, el, .56, [0, .012, .022], [.043, .07, .037])], ['arm' + k, on(sh, el, .46, [0, -.004, -.024], [.044, .085, .036])],
    ['fore' + k, cone(el, wr, .042, .027)], ['fore' + k, on(el, wr, .25, [0, 0, .006], [.047, .07, .046])], ['fore' + k, ball(gr, [.04, .043, .043])], ['fore' + k, cone(mix(el, gr, .86), add(gr, [-s * .008, .012, .036]), .022, .016)],
  ], [
    ['thigh' + k, cone(hip, kn, .094, .058)], ['thigh' + k, on(hip, kn, .46, [s * .012, 0, .026], [.07, .15, .058])], ['thigh' + k, on(hip, kn, .5, [0, 0, -.026], [.064, .14, .052])],
    ['shin' + k, cone(kn, an, .054, .036)], ['shin' + k, on(kn, an, .27, [0, 0, -.024], [.052, .1, .05])], ['shin' + k, ball(add(kn, [0, .004, .02]), [.046, .05, .042])],
    ['foot' + k, cone(add(an, [0, -.032, -.035]), add(an, [s * .004, -.04, .145]), .046, .038)], ['foot' + k, cone(an, add(an, [0, -.03, .07]), .042, .034)], ['foot' + k, ball(add(an, [s * .004, -.05, .12]), [.05, .04, .075])],
  ]);
}

const smin = (a, b, k) => { const h = max(k - abs(a - b), 0) / k; return min(a, b) - h * h * k * .25; };
const step = (v, a, b) => { const t = min(1, max(0, (v - a) / (b - a))); return t * t * (3 - 2 * t); };
const blend = (list, x, y, z, k) => { let d = 9; for (const [, f] of list) d = smin(d, f(x, y, z), k); return d; };
/** Cloth sits a little proud of the skin, which gives a real hem. */
function cloth(x, y, z) {
  if (abs(x) > .3) return 0;
  const shorts = step(y, .598, .604) * (1 - step(y, 1.028, 1.034)), hem = (1 - step(y, .6, .82)) * .012, vest = step(y, 1.028, 1.034) * vestMask(x, y, z);
  return shorts * (.011 + hem) + vest * .006;
}
function vestMask(x, y, z) {
  const ax = abs(x), arm = 1 - step(ax, .138 + max(0, 1.36 - y) * .9, .142 + max(0, 1.36 - y) * .9), neck = z > 0 ? 1.425 + ax * ax * 9 : 1.47 + ax * ax * 4;
  return arm * (1 - step(y, neck, neck + .004));
}
function body(x, y, z) {
  let d = blend(trunk, x, y, z, .05);
  const [aL, lL, aR, lR] = limbs, left = x > -.02, right = x < .02; let a = 9, l = 9;
  if (left) { a = min(a, blend(aL, x, y, z, .03)); l = min(l, blend(lL, x, y, z, .04)); }
  if (right) { a = min(a, blend(aR, x, y, z, .03)); l = min(l, blend(lR, x, y, z, .04)); }
  d = smin(d, a, .045); d = smin(d, l, .05) - cloth(x, y, z);
  return max(d, -y); // flat soles
}

// Surface nets: one vertex per cell the surface crosses, then pulled onto the surface.
const lo = [-.78, -.02, -.2], n = [1.56, 1.86, .44].map((v) => Math.ceil(v / STEP)), [nx, ny, nz] = n, grid = new Float32Array((nx + 1) * (ny + 1) * (nz + 1)), at = (i, j, k) => i + (nx + 1) * (j + (ny + 1) * k);
for (let k = 0; k <= nz; k++) for (let j = 0; j <= ny; j++) for (let i = 0; i <= nx; i++) grid[at(i, j, k)] = body(lo[0] + i * STEP, lo[1] + j * STEP, lo[2] + k * STEP);
const id = new Int32Array(nx * ny * nz).fill(-1), cell = (i, j, k) => i + nx * (j + ny * k), pos = [], tri = [];
const grad = (x, y, z) => { const e = .0012, g = [body(x + e, y, z) - body(x - e, y, z), body(x, y + e, z) - body(x, y - e, z), body(x, y, z + e) - body(x, y, z - e)], l = hypot(...g) || 1; return g.map((v) => v / l); };
for (let k = 0; k < nz; k++) for (let j = 0; j < ny; j++) for (let i = 0; i < nx; i++) {
  const c = [0, 1, 2, 3, 4, 5, 6, 7].map((q) => grid[at(i + (q & 1), j + (q >> 1 & 1), k + (q >> 2))]); const inside = c.filter((v) => v < 0).length; if (!inside || inside === 8) continue;
  let s = [0, 0, 0], m = 0;
  for (const [a, b] of [[0, 1], [2, 3], [4, 5], [6, 7], [0, 2], [1, 3], [4, 6], [5, 7], [0, 4], [1, 5], [2, 6], [3, 7]]) if (c[a] < 0 !== c[b] < 0) { const t = c[a] / (c[a] - c[b]); for (let q = 0; q < 3; q++) { const u = a >> q & 1, v = b >> q & 1; s[q] += u + (v - u) * t; } m++; }
  id[cell(i, j, k)] = pos.length; pos.push([lo[0] + (i + s[0] / m) * STEP, lo[1] + (j + s[1] / m) * STEP, lo[2] + (k + s[2] / m) * STEP]);
}
for (let k = 1; k < nz; k++) for (let j = 1; j < ny; j++) for (let i = 1; i < nx; i++) {
  const v = grid[at(i, j, k)] < 0;
  const quad = (w, a, b, c, d) => { if (v === w < 0) return; const q = [a, b, c, d].map(([p, r, t]) => id[cell(p, r, t)]); if (v) q.reverse(); tri.push(q[0], q[1], q[2], q[0], q[2], q[3]); };
  quad(grid[at(i + 1, j, k)], [i, j - 1, k - 1], [i, j - 1, k], [i, j, k], [i, j, k - 1]);
  quad(grid[at(i, j + 1, k)], [i - 1, j, k - 1], [i, j, k - 1], [i, j, k], [i - 1, j, k]);
  quad(grid[at(i, j, k + 1)], [i - 1, j - 1, k], [i - 1, j, k], [i, j, k], [i, j - 1, k]);
}
for (const p of pos) for (let r = 0; r < 3; r++) { const d = body(...p), g = grad(...p); for (let q = 0; q < 3; q++) p[q] -= g[q] * d * .8; }
// Counter-clockwise from outside, whichever way the loop above wound them.
let flip = 0; for (let i = 0; i < 900; i += 3) { const [a, b, c] = [0, 1, 2].map((q) => pos[tri[i * 37 % tri.length - (i * 37 % tri.length) % 3 + q]]), u = b.map((v, q) => v - a[q]), w = c.map((v, q) => v - a[q]), g = grad(...a); flip += Math.sign((u[1] * w[2] - u[2] * w[1]) * g[0] + (u[2] * w[0] - u[0] * w[2]) * g[1] + (u[0] * w[1] - u[1] * w[0]) * g[2]); }
if (flip < 0) for (let i = 0; i < tri.length; i += 3) [tri[i + 1], tri[i + 2]] = [tri[i + 2], tri[i + 1]];

const all = [...trunk, ...limbs.flat()], V = pos.length, out = new ArrayBuffer(8 + V * 20 + tri.length * 2 + 2), head = new Uint32Array(out, 0, 2); head[0] = V; head[1] = tri.length;
const P = new Int16Array(out, 8, V * 3), N = new Int8Array(out, 8 + V * 6, V * 4), S = new Uint8Array(out, 8 + V * 10, V * 4), W = new Uint8Array(out, 8 + V * 14, V * 4), I = new Uint16Array(out, 8 + V * 18 + (V * 18 % 2), tri.length);
if (V > 65535) throw new Error(`${V} points is too many`);
pos.forEach((p, i) => {
  const g = grad(...p), w = new Float64Array(BONES.length);
  for (const [b, f] of all) { const side = b.at(-1); if (side === 'L' && p[0] < -.01 || side === 'R' && p[0] > .01) continue; w[B[b]] = max(w[B[b]], exp(-max(0, f(...p)) / .0125)); }
  const top = [...w].map((v, b) => [v, b]).sort((a, b) => b[0] - a[0]).slice(0, 4), sum = top.reduce((a, t) => a + t[0], 0) || 1; let left = 255;
  top.forEach(([v, b], q) => { const u = q === 3 ? left : min(left, Math.round(v / sum * 255)); left -= u; S[i * 4 + q] = b; W[i * 4 + q] = u; }); W[i * 4] += max(0, 255 - W[i * 4] - W[i * 4 + 1] - W[i * 4 + 2] - W[i * 4 + 3]);
  for (let q = 0; q < 3; q++) { P[i * 3 + q] = Math.round(p[q] * 16000); N[i * 4 + q] = Math.round(g[q] * 127); }
});
I.set(tri); writeFileSync(new URL('../static/athlete.bin', import.meta.url), Buffer.from(out));
console.log(`${V} points, ${tri.length / 3} triangles, ${(out.byteLength / 1024).toFixed(0)} KB`);
