/* every workout of Alex, set by set. All numbers of these pages are counted from it, so a change in one place shows everywhere.
   A workout: {id, d (day, 0 is today), n (own name), kind: 'course', 'own' or 'stretch', at (minute of the day), min, hr, kcal, mood: [sleep, energy], x: [{m (move), sets: [{k (kind), r (reps), r2 (reps of the other side), w (lb), s (seconds), mi}], note}]} */
const HOLDS = /\b(Plank|Hold|Hang|Stretch|Pose)$/i, RUNS = new Set(['outdoor-run', 'outdoor-cycling', 'swim', 'jump-rope']);
const extraMove = (id, n, m, s) => ({ id, n, m, s, e: 'Bodyweight', d: 'Beginner', steps: [], img: id });
const moveAt = (id, n) => moveOf(id) || (id === 'squat' ? extraMove('6YUfHPL', 'Squat', 'quads', ['glutes', 'hamstrings']) : extraMove(id, n, 'quads', ['glutes', 'hamstrings']));
const isRun = (m) => RUNS.has(m.id), isHold = (m) => HOLDS.test(m.n), isStretch = (m) => /stretch|pose/i.test(m.n);
/* done one side at a time: two numbers, left and right. The weaker side counts for a record */
const isSided = (m) => /split squat|lunge|pistol|single-|archer|concentration|side (bend|lying|plank hip)|hip extension/i.test(m.n) && !isHold(m), both = (x) => { if (isSided(x.m)) x.sets.forEach((s) => { if (s.r && s.r2 == null) s.r2 = s.r; }); return x; }, reps2 = (s) => (s.r2 == null ? s.r : `${s.r}/${s.r2}`);
const onlyRuns = (w) => w.x.length > 0 && w.x.every((x) => isRun(x.m)), runMin = (w) => Math.max(1, Math.round(w.x.flatMap((x) => x.sets).reduce((a, s) => a + (s.s || 0), 0) / 60));
/* seconds of an exercise that is counted in reps otherwise (from the timer): a record of its own, never mixed with the reps */
const byClock = (m, s) => !!s.s && !s.r && !s.w && !isRun(m) && !isHold(m);
const MET = {}, COPY = (w) => (w ? JSON.parse(JSON.stringify(w, (k, v) => (k === 'm' && v && v.id ? ((MET[v.id] = v), v.id) : v)), (k, v) => (k === 'm' && typeof v === 'string' ? MET[v] || moveAt(v) : v)) : null);
const r5 = (v) => Math.round(v / 5) * 5, one = (r, w, k = 'Working') => ({ k, r, w }), hold1 = (s) => ({ k: 'Working', s });
let seed = 7, ids = 0; const dice = () => { seed = (seed * 16807) % 2147483647; return seed / 2147483647; };
/* wday: 0 is Monday. col: the same in the week of the person (Settings: week starts Mon, Sat, Sun) */
const wday = (d) => (dateOf(d).getDay() + 6) % 7, WSTART = () => [6, 1, 0][me.weekStart || 0], col = (d) => (dateOf(d).getDay() + WSTART()) % 7, LETTERS = () => [...'SMTWTFS'].map((_, i) => 'SMTWTFS'[(i - WSTART() + 7) % 7]), PLANNED = [0, 2, 4];
const courseMoves = (lv) => atLevel(Math.max(1, lv)).all.map((a) => { const m = moveAt(a.id, a.n), s = / s$/.test(a.d.replace(NB, ' ')); return { m, sets: [0, 1].map(() => (s ? hold1(a.num) : one(a.num))) }; });
/* q: 0 at the first workout, 1 now */
const WORD = { W: 'Warm-up', D: 'Drop set', F: 'To failure', RP: 'Rest-pause', C: 'Cluster' };
/* an own workout of Custom workouts as it was done: the numbers of its plan, lighter the longer ago it is */
const ownAs = (o, q) => ({ n: o.n, own: o.id, kind: 'own', counts: true, min: me.own.mins(o), x: o.ex.map((e) => { const m = moveAt(e.id), t = me.own.kindOf(e.id), L = me.own.last(e.id), k = .62 + .38 * q; return { m, sets: e.sets.map((s) => { const k1 = WORD[s.k] || 'Working', w = s.w || L[1] || 0; return t === 'time' ? { k: k1, s: r5((s.t || L[0]) * k) } : { k: k1, r: w ? s.r || L[0] : Math.max(1, Math.round((s.r || L[0]) * k)), w: w && Math.max(5, r5(w * k)) }; }) }; }) });
const PLANS = {
  run: (q) => ({ n: '', kind: 'own', min: Math.round(22 + 8 * q), x: [{ m: moveAt('outdoor-run'), up: 0, sets: [{ k: 'Working', mi: +(1.8 + 1.2 * q).toFixed(1), s: Math.round(22 + 8 * q) * 60 }] }] }),
  endless: (q) => ({ n: 'Endless', kind: 'own', min: Math.round(5 + 10 * q), endless: { s: Math.round(290 + 620 * q), rounds: Math.round(1 + 4 * q), why: 'tired' }, x: [['I4hDWkc', 8], ['bulgarian-split-squat', 8], ['mountain-climber', 10]].map(([id, r]) => ({ m: moveAt(id), sets: Array.from({ length: Math.round(1 + 4 * q) }, () => one(r)) })) }),
  stretch: () => ({ n: '', kind: 'stretch', min: 12, x: ['childs-pose', 'hamstring-stretch', 'cobra-stretch'].map((id) => ({ m: moveAt(id), sets: [hold1(40), hold1(40)] })) }),
};
let LOG = []; const AWAY = new Map(), OFFS = { trained: ['done', G1, 'Trained'], ill: ['fever', R1, 'Sick'], travel: ['plane', B1, 'Travel'], hurt: ['bandaid', A1, 'Injury'], rest: ['bed', W1, 'Rest'] };
/* backwards from yesterday, as the plans of Alex say: the course on Monday, Wednesday and Friday, and for six weeks now the own workouts on their days of the week.
   The last six in a row, then one planned day missed. Every workout counted for the course: 115 of them, and 75 are of the course: two for each level up to 20, four after that, and 3 of 4 in level 29 */
{
  const days = [], mineAt = (n) => me.own && me.own.list.find((w) => w.n === n), SATS = ['Upper B', 'Lower B', 'Chest and triceps', 'Upper B', 'Lower B', 'Upper B'], OLD = ['Upper A', 'Lower A', 'Old full body', 'Upper B', 'Upper A', 'Lower B'], SUNS = ['run', 'endless', 'stretch', 'run', 'endless']; let p = 0, gap = false, sat = 0, old = 0, sun = 0, at0 = null;
  for (let d = -1; days.length < 115 && d > -400; d--) {
    const k = wday(d), put = (w) => { days.push([d, w]); if (days.length === 6) gap = true; };
    if (PLANNED.includes(k)) { if (gap) { gap = false; continue; } p++; if (p === 20 || p === 21 || p > 62 && p < 68) { AWAY.set(d, 'travel'); continue; } if (p === 44) { AWAY.set(d, 'ill'); continue; } if (p > 24) { at0 = at0 || [d, days.length]; /* before that not every day, so that the first one was eight months ago */ if (days.length + dice() * 1.6 > at0[1] + (115 - at0[1]) * (at0[0] - d) / (248 + at0[0]) + .8) continue; }  put('course'); }
    else if (gap || p === 20 || p > 61 && p < 68) continue;
    else if (k === 6) { if (d < -20 && dice() < .4) put(SUNS[sun++ % 5]); }
    else if (d > -45) { const o = k === 5 ? mineAt(SATS[sat++ % 6]) : me.own && me.own.find(me.own.week[k][0]); if (o && (d > -15 || dice() < .85)) put(o); }
    else if (k === 5 && dice() < .6) { const o = mineAt(OLD[old++ % 6]); put(o && (o.n !== 'Old full body' || d < -60) ? o : 'run'); }
  }
  { let c = days.filter((x) => x[1] === 'course').length; for (let i = days.length - 1; i > 20 && c !== 75; i--) { const x = days[i]; if (c < 75 && x[1] !== 'course' && !SUNS.includes(x[1])) { x[1] = 'course'; c++; } else if (c > 75 && x[1] === 'course') { x[1] = mineAt('Old full body') || 'run'; c--; } } }
  let nth = 75; const z = days.at(-1)[0], done1 = new Set(); days.forEach(([d, o], i) => {
    const q = 1 - d / z, w = o === 'course' ? { n: '', kind: 'course', min: 12 + Math.round(dice() * 5), x: (nth--, courseMoves(nth < 40 ? Math.floor(nth / 2) + 1 : 11 + Math.floor(nth / 4))) } : PLANS[o] ? { ...PLANS[o](q), counts: true } : ownAs(o, done1.has(o.id) ? q : 1), g = w.kind === 'own'; /* the newest one of each has the numbers its plan has now */ if (w.own) done1.add(w.own);
    LOG.push({ id: ++ids, d, at: wday(d) > 4 ? 625 + Math.round(dice() * 50) : 1080 + Math.round(dice() * 34), hr: d > -150 ? Math.round(g ? 122 + dice() * 14 : 112 + dice() * 12) : 0, kcal: Math.round(w.min * (g ? 6.9 : 6.1)), mood: dice() < .7 ? [3 + Math.round(dice() * 2), 2 + Math.round(dice() * 3)] : [0, 0], ...w, min: w.min + (g ? Math.round(dice() * 6) - 3 : 0) }); if (onlyRuns(w)) LOG.at(-1).min = runMin(w);
  });
  LOG.forEach((w, i) => w.x.forEach((x) => { both(x); const s = x.sets.at(-1); if (i % 3 === 0 && s.r2 > 3) s.r2--; }));
  const up = LOG.find((w) => w.n === 'Upper A'); if (up) { up.x[0].note = 'Set 3 · felt easy'; up.photos = ['back', 'calm']; }
}
/* times from the timer, and Endless under a minute: kept with their exercise, but no workout */
const TIMES = [], every = () => (TIMES.length ? [...TIMES, ...LOG].sort((a, b) => b.d - a.d || b.at - a.at) : [...LOG]);
const FIRST = () => Math.min(D, ...LOG.map((w) => w.d)), ofDay = (d) => LOG.filter((w) => w.d === d).sort((a, b) => a.at - b.at), within = (a, z) => LOG.filter((w) => w.d >= a && w.d <= z);
const sumOf = (xs, f) => xs.reduce((a, x) => a + f(x), 0), minutes = (ws) => sumOf(ws, (w) => w.min), setsOf = (w) => sumOf(w.x, (x) => (isRun(x.m) ? 0 : x.sets.filter((s) => s.k !== 'Warm-up').length)), lifted = (w) => sumOf(w.x, (x) => sumOf(x.sets, (s) => (s.w && s.k !== 'Warm-up' ? s.w * (s.r + (s.r2 || 0)) : 0)));
/* minutes for each muscle: a muscle that only helps counts half */
const perMuscle = (ws) => { const o = Object.fromEntries(Object.keys(MUSCLE).map((k) => [k, 0])); ws.forEach((w) => { const all = sumOf(w.x, (x) => x.sets.length) || 1; w.x.forEach((x) => { const t = w.min * x.sets.length / all; o[x.m.m] += t; x.m.s.forEach((k) => { o[k] += t / 2; }); }); }); return o; };
const setsPer = (ws) => { const o = Object.fromEntries(Object.keys(MUSCLE).map((k) => [k, 0])); ws.forEach((w) => w.x.forEach((x) => { if (isRun(x.m) || isStretch(x.m)) return; const n = x.sets.filter((s) => s.k !== 'Warm-up').length; o[x.m.m] += n; x.m.s.forEach((k) => { o[k] += n / 2; }); })); return o; };
const ZONE = { chest: 'Chest', back: 'Back', trapezius: 'Back', lowerback: 'Back', shoulders: 'Shoulders', biceps: 'Arms', triceps: 'Arms', forearm: 'Arms', abdomen: 'Core', obliques: 'Core', quads: 'Legs', hamstrings: 'Legs', glutes: 'Legs', calves: 'Legs' }, ZONES = ['Chest', 'Back', 'Shoulders', 'Arms', 'Core', 'Legs'];
const zonesOf = (ws) => { const o = {}; Object.entries(perMuscle(ws)).forEach(([k, v]) => { o[ZONE[k]] = (o[ZONE[k]] || 0) + v; }); return ZONES.filter((z) => o[z] > .4).sort((a, b) => o[b] - o[a]); };
const nameOf = (w) => w.n || (w.kind === 'course' ? 'Full body' : w.kind === 'stretch' ? 'Stretch' : w.x.length && w.x.every((x) => isRun(x.m)) ? w.x[0].m.n.replace(/^Outdoor (.)/, (_, c) => c.toUpperCase()) : zonesOf([w]).slice(0, 2).join(' · ') || 'Workout');
/* how good a set is, and the records: each one that beats all before it */
const worth = (m, s) => (s.k === 'Warm-up' ? 0 : isRun(m) ? s.mi || 0 : s.w ? s.w * (1 + Math.min(s.r || 0, s.r2 ?? 1e3) / 30) : s.s || Math.min(s.r || 0, s.r2 ?? 1e3));
const clock1 = (s) => `${Math.floor(s / 60)}:${String(Math.round(s % 60)).padStart(2, '0')}`;
const setText = (m, s, unit) => (isRun(m) ? `${s.mi || 0} mi` : s.w ? `${unit ? lbs(s.w) : numW(s.w)}${NB}×${NB}${reps2(s)}` : s.s ? clock1(s.s) : unit ? `${reps2(s)} reps` : `${reps2(s)}`), numW = (w) => (me.unit === 'lb' ? +w.toFixed(1) : +(w / 2.2046).toFixed(1));
const topSet = (x) => x.sets.reduce((a, s) => (worth(x.m, s) > worth(x.m, a) ? s : a), x.sets[0]);
let BEST = new Map(), GOLD = new Map();
const count2 = () => { BEST = new Map(); GOLD = new Map(); every().reverse().forEach((w) => w.x.forEach((x) => { if (isStretch(x.m)) return; const s = topSet(x), v = worth(x.m, s), key = x.m.n + (byClock(x.m, s) ? ', timer' : ''), b = BEST.get(key), heavy = Math.max(0, ...x.sets.map((q) => q.w || 0)); if (!v) return; if (!b) BEST.set(key, { m: x.m, s, v, w, heavy }); else { b.heavy = Math.max(b.heavy, heavy); if (v > b.v + 1e-6) { GOLD.set(s, 1); b.s = s; b.v = v; b.w = w; } } })); };
const goldIn = (w) => w.x.filter((x) => x.sets.some((s) => GOLD.has(s))).length;
/* planned days in a row: a day that was marked as off does not break it */
const inRow = () => { let n = 0; const z = FIRST(); for (let d = D; d >= z; d--) { if (ofDay(d).length || AWAY.get(d) === 'trained') n++; else if (PLANNED.includes(wday(d)) && !AWAY.has(d) && d !== D) break; } return LOG.length ? n : 0; };
/* who shows these numbers gets told when one of them changes */
let telling = false, late = false; const SEE = new Set(), look2 = () => { late = false; if (me.fresh && !LOG.length) TIMES.splice(0); count2(); me.streak = inRow(); me.workouts = workAll(); const s = $('#p-home [data-do=progress]'); if (s && s.lastChild.nodeType === 3) s.lastChild.textContent = me.streak; [...SEE].forEach((f) => f()); }, fresh = () => { look2(); telling = true; news1('log'); telling = false; };
hear1('wipe', () => TIMES.splice(0));
/* somebody else changed the history: these pages and the flame first, then everybody who listens after them */
(ears1.log = ears1.log || []).unshift(() => { if (!telling) { arrived(); look2(); } });
/* a change of one workout, with Undo. was and now: the workout before and after, null: not there */
const put1 = (id, w) => { const i = LOG.findIndex((x) => x.id === id); if (i >= 0) LOG.splice(i, 1); if (w) { LOG.push(COPY(w)); LOG.sort((a, b) => b.d - a.d || b.at - a.at); } fresh(); if (!sheet) return; if ($('.pa-day', sheet.el)) openDay(+$('.pa-day', sheet.el).dataset.d); else if ($('.pa-es,[data-ed]', sheet.el)) sheet?.close(); };
const keep = (id, was, [i, c, t, l]) => { const now = COPY(LOG.find((x) => x.id === id)); fresh(); tell(i, c, t, l, () => put1(id, was), () => put1(id, now)); };
const change = (w, say1, f) => { const was = COPY(w); f(w); keep(w.id, was, say1); };
/* workouts that are finished while the demo is open come in by themselves, with their sets when the workout page sends them: news1('workout', {min, name, kind, day, ex: [{id, t, sets: [{k, done, w}]}]}) */
const fromGuide = (w) => { if (w.x || !w.ex) return w; const x = w.ex.map((e) => ({ m: moveAt(e.id, e.n), sets: e.sets.filter((s) => s.done).map((s) => { const k = WORD[s.k] || 'Working', m = moveAt(e.id, e.n); return isRun(m) ? { k, s: s.done, mi: s.mi || +(s.done / 600).toFixed(1) } : e.t ? { k, s: s.done } : { k, r: s.done, w: s.w || 0 }; }) })).filter((e) => e.sets.length).map(both); return { min: onlyRuns({ x }) ? runMin({ x }) : w.min || 12, n: w.kind === 'course' ? '' : w.name || '', kind: w.kind === 'course' ? 'course' : 'own', own: w.own, counts: w.counts, x, ...(w.day != null ? { d: w.day } : {}) }; };
let known = workouts() + extra; const sent = []; /* first of all listeners: who asks me.log while the others are told must find this workout, not a made up one */ (ears1.workout = ears1.workout || []).unshift((w) => { if (w && (w.ex || w.x)) sent.push(fromGuide(w)); }); hear1('workout', (w) => { if (!w) { arrived(); if (late) fresh(); } });
/* early: came in with its sets before the number of workouts went up. It is not counted a second time then */
let early = 0; const arrived = () => { const n = workouts() + extra, up = n - known, got = sent.length; known = n; early = up < 0 ? 0 : early + sent.filter((w) => !w.again).length; const paid = Math.min(Math.max(up, 0), early), more1 = up - paid; early -= paid; const k = got + (more1 > 0 && more1 <= 3 ? more1 : 0); if (k < 1) return false; for (let i = 0; i < k; i++) { const o = sent.shift() || {}, t = new Date(); if (o.x && !o.x.length) continue; LOG.unshift({ id: ++ids, d: D, at: t.getHours() * 60 + t.getMinutes(), min: 12, hr: 118, kcal: 74, mood: [0, 0], n: '', kind: 'course', x: courseMoves(level - (did ? 0 : 1)).map(both), ...o }); } LOG.sort((a, b) => b.d - a.d || b.at - a.at); me.fresh = false; late = true; count2(); after(() => { if (late) fresh(); }, 0); return true; };
count2(); me.log = { all: () => { arrived(); return LOG; }, of: (id) => { arrived(); return every().flatMap((w) => w.x.filter((x) => x.m.id === id).map((x) => ({ d: w.d, sets: x.sets, hr: w.hr, note: x.note, w }))); }, ofDay: (d) => { arrived(); return ofDay(d); },
  /* the last time of an exercise, its best set: [reps, lb], [seconds, 0] or [miles, seconds]. Nothing when it was never done */
  last: (id) => { const x = me.log.of(id).find((y) => y.d <= D && y.sets.some((s) => s.k !== 'Warm-up' && !byClock(y.w.x[0].m.id === id ? y.w.x[0].m : moveAt(id), s))); if (!x) return null; const s = x.sets.filter((q) => q.k !== 'Warm-up').reduce((a, b) => ((b.w || 0) > (a.w || 0) || (b.w || 0) === (a.w || 0) && (b.r || b.s || 0) > (a.r || a.s || 0) ? b : a)); return s.mi ? [s.mi, s.s] : s.r ? [s.r, s.w || 0] : [s.s, s.w || 0]; },
  /* the day an own workout was done last */
  lastOwn: (id) => { arrived(); const w = LOG.find((x) => x.own === id && x.d <= D); return w ? w.d : null; },
  /* the day a level of the course was finished, counted back from the newest workout that counts */
  levelDay: (n) => { arrived(); const w = LOG.filter((x) => x.kind === 'course' || x.counts)[did + 4 * (level - 1 - n)]; return n < level && w ? w.d : null; },
  /* all numbers of the whole history, for every page that shows them */
  sums: (a = -1e4, z = D) => { arrived(); const ws = within(a, z); return { n: ws.length, min: minutes(ws), lift: sumOf(ws, lifted), sets: sumOf(ws, setsOf) }; }, muscleSets: (a, z = D) => setsPer(within(a, z)),
  /* all that was done of one exercise now belongs to another one */
  merge: (a, b) => { arrived(); every().forEach((w) => w.x.forEach((x) => { if (x.m.id === a) x.m = moveAt(b); })); fresh(); },
  /* the times of a day that are no workout */
  timesOf: (d) => TIMES.filter((w) => w.d === d).sort((a, b) => a.at - b.at),
  time: (w) => { const o = { id: ++ids, ...w }; TIMES.unshift(o); fresh(); return () => { const i = TIMES.indexOf(o); i < 0 ? TIMES.unshift(o) : TIMES.splice(i, 1); fresh(); }; }, times: TIMES,
  records: () => BEST, off: AWAY };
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
