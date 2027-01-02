/* ---- what is trained. planOf(what) makes a workout out of anything the other pages send:
   nothing: today's workout of the course · {own, t, list: [{id, n, sets, rest, side, note, link}]}: an own one · [[name, '2 sets of 10 reps', id], …]: picked ones */
const WA = { now: null, parked: false, seen: new Set() };
const LASTW = { EIeI8Vf: [8, 135], eZyBC3j: [8, 115], '3d7wHyd': [10, 45], 'wide-grip-lat-pulldown': [10, 120], '25GPyDY': [10, 65], '3ZflifB': [12, 50], 'v-bar-pushdown': [12, 50], yn8yg1r: [10, 50], wQ2c4XD: [8, 155], '7zdxRTl': [10, 270], C5jncD2: [12, 80], ykUOVze: [12, 140], '3TZduzM': [8, 115], A6wtbuL: [10, 40], fUBheHs: [10, 110], slDvUAU: [12, 30], ila4NZS: [5, 225], RRWFUcw: [10, 35], 'leg-extension': [12, 90], '8ozhUIZ': [12, 135], SpYC0Kp: [10, 50], yz9nUhF: [12, 25], iZop9xO: [10, 55] };
const GEAR = { Barbell: 95, Dumbbell: 30, Cable: 50, Machine: 90, Kettlebell: 35, Weighted: 25 }, KIND = { W: 'Warm-up', D: 'Drop set', F: 'To failure', RP: 'Rest-pause', C: 'Cluster' };
const infoOf = (id) => moveOf(id) || LAD.flatMap((l, s) => l.map((m) => ({ id: m[0], n: m[1], m: ['chest', 'back', 'quads', 'abdomen'][s], s: [], e: 'Bodyweight' }))).find((m) => m.id === id) || { id, n: id, m: 'chest', s: [], e: 'Bodyweight' };
const picOf = (id) => (moveOf(id) ? 'x-' : '') + id, plain = (t) => String(t).replace(/[&<>"]/g, (x) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[x]));
const how = (id) => (MV[id] ? MV[id][1] : /hold|plank|stretch|pose/.test(id) ? 't' : ''), lastW = (id) => (me.own && me.own.last ? me.own.last(id) : LASTW[id]) || [10, GEAR[infoOf(id).e] || 0];
const clock2 = (s) => (s < 100 ? String(s) : `${Math.floor(s / 60)}:${String(s % 60).padStart(2, '0')}`), many = (n, t) => `${n} ${t}${n === 1 ? '' : 's'}`;
/* one exercise. s: sets with r reps (to: up to), s seconds, w lb, k kind; done: what was really done */
const exOf = (x) => {
  if (typeof x === 'string') x = { id: x }; if (Array.isArray(x)) x = { n: x[0], d: x[1], id: x[2] || (moveOf(x[0]) || {}).id, rest: x.rest, link: x.link }; const id = MV[x.id] ? x.id : (moveOf(x.id) || moveOf(x.n) || { id: x.id }).id, m = infoOf(id), t = how(id) || (Array.isArray(x.sets) && x.sets.length && x.sets.every((s) => (s.t || s.s) && !s.r) ? 't' : ''), L = lastW(id), q = /(\d+) sets? of (\d+)/.exec(x.d || '') || /(\d+) × (\d+)/.exec(x.d || ''), n = Array.isArray(x.sets) ? 0 : x.sets || (q ? +q[1] : t === 'c' ? 1 : /stretch|pose/.test(id) ? 1 : 3), one = q ? +q[2] : t === 'c' ? 1200 : t ? 30 : L[0];
  const lb = / ([\d.]+) lb/.exec(x.d || ''), kg = /, (\d+)\s*kg/.exec((x.d || '').replace(/\u00a0/g, ' ')), set = (s = {}) => ({ k: s.k || '', r: t ? 0 : s.r || one, to: s.to || 0, s: t ? s.t || s.s || (t === 'c' ? 1200 : one) : 0, w: t ? 0 : s.w || (lb ? +lb[1] : kg ? kg[1] * 2.2046 : L[1]), done: null, off: false });
  return { id, n: x.n || m.n, t, side: x.side != null ? (x.side ? 2 : 1) : MV[id] && MV[id][2] ? 2 : 1, rest: x.rest || 0, note: x.note || '', link: x.link === 'jump' ? 'jump' : x.link ? 'super' : '', keep: !!x.keep, was: null, sets: Array.isArray(x.sets) && x.sets.length ? x.sets.map(set) : Array.from({ length: n }, () => set()) };
};
const planOf = (o) => {
  const course = !o || o.course; if (course) { const a = atLevel(level); return fresh({ kind: 'course', name: 'Full body', plan: NOW.min, ex: NOW.map((x) => exOf(x)), learn: new Set([0, 1, 2, 3].map((i) => a.all[i]).filter((m) => m.fresh && !WA.seen.has(m.id) && !(me.log && me.log.of(m.id).length)).map((m) => m.id)) }); }
  const list = Array.isArray(o) ? o : o.list || o.ex || [o], w = fresh({ kind: o.own ? 'own' : 'pick', own: o.own, name: o.t || o.name || '', ex: list.map(exOf), learn: new Set() });
  if (o.light) { w.light = w.ex.map((e) => e.sets); w.ex.forEach((e) => { e.sets = e.sets.filter((s) => s.k === 'W').concat(e.sets.filter((s) => s.k !== 'W').slice(0, 2)); }); } return w;
};
const fresh = (w) => Object.assign(w, { at: 0, set: 0, side: 0, ph: '', left: 0, all: 0, own1: -1, trail: [], ms: 0, paused: false, ended: '', bpm: [], more: 0, less: null, first: JSON.stringify(w.ex) });
/* in words */
/* a dose in two parts: ['3 × 8-12', 'reps'] */
const dose2 = (e) => { const xs = e.sets.filter((s) => s.k !== 'W'), a = xs.length ? xs : e.sets, v = a.map((s) => (e.t ? s.s : s.r)), lo = Math.min(...v), hi = Math.max(...v, ...a.map((s) => s.to)), sec = hi >= 300; const one = e.t ? (sec ? `${hi / 60} min` : `${hi} s`) : lo === hi ? hi : `${lo}-${hi}`; return [(a.length > 1 ? `${a.length} × ` : '') + one, e.t ? '' : 'reps']; }, doseText = (e) => dose2(e).concat(e.side > 1 ? 'each side' : []).filter(Boolean).join(' ');
const openSet = (s) => !s.done && !s.off, counts = (e) => e.sets.filter((s) => s.k !== 'W'), didAny = (w) => w.ex.some((e) => e.sets.some((s) => s.done));
const secOf = (e, s) => (e.t ? s.s : (s.to || s.r) * 3) * e.side, restOf = (e, s) => (s.k === 'W' ? 20 : e.rest || (/stretch|pose/.test(e.id) ? 10 : me.rest || (s.w ? 75 : 30)));
const minutes = (w, only = () => true) => Math.round(w.ex.reduce((a, e) => a + e.sets.reduce((b, s) => b + (only(s) ? secOf(e, s) + (e.t === 'c' ? 0 : (e.link && e.link !== 'jump' ? 0 : restOf(e, s)) + 12) : 0), 0), 0) / 60);
/* the order of a workout stands in these three alone.
   firstOf: where one starts or carries on, the first open set from there on, as the list shows it
   nextOf: what comes after a set of exercise `from` that is done or skipped, linked exercises take turns, one set each
   straightOn: no break before the next one. Inside a Superset and before a drop set; a Jump set has its break */
const chainOf = (ex, i) => { let a = i, z = i; while (a > 0 && ex[a - 1].link) a--; while (ex[z].link && z < ex.length - 1) z++; return Array.from({ length: z - a + 1 }, (_, k) => a + k); };
const openIn = (w, i) => { const j = w.ex[i].sets.findIndex(openSet); return j < 0 ? null : { ex: i, set: j }; };
const firstOf = (w, from = 0) => { for (let k = 0; k < w.ex.length; k++) { const a = openIn(w, (from + k) % w.ex.length); if (a) return a; } return null; };
const nextOf = (w, from) => { const c = chainOf(w.ex, from); if (c.length > 1) for (const i of [...c.filter((i) => i > from), ...c.filter((i) => i <= from)]) { const a = openIn(w, i); if (a) return a; } return firstOf(w, from); };
const straightOn = (w, from, to) => (to.ex === from ? w.ex[from].sets[to.set].k === 'D' : to.ex > from && !!w.ex[from].link && w.ex[from].link !== 'jump' && chainOf(w.ex, from).includes(to.ex));
/* what fits in its place, the first one itself in front. Those that work the same other muscles come first */
const swapsFor = (w, e) => { const m = infoOf(e.was || e.id), home = m.e === 'Bodyweight', near = (x) => x.s.filter((k) => m.s.includes(k)).length; return [e.was || e.id, ...MOVES.filter((x) => x.m === m.m && how(x.id) === e.t && /stretch|pose/.test(x.id) === /stretch|pose/.test(m.id) && (home ? x.e === 'Bodyweight' : x.e !== 'Bodyweight') && x.d !== 'Advanced').sort((a, b) => near(b) - near(a)).map((x) => x.id)].filter((id, i, a) => a.indexOf(id) === i && (id === e.id || e.home && id === e.was || !w.ex.some((y) => y.id === id))).slice(0, 16); };
/* the workouts the person made. They live in me.own (Custom workouts); alone this folder has a few of the same kind */
const mine = me.own || (me.own = (() => {
  const E = (s) => s.split(' ').map((x, i) => { const [id, n] = x.split('*'); return { u: id + i, id, sets: Array.from({ length: +n || 3 }, () => ({ k: '', r: 0, to: 0, w: 0, t: 0 })), rest: 0, side: !!(MV[id] && MV[id][2]), note: '', link: '' }; }), dow = (dateOf(0).getDay() + 6) % 7, o = { list: [], groups: [{ id: 'g1', n: 'Upper Lower' }], week: [[], [], [], [], [], [], []], kind: 'week', find: (id) => o.list.find((w) => w.id === id), add: (w) => { const x = { id: 'w' + Date.now(), g: null, ago: null, ...w }; o.list.push(x); return x; }, cut: (id) => { o.list = o.list.filter((w) => w.id !== id); }, done: (id) => { o.find(id).ago = 0; }, changed: () => news1('own') };
  o.list = [['Lower B', 'ila4NZS RRWFUcw leg-extension C5jncD2 8ozhUIZ*4', 'g1', 7], ['Upper A', 'EIeI8Vf*4 eZyBC3j*4 3d7wHyd wide-grip-lat-pulldown 25GPyDY v-bar-pushdown', 'g1', 4], ['Lower A', 'yn8yg1r*4 wQ2c4XD 7zdxRTl C5jncD2 ykUOVze*4', 'g1', 3], ['Upper B', '3TZduzM*4 lBDjFxJ*4 A6wtbuL fUBheHs slDvUAU X6C6i5Y', 'g1', 1], ['Chest and triceps', 'SpYC0Kp yz9nUhF I4hDWkc iZop9xO', null, 12], ['Evening stretch', 'cobra-stretch*1 childs-pose*1 hamstring-stretch*1 cat-cow-stretch*1', null, 2]].map(([n, e, g, ago], i) => ({ id: 'w' + i, n, g, ago, ex: E(e) })); o.week[dow] = ['w0'];
  const S = (k, r, w, to = 0) => ({ k, r, to, w, t: 0 }), a = o.list[1].ex; a[0].sets = [S('W', 10, 65), S('', 8, 135), S('', 8, 135), S('', 6, 145)]; a[0].note = 'Feet flat, grip on the rings'; a[2].sets = [S('', 8, 45, 12), S('', 8, 45, 12), S('', 8, 45, 12)]; a[5].sets = [S('', 12, 50), S('', 12, 50), S('D', 15, 35)]; return o;
})());
const ownPlan = (x) => ({ own: x.id, t: x.n, light: x.light, list: x.ex.map((e) => ({ ...e, n: infoOf(e.id).n })) });
const agoText = (x) => (x.ago == null ? '' : x.ago === 0 ? 'done today' : x.ago === 1 ? 'yesterday' : `${x.ago} days ago`);
