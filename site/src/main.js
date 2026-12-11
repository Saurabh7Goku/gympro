import { demos } from './demos.js';
import { LIFTS } from './rig.js';

const still = matchMedia('(prefers-reduced-motion: reduce)').matches, root = document.documentElement.style, $ = (q) => document.querySelector(q);
const auto = demos(), scenes = [...document.querySelectorAll('.scene')], links = [...document.querySelectorAll('.top nav a')], label = $('.now'), h1 = $('.hero h1');
const INK = '#0e1230', WHITE = '#ffffff', tones = [['#eef1f6', INK], ['#e3241b', WHITE], ['#1c4be0', WHITE], ['#ffc800', INK], ['#0b8f50', WHITE], ['#eef1f6', INK]].map(([b, on]) => [b.match(/\w\w/g).map((x) => parseInt(x, 16)), on]);

// Loops play only while they are on screen.
const films = new IntersectionObserver((es) => es.forEach(({ target, isIntersecting }) => { if (isIntersecting && !still) target.play().catch(() => {}); else target.pause(); }), { rootMargin: '120px' });
document.querySelectorAll('video[data-loop]').forEach((v) => { films.observe(v); if (still) v.parentElement.addEventListener('click', () => (v.paused ? v.play() : v.pause())); });

// The headline is heavy type on a spring. The bar lands and it gives.
const type = { w: 58, v: 0, goal: 58 }, land = () => { type.goal = 74; type.v += 460; };

const mid = (el) => el.offsetTop + el.offsetHeight / 2; let mids = [], end = 0;
const measure = () => { if (!$('#stage')) return; mids = scenes.map(mid); end = scenes[5].offsetTop + scenes[5].offsetHeight; $('#stage').room = 1 - (Math.max(...scenes.slice(1, 5).map((s) => s.querySelector('.copy').offsetHeight)) + 34) / innerHeight; }; measure(); addEventListener('resize', measure); document.fonts.ready.then(measure);
/** Where the page is between sections: 0 is the top, 1 the deadlift, 5 the lockout. */
function where() {
  const y = scrollY + innerHeight / 2; let i = 0; while (i < 4 && y > mids[i + 1]) i++;
  return Math.max(0, Math.min(5, i + (y - mids[i]) / (mids[i + 1] - mids[i])));
}

let flat = null, stage = null, now = -1, last = 0, u = null;
function paint() {
  const i = Math.min(4, Math.floor(u)), t = Math.max(0, Math.min(1, (u - i - .42) / .16)), a = tones[i], b = tones[i + 1], past = scrollY > end - innerHeight * .5;
  const bg = `rgb(${a[0].map((v, k) => Math.round(v + (b[0][k] - v) * t))})`, on = past ? WHITE : t > .5 ? b[1] : a[1]; if (bg !== paint.bg) document.body.style.backgroundColor = paint.bg = bg; if (on !== paint.on) root.setProperty('--on', paint.on = on);
  const s = Math.round(u), shown = Math.abs(u - s) < (s === 0 ? .45 : .35) || s === 5 ? s : -1;
  if (shown !== paint.shown) { paint.shown = shown; scenes.forEach((x, k) => x.classList.toggle('on', k === shown)); }
  if (s !== now) {
    now = s; label.classList.remove('in'); void label.offsetWidth; label.innerHTML = `<b>${LIFTS[s][0]}</b><span>${LIFTS[s][1]}</span>`; label.classList.add('in'); document.body.classList.toggle('flip', s === 2 || s === 4);
    clearInterval(paint.t); if (s === 1 && !still) { let k = 0; paint.t = setInterval(() => { auto[1](); if (++k > 8) clearInterval(paint.t); }, 1900); } if (s === 4 && !paint.fed) { paint.fed = true; setTimeout(auto[4], 900); }
  }
  if (flat && paint.shot !== s) { paint.shot = s; flat.forEach((x, k) => x.classList.toggle('on', k === s)); }
  const here = past ? '#movements' : '#' + scenes[s].id; if (here !== paint.here) { paint.here = here; links.forEach((l) => l.classList.toggle('here', l.hash === here)); }
  label.classList.toggle('show', !past && s > 0 && s < 5); $('.top').classList.toggle('away', scrollY > $('.movements').offsetTop + 60);
}
function tick(t) {
  const dt = Math.min(.05, (t - last) / 1000 || .016); last = t; const goal = where(), seen = scrollY < end;
  if (stage && seen) u = stage.frame(dt, goal).u; else u = goal; paint();
  if (u < .9 && (Math.abs(type.v) > .05 || Math.abs(type.goal - type.w) > .05 || u !== tick.u)) { tick.u = u; for (let i = 0; i < 2; i++) { type.v += ((type.goal - type.w) * 170 - type.v * 10) * dt / 2; type.w += type.v * dt / 2; } const w = Math.max(54, Math.min(150, type.w)); const step = w.toFixed(0); if (step !== tick.w) h1.style.setProperty('--w', tick.w = step); h1.style.transform = `translateY(${(u * -26).toFixed(2)}vh) scaleY(${(1 + (type.goal - w) * .007).toFixed(3)})`; }
  requestAnimationFrame(tick);
}
if (still) type.w = type.goal = 74;
requestAnimationFrame(tick);
import('./stage.js').then((m) => m.makeStage($('#stage'), { still, onLand: land })).then((s) => { stage = s; if (still) land(); }).catch((e) => { console.warn(e); land(); pictures(); });

// Browsers without 3D get a still picture of each lift in the same place.
function pictures() {
  document.body.classList.add('flat'); $('#stage').remove(); const box = document.createElement('div'); box.id = 'lifts';
  box.innerHTML = scenes.map((_, i) => `<img src="lifts/${i}.webp" alt="" ${i ? 'loading="lazy"' : ''}>`).join(''); document.body.prepend(box);
  flat = [...box.children]; paint.shot = -1;
}

// The step numbers widen as they arrive.
const steps = [...document.querySelectorAll('.start li')];
new IntersectionObserver((es) => es.forEach((e) => { if (e.isIntersecting) steps.forEach((s, i) => { const t0 = performance.now() + i * 160, go = (t) => { const p = Math.max(0, Math.min(1, (t - t0) / 900)); s.style.setProperty('--in', still ? 1 : 1 - (1 - p) ** 4); if (p < 1) requestAnimationFrame(go); }; requestAnimationFrame(go); }); }), { threshold: .4 }).observe($('.start ol'));
