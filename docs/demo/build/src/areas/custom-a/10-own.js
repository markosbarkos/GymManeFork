/* the workouts the person made. Everybody reads and changes them through me.own, and calls changed() after it */
const HUES = ['#9CC2E8', '#F3C7B1', '#A8C99E', '#A78BDA', '#E8CF98', '#E6A4B9'];
const weekday = (d = 0) => (dateOf(d).getDay() + 6) % 7, sinceDay = (w) => (weekday() - w + 7) % 7 || 7, uid = (() => { let n = 0; return () => 'u' + ++n; })();
/* what an exercise is counted in, and what was done the last time: [reps, lb] or [seconds, lb] or [miles, seconds] */
const TIMED = /hold|hang|plank|pose|stretch|cow|jack|rope|knees$|boxing|swimmers|climber|carry/, HELD = ['freestanding-handstand', 'full-front-lever', 'full-planche'], MOVED = ['uWpxD4v', 'side-plank-hip-dip'], FARAWAY = /^(outdoor|swim$)/;
const LASTS = { EIeI8Vf: [8, 135], eZyBC3j: [8, 115], '3d7wHyd': [10, 45], 'wide-grip-lat-pulldown': [10, 120], '25GPyDY': [10, 65], '3ZflifB': [12, 50], yn8yg1r: [10, 50], wQ2c4XD: [8, 155], '7zdxRTl': [10, 270], C5jncD2: [12, 80], ykUOVze: [12, 140], '3TZduzM': [8, 115], lBDjFxJ: [6], A6wtbuL: [10, 40], fUBheHs: [10, 110], slDvUAU: [12, 30], X6C6i5Y: [8], ila4NZS: [5, 225], RRWFUcw: [10, 35], 'leg-extension': [12, 90], '8ozhUIZ': [12, 135], SpYC0Kp: [10, 50], yz9nUhF: [12, 25], I4hDWkc: [12], iZop9xO: [10, 55] };
const typeOf = (id) => { const x = moveOf(id); return FARAWAY.test(id) ? 'far' : !MOVED.includes(id) && (HELD.includes(id) || TIMED.test(x && x.own ? x.n.toLowerCase() : id)) ? 'time' : 'reps'; }, loadOf = (id) => ({ Barbell: 95, Dumbbell: 30, Cable: 50, Machine: 90, Kettlebell: 35, Weighted: 25 }[moveOf(id).e] || 0), lastOf = (id) => LASTS[id] || (typeOf(id) === 'time' ? [30, loadOf(id)] : typeOf(id) === 'far' ? [2, 1200] : [10, loadOf(id)]);
const clockOf = (s) => `${Math.floor(s / 60)}:${String(Math.round(s % 60)).padStart(2, '0')}`, secs = (s) => (s < 60 ? `${s} s` : s % 60 ? clockOf(s) : `${s / 60} min`);
const newEx = (id, n = typeOf(id) === 'far' ? 1 : 3, o = {}) => ({ u: uid(), id, sets: Array.from({ length: n }, () => ({ k: '', r: 0, to: 0, w: 0, t: 0 })), rest: null, side: /single|side-plank|lunge|split/i.test(id), prog: 'Off', note: '', backs: [], ...o });
const own = me.own = {
  list: [], groups: [], week: [[], [], [], [], [], [], []], kind: 'week', turn: [], at: 0,
  find: (id) => own.list.find((w) => w.id === id), of: (g) => own.list.filter((w) => !w.off && (g ? w.g === g : !own.groups.some((x) => x.id === w.g))),
  hue: () => HUES.find((c) => !own.list.some((w) => w.c === c)) || HUES[own.list.length % 6],
  free: (n) => { let t = n, i = 2; while (own.list.some((w) => w.n === t)) t = `${n} ${i++}`; return t; },
  add: ({ n = 'New workout', ex = [], g = null, c, ...o }) => { const w = { id: 'w' + uid(), n: own.free(n), c: c || own.hue(), g, ago: null, off: false, ex: ex.map((x) => (typeof x === 'string' ? newEx(x) : x)), ...o }; own.list.push(w); return w; },
  group: (n) => { const g = { id: 'g' + uid(), n, up: true }; own.groups.push(g); return g; },
  done: (id) => { const w = own.find(id); if (w) { w.ago = 0; own.changed(); } },
  cut: (id) => { own.list = own.list.filter((w) => w.id !== id); own.loose(id); own.changed(); },
  loose: (id) => { own.week = own.week.map((d) => d.filter((x) => x !== id)); own.turn = own.turn.filter((x) => x.id !== id); own.at = Math.min(own.at, Math.max(0, own.turn.length - 1)); },
  /* where one workout stands in the week and the rotation, to put it back there: const back = own.places(id); … back() */
  places: (id) => { const on1 = own.week.map((d) => d.includes(id)), turn = [...own.turn], at = own.at; return () => { own.week = own.week.map((d, i) => (on1[i] && !d.includes(id) && (me.several || !d.length) ? [...d, id] : d)); if (turn.some((x) => x.id === id)) { own.turn = turn.filter((x) => x.rest || own.find(x.id)); own.at = Math.min(at, own.turn.length - 1); } }; },
  changed: () => news1('own'),
};
me.fav = me.fav || new Set(['EIeI8Vf', 'lBDjFxJ', 'yn8yg1r']);
(() => {
  const E = (s) => s.split(' ').map((x) => { const [id, n] = x.split('*'); return newEx(id, +n || 3); }), g = own.group('Upper Lower').id, W = (n, c, ex, day, o) => { const w = own.add({ n, c: HUES[c], ex: E(ex), g, ago: sinceDay(day ?? 0), ...o }); if (day != null) own.week[day].push(w.id); return w; };
  const a = W('Upper A', 0, 'EIeI8Vf*4 eZyBC3j*4 3d7wHyd wide-grip-lat-pulldown 25GPyDY 3ZflifB', 0); W('Lower A', 1, 'yn8yg1r*4 wQ2c4XD 7zdxRTl C5jncD2 ykUOVze*4', 1); W('Upper B', 2, '3TZduzM*4 lBDjFxJ*4 A6wtbuL fUBheHs slDvUAU X6C6i5Y', 3); W('Lower B', 3, 'ila4NZS RRWFUcw leg-extension C5jncD2 8ozhUIZ*4', 4);
  const c = W('Chest and triceps', 4, 'SpYC0Kp yz9nUhF I4hDWkc iZop9xO', null, { g: null, ago: 12 }); own.add({ n: 'New workout', c: HUES[5] }); W('Old full body', 0, 'yn8yg1r SpYC0Kp BJ0Hz5L glute-bridge plank-hold dead-bug', null, { g: null, ago: 61, off: true });
  const S = (k, r, w, to = 0) => ({ k, r, to, w, t: 0 }); a.ex[0].sets = [S('W', 10, 65), S('', 8, 135), S('', 8, 135), S('', 6, 145)]; a.ex[2].sets = [S('', 8, 45, 12), S('', 8, 45, 12), S('', 8, 45, 12)]; a.ex[4].link = 'super'; a.ex[0].backs = ['SpYC0Kp']; c.ex[2].steps = [4, 9];
})();

/* in words and numbers */
const count1 = (n, one, many = one + 's') => `${n} ${n === 1 ? one : many}`, esc = (t) => String(t).replace(/[&<>"]/g, (x) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[x])), low1 = (t) => t[0].toLowerCase() + t.slice(1);
const KINDS = [['', 'Working', '#fff', 'A regular set'], ['W', 'Warm-up', A1, 'Does not count as volume'], ['D', 'Drop set', B1, 'Less weight, no rest'], ['F', 'To failure', R1, 'Until no clean rep is left'], ['RP', 'Rest-pause', V1, 'Short rest, then a few more'], ['C', 'Cluster', G1, 'Small blocks, 15 to 30 s apart']];
const LINKC = { super: G1, jump: B1 };
const isSet = (s) => !!(s.k || s.r || s.w || s.t || s.d), planned = (e) => e.sets.some(isSet);
const miles = (v) => (me.unit === 'lb' ? `${+v.toFixed(1)} mi` : `${+(v * 1.609).toFixed(1)} km`);
/* "4 × 8 · 135 lb": what one does of an exercise, in one line */
const doseOf = (e) => {
  const t = typeOf(e.id), L = lastOf(e.id), work = e.sets.filter((s) => s.k !== 'W'), xs = work.length ? work : e.sets, n = xs.length, span = (a, show = (v) => v) => { const lo = Math.min(...a), hi = Math.max(...a); return lo === hi ? show(lo) : `${lo}–${show(hi)}`; }, each = e.side && t !== 'far' ? ' each side' : '';
  if (t === 'far') return `${n > 1 ? n + ' × ' : ''}${miles(xs[0].d || L[0])} · ${secs(xs[0].t || L[1])}`;
  const w = xs.map((s) => s.w || L[1] || 0), heavy = Math.max(...w); return `${n} × ${t === 'time' ? span(xs.map((s) => s.t || L[0]), secs) + each : span(xs.flatMap((s) => [s.r || L[0], s.to || s.r || L[0]])) + (each || (heavy ? '' : ' reps'))}${heavy ? ` · ${Math.min(...w) === heavy ? '' : `${lbs(Math.min(...w)).split(' ')[0]}–`}${lbs(heavy)}` : ''}`;
};
const minsOf = (w) => Math.max(1, Math.round(w.ex.reduce((a, e) => a + e.sets.reduce((b, s) => b + (typeOf(e.id) === 'reps' ? 2.4 : ((s.t || lastOf(e.id)[typeOf(e.id) === 'far' ? 1 : 0]) + 30) / 60), 0), 0)));
const heatOf1 = (w) => { const h = {}; w.ex.forEach((e) => { const m = moveOf(e.id), n = e.sets.length; h[m.m] = (h[m.m] || 0) + n; m.s.forEach((k) => { h[k] = (h[k] || 0) + n * .4; }); }); const top = Math.max(1, ...Object.values(h)); Object.keys(h).forEach((k) => { h[k] /= top; }); return h; };
const sizeOf = (w) => (w.ex.length ? `${count1(w.ex.length, 'exercise')} · ${minsOf(w)} min` : 'Empty'), todays = (w) => own.kind === 'week' && own.week[weekday()].includes(w.id) && w.ago !== 0;
const whenOf = (w) => { const a = w.ago, t = a == null ? '' : a === 0 ? 'Done today' : a === 1 ? 'Done yesterday' : `${a} days ago`; return !w.ex.length ? '0 exercises' : todays(w) ? `<em>Today</em>${t ? ' · ' + low1(t) : ''}` : t || count1(w.ex.length, 'exercise'); };
/* a name from the muscles, as the real app does it */
const nameFor = (ids) => { const ms = ids.map((id) => moveOf(id)).filter(Boolean); if (!ms.length) return ''; if (ms.every((m) => typeOf(m.id) === 'far' || /jack|rope|knees$|burpee/.test(m.id))) return own.free('Cardio'); const n = {}; ms.forEach((m) => { n[m.m] = (n[m.m] || 0) + 1; }); const ks = Object.keys(n).sort((a, b) => n[b] - n[a]), F = { Push: ['chest', 'shoulders', 'triceps'], Pull: ['back', 'biceps', 'trapezius', 'forearm'], Legs: ['quads', 'hamstrings', 'glutes', 'calves'], Core: ['abdomen', 'obliques', 'lowerback'] }; return own.free(ks.length < 3 ? ks.map((k, i) => (i ? MUSCLE[k].toLowerCase() : MUSCLE[k])).join(' and ') : (Object.entries(F).find(([, f]) => ks.every((k) => f.includes(k))) || ['Full body'])[0]); };

/* the page Exercises knows the same workouts as me.mine: [{n, g, ids}]. Both sides are kept the same */
const mine1 = me.mine = []; let busy1 = false;
const toMine = () => { if (!busy1) mine1.splice(0, 1e3, ...own.list.filter((w) => !w.off).map((w) => ({ id: w.id, n: w.n, g: (own.groups.find((g) => g.id === w.g) || { n: '' }).n, ids: w.ex.map((e) => e.id) }))); };
hear1('own', toMine); toMine(); hear1('mine', () => {
  busy1 = true; own.list = own.list.filter((w) => w.off || mine1.some((x) => !x.id || x.id === w.id)); mine1.forEach((x) => { const w = x.id && own.find(x.id); if (!w) { x.id = own.add({ n: x.n, ex: [...x.ids] }).id; return; } w.ex = w.ex.filter((e) => x.ids.includes(e.id)); x.ids.forEach((id) => { if (!w.ex.some((e) => e.id === id)) w.ex.push(newEx(id)); }); }); own.changed(); busy1 = false;
});
/* an exercise the person made in the middle of picking: known from now on */
const learn = (id, x) => { if (!moveOf(id)) MOVES.push({ m: 'chest', s: [], e: 'Bodyweight', d: 'Beginner', steps: [], n: (LIST.find((l) => l.id === id) || { n: 'New exercise' }).n, ...x, id, own: 1, img: null }); else if (!LASTS[id] && x) moveOf(id).own = 1; return id; };
