/* what the band and the phone know. Every number of these pages comes from here: a value for each day, a line for each day and night.
   Days are counted like everywhere: D is today. The last seven nights are the ones of the base (nights) */
const pick0 = (k, d) => { let h = 2166136261; for (const c of k + '/' + d) h = Math.imul(h ^ c.charCodeAt(0), 16777619); h = Math.imul(h ^ h >>> 13, 1274126177); return ((h ^ h >>> 16) >>> 0) / 4294967296; }, near0 = (k, d) => pick0(k, d) + pick0(k + 'b', d) - 1;
const C2 = { calm: B1, train: G1, heart: R1, sleep: V1, burn: O1 }, DAYS8 = -236;
/* the last seven days, the oldest first */
const WEEK = { rhr: [64, 61, 59, 59, 57, 57, 58], hrv: [38, 43, 47, 49, 53, 54, 52], stress: [71, 48, 31, 29, 24, 20, 23], hr: [78, 74, 72, 71, 70, 73, 70], ox: [96, 96, 97, 97, 98, 97, 97], br: [15.2, 14.8, 14.3, 14.1, 13.9, 14, 14.2], steps: [4310, 5870, 8640, 9120, 10450, 7980, 6240], dist: [1.98, 2.7, 3.98, 4.21, 4.82, 3.67, 2.87], cal: [260, 334, 498, 512, 604, 571, 412] };
const HB = me.health = {
  on: Object.fromEntries(['rhr', 'hr', 'hrv', 'ox', 'br', 'stress', 'sleep', 'steps', 'cal', 'dist'].map((k) => [k, true])), also: { sport: false, scale: false, save: false }, allow: { steps: true, dist: true, cal: true, sport: false, scale: false, save: false },
  goal: { steps: 8000 }, dec: true, /* the sleep goal as 7.5 hours, or 7 h 30 min */ line: 'hr', age: 12, empty: false, more: {}, old: {},
};
const has1 = (d) => !HB.empty && d <= D && d > DAYS8 && !(d < -7 && pick0('gone', d) < .035) && d !== -9;
const slept2 = (d) => { if (HB.empty || d > D) return null; if (nights.has(d)) return nights.get(d).v; if (d > -7 || !has1(d)) return null; if (d === -7) return 230; const q = pick0('short', d); return Math.round(454 + near0('sl', d) * 74 - (q < .1 ? 95 : 0)); };
/* what was done on a day, for the stress of the demo */
const trainedOn = (d) => !!(me.log && me.log.ofDay(d).some((w) => w.kind !== 'stretch')), didRec = (d, ks) => !!(me.rec && me.rec.list.some((x) => x.d === d && ks.includes(x.k)));
/* all: also what the person does not want to see, so a switch never changes the word of the day */
const get0 = (k, d, all) => {
  if (HB.empty || !all && !HB.on[k]) return null; if (k === 'sleep') return slept2(d); if (HB.old[k] && d === D) return null; if (!has1(d) && !(d > -7 && d <= D)) return null;
  const w = WEEK[k]; if (d <= 0 && d > -7) return w[d + 6] + (d === D && HB.more[k] || 0); if (d > 0) return Math.round((w[6] + near0(k, d) * w[6] * .06) * (k === 'dist' || k === 'br' ? 100 : 1)) / (k === 'dist' || k === 'br' ? 100 : 1);
  const s = slept2(d), bad = s === null ? 0 : clamp((430 - s) / 150, 0, 1.3), n = near0(k, d), far = -d / 236, move = Math.max(.3, 1 + near0('mv', d) * .62 - bad * .3);
  return { rhr: () => Math.round(58.4 + far * 3.2 + n * 4.2 + bad * 5), hrv: () => Math.round(50 - far * 5 + n * 9 - bad * 9), stress: () => Math.round(clamp(30 + n * 11 + bad * 38 - (trainedOn(d) ? 5 : 0) + (didRec(d, ['cold']) ? 9 : 0), 6, 92)), hr: () => Math.round(72 + far * 2 + n * 3.4 + bad * 4), ox: () => Math.round(97 + n * 1.1 - bad * .8), br: () => +(14.2 + n * .7 + bad * .9).toFixed(1), steps: () => Math.round(7600 * move / 10) * 10, dist: () => +(7600 * move / 2170).toFixed(2), cal: () => Math.round(460 * move) }[k]();
};
const usual0 = (k, n = 30, all) => { const xs = []; for (let d = D - 1; d >= D - n; d--) { const v = get0(k, d, all); if (v !== null) xs.push(v); } if (xs.length < 7) return null; const avg = xs.reduce((a, b) => a + b, 0) / xs.length, sd = Math.sqrt(xs.reduce((a, b) => a + (b - avg) ** 2, 0) / xs.length), r = k === 'br' ? 1 : 0; return { avg, lo: +(avg - sd).toFixed(r), hi: +(avg + sd).toFixed(r) }; };
const mean = (k, from, to) => { const xs = []; for (let d = from; d <= to; d++) { const v = get0(k, d); if (v !== null) xs.push(v); } return xs.length ? xs.reduce((a, b) => a + b, 0) / xs.length : null; };

/* words */
const dur = (m) => { m = Math.round(Math.abs(m)); const h = Math.floor(m / 60), r = m % 60; return h ? `${h} h${r ? ` ${r} min` : ''}` : `${r} min`; }, tiny = (m) => `${Math.floor(m / 60)}:${String(Math.round(m) % 60).padStart(2, '0')}`;
const clock2 = (m, s) => { m = ((Math.round(m) % 1440) + 1440) % 1440; const h = Math.floor(m / 60), r = m % 60; return `${h % 12 || 12}${s && !r ? '' : ':' + String(r).padStart(2, '0')} ${h < 12 ? 'AM' : 'PM'}`; };
const dayW = (d) => (d === D ? 'Today' : d === D - 1 ? 'Yesterday' : d > D - 7 ? dateOf(d).toLocaleDateString('en-US', { weekday: 'long' }) : dateOf(d).toLocaleDateString('en-US', { month: 'short', day: 'numeric' })), day1L = (d) => dateOf(d).toLocaleDateString('en-US', { weekday: 'short' })[0], dayM = (d) => dateOf(d).toLocaleDateString('en-US', { month: 'short', day: 'numeric' });
/* signed out: nothing came in after that minute */
const outM = () => (me.band === false && HB.outM != null ? HB.outM : null);
const ago1 = () => (outM() !== null ? `At ${clock2(outM())}` : HB.age < 1 ? 'Just now' : HB.age < 60 ? `${HB.age} min ago` : `${Math.round(HB.age / 60)} h ago`), nowM = () => { const x = new Date(); return Math.max(460, x.getHours() * 60 + x.getMinutes()); };
const esc2 = (t) => String(t).replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c])), km = () => me.unit === 'kg', far2 = (v) => (km() ? v * 1.609 : v);
const word3 = (v) => (v < 40 ? 'Low' : v < 65 ? 'Medium' : 'High');
/* t: title, s: short title, u: unit, f: the number as text, from: who sends it */
const from1 = (sum) => (HB.half ? 'Health Connect' : sum && me.band === false ? 'Phone' : 'Mi Band');
const KIND = {
  hr: { t: 'Heart rate', i: 'heartbeat-fill', c: R1, u: 'bpm', g: 'Heart', get from() { return from1(); }, avg: 1, info: ['60 to 100 bpm', 'Most adults at rest, one range for all adult ages', 'Mayo Clinic'] },
  rhr: { t: 'Resting heart rate', s: 'Resting heart', i: 'heart', c: R1, u: 'bpm', g: 'Heart', get from() { return from1(); }, info: ['60 to 100 bpm', 'Most adults at rest, one range for all adult ages', 'Mayo Clinic', 'Lower, Usual and Higher compare you only with your own last 30 days. Your age and BMI are not used.'] },
  hrv: { t: 'Heart rate variability', s: 'HRV', i: 'hbWave', c: R1, u: 'ms', g: 'Heart', get from() { return from1(); }, info: ['Your own range', 'It differs a lot between people', '', 'Lower, Usual and Higher compare you only with your own last 30 days.'] },
  stress: { t: 'Stress', i: 'hbStress', c: G1, u: '', g: 'Body', get from() { return from1(); }, f: word3 },
  ox: { t: 'Blood oxygen', i: 'drop-fill', c: B1, u: '%', g: 'Body', get from() { return from1(); }, info: ['95 to 100 %', 'Most healthy people', 'FDA'] },
  br: { t: 'Breathing rate', s: 'Breathing', i: 'hbWind', c: B1, u: 'a min', g: 'Body', get from() { return from1(); }, f: (v) => v.toFixed(1), info: ['12 to 20 a minute', 'Most adults at rest', 'University of Michigan Health'] },
  sleep: { t: 'Sleep', i: 'moon', c: V1, u: '', g: 'Sleep', get from() { return from1(); }, f: dur },
  steps: { t: 'Steps', i: 'hbSteps', c: G1, u: '', g: 'Activity', get from() { return from1(1); }, f: (v) => Math.round(v).toLocaleString('en-US') },
  dist: { t: 'Distance', i: 'hbPath', c: G1, get u() { return km() ? 'km' : 'mi'; }, g: 'Activity', get from() { return from1(1); }, f: (v) => far2(v).toFixed(2) },
  cal: { t: 'Active calories', i: 'hbFire', c: O1, u: 'kcal', g: 'Activity', get from() { return from1(1); }, f: (v) => Math.round(v).toLocaleString('en-US') },
};
const txt0 = (k, v) => (KIND[k].f ? KIND[k].f(v) : String(Math.round(v))), full0 = (k, v) => `${txt0(k, v)}${KIND[k].u ? ' ' + KIND[k].u : ''}`;
/* where a value stands: names and colours of the zones, which one it is in, and how far along (0 to 1 over all) */
const zoneOf = (k, v) => {
  let ns, cs, ends; if (k === 'stress') [ns, cs, ends] = [['Low', 'Medium', 'High'], [G1, Y1, O1], [0, 40, 65, 100]]; else if (k === 'ox') [ns, cs, ends] = [['Low', 'Below normal', 'Normal'], [R1, O1, G1], [84, 90, 95, 100]]; else if (k === 'br') [ns, cs, ends] = [['Slow', 'Normal', 'Fast'], [B1, G1, O1], [8, 12, 20, 26]];
  else if (k === 'rhr' || k === 'hrv') { const u = usual0(k); if (!u) return null; const w = (u.hi - u.lo) * 1.1; [ns, cs, ends] = [['Lower', 'Usual', 'Higher'], k === 'rhr' ? [B1, G1, O1] : [O1, G1, B1], [u.lo - w, u.lo, u.hi, u.hi + w]]; } else return null;
  if (v == null) return { ns, cs, i: -1, q: .5, ends }; const i = v < ends[1] ? 0 : v < ends[2] || (k !== 'ox' && v <= ends[2]) ? 1 : 2, q = (i + clamp((v - ends[i]) / (ends[i + 1] - ends[i]), .06, .94)) / 3; return { ns, cs, i, q, ends, n: ns[i], c: cs[i] };
};
/* the hours of a day for what adds up: [[minute, so far]], and how it usually goes */
const sumLine = (k, d) => {
  const v = get0(k, d); if (v === null) return null; const n = nightOf(d), end = d === D ? nowM() : 1440, up = n ? n.to : 400, hump = (m, a, w) => Math.exp(-(((m - a) / w) ** 2)), train = (me.log ? me.log.ofDay(d) : []).map((w) => [w.at, w.min]), xs = [[0, 0]]; let s = 0;
  for (let m = 15; m < end; m += 15) { if (m > up && m < 1385) s += .05 + pick0('q' + k + d, m) * .12 + hump(m, up + 62, 32) * (.7 + pick0('h1', d) * .9) + hump(m, 765, 36) * (.4 + pick0('h2', d) * .8) + hump(m, 1060, 46) * (.5 + pick0('h3', d) * 1.1) + train.reduce((a, [t, l]) => a + (m >= t && m < t + l + 15 ? .9 : 0), 0); xs.push([m, s]); }
  xs.push([end, s + .02]); const all = xs.at(-1)[1]; return xs.map(([m, y]) => [m, v * y / all]);
}, usualLine = (k) => { const L = []; for (let d = D - 1; d > D - 29; d--) { const l = sumLine(k, d); if (l) L.push(l); } return L.length < 7 ? null : Array.from({ length: 97 }, (_, i) => [i * 15, L.reduce((a, l) => a + (l[i] || l.at(-1))[1], 0) / L.length]); }, atM = (l, m) => { const i = l.findIndex((x) => x[0] >= m); if (i < 1) return l[i < 0 ? l.length - 1 : 0][1]; const [a, b] = [l[i - 1], l[i]]; return a[1] + (b[1] - a[1]) * (m - a[0]) / (b[0] - a[0] || 1); };
const inkOf = (k, v) => { if (k !== 'stress') return KIND[k].c; const z = zoneOf(k, v); return z.c || G1; };

/* ---- the night: pieces [kind, minutes]. D deep, L light, R REM, A awake */
const STAGE = { A: ['Awake', '#FF763B'], R: ['REM', '#61C7FF'], L: ['Light', '#3986F6'], D: ['Deep', '#4A50F0'] }, LANES = ['A', 'R', 'L', 'D'], NAP = '#7D6FDB';
const PLAN = [['L', 18], ['D', 34], ['L', 26], ['R', 12], ['L', 30], ['D', 26], ['L', 24], ['R', 22], ['A', 6], ['L', 36], ['D', 28], ['L', 30], ['R', 36], ['A', 8], ['L', 42], ['R', 50], ['L', 26]], nightsOf = new Map();
const nightOf = (d) => {
  const v = slept2(d); if (v === null) return null; const key = d + '/' + v; if (nightsOf.has(key)) return nightsOf.get(key); const nap = d === -6 ? 33 : 0, want = v - nap;
  let p = PLAN.map(([k, m], i) => [k, d === 0 ? m : Math.max(4, Math.round(m * (.62 + pick0('p' + i, d) * .86)))]); if (v < 400) p.splice(9, v < 320 ? 6 : 3); if (d && pick0('x', d) < .5) p.splice(3, 2); if (d && pick0('y', d) < .4) p.splice(5, 0, ['A', 5], ['L', 14]);
  const all = p.reduce((a, [k, m]) => a + (k === 'A' ? 0 : m), 0); p = p.map(([k, m]) => [k, k === 'A' ? m : Math.max(4, Math.round(m * want / all))]); const big1 = p.reduce((a, x) => (x[0] === 'L' && x[1] > a[1] ? x : a), ['L', 0]); big1[1] += want - p.reduce((a, [k, m]) => a + (k === 'A' ? 0 : m), 0);
  const all1 = p.reduce((a, x) => a + x[1], 0), from = Math.round(-52 + (d ? near0('bed', d) * 46 + (want < 300 ? 130 : 0) : 0)), sum = Object.fromEntries(LANES.map((k) => [k, p.reduce((a, x) => a + (x[0] === k ? x[1] : 0), 0)])), plain = d === -4 || HB.plain === d;
  const n = { d, v, from, to: from + all1, all: all1, p: plain ? null : p, sum, nap: nap ? [850, 850 + nap] : null, low: {} }; nightsOf.set(key, n); return n;
};
const stageAt = (n, m) => { let a = 0; for (const [k, l] of n.p) { a += l; if (m < a) return k; } return n.p.at(-1)[0]; };
/* the heart, the oxygen and the stress of a night: one number for each step of 6 minutes */
const nightLine = (n, k) => {
  if (n.low[k]) return n.low[k]; const N = Math.ceil(n.all / 6), r = get0('rhr', n.d, 1) ?? 58, xs = []; let s = 0; for (let i = 0; i <= N; i++) { const q = i / N, g = n.p ? stageAt(n, Math.min(n.all - 1, i * 6)) : 'L', w = pick0(k + n.d, i) - .5; s += (({ A: 9, R: 4, L: 0, D: -2.5 })[g] - s) * .42; xs.push(k === 'hr' ? r + 7 - 13 * Math.sin(Math.PI * clamp(q * 1.02, 0, 1)) ** 1.1 + s * .72 + w * 2.2 : k === 'ox' ? 96.6 + Math.sin(i * .7 + n.d) * .8 + w * 2.6 - (g === 'D' ? .7 : 0) : clamp(15 + s * 1.9 + w * 7 + (get0('stress', n.d, 1) ?? 25) * .16, 4, 96)); }
  return n.low[k] = xs.map((v) => (k === 'ox' ? clamp(Math.round(v), 91, 100) : Math.round(v)));
};
/* the same night with bigger steps: its lowest number is never stepped over */
const nightAt = (n, k, m, step) => { const xs = nightLine(n, k), at = (x) => clamp(Math.round((x - n.from) / 6), 0, xs.length - 1), part = xs.slice(at(m - step / 2), at(m + step / 2) + 1), lo = Math.min(...xs); return part.includes(lo) ? lo : xs[at(m)]; };
/* a whole day, one number for each 10 minutes. mean is the value of the day */
const dayLine = (k, d) => {
  const avg = get0(k, d); if (avg === null || k === 'rhr') return null; const n = nightOf(d), end = d === D ? outM() ?? nowM() : 1440, step = k === 'ox' ? 60 : 10, xs = [], train = (me.log ? me.log.ofDay(d) : []).map((w) => [w.at, w.min]), up = n ? n.to : 400; if ((k === 'hrv' || k === 'br') && !n) return null;
  for (let m = 0; m <= end; m += step) {
    const asleep = n && m < up, night1 = asleep && ['hr', 'ox', 'stress'].includes(k) ? nightAt(n, k, m, step) : 0, w = pick0(k + d, m) - .5, slow = Math.sin(m / 97 + d) * .5 + Math.sin(m / 41 + d * 2) * .5, go1 = train.reduce((a, [t, l]) => a + clamp(1 - Math.abs(m - t - l / 2) / (l / 2 + 14), 0, 1), 0), walk = Math.exp(-(((m - up - 62) / 24) ** 2)) + .6 * Math.exp(-(((m - 765) / 30) ** 2)) + .7 * Math.exp(-(((m - 1050) / 36) ** 2));
    if (k === 'hr') xs.push([m, asleep ? night1 : 74 + slow * 6 + w * 7 + walk * 30 + go1 * 62]); else if (k === 'stress') { if (!train.some(([t, l]) => m >= t - 4 && m < t + l + 12 + pick0('still', d) * 46)) xs.push([m, asleep ? night1 : avg + 4 + slow * 13 + w * 10 + train.reduce((a, [t, l]) => a + (m >= t + l ? 9 * Math.exp(-(m - t - l) / 50) : 0), 0) + 22 * Math.exp(-(((m - 690 - (d % 3) * 60) / 60) ** 2))]); } else if (k === 'ox') xs.push([m, asleep ? night1 : avg + w * 3.4]); else if (asleep) xs.push([m, k === 'hrv' ? avg + slow * 7 + w * 5 : avg + slow * .5 + w * .4]);
  }
  if (k === 'hrv' || k === 'br') { const off = avg - xs.reduce((a, x) => a + x[1], 0) / xs.length; xs.forEach((x) => { x[1] += off; }); }
  xs.forEach((x) => { x[1] = k === 'br' ? +x[1].toFixed(1) : k === 'ox' ? clamp(Math.round(x[1]), 91, 100) : k === 'stress' ? clamp(Math.round(x[1]), 3, 97) : Math.round(x[1]); }); if (k === 'hr' && d === D) xs.at(-1)[1] = 64 + (HB.more.now || 0); return xs;
};

/* ---- the day in one word, from sleep, stress, resting heart rate and HRV */
const OVER = (d) => { const s = slept2(d); if (s === null) return null; const st = get0('stress', d, 1), r = get0('rhr', d, 1), h = get0('hrv', d, 1), part = [[clamp((s - 230) / 282, 0, 1) - clamp((s - 590) / 200, 0, .3), .56]]; if (st !== null) part.push([1 - clamp((st - 14) / 62, 0, 1), .18]); for (const [k, v, way] of [['rhr', r, -1], ['hrv', h, 1]]) { const u = usual0(k, 30, 1); if (v !== null && u) part.push([clamp(.8 + way * (v - u.avg) / (u.hi - u.lo || 1) * .5, 0, 1), .13]); } const q = part.reduce((a, [v, w]) => a + v * w, 0) / part.reduce((a, x) => a + x[1], 0); return q > .9 ? 'Great' : q > .74 ? 'Good' : q > .52 ? 'Okay' : q > .2 ? 'Poor' : 'Terrible'; };
const isOn = (k) => !HB.empty && HB.on[k], tellH = () => news1('health', HB);
Object.assign(HB, { get: get0, usual: usual0, say: full0, night: nightOf });
