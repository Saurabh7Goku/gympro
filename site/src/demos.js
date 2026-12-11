// The small working samples beside the athlete.
const $ = (id) => document.getElementById(id), money = new Intl.NumberFormat('en-IN'), still = matchMedia('(prefers-reduced-motion: reduce)').matches;
function count(el, to, ms = 700) {
  const from = Number(el.dataset.v ?? el.textContent.replace(/\D/g, '')), t0 = performance.now(), run = (el.run = (el.run || 0) + 1); el.dataset.v = to;
  const step = (t) => { if (el.run !== run) return; const p = still ? 1 : Math.max(0, Math.min(1, (t - t0) / ms)); el.textContent = money.format(Math.round(from + (to - from) * (1 - (1 - p) ** 4))); if (p < 1) requestAnimationFrame(step); }; requestAnimationFrame(step);
}

const people = ['Priya Nair', 'Rohan Mehta', 'Sana Khan', 'Vikram Singh', 'Ananya Iyer', 'Kabir Malhotra', 'Neha Joshi', 'Arjun Reddy', 'Divya Menon', 'Tara Pillai'], tones = ['#e3241b', '#1c4be0', '#0b7f48', '#0e1230'];
function checkins() {
  const list = $('visits'); let n = 14, at = 0, minute = 2;
  const add = () => {
    const name = people[at % people.length], li = document.createElement('li'), mark = document.createElement('i'), b = document.createElement('b'), s = document.createElement('span'); minute += 1 + (at * 7) % 4;
    mark.textContent = name.split(' ').map((w) => w[0]).join(''); mark.style.background = tones[at % 4]; b.textContent = name; s.textContent = `${6 + Math.floor(minute / 60) % 5}:${String(minute % 60).padStart(2, '0')} pm`; li.append(mark, b, s); list.prepend(li);
    while (list.children.length > 4) list.lastChild.remove(); at++;
  };
  for (let i = 0; i < 3; i++) add(); const scan = () => { add(); count($('inToday'), ++n, 300); }; $('scan').onclick = scan; return scan;
}

function fees() {
  const slips = [['Arjun Reddy', 1200, 'Monthly, UPI ref 4021 8837 1265'], ['Ishita Bose', 3200, 'Quarterly, UPI ref 6630 1192 0748'], ['Kabir Malhotra', 10500, 'Yearly, UPI ref 1187 5520 9431']], bars = $('bars'), slip = $('slip'); let i = 0, total = 48600;
  bars.innerHTML = [52, 68, 61, 74, 58, 40].map((h) => `<i style="--h:${h}"></i>`).join('');
  const show = () => { const [n, a, r] = slips[i % slips.length]; slip.className = 'slip in'; slip.innerHTML = `<strong>${n} paid ₹${money.format(a)}</strong><span>${r}</span><button class="btn small" type="button">Confirm</button>`; slip.querySelector('button').onclick = take; };
  const take = ({ currentTarget: b }) => {
    if (b.disabled) return; b.disabled = true; b.textContent = 'Confirmed'; b.classList.add('ok');
    setTimeout(() => { slip.classList.add('out'); total += slips[i % slips.length][1]; i++; count($('total'), total); bars.lastChild.style.setProperty('--h', Math.min(100, 40 + i * 14)); setTimeout(show, 430); }, 420);
  }; show();
}

function train() {
  const sets = $('sets'), go = $('finish'), note = $('last'); let at = 0, resting = 0;
  const draw = () => { sets.innerHTML = [0, 1, 2, 3].map((i) => `<i class="${i < at ? 'done' : i === at ? 'now' : ''}${i === at - 1 ? ' just' : ''}">${i + 1}</i>`).join(''); };
  go.onclick = () => {
    cancelAnimationFrame(resting); go.style.setProperty('--r', 0);
    if (at === 4) { at = 0; draw(); go.textContent = 'Finish set 1'; note.textContent = 'Last time 22 kg for 8'; return; }
    at++; draw(); if (at === 4) { go.textContent = 'Go again'; note.textContent = 'New best, 24 kg for 8'; return; }
    const t0 = performance.now(), rest = (t) => { const p = Math.max(0, Math.min(1, (t - t0) / 6000)); go.style.setProperty('--r', 100 - p * 100); note.textContent = p < 1 ? `Rest, ${Math.ceil(90 * (1 - p))} seconds left` : 'Ready when you are'; if (p < 1) resting = requestAnimationFrame(rest); }; go.textContent = `Finish set ${at + 1}`; resting = requestAnimationFrame(rest);
  }; draw();
}

function food() {
  const list = [['3 rotis', 360], ['Dal tadka', 190], ['Curd', 100], ['Banana', 105], ['Paneer', 265], ['Rice', 205]], box = $('foods'), ring = $('ring'), target = 2400; let eaten = 1100;
  for (const [n, k] of list) { const b = document.createElement('button'); b.type = 'button'; b.textContent = n; b.title = `${k} calories`; b.setAttribute('aria-pressed', 'false'); b.onclick = () => { const on = b.getAttribute('aria-pressed') !== 'true'; b.setAttribute('aria-pressed', on); eaten += on ? k : -k; ring.style.strokeDasharray = `${Math.min(100, eaten / target * 100)} 100`; count($('kcal'), target - eaten); }; box.append(b); }
  return () => { const b = box.children[1]; if (b.getAttribute('aria-pressed') !== 'true') b.click(); };
}

const moves = [['squat', 'Barbell squat', 'Quads, glutes and calves', 1], ['bench', 'Bench press', 'Chest, shoulders and triceps'], ['pulldown', 'Lat pulldown', 'Back and biceps'], ['curl', 'Barbell curl', 'Biceps'], ['raise', 'Side raise', 'Shoulders'], ['thrust', 'Hip thrust', 'Glutes and hamstrings'],
  ['press', 'Shoulder press', 'Shoulders and triceps'], ['lunge', 'Dumbbell lunge', 'Quads and glutes'], ['calf', 'Calf raise', 'Calves'], ['deadlift', 'Deadlift', 'Lower back, glutes and hamstrings', 1], ['crunch', 'Crunch', 'Abs'], ['pushup', 'Push-up', 'Chest and triceps']];
function quilt() {
  for (const [id, name, muscles, wide] of moves) {
    const li = document.createElement('li'); if (wide) li.className = 'wide';
    li.innerHTML = `<button type="button" aria-label="${name}. Trains ${muscles.toLowerCase()}"><video src="moves/${id}.mp4" poster="moves/${id}.webp" muted loop playsinline preload="none" data-loop></video><span class="tag"><b>${name}</b><span>${muscles}</span></span></button>`;
    li.firstChild.onclick = (e) => e.currentTarget.classList.toggle('open'); $('quilt').append(li);
  }
}
export function demos() { quilt(); fees(); train(); return { 1: checkins(), 4: food() }; }
