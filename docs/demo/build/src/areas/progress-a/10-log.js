/* every workout of Alex, set by set. All numbers of these pages are counted from it, so a change in one place shows everywhere.
   A workout: {id, d (day, 0 is today), n (own name), kind: 'course', 'own' or 'stretch', at (minute of the day), min, hr, kcal, mood: [sleep, energy], x: [{m (move), sets: [{k (kind), r (reps), r2 (reps of the other side), w (lb), s (seconds), mi}], note}]} */
const HOLDS = /\b(Plank|Hold|Hang|Stretch|Pose)$/i, RUNS = new Set(['outdoor-run', 'outdoor-cycling', 'swim', 'jump-rope']);
const extraMove = (id, n, m, s) => ({ id, n, m, s, e: 'Bodyweight', d: 'Beginner', steps: [], img: id });
const moveAt = (id, n) => moveOf(id) || (id === 'squat' ? extraMove('6YUfHPL', 'Squat', 'quads', ['glutes', 'hamstrings']) : extraMove(id, n, 'quads', ['glutes', 'hamstrings']));
const isRun = (m) => RUNS.has(m.id), isHold = (m) => HOLDS.test(m.n), isStretch = (m) => /Stretch|Pose/.test(m.n);
/* done one side at a time: two numbers, left and right. The weaker side counts for a record */
const isSided = (m) => /Split Squat|Lunge|Pistol|Single-|Archer|Concentration|Side (Bend|Lying|Plank Hip)|Hip Extension/.test(m.n) && !isHold(m), both = (x) => { if (isSided(x.m)) x.sets.forEach((s) => { if (s.r && s.r2 == null) s.r2 = s.r; }); return x; }, reps2 = (s) => (s.r2 == null ? s.r : `${s.r}/${s.r2}`);
const onlyRuns = (w) => w.x.length > 0 && w.x.every((x) => isRun(x.m)), runMin = (w) => Math.max(1, Math.round(w.x.flatMap((x) => x.sets).reduce((a, s) => a + (s.s || 0), 0) / 60));
const COPY = (w) => (w ? JSON.parse(JSON.stringify(w, (k, v) => (k === 'm' && v && v.id ? v.id : v)), (k, v) => (k === 'm' && typeof v === 'string' ? moveAt(v) : v)) : null);
const r5 = (v) => Math.round(v / 5) * 5, one = (r, w, k = 'Working') => ({ k, r, w }), hold1 = (s) => ({ k: 'Working', s });
let seed = 7, ids = 0; const dice = () => { seed = (seed * 16807) % 2147483647; return seed / 2147483647; };
/* wday: 0 is Monday. col: the same in the week of the person (Settings: week starts Mon, Sat, Sun) */
const wday = (d) => (dateOf(d).getDay() + 6) % 7, WSTART = () => [6, 1, 0][me.weekStart || 0], col = (d) => (dateOf(d).getDay() + WSTART()) % 7, LETTERS = () => [...'SMTWTFS'].map((_, i) => 'SMTWTFS'[(i - WSTART() + 7) % 7]), PLANNED = [0, 2, 4];
const courseMoves = (lv) => atLevel(Math.max(1, lv)).all.map((a) => { const m = moveAt(a.id, a.n), s = / s$/.test(a.d.replace(NB, ' ')); return { m, sets: [0, 1].map(() => (s ? hold1(a.num) : one(a.num))) }; });
const lift3 = (id, top, reps, drop = 10) => ({ m: moveAt(id), sets: reps.map((r, i) => one(r, top - drop * (reps.length - 1 - i))) });
/* q: 0 at the first workout, 1 now */
const PLANS = {
  upper: (q) => ({ n: 'Upper body', kind: 'own', min: 41, x: [lift3('EIeI8Vf', r5(95 + 40 * q), [8, 8, 6]), lift3('close-grip-lat-pulldown', r5(70 + 40 * q), [10, 10, 9], 5), lift3('3d7wHyd', r5(15 + 10 * q), [10, 10], 0), lift3('NbVPDMW', r5(10 + 10 * q), [12, 10], 0)] }),
  lower: (q) => ({ n: 'Lower body', kind: 'own', min: 44, x: [lift3('ila4NZS', r5(135 + 50 * q), [5, 5, 5], 20), lift3('7zdxRTl', r5(120 + 60 * q), [12, 12, 12], 0), lift3('ktsFQAZ', r5(50 + 30 * q), [15, 15], 0), { m: moveAt('uWpxD4v'), sets: [one(Math.round(8 + 6 * q)), one(Math.round(7 + 5 * q))] }] }),
  push: (q) => ({ n: 'Push day', kind: 'own', min: 38, x: [lift3('EIeI8Vf', r5(85 + 40 * q), [10, 10, 8], 5), lift3('3TZduzM', r5(65 + 30 * q), [8, 8], 5), lift3('DsgkuIt', r5(10 + 5 * q), [12, 12], 0), { m: moveAt('9WTm7dq'), sets: [one(Math.round(5 + 6 * q)), one(Math.round(4 + 5 * q))] }] }),
  run: (q) => ({ n: '', kind: 'own', min: Math.round(22 + 8 * q), x: [{ m: moveAt('outdoor-run'), up: 0, sets: [{ k: 'Working', mi: +(1.8 + 1.2 * q).toFixed(1), s: Math.round(22 + 8 * q) * 60 }] }] }),
  stretch: () => ({ n: '', kind: 'stretch', min: 12, x: ['childs-pose', 'hamstring-stretch', 'cobra-stretch'].map((id) => ({ m: moveAt(id), sets: [hold1(40), hold1(40)] })) }),
};
let LOG = []; const AWAY = new Map(), OFFS = { trained: ['done', G1, 'Trained'], ill: ['fever', R1, 'Sick'], travel: ['plane', B1, 'Travel'], hurt: ['bandaid', A1, 'Injury'], rest: ['bed', W1, 'Rest'] };
/* backwards from yesterday: the last six planned days done, the seventh missed */
{
  const days = []; let p = 0; for (let d = -1; days.length < 115 && d > -400; d--) { const k = wday(d), old = d < -20; if (PLANNED.includes(k)) { p++; if (p === 7 || p === 21 || p === 22 || p === 46 || (p > 60 && dice() < .05)) { if (p === 21) AWAY.set(d, 'travel'); if (p === 22) AWAY.set(d, 'travel'); if (p === 46) AWAY.set(d, 'ill'); continue; } days.push(d); } else if (old && k === 5 && dice() < .48) days.push(d); }
  const z = days.at(-1); let fri = 0, sat = 0; days.forEach((d, i) => {
    const q = 1 - (d / z), n = 115 - i, k = wday(d); let w;
    if (k === 4) w = PLANS[q < .12 ? 'push' : ['upper', 'lower'][fri++ % 2]](q); else if (k === 5) w = PLANS[['run', 'push', 'run', 'stretch'][sat++ % 4]](q); else w = { n: '', kind: 'course', min: 12 + Math.round(dice() * 5), x: courseMoves(Math.floor(n / 4) + 1) };
    const g = w.kind === 'own'; LOG.push({ id: ++ids, d, at: k > 4 ? 625 + Math.round(dice() * 50) : 1080 + Math.round(dice() * 34), hr: d > -150 ? Math.round(g ? 122 + dice() * 14 : 112 + dice() * 12) : 0, kcal: Math.round(w.min * (g ? 6.9 : 6.1)), mood: dice() < .7 ? [3 + Math.round(dice() * 2), 2 + Math.round(dice() * 3)] : [0, 0], ...w, min: w.min + (g ? Math.round(dice() * 6) - 3 : 0) }); if (onlyRuns(w)) LOG.at(-1).min = runMin(w);
  });
  LOG.forEach((w, i) => w.x.forEach((x) => { both(x); const s = x.sets.at(-1); if (i % 3 === 0 && s.r2 > 3) s.r2--; }));
  const up = LOG.find((w) => w.n === 'Upper body'); if (up) { up.x[0].note = 'Set 3 · felt easy'; up.photos = ['back', 'calm']; }
}
const FIRST = () => Math.min(D, ...LOG.map((w) => w.d)), ofDay = (d) => LOG.filter((w) => w.d === d).sort((a, b) => a.at - b.at), within = (a, z) => LOG.filter((w) => w.d >= a && w.d <= z);
const sumOf = (xs, f) => xs.reduce((a, x) => a + f(x), 0), minutes = (ws) => sumOf(ws, (w) => w.min), setsOf = (w) => sumOf(w.x, (x) => (isRun(x.m) ? 0 : x.sets.filter((s) => s.k !== 'Warm-up').length)), lifted = (w) => sumOf(w.x, (x) => sumOf(x.sets, (s) => (s.w && s.k !== 'Warm-up' ? s.w * (s.r + (s.r2 || 0)) : 0)));
/* minutes for each muscle: a muscle that only helps counts half */
const perMuscle = (ws) => { const o = Object.fromEntries(Object.keys(MUSCLE).map((k) => [k, 0])); ws.forEach((w) => { const all = sumOf(w.x, (x) => x.sets.length) || 1; w.x.forEach((x) => { const t = w.min * x.sets.length / all; o[x.m.m] += t; x.m.s.forEach((k) => { o[k] += t / 2; }); }); }); return o; };
const setsPer = (ws) => { const o = Object.fromEntries(Object.keys(MUSCLE).map((k) => [k, 0])); ws.forEach((w) => w.x.forEach((x) => { if (isRun(x.m) || isStretch(x.m)) return; const n = x.sets.filter((s) => s.k !== 'Warm-up').length; o[x.m.m] += n; x.m.s.forEach((k) => { o[k] += n / 2; }); })); return o; };
const ZONE = { chest: 'Chest', back: 'Back', trapezius: 'Back', lowerback: 'Back', shoulders: 'Shoulders', biceps: 'Arms', triceps: 'Arms', forearm: 'Arms', abdomen: 'Core', obliques: 'Core', quads: 'Legs', hamstrings: 'Legs', glutes: 'Legs', calves: 'Legs' }, ZONES = ['Chest', 'Back', 'Shoulders', 'Arms', 'Core', 'Legs'];
const zonesOf = (ws) => { const o = {}; Object.entries(perMuscle(ws)).forEach(([k, v]) => { o[ZONE[k]] = (o[ZONE[k]] || 0) + v; }); return ZONES.filter((z) => o[z] > .4).sort((a, b) => o[b] - o[a]); };
const nameOf = (w) => w.n || (w.kind === 'course' ? 'Course workout' : w.kind === 'stretch' ? 'Stretch' : w.x.length && w.x.every((x) => isRun(x.m)) ? w.x[0].m.n.replace('Outdoor ', '') : zonesOf([w]).slice(0, 2).join(' · ') || 'Workout');
/* how good a set is, and the records: each one that beats all before it */
const worth = (m, s) => (s.k === 'Warm-up' ? 0 : isRun(m) ? s.mi || 0 : s.w ? s.w * (1 + Math.min(s.r || 0, s.r2 ?? 1e3) / 30) : s.s || Math.min(s.r || 0, s.r2 ?? 1e3));
const clock1 = (s) => `${Math.floor(s / 60)}:${String(Math.round(s % 60)).padStart(2, '0')}`;
const setText = (m, s, unit) => (isRun(m) ? `${s.mi || 0} mi` : s.w ? `${unit ? lbs(s.w) : numW(s.w)}${NB}×${NB}${reps2(s)}` : s.s ? clock1(s.s) : unit ? `${reps2(s)} reps` : `${reps2(s)}`), numW = (w) => (me.unit === 'lb' ? +w.toFixed(1) : +(w / 2.2046).toFixed(1));
const topSet = (x) => x.sets.reduce((a, s) => (worth(x.m, s) > worth(x.m, a) ? s : a), x.sets[0]);
let BEST = new Map(), GOLD = new Map();
const count2 = () => { BEST = new Map(); GOLD = new Map(); [...LOG].sort((a, b) => a.d - b.d || a.at - b.at).forEach((w) => w.x.forEach((x) => { if (isStretch(x.m)) return; const s = topSet(x), v = worth(x.m, s), b = BEST.get(x.m.n), heavy = Math.max(0, ...x.sets.map((q) => q.w || 0)); if (!v) return; if (!b) BEST.set(x.m.n, { m: x.m, s, v, w, heavy }); else { b.heavy = Math.max(b.heavy, heavy); if (v > b.v + 1e-6) { GOLD.set(s, 1); b.s = s; b.v = v; b.w = w; } } })); };
const goldIn = (w) => w.x.filter((x) => x.sets.some((s) => GOLD.has(s))).length;
/* planned days in a row: a day that was marked as off does not break it */
const inRow = () => { let n = 0; const z = FIRST(); for (let d = D; d >= z; d--) { if (ofDay(d).length || AWAY.get(d) === 'trained') n++; else if (PLANNED.includes(wday(d)) && !AWAY.has(d) && d !== D) break; } return LOG.length ? n : 0; };
/* who shows these numbers gets told when one of them changes */
const SEE = new Set(), fresh = () => { count2(); me.streak = inRow(); const s = $('#p-home [data-do=progress]'); if (s && s.lastChild.nodeType === 3) s.lastChild.textContent = me.streak; [...SEE].forEach((f) => f()); news1('log'); };
/* a change of one workout, with Undo. was and now: the workout before and after, null: not there */
const put1 = (id, w) => { const i = LOG.findIndex((x) => x.id === id); if (i >= 0) LOG.splice(i, 1); if (w) { LOG.push(COPY(w)); LOG.sort((a, b) => b.d - a.d || b.at - a.at); } fresh(); if (!sheet) return; if ($('.pa-day', sheet.el)) openDay(+$('.pa-day', sheet.el).dataset.d); else if ($('.pa-es,[data-ed]', sheet.el)) sheet?.close(); };
const keep = (id, was, [i, c, t, l]) => { const now = COPY(LOG.find((x) => x.id === id)); fresh(); tell(i, c, t, l, () => put1(id, was), () => put1(id, now)); };
const change = (w, say1, f) => { const was = COPY(w); f(w); keep(w.id, was, say1); };
/* workouts that are finished while the demo is open come in by themselves, with their sets when the workout page sends them: news1('workout', {min, name, kind, day, ex: [{id, t, sets: [{k, done, w}]}]}) */
const fromGuide = (w) => { if (w.x || !w.ex) return w; const x = w.ex.map((e) => ({ m: moveAt(e.id, e.n), sets: e.sets.filter((s) => s.done).map((s) => { const k = { W: 'Warm-up', D: 'Drop set', F: 'To failure', RP: 'Rest-pause', C: 'Cluster' }[s.k] || 'Working', m = moveAt(e.id, e.n); return isRun(m) ? { k, s: s.done, mi: s.mi || +(s.done / 600).toFixed(1) } : e.t ? { k, s: s.done } : { k, r: s.done, w: s.w || 0 }; }) })).filter((e) => e.sets.length).map(both); return { min: onlyRuns({ x }) ? runMin({ x }) : w.min || 12, n: w.kind === 'course' ? '' : w.name || '', kind: w.kind === 'course' ? 'course' : 'own', x, ...(w.day != null ? { d: w.day } : {}) }; };
let known = workouts() + extra; const sent = []; hear1('workout', (w) => { if (w && (w.ex || w.x)) sent.push(fromGuide(w)); });
const arrived = () => { const n = workouts() + extra, k = Math.max(n - known, sent.length); known = n; if (k < 1 || k > 3) return false; for (let i = 0; i < k; i++) { const o = sent.shift() || {}, t = new Date(); if (o.x && !o.x.length) continue; LOG.unshift({ id: ++ids, d: D, at: t.getHours() * 60 + t.getMinutes(), min: 12, hr: 118, kcal: 74, mood: [0, 0], n: '', kind: 'course', x: courseMoves(level - (did ? 0 : 1)).map(both), ...o }); } LOG.sort((a, b) => b.d - a.d || b.at - a.at); me.fresh = false; count2(); return true; };
count2(); me.log = { all: () => { arrived(); return LOG; }, of: (id) => { arrived(); return LOG.flatMap((w) => w.x.filter((x) => x.m.id === id).map((x) => ({ d: w.d, sets: x.sets, hr: w.hr, note: x.note, w }))); }, ofDay: (d) => { arrived(); return ofDay(d); }, records: () => BEST, off: AWAY };
/* a key of a sheet that is already on its way out does nothing */
const shut1 = (f) => { if (sheet) sheet?.close(0, f); };
/* menu and ask of the kit, but safe for a quick second tap, and the key that deletes is red */
const menu = (list, t = '') => drawer({ t, make: () => pile(list.filter(Boolean).map((o) => row({ ...o, tap: () => (o.stay ? o.tap() : shut1(o.tap)), cls: o.bad ? 'bad' : '' }))) });
const redKey = (t, tap) => { const at = performance.now(), d = keys([{ t, tap: () => { if (performance.now() - at > 380) tap(); } }]); d.firstChild.classList.add('pa-red'); return d.firstChild; };
const ask = ({ t, l, yes = 'Yes', no = 'Cancel', bad, stay, f, back1 = () => shut1() }) => drawer({ t, make: () => (l ? make(`<p class="say">${l}</p>`) : null), foot: () => { const go1 = () => (stay ? f() : shut1(f)), d = keys([{ t: no, tap: back1 }, !bad && { t: yes, main: 1, tap: go1 }]); if (bad) d.append(redKey(yes, go1)); return d; } });
/* a sheet has become longer or shorter: it finds its new height, its fade and whether it can be scrolled */
const fit1 = (was) => { const s = sheet; if (!s || s.gone) return; if (was) s.size(was); else s.H = s.el.offsetHeight + 14; const b = $('.body', s.el); b.style.touchAction = b.scrollHeight > b.clientHeight + 2 ? 'pan-y' : 'none'; b.dispatchEvent(new Event('scroll')); };
/* dates and times in the words of the app */
const dstr = (d, o) => dateOf(d).toLocaleDateString('en-US', o), SHORT = { month: 'short', day: 'numeric' }, LONG = { weekday: 'long', month: 'short', day: 'numeric' }, dayLong = (d) => dstr(d, LONG), dayShort = (d) => dstr(d, SHORT);
const time12 = (m) => `${((Math.floor(m / 60) + 11) % 12) + 1}:${String(m % 60).padStart(2, '0')} ${m < 720 ? 'AM' : 'PM'}`;
const long1 = (m) => { m = Math.round(m); return m < 60 ? `${m}<i>min</i>` : `${Math.floor(m / 60)}<i>h</i> ${m % 60}<i>min</i>`; }, tight = (m) => { m = Math.round(m); return m < 60 ? `${m} min` : `${Math.floor(m / 60)}:${String(m % 60).padStart(2, '0')} h`; };
const load1 = (v) => { const x = me.unit === 'lb' ? v : v / 2.2046; return x >= 1e4 ? `${(x / 1000).toFixed(1)}k` : big(Math.round(x)); }, plural = (n, a) => `${big(n)} ${a}${n === 1 ? '' : 's'}`, cut1 = (t, n = 24) => safe(t.length > n ? t.slice(0, n - 1).trimEnd() + '…' : t), safe = (t) => String(t).replace(/[&<>"]/g, (c) => `&#${c.charCodeAt(0)};`);
