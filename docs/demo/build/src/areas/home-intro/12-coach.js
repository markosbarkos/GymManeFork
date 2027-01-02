/* ---- the rules of the coach: where one starts, what suits the place, what goes easy on a joint, a bit more for favourites, and what fits into a few minutes.
   Nothing here draws. A move: {id, slot, num, sec, lb, kg, fresh, sets, was: of the ladder, base: as planned, orig: before "Go easy on"} */
const BEGIN = [1, 17, 33], LEVELS = ['New', 'Sometimes', 'Often'], rangeOf = (lv) => (lv < BEGIN[1] ? 0 : lv < BEGIN[2] ? 1 : 2);
Object.assign(fit1, { start: 0, fav: [], easy: [], keep: [], to: null });

/* with weights: [move, reps, pounds at the start of the range, pounds more every four levels]. null: the move of the ladder */
const KITS = {
  gym: [[['SpYC0Kp', 10, 15, 3], ['wide-grip-lat-pulldown', 10, 50, 6], ['7zdxRTl', 12, 90, 15], null], [['SpYC0Kp', 10, 35, 3.34], ['wide-grip-lat-pulldown', 10, 80, 6.67], ['yn8yg1r', 10, 35, 5], null], [['SpYC0Kp', 8, 50, 3], ['eZyBC3j', 8, 95, 5], ['RRWFUcw', 10, 35, 3], null]],
  bells: [[['SpYC0Kp', 10, 10, 2], ['BJ0Hz5L', 10, 10, 2], ['yn8yg1r', 10, 10, 3], null], [['SpYC0Kp', 10, 20, 3], ['BJ0Hz5L', 10, 20, 3], ['yn8yg1r', 10, 25, 4], null], [['SpYC0Kp', 10, 35, 2], ['BJ0Hz5L', 10, 35, 2], ['RRWFUcw', 10, 25, 2], null]],
};
/* what a move needs, and what comes in its place where that is missing */
const SEAT = 'bench pbench box chair', NEED = { 'wall-push-up': 'wall', 'incline-push-up': `${SEAT} bigtable sofa`, 'decline-push-up': `${SEAT} sofa`, 'bulgarian-split-squat': `${SEAT} sofa`, 'vertical-row': 'pole door', 'incline-row': 'bar bigtable dip smith', 'negative-pull-up': 'bar', lBDjFxJ: 'bar', '72BC5Za': 'bar', uWpxD4v: 'bar', QOA0FD0: 'bar', 'dead-hang-hold': 'bar', 'active-hang': 'bar', uTBt1HV: 'bar', '7xeukSt': 'dip', '9WTm7dq': 'dip', X6C6i5Y: 'dip', SpYC0Kp: 'bench', yz9nUhF: 'bench', FkBIE6a: 'bench', 'incline-dumbbell-curl': 'bench', fy7Tgy4: 'preacher', 'incline-dumbbell-fly': 'bench' },
  INSTEAD = { 'wall-push-up': ['incline-push-up', 'knee-push-up'], 'incline-push-up': ['knee-push-up'], 'decline-push-up': ['I4hDWkc'], 'vertical-row': ['towel-row'], 'incline-row': ['vertical-row', 'towel-row'], 'negative-pull-up': ['incline-row', 'vertical-row', 'towel-row'], lBDjFxJ: ['incline-row', 'vertical-row', 'towel-row'], '72BC5Za': ['incline-row', 'vertical-row', 'towel-row'], 'bulgarian-split-squat': ['9E25EOx'], uWpxD4v: ['RqOtqD7'] };
const thingsOf = (s, f) => f.items[s] || new Set(START4[s]), fitsAt = (id, s, has) => { const m = moveOf(id), e = m ? m.e : 'Bodyweight', here = (o) => has.has(o) || ROOM[s].includes(o); return (e === 'Bodyweight' || (e === 'Dumbbell' ? has.has('dumb') : e === 'Barbell' ? has.has('barbell') : e === 'Kettlebell' ? has.has('kettle') : e === 'Cable' ? has.has('cable') : e === 'Machine' ? s === 'gym' : false)) && (!NEED[id] || NEED[id].split(' ').some(here)); };
const BOTH = new Set('9E25EOx bodyweight-single-leg-deadlift bulgarian-split-squat pistol-squat single-leg-glute-bridge side-plank-hold side-plank-hip-dip IpONWYv gvsWLQw c8f5cSY Kpajagk 6bOA1Oi'.split(' ')), HOLD = /hold|plank|hang$/, holds = (id) => HOLD.test(id) && !/dip/.test(id);
const FIRSTLB = { Dumbbell: [10, 20, 25], Barbell: [45, 65, 95], Cable: [30, 50, 70], Machine: [60, 90, 140], Kettlebell: [15, 25, 35] };
/* a move out of turn: its reps or seconds, and a weight for the level. Who has lighter dumbbells does more reps with them */
const moveAt = (id, lv, o = {}) => { const m = moveOf(id), r = rangeOf(lv), sec = holds(id), lb = o.lb ?? (((m && FIRSTLB[m.e]) || [])[r] || 0); let num = o.num || (sec ? [20, 30, 35][r] : m && m.e !== 'Bodyweight' ? 10 : [8, 10, 12][r]), w = Math.round(lb / 5) * 5; if (o.most && m && m.e === 'Dumbbell' && w > o.most) { num = Math.min(20, Math.round(num * (w / o.most > 1.4 ? 1.5 : 1.2))); w = o.most; } return { id, slot: o.slot ?? 4, num, sec, lb: w, kg: '', fresh: false }; };
/* a move that stands in for one of the ladder grows too: one more with every turn, up to where the next start begins */
const grown = (m, up, r) => { const k = clamp(up, 0, m.sec ? [2, 1, 8][r] : [2, 2, 8][r]); m.num += m.sec ? k * 5 : k; return m; };
/* at home every second workout takes the dumbbells. Only the move the level is about stays in all of its workouts, so that it is the one the course shows */
const placed = (i, lv, nth, s, has, most) => {
  const t = turnOf(lv, i), l = stand(i, t), r = rangeOf(lv), k = s === 'gym' ? KITS.gym : has.has('dumb') && nth % 2 === 0 && i !== (lv - 1) % 4 ? KITS.bells : null, w = k && k[r][i], first = { id: l.id, slot: i, num: l.num, sec: / s$/.test(l.d.replace(/\u00a0/g, ' ')), lb: 0, kg: l.kg ? `, ${me.unit === 'kg' ? l.kg + ' kg' : lbs(Math.max(5, Math.round(l.kg * 2.2046 / 5) * 5))}` : '', fresh: l.fresh && i === (lv - 1) % 4 };
  if (w && fitsAt(w[0], s, has)) return { ...moveAt(w[0], lv, { slot: i, num: w[1], lb: Math.min(w[2] * 4, w[2] + w[3] * Math.floor((lv - BEGIN[r]) / 4)), most }), was: l.id };
  if (fitsAt(l.id, s, has)) return { ...first, was: l.id }; const other = (INSTEAD[l.id] || []).find((x) => fitsAt(x, s, has)); return other ? { ...grown(moveAt(other, lv, { slot: i }), t - turnOf(BEGIN[r], i), r), was: l.id } : { ...first, was: l.id };
};

/* ---- Go easy on. How much a move asks of knees, back, shoulders, wrists and balance: 0 nothing, 1 a little, 2 a lot. Only a 2 is swapped, and only for something that asks less */
const JOINTS = ['Knees', 'Back', 'Shoulders', 'Wrists', 'Balance'], ASKS = { 'wall-push-up': '00010', 'incline-push-up': '00020', 'knee-push-up': '00020', I4hDWkc: '00120', 'decline-push-up': '00220', A9qxk2F: '00220', x6KpKpq: '00220', SpYC0Kp: '00100', 'vertical-row': '00000', 'incline-row': '00000', 'towel-row': '00000', 'negative-pull-up': '00200', lBDjFxJ: '00200', '72BC5Za': '00210', BJ0Hz5L: '02000', eZyBC3j: '02000', 'wide-grip-lat-pulldown': '00200', 'close-grip-lat-pulldown': '00100', fUBheHs: '01000', '6YUfHPL': '20000', 'assisted-squat': '10000', '9E25EOx': '20002', 'bulgarian-split-squat': '20002', 'pistol-squat': '20002', 'bodyweight-single-leg-deadlift': '02002', yn8yg1r: '22000', RRWFUcw: '21002', 'reverse-lunge': '11002', '7zdxRTl': '20000', nUwVh7b: '02000', wQ2c4XD: '02000', 'knee-plank': '00000', 'plank-hold': '00100', 'side-plank-hold': '00202', uWpxD4v: '00200', QOA0FD0: '01200', 'l-sit-hold': '00220', '3d7wHyd': '00200', A6wtbuL: '01200', 'hip-thrust': '01000', superman: '02000', XVDdcoj: '02000', '9WTm7dq': '00210', X6C6i5Y: '00210' },
  MILD = [['SpYC0Kp', 'I4hDWkc', 'incline-push-up', 'wall-push-up'], ['incline-row', 'fUBheHs', 'close-grip-lat-pulldown', 'vertical-row', 'towel-row'], ['yn8yg1r', '6YUfHPL', 'glute-bridge'], ['plank-hold', 'dead-bug', 'knee-plank'], ['glute-bridge', 'dead-bug']];
const asks = (id, easy) => Math.max(0, ...easy.map((j) => +(ASKS[id] || '00000')[JOINTS.indexOf(j)]));
const milder = (m, lv, f, s, has, most, taken = new Set()) => { const a = asks(m.id, f.easy); if (a < 2 || f.keep.includes(m.id)) return m; const xs = MILD[m.slot].filter((id) => id !== m.id && !taken.has(id) && fitsAt(id, s, has) && asks(id, f.easy) < a), id = xs.sort((x, y) => asks(x, f.easy) - asks(y, f.easy))[0]; return id ? { ...moveAt(id, lv, { slot: m.slot, most, num: id === 'glute-bridge' ? [12, 15, 20][rangeOf(lv)] : 0 }), was: m.was, orig: m.id } : m; };

/* ---- Favourites. Each one gets one set more on the move that trains it, or a small move of its own with two sets. Where nothing fits, nothing is added, and the page says so. At most four sets more in a workout: many favourites take turns */
const SMALL = { chest: ['yz9nUhF', 'wide-push-up', 'knee-push-up'], back: ['fUBheHs', 'incline-row', 'towel-row'], quads: ['leg-extension', 'yn8yg1r', '6YUfHPL', 'assisted-squat'], abdomen: ['bicycle-crunch', 'dead-bug'], biceps: ['NbVPDMW', '25GPyDY'], triceps: ['3ZflifB', 'PdmaD0N', 'x6KpKpq'], shoulders: ['DsgkuIt', 'goJ6ezq'], forearm: ['dead-hang-hold', '82LxxkW'], obliques: ['side-plank-hip-dip', 'cross-body-crunch'], calves: ['ykUOVze', '8ozhUIZ'], trapezius: ['NJzBsGJ', 'uTBt1HV'], lowerback: ['8urJS9b', 'superman'], hamstrings: ['C5jncD2', 'nUwVh7b', 'single-leg-glute-bridge'], glutes: ['Kpajagk', 'glute-bridge'] }, MOREMOST = 4;
const smallFor = (k, lv, f, s, has, most, taken) => { const id = SMALL[k].find((x) => fitsAt(x, s, has) && !taken.has(x) && (asks(x, f.easy) < 2 || f.keep.includes(x))); return id ? moveAt(id, lv, { most, num: id === 'glute-bridge' ? 15 : 0 }) : null; };
const liked = (xs, nth, lv, f, s, has, most) => {
  let left = MOREMOST; const n = f.fav.length; for (let i = 0; i < n && left; i++) { const k = f.fav[(i + nth) % n], own = xs.find((m) => m.slot < 4 && muscles(m.id)[0] === k); if (own) { own.sets++; own.plus = 1; left--; continue; } const m = left > 1 && smallFor(k, lv, f, s, has, most, new Set(xs.map((x) => x.id))); if (m) { m.sets = m.plus = 2; m.base = m.was = m.id; xs.push(m); left -= 2; } } return xs;
};

/* ---- How long it takes: three seconds for a rep, both sides where there are two, twelve seconds to get going, and the break */
const workOf = (m) => (m.sec ? m.num : m.num * 3) * (BOTH.has(m.id) ? 2 : 1) + 12, breakOf = (m) => (m.lb ? 75 : 30);
/* chains: moves done in turns without a break. Then a break, just long enough that no muscle works again before it had its rest */
const clock1 = (chains, rest, more1 = 0) => {
  let all = 0, least = 999, breaks = 0; const END = chains.length - 1;
  chains.forEach((c, j) => {
    const far = Math.max(...c.map((m) => m.sets)), rounds = Array.from({ length: far }, (_, r) => c.filter((m) => m.sets > r)); c.forEach((m) => { m.rest = 10 + more1; }); const own = (m, now) => now.reduce((a, x) => a + workOf(x), 0) - workOf(m) + 12;
    /* the break stands at the move that ends the round */
    rounds.forEach((now, r) => { const z = now.at(-1); (rounds[r + 1] || []).forEach((m) => { z.rest = Math.max(z.rest, Math.ceil(((m.lb ? rest[1] : rest[0]) - own(m, now)) / 5) * 5 + more1); }); });
    rounds.forEach((now, r) => { all += now.reduce((a, m) => a + workOf(m), 0); if (r === far - 1 && j === END) return; all += now.at(-1).rest; breaks++; (rounds[r + 1] || []).forEach((m) => { least = Math.min(least, own(m, now) + now.at(-1).rest); }); });
  }); return { all, least, breaks };
};
/* opposites work in turns: push and pull, legs and middle, hips and shoulders. In a very short workout the legs join push and pull */
const pairUp = (xs, short) => { const by = (i) => xs.filter((m) => m.slot === i), out = [], rest1 = [...xs], take = (...c) => { const q = c.filter(Boolean); if (q.length) { out.push(q); q.forEach((m) => rest1.splice(rest1.indexOf(m), 1)); } }; if (short && xs.length <= 3) { take(...xs); return out; } take(by(0)[0], by(1)[0]); take(by(2)[0], by(3)[0]); while (rest1.length) { const a = rest1[0], m = muscles(a.id), b = rest1.slice(1).find((x) => { const n = muscles(x.id); return n[0] !== m[0] && !n[1].includes(m[0]) && !m[1].includes(n[0]); }); take(a, b); } return out; };
/* what a set is worth: big muscles count more, helpers half, and every further set for a muscle half of the one before. So few minutes go to the moves that train the most at once */
const SIZE = { chest: 1, back: 1.3, quads: 1.3, glutes: 1.2, hamstrings: 1, shoulders: .7, triceps: .5, biceps: .4, abdomen: .5, obliques: .35, calves: .35, lowerback: .4, trapezius: .4, forearm: .2 };
const worth = (m, had, f) => { const [a, b] = muscles(m.id); return [[a, 1], ...b.map((k) => [k, .5])].reduce((n, [k, v]) => n + SIZE[k] * (f.fav.includes(k) ? 1.6 : 1) * (.5 ** (had[k] || 0) - .5 ** ((had[k] || 0) + v)), 0); };
const TIMES = [5, 10, 15, 30];
const inTime = (xs, t, plan1, pace, lv, f, s, has, most, two) => {
  const short = t <= 10, less = t < plan1, rest = (short ? [60, 90] : [75, 120]).map((r) => r * (pace === 0 ? 1.5 : 1)), pool = xs.filter((m) => m.slot < 4 || m.plus).map((m) => ({ ...m, sets: 0, plus: 0 })), taken = () => new Set(pool.map((m) => m.id)), ok = (x) => fitsAt(x, s, has) && !taken().has(x) && (asks(x, f.easy) < 2 || f.keep.includes(x));
  /* both legs at once takes half the time of one after the other */
  if (two) pool.forEach((m, i) => { if (m.slot !== 2 || !BOTH.has(m.id) || m.own) return; const id = ['yn8yg1r', '6YUfHPL', 'glute-bridge'].find(ok); if (id) pool[i] = { ...moveAt(id, lv, { slot: 2, most, num: id === 'yn8yg1r' ? 0 : [12, 15, 20][rangeOf(lv)] }), was: m.was, sets: 0 }; });
  if (!short) for (const k of ['hamstrings', 'shoulders']) { const m = smallFor(k, lv, f, s, has, most, taken()); if (m) pool.push({ ...m, was: m.id, sets: 0 }); }
  pool.forEach((m) => { m.num = Math.max(m.sec ? 10 : 3, m.num + (pace - 1) * (m.sec ? 5 : Math.max(1, Math.round(m.num * .15)))); });
  const had = {}, now = () => pool.filter((m) => m.sets).sort((a, b) => a.slot - b.slot), fits = () => clock1(pairUp(now(), short), rest).all <= t * 60 + 20;
  /* with less time than planned never more sets than planned: what is won by taking turns goes into the breaks */
  const cap = (m) => (less ? pace + 1 : (m.slot < 4 && !short ? 4 : 3) - (pace === 0)) + (less && f.fav.includes(muscles(m.id)[0]));
  for (let got = true; got;) { got = false; for (const m of pool.filter((x) => x.sets < cap(x)).sort((a, b) => worth(b, had, f) / workOf(b) - worth(a, had, f) / workOf(a))) { m.sets++; if (fits()) { const [a, b] = muscles(m.id); had[a] = (had[a] || 0) + 1; b.forEach((k) => { had[k] = (had[k] || 0) + .5; }); got = true; break; } m.sets--; } }
  if (short && !two && pool.some((m) => m.slot < 4 && m.sets < pace + 1)) return inTime(xs, t, plan1, pace, lv, f, s, has, most, true);
  const chains = pairUp(now(), short), c = clock1(chains, rest), more1 = c.breaks ? clamp(Math.floor((t * 60 - c.all) / c.breaks / 5) * 5, 0, 100) : 0, z = clock1(chains, rest, more1), out = []; chains.forEach((q) => q.forEach((m, i) => { m.link = i < q.length - 1; out.push(m); }));
  return { xs: out, min: t * 60 - z.all < 75 ? t : Math.round(z.all / 60), rests: z.least < 999 ? Math.round(z.least / 5) * 5 : 0, sets: out.reduce((a, m) => a + m.sets, 0) };
};

/* ---- one workout of the course. o: {lv, nth, spot, pace, time, f, swaps, most} */
const turnAt = (lv, n) => (lv - 1) * 4 + n;
const coach = ({ lv, nth = 0, spot, pace = 1, time = 0, f = fit1, swaps = {}, most = 0, has = thingsOf(spot, f) }) => {
  const slot = (lv - 1) % 4, taken = new Set(); let xs = [0, 1, 2, 3].map((i) => placed((slot + i) % 4, lv, nth, spot, has, most)); xs.forEach((m) => taken.add(m.id));
  xs = xs.map((m) => { const q = milder(m, lv, f, spot, has, most, taken); taken.add(q.id); q.base = q.id; const to = swaps[q.id] || swaps[m.id] || swaps[m.was]; if (!to || to === q.id) return q; return { ...moveAt(to, lv, { slot: q.slot, most }), was: q.was, base: q.base, orig: q.orig, own: 1 }; });
  /* a small move that was swapped by hand */ const late = (m) => { const to = m.slot > 3 && swaps[m.id]; return to ? { ...m, ...moveAt(to, lv, { most }), base: m.id } : m; };
  /* as planned: every set with its full break, and half a minute to start */
  xs.forEach((m) => { m.sets = pace + 1; }); if (f.fav.length) liked(xs, turnAt(lv, nth), lv, f, spot, has, most); const min = Math.ceil((xs.reduce((a, m) => a + m.sets * (workOf(m) + breakOf(m)), 0) + 30) / 60);
  if (time) { const q = inTime(xs, time, min, pace, lv, f, spot, has, most); q.xs.forEach((m) => { m.base = m.base || m.id; }); q.xs = q.xs.map(late); return q; } return { xs: xs.map(late), min, sets: xs.reduce((a, m) => a + m.sets, 0), rests: 0 };
};
/* how many workouts a level takes: Easy, Medium, Hard. Every page that counts them asks need() */
const needOf = (i, lv) => (lv < 21 ? [4, 3, 2] : [6, 4, 3])[i]; need = (lv = level) => needOf(fit1.hard, lv);
const doseOf = (m, each) => `${m.num} ${m.sec ? 's' : 'reps'}${each && BOTH.has(m.id) ? ' each side' : ''}${m.lb ? `, ${lbs(m.lb)}` : m.kg}`, setsOf = (m) => `${m.fresh && m.id === m.was ? 'New, ' : ''}${m.sets} set${m.sets > 1 ? 's' : ''} of ${doseOf(m, 1)}`;
/* the heaviest dumbbell at home, when it is known */
const mostAt = (s) => { const p = (me.places || []).find((x) => x.spot === s); return s !== 'gym' && p && p.bells && p.bells.length ? Math.max(...p.bells) : 0; };
/* sets a week for each muscle, a helper counts half */
const weekOf1 = (f, spot, lv = level) => { const n = Math.max(1, trainDays({ ...f, lv }).length), o = {}; let min = 0, l = lv, k = did; for (let i = 0; i < n * 4; i++, k++) { if (k >= needOf(f.hard, l)) { l++; k = 0; } const q = coach({ lv: l, nth: k, spot, f, most: mostAt(spot) }); min += q.min; q.xs.forEach((m) => { const [a, b] = muscles(m.id); o[a] = (o[a] || 0) + m.sets / 4; b.forEach((k) => { o[k] = (o[k] || 0) + m.sets / 8; }); }); } return { sets: o, min: min / n / 4, days: n }; };

/* what a level asks for, on the page of the course, in its sheet and after a workout: the same moves as in the list of today, at the place one is at and with the things one has.
   The level of now shows the next workout, all others their main moves. more: what it is more than four levels before, '' when nothing */
const LEVELS1 = { k: '', m: new Map() }, placeKey = () => { const s = spotOf1(); return [s, [...thingsOf(s, fit1)].sort(), fit1.easy, fit1.keep, JSON.stringify(HS.swaps), mostAt(s), me.unit].join('|'); };
const movesOf = (n, nth) => { const k = `${n}.${nth % 2}`, had = LEVELS1.m.get(k); if (had) return had; const s = spotOf1(), xs = coach({ lv: n, nth, spot: s, f: { ...fit1, fav: [] }, swaps: HS.swaps, most: mostAt(s) }).xs.filter((m) => m.slot < 4).sort((a, b) => a.slot - b.slot); LEVELS1.m.set(k, xs); return xs; };
atLevel = (n) => {
  const key = placeKey(); if (key !== LEVELS1.k) { LEVELS1.k = key; LEVELS1.m.clear(); }
  const slot = (n - 1) % 4, nth = n === level ? did : 1, ladder = new Set(LAD.flat().map((q) => q[0])), view = (m) => ({ id: m.id, n: nameOf1(m.id), num: m.num, lb: m.lb, d: doseOf(m).replace(/ /g, NB), pic: ladder.has(m.id) ? m.id : 'x-' + m.id });
  const all = movesOf(n, nth).map((m, i) => { const w = n > 4 ? movesOf(n - 4, nth)[i] : null, o = view(m); if (!w || w.id !== m.id) { let old = false; for (let k = n - 8; k > 0 && !old; k -= 4) old = movesOf(k, nth)[i].id === m.id; o[old ? 'back' : 'fresh'] = true; } o.more = !w || w.id !== m.id ? '' : m.lb > w.lb ? `${lbs(m.lb - w.lb)} more`.replace(' ', NB) : m.num > w.num ? `${m.num - w.num} more` : ''; o.old = w ? view(w) : o; return o; });
  return { slot, now: all[slot], was: all[slot].old, all };
};
