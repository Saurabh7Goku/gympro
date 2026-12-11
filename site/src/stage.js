// The 3D stage: an athlete, a loaded bar, and a camera that walks around them.
import {
  NeutralToneMapping, Bone, BufferAttribute, BufferGeometry, CanvasTexture, CircleGeometry, Color, CylinderGeometry, DirectionalLight, Group, HemisphereLight, LatheGeometry, MathUtils, Matrix4, Mesh,
  MeshLambertMaterial, MeshStandardMaterial, PCFShadowMap, PerspectiveCamera, PMREMGenerator, Points, PointsMaterial, RepeatWrapping, RingGeometry, Scene, ShadowMaterial, Skeleton, SkinnedMesh,
  SRGBColorSpace, Vector2, Vector3, WebGLRenderer,
} from 'three';
import { RoomEnvironment } from 'three/addons/environments/RoomEnvironment.js';
import { bind, BONES, period, poseAt, solve, WORK } from './rig.js';

const PLATES = [{ kg: 25, color: '#e3241b', text: '#fff', w: .068 }, { kg: 20, color: '#1c4be0', text: '#fff', w: .058 }, { kg: 15, color: '#ffc800', text: '#0e1230', w: .048 }, { kg: 10, color: '#0b9a56', text: '#fff', w: .038 }];
const R = .225, HALF = .655, { damp, clamp, lerp } = MathUtils, ease = (t) => t * t * t * (t * (t * 6 - 15) + 10);

function plateFace(p) {
  const s = 1024, c = document.createElement('canvas'); c.width = c.height = s;
  const g = c.getContext('2d'); g.translate(s / 2, s / 2); g.fillStyle = g.strokeStyle = p.text; g.textAlign = 'center'; g.textBaseline = 'middle';
  const arc = (text, size, r, from) => {
    g.font = `900 ${size}px Anybody`; g.fontStretch = 'expanded';
    const wide = [...text].map((ch) => g.measureText(ch).width + size * .04); let a = from - wide.reduce((x, y) => x + y, 0) / r / 2;
    [...text].forEach((ch, i) => { a += wide[i] / r / 2; g.save(); g.rotate(a); g.translate(0, -r); g.fillText(ch, 0, 0); g.restore(); a += wide[i] / r / 2; });
  };
  arc(`${p.kg} KG`, 158, 345, 0); arc('GYMPRO', 112, 345, Math.PI); g.lineWidth = 7;
  for (const k of [0, Math.PI]) { g.beginPath(); g.arc(0, 0, 345, k - .22, k + .22); g.stroke(); }
  const t = new CanvasTexture(c); t.colorSpace = SRGBColorSpace; t.anisotropy = 8; return t;
}
function plate(p, steel) {
  const g = new Group(), h = p.w / 2;
  const half = [[.026, h], [.07, h], [.072, h - .001], [.078, h - .012], [.08, h - .013], [.19, h - .013], [.192, h - .012], [.198, h - .001], [.2, h], [.217, h], [.2185, h - .0006], [.2245, h - .006], [R, h - .008]];
  const body = new Mesh(new LatheGeometry([...half.map(([x, y]) => new Vector2(x, -y)), ...half.toReversed().map(([x, y]) => new Vector2(x, y))], 72), new MeshStandardMaterial({ color: p.color, roughness: .42, envMapIntensity: .8 }));
  body.rotation.z = -Math.PI / 2; body.castShadow = body.receiveShadow = true; g.add(body); const map = plateFace(p);
  for (const k of [-1, 1]) { const f = new Mesh(new RingGeometry(.078, .192, 72), new MeshLambertMaterial({ map, transparent: true, polygonOffset: true, polygonOffsetFactor: -2 })); f.position.x = k * (h - .0125); f.rotation.y = k * Math.PI / 2; g.add(f); }
  const hub = new Mesh(new CylinderGeometry(.052, .052, p.w + .004, 40), steel); hub.rotation.z = Math.PI / 2; g.add(hub); return g;
}

function makeBar() {
  const bar = new Group(), steel = new MeshStandardMaterial({ color: '#d5dae4', metalness: 1, roughness: .24 }), dark = new MeshStandardMaterial({ color: '#0e1230', roughness: .5, metalness: .2 });
  const k = document.createElement('canvas'); k.width = k.height = 64; const g = k.getContext('2d'); g.fillStyle = '#888'; g.fillRect(0, 0, 64, 64); g.strokeStyle = '#222'; g.lineWidth = 5;
  for (let i = -64; i < 128; i += 16) { g.beginPath(); g.moveTo(i, 0); g.lineTo(i + 64, 64); g.moveTo(i + 64, 0); g.lineTo(i, 64); g.stroke(); }
  const knurl = new CanvasTexture(k); knurl.wrapS = knurl.wrapT = RepeatWrapping; knurl.repeat.set(6, 60);
  const geo = new CylinderGeometry(.0145, .0145, HALF * 2, 18, 48); geo.rotateZ(Math.PI / 2); const rest = geo.attributes.position.array.slice();
  const shaft = new Mesh(geo, new MeshStandardMaterial({ color: '#c3c9d6', metalness: 1, roughness: .36, bumpMap: knurl, bumpScale: .6 })); shaft.castShadow = true; shaft.frustumCulled = false; bar.add(shaft);
  const ends = [-1, 1].map((s) => {
    const e = new Group(), cyl = (r, w, x, m) => { const c = new Mesh(new CylinderGeometry(r, r, w, 36), m); c.rotation.z = Math.PI / 2; c.position.x = s * x; c.castShadow = true; e.add(c); return c; }; bar.add(e);
    cyl(.025, .43, .235, steel); cyl(.041, .022, .012, steel); cyl(.0252, .006, .452, dark); let x = .024;
    for (const p of PLATES) { const m = plate(p, steel); m.position.x = s * (x + p.w / 2); m.rotation.x = s < 0 ? 1 : .3; e.add(m); x += p.w + .003; }
    cyl(.045, .03, x + .016, dark); cyl(.034, .046, x + .022, dark); return { e, s };
  });
  const bend = (x, f) => -f * Math.max(0, Math.abs(x) - .25) ** 2, p = geo.attributes.position;
  /** Puts the bar at a height and depth, with [flex] of whip in it. */
  const place = (y, z, flex, roll) => {
    bar.position.set(0, y, z); for (let q = 0; q < p.array.length; q += 3) p.array[q + 1] = rest[q + 1] + bend(rest[q], flex); p.needsUpdate = true;
    for (const { e, s } of ends) { e.position.set(s * HALF, bend(HALF, flex), 0); e.rotation.set(roll, 0, s * -2 * flex * (HALF - .25)); }
  };
  return { bar, place };
}

const MUSCLES = /* glsl */`
  varying vec3 vRest; uniform float uWork[8]; uniform vec3 uHot, uVest;
  float blob(vec3 p, vec3 c, vec3 r) { return 1. - smoothstep(.95, 1.05, length((p - c) / r)); }
  float past(float at, float x) { return clamp((x - at) / max(fwidth(x), 1e-5) + .5, 0., 1.); }
  vec3 outfit(vec3 p) {
    vec3 q = vec3(abs(p.x), p.y, p.z), skin = vec3(.43, .165, .075), ink = vec3(.0065, .0078, .034); vec3 col = skin;
    float hair = 1.645 + smoothstep(-.03, .098, p.z) * .098 - smoothstep(.05, .085, q.x) * .004; col = mix(col, ink, smoothstep(hair - .002, hair + .002, p.y));
    float slack = max(0., 1.36 - p.y) * .9, arm = 1. - past(.14 + slack, q.x), neck = p.z > 0. ? 1.427 + q.x * q.x * 9. : 1.472 + q.x * q.x * 4.;
    float vest = arm * past(1.031, p.y) * (1. - past(neck, p.y)); if (q.x < .3) col = mix(col, uVest, vest);
    float shorts = past(.606, p.y) * (1. - past(1.031, p.y)) * step(q.x, .3); col = mix(col, ink, shorts); float side = 1. - past(.017, abs(p.z + .004)); if (q.x > .1) col = mix(col, uVest, side * .95 * shorts);
    float sock = (1. - past(.205, p.y)) * step(.1, p.y); col = mix(col, vec3(.86), sock);
    if (p.y < .112) { col = vec3(.9); if (p.y < .03) { col = uHot; } else if (p.z > .02 && p.z < .045) col = ink; }
    float armA = .6594, armC = .7518; vec2 a = vec2(q.x - .188, p.y - 1.425); float along = a.x * armA - a.y * armC, across = a.x * armC + a.y * armA;
    float hot = 0.;
    hot = max(hot, uWork[0] * max(blob(q, vec3(.1, 1.3, -.1), vec3(.072, .15, .09)), blob(q, vec3(.032, 1.1, -.1), vec3(.026, .085, .06))));
    hot = max(hot, uWork[1] * blob(q, vec3(.078, .915, -.12), vec3(.066, .075, .09)));
    hot = max(hot, uWork[2] * blob(q, vec3(.104, .7, -.085), vec3(.046, .14, .062)));
    hot = max(hot, uWork[3] * blob(q, vec3(.112, .7, .09), vec3(.05, .155, .07)));
    hot = max(hot, uWork[4] * blob(vec3(across, along, p.z), vec3(.04, .012, 0.), vec3(.062, .075, .085)));
    hot = max(hot, uWork[5] * blob(vec3(across, along, p.z), vec3(0., .145, -.05), vec3(.05, .085, .042)));
    hot = max(hot, uWork[6] * blob(q, vec3(.112, .38, -.06), vec3(.042, .09, .052)));
    hot = max(hot, uWork[7] * blob(q, vec3(0., 1.13, .1), vec3(.06, .1, .06)));
    return mix(col, uHot, hot);
  }`;

async function makeAthlete() {
  const buf = await (await fetch('athlete.bin')).arrayBuffer(), [V, I] = new Uint32Array(buf, 0, 2), g = new BufferGeometry();
  const raw = new Int16Array(buf, 8, V * 3), pos = new Float32Array(V * 3); for (let i = 0; i < pos.length; i++) pos[i] = raw[i] / 16000;
  const n4 = new Int8Array(buf, 8 + V * 6, V * 4), nor = new Int8Array(V * 3), w = new Uint8Array(buf, 8 + V * 14, V * 4); for (let i = 0; i < V; i++) nor.set(n4.subarray(i * 4, i * 4 + 3), i * 3);
  g.setAttribute('position', new BufferAttribute(pos, 3)); g.setAttribute('normal', new BufferAttribute(nor, 3, true)); g.setAttribute('skinIndex', new BufferAttribute(new Uint8Array(buf, 8 + V * 10, V * 4), 4)); g.setAttribute('skinWeight', new BufferAttribute(w, 4, true));
  g.setIndex(new BufferAttribute(new Uint16Array(buf, 8 + V * 18 + (V * 18 % 2), I), 1));
  const uniforms = { uWork: { value: new Array(8).fill(0) }, uHot: { value: new Color('#e3241b') }, uVest: { value: new Color('#ffffff') } };
  const mat = new MeshLambertMaterial();
  mat.onBeforeCompile = (s) => {
    Object.assign(s.uniforms, uniforms);
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying vec3 vRest;').replace('#include <begin_vertex>', '#include <begin_vertex>\nvRest = position;');
    s.fragmentShader = s.fragmentShader.replace('#include <common>', `#include <common>\n${MUSCLES}`).replace('#include <color_fragment>', '#include <color_fragment>\ndiffuseColor.rgb = outfit(vRest);');
  };
  const mesh = new SkinnedMesh(g, mat), m = new Matrix4(), ax = new Vector3(), ay = new Vector3(), az = new Vector3(), set = (out, [p, [x, y, z]]) => out.makeBasis(ax.set(...x), ay.set(...y), az.set(...z)).setPosition(...p);
  const b0 = bind(), bones = BONES.map(() => { const b = new Bone(); b.matrixAutoUpdate = false; mesh.add(b); return b; });
  mesh.bind(new Skeleton(bones, BONES.map((b) => set(new Matrix4(), b0[b]).invert())), new Matrix4()); mesh.castShadow = mesh.receiveShadow = true; mesh.frustumCulled = false;
  return { mesh, uniforms, pose: (s) => { BONES.forEach((b, i) => { set(m, s[b]); bones[i].matrix.copy(m); bones[i].matrixWorldNeedsUpdate = true; }); } };
}

// Where the camera stands in each section: angle around the athlete, height, distance,
// what it looks at, and which side of the screen the athlete takes.
const STOPS = [[14, 1.2, 6.2, .99, 0], [114, 1.1, 5.6, .8, 1], [-34, .95, 5.5, .86, -1], [24, .7, 6.7, 1.1, 1], [-64, 1.02, 5.7, .84, -1], [0, .6, 8.3, .93, 0]];
const HOT = ['#e3241b', '#ffc800', '#ffc800', '#e3241b', '#ffc800', '#e3241b'].map((c) => new Color(c));

export async function makeStage(canvas, { still, onLand }) {
  const [athlete] = await Promise.all([makeAthlete(), document.fonts.load('900 100px Anybody', '25 KGYMPRO')]);
  const renderer = new WebGLRenderer({ canvas, antialias: true, alpha: true, powerPreference: 'high-performance' });
  renderer.toneMapping = NeutralToneMapping; renderer.toneMappingExposure = 1; renderer.shadowMap.enabled = true; renderer.shadowMap.type = PCFShadowMap;
  const scene = new Scene(), camera = new PerspectiveCamera(26, 1, .1, 30), pm = new PMREMGenerator(renderer); scene.environment = pm.fromScene(new RoomEnvironment(), .03).texture; scene.environmentIntensity = .42;
  const sun = new DirectionalLight('#fff4e6', 2.5); sun.position.set(1.7, 4, 2.6); sun.castShadow = true; sun.shadow.mapSize.set(1024, 1024); sun.shadow.radius = 3; sun.shadow.bias = -.0003; sun.shadow.normalBias = .02;
  Object.assign(sun.shadow.camera, { left: -1.8, right: 1.8, top: 2.4, bottom: -1.6, near: .5, far: 9 }); scene.add(sun, new HemisphereLight('#fff', '#5b6080', .55)); const rim = new DirectionalLight('#dfe8ff', 1.9); rim.position.set(-2.5, 2.2, -3); scene.add(rim);
  const floor = new Mesh(new CircleGeometry(2.7, 40), new ShadowMaterial({ opacity: .32 })); floor.rotation.x = -Math.PI / 2; floor.receiveShadow = true; scene.add(floor);
  const { bar, place } = makeBar(); scene.add(bar, athlete.mesh);

  const N = 220, dp = new Float32Array(N * 3), dv = new Float32Array(N * 3), dg = new BufferGeometry(); dg.setAttribute('position', new BufferAttribute(dp, 3));
  const dot = document.createElement('canvas'); dot.width = dot.height = 64; const dc = dot.getContext('2d'), grad = dc.createRadialGradient(32, 32, 0, 32, 32, 32); grad.addColorStop(0, '#fff'); grad.addColorStop(1, '#fff0'); dc.fillStyle = grad; dc.fillRect(0, 0, 64, 64);
  const dm = new PointsMaterial({ size: .11, map: new CanvasTexture(dot), transparent: true, depthWrite: false, opacity: 0 }), dust = new Points(dg, dm); dust.frustumCulled = false; scene.add(dust); let dustLife = 0;
  const puff = () => { for (let i = 0; i < N; i++) { const s = i % 2 ? 1 : -1, a = Math.random() * 6.283, v = .3 + Math.random() * 1.3; dp.set([s * (HALF + .12 + Math.random() * .1), .03, .12], i * 3); dv.set([Math.cos(a) * v, .1 + Math.random() * .5, Math.sin(a) * v], i * 3); } dustLife = 1; };

  let w = 0, h = 0, cw = 0, quality = 1, u = 0, speed = 0, first = true, phase = 0, flex = 0, vflex = 0, lastY = .2255, lastV = 0, drop = still ? 0 : 1.6, vdrop = 0, landed = still, shake = 0, roll = 0, px = 0, py = 0, mx = 0, my = 0, time = 0;
  const p = {}, work = new Array(8).fill(0), hot = athlete.uniforms.uHot.value;
  const size = () => { w = innerWidth; h = canvas.clientHeight || innerHeight; cw = Math.min(w, Math.round(h * 1.36)); canvas.style.width = `${cw}px`; canvas.style.left = `${(w - cw) / 2}px`; renderer.setPixelRatio(Math.min(devicePixelRatio, 1.6) * quality); renderer.setSize(cw, h, false); }; size(); addEventListener('resize', size);
  // Keeps the motion smooth on slower machines by drawing fewer pixels. Every 40 frames it compares the pace with the last
  // try: if fewer pixels did not help (a 30 fps battery saver, say), it puts the sharpness back and leaves it alone.
  const runs = []; let before = 0, locked = false;
  const pace = (dt) => {
    if (locked || document.hidden || dt > .2) return; runs.push(dt); if (runs.length < 40) return;
    const mid = runs.sort((a, b) => a - b)[20]; runs.length = 0;
    if (before && mid > before * .88) { quality = 1; locked = true; size(); return; }
    if (mid > .0215 && quality > .55) { before = mid; quality *= .8; size(); } else before = 0;
  };
  addEventListener('pointermove', (e) => { mx = e.clientX / w - .5; my = e.clientY / h - .5; }, { passive: true });

  function frame(dt, target, fixed) {
    if (!still && fixed === undefined) pace(dt);
    if (first) { u = target; first = false; if (u > .4 && !landed) { landed = true; drop = 0; onLand(); } }
    // The page position is followed by a spring with no bounce, so wheel clicks become one even movement.
    const k = still ? 60 : 7.5, was = u; speed += (k * k * (target - u) - 2 * k * speed) * Math.min(dt, .033); u += speed * Math.min(dt, .033); if (still) u = target;
    time += dt; if (!still) phase += dt * 6.2832 / period(u) + Math.abs(u - was) * 4;
    poseAt(u, fixed ?? (still ? Math.PI : phase), p); athlete.pose(solve(p, still ? 0 : Math.sin(time * 1.7)));

    if (!landed || drop > .0005 || Math.abs(vdrop) > .01) { vdrop -= 9.8 * dt; drop += vdrop * dt; if (drop < 0) { const hard = -vdrop; drop = 0; vdrop = hard > .7 ? hard * .3 : 0; if (hard > .7) { vflex -= hard * .9; shake = Math.max(shake, hard * .0045); if (!landed) { landed = true; puff(); onLand(); } } } }
    // The bar whips with how hard it is being moved.
    const vy = (p.by - lastY) / Math.max(dt, .001), acc = clamp((vy - lastV) / Math.max(dt, .001), -8, 8); lastY = p.by; lastV = damp(lastV, vy, 20, dt); const held = p.by > .24 ? .09 : 0, sub = Math.min(dt, .033) / 2;
    if (still) flex = held; else for (let i = 0; i < 2; i++) { vflex += (-300 * (flex - held - acc * .011 * (held ? 1 : 0)) - 12 * vflex) * sub; flex += vflex * sub; }
    roll += (p.hz - (frame.hz ?? p.hz)) * 2; frame.hz = p.hz; place(p.by + drop, p.bz, flex, roll);

    const i = clamp(Math.floor(u), 0, 4), t = ease(clamp((u - i - .2) / .6, 0, 1)), a = STOPS[i], b = STOPS[i + 1], mix = (n) => lerp(a[n], b[n], t), narrow = w < 861;
    const s = t > .5 ? i + 1 : i; for (let q = 0; q < 8; q++) { work[q] = damp(work[q], WORK[s][q], still ? 1000 : 6, dt); athlete.uniforms.uWork.value[q] = work[q]; } if (Math.max(...work) < .04 || first) hot.copy(HOT[s]); else hot.lerp(HOT[s], 1 - Math.exp(-6 * dt));
    px = damp(px, still ? 0 : mx, 3, dt); py = damp(py, still ? 0 : my, 3, dt);
    const ang = mix(0) * Math.PI / 180 + px * .22, off = mix(4), wide = cw / h, room = canvas.room ?? .5, fit = Math.max(1, .5 / Math.max(.16, room - 70 / h)), far = mix(2) * (narrow ? 1.5 * lerp(1, fit, Math.abs(off)) : Math.max(1, lerp(1.3, 1, Math.abs(off)) / wide)); shake = damp(shake, 0, 8, dt); const n = time * 60;
    camera.position.set(Math.sin(ang) * far + Math.sin(n * 1.7) * shake, mix(1) - py * .35 + Math.cos(n * 2.1) * shake, Math.cos(ang) * far); camera.lookAt(0, mix(3), 0); camera.aspect = wide;
    canvas.style.transform = narrow ? "" : `translate3d(${(off * w * .225).toFixed(1)}px,0,0)`; camera.setViewOffset(cw, h, 0, h * (narrow ? lerp(.06, .5 + .06 / fit - (70 / h + room) / 2 - .035, Math.abs(off)) : lerp(0, .035, Math.abs(off))), cw, h); camera.updateProjectionMatrix();

    if (dustLife > 0) { dustLife -= dt; for (let q = 0; q < N * 3; q++) { dv[q] *= 1 - 2.4 * dt; dp[q] += dv[q] * dt; } dg.attributes.position.needsUpdate = true; dm.opacity = Math.max(0, dustLife) * .5; }
    renderer.render(scene, camera); return { u, phase };
  }
  await renderer.compileAsync(scene, camera); return { frame };
}
