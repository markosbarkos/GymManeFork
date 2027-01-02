/* ---- what the introduction asks. It lives in me.fit, and everything that hangs on it (me.days, me.age, me.feet, the places of Settings) follows by itself */
const DAY3 = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'], DAYL = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'], MON = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
const wdOf = (d = D) => (dateOf(d).getDay() + 6) % 7, safe = (t) => String(t).replace(/[&<>"]/g, (c) => `&#${c.charCodeAt(0)};`), kg1 = (lb) => +(lb / 2.2046).toFixed(1);
/* the order of the days follows "Week starts" in Settings */
const week7 = () => [[0, 1, 2, 3, 4, 5, 6], [5, 6, 0, 1, 2, 3, 4], [6, 0, 1, 2, 3, 4, 5]][me.weekStart || 0];
const t12 = (m, short) => { const h = Math.floor(m / 60) % 24, n = m % 60, x = `${(h + 11) % 12 + 1}${n || !short ? ':' + String(n).padStart(2, '0') : ''}`; return `${x} ${h < 12 ? 'AM' : 'PM'}`; };
/* 6 – 7 PM, or 11:30 AM – 1 PM */
const span2 = ([a, b]) => { const x = t12(a, 1), y = t12(b, 1); return `${x.slice(-2) === y.slice(-2) ? x.slice(0, -3) : x} – ${y}`; };
const tall1 = (h) => (me.tall === 'cm' ? `${Math.round(h * 2.54)} cm` : `${Math.floor(Math.round(h) / 12)}′${Math.round(h) % 12}″`), heavy1 = (lb) => (me.unit === 'kg' ? `${kg1(lb)} kg` : `${+lb.toFixed(1)} lb`);
const ageOf = (b) => { const t = new Date(); return t.getFullYear() - b.y - (t < new Date(t.getFullYear(), b.m, b.d) ? 1 : 0); }, bornText = (b) => `${MON[b.m].slice(0, 3)} ${b.d}, ${b.y}`, yearFor = (age, m, d) => { const t = new Date(); return t.getFullYear() - age - (t < new Date(t.getFullYear(), m, d) ? 1 : 0); };

/* the things of the app, with the kind of equipment they stand for in My places */
const TNAME = Object.fromEntries(THINGS.map((k, i) => [k, 'Mat|Chair|Backpack|Resistance band|Dumbbells|Pull-up bar|Heavy table|Park bench|Dip bars|Bench|Barbell|Cable machine|Lat pulldown|Leg press|Kettlebell|Jump rope|Rings|Box or step|Exercise ball|Weight vest|Weight plates|Smith machine|Leg curl|Leg extension|Rowing machine|EZ bar|Treadmill|Exercise bike|Elliptical|Stair machine|Ski machine|Air bike|Vertical climber|Swim bench|Chest press|Shoulder press|Pec deck|Hip machine|Calf raise|Hack squat|Belt squat|Glute kickback|Back extension|Preacher bench|Assisted pull-up|Row machine|Lateral raise|Biceps curl|Triceps machine|Reverse hyper|Captain’s chair|T-bar row|Trap bar|Battle ropes|Hand gripper|Bicycle|Pool'.split('|')[i]]));
const BARE = new Set(['mat', 'chair', 'bar', 'bigtable', 'pbench', 'dip', 'bench', 'box', 'preacher']), GEARK = { dumb: 'Dumbbell', barbell: 'Barbell', ez: 'Barbell', trapbar: 'Barbell', kettle: 'Kettlebell', band: 'Band', rings: 'Rings', cable: 'Cable', pulldown: 'Cable', pack: 'Weighted', vest: 'Weighted', plate: 'Weighted', rope: 'Other', ball: 'Other', ropes: 'Other', gripper: 'Other', bicycle: 'Other', pool: 'Other' };
const SPOTS = { home: ['Home', 'house'], outdoors: ['Outdoors', 'pine'], gym: ['Gym', 'barbell'] };
/* what one usually finds there. Everything else comes with the search, as in the app. An exercise bike stands at home, a bicycle needs a road */
const USUAL = {
  home: 'mat chair bigtable pack band dumb kettle bar bench barbell ez plate rings dip vest rope ball box gripper treadmill bike rower elliptical pool'.split(' '),
  outdoors: 'mat pbench bar dip band rings rope pack vest dumb kettle bicycle pool'.split(' '),
  gym: THINGS.filter((k) => !['chair', 'bigtable', 'pbench', 'pack', 'bicycle'].includes(k)),
}, ONLYAT = { bigtable: 'home' };
const START4 = { home: ['mat', 'chair'], outdoors: [], gym: 'mat dumb bar dip bench barbell cable pulldown legpress kettle rope box ball plate smith legcurl legext rower ez treadmill bike elliptical stairs chestpress shoulderpress pecdeck hipmachine calf hack kickback backext preacher assist rowmachine lateral curlmachine trimachine kneechair tbar'.split(' ') };
/* the things to show: the usual ones, those that are picked, and with a word in the search all that fit it */
const thingsAt = (s, has, q) => THINGS.filter((k) => (ONLYAT[k] || s) === s && (q ? TNAME[k].toLowerCase().includes(q) : USUAL[s].includes(k) || has.has(k))).sort((a, b) => (q ? 0 : nth1(s, a) - nth1(s, b))), nth1 = (s, k) => (USUAL[s].indexOf(k) + 99) % 99;
const kindOf = (k) => (BARE.has(k) ? null : GEARK[k] || 'Machine'), kindsOf = (has) => new Set(['Bodyweight', ...[...has].map(kindOf).filter(Boolean)]);
/* how many exercises one can do: the rule of the app (placeExerciseCount, canDoWith). What a room has anyway counts too: a wall, a door, a sofa */
const ROOM = { home: ['wall', 'door', 'towel', 'table', 'sofa', 'step'], outdoors: ['pole', 'step', 'road'], gym: ['wall', 'pole', 'step'] }, AWAY = ['road', 'sport', 'bicycle', 'pool'];
const canDo = (s, has, kinds = kindsOf(has)) => { const here = (o) => (o === 'rack' ? s === 'gym' && has.has('barbell') : has.has(o) || ROOM[s].includes(o)); return ABLE.reduce((n, [g, w, kit, c]) => n + (kinds.has(g) && (!w || AWAY.includes(w) || (kit && s === 'outdoors') || w.split(' ').every((p) => p.split('|').some(here))) ? c : 0), 0); };
/* for My places: the same number there. A place without a list of things counts by its kinds of equipment */
me.able = { kinds: ABLE.reduce((o, [g, , , c]) => ({ ...o, [g]: (o[g] || 0) + c }), {}), place: (p) => { const has = p.spot && fit1.items[p.spot], all = new Set(['Bodyweight', ...p.gear]); if (!has) return [...all].reduce((n, g) => n + (me.able.kinds[g] || 0), 0); const own = kindsOf(has); return canDo(p.spot, new Set([...has, ...[...all].filter((g) => !own.has(g) && ONE4[g]).map((g) => ONE4[g])]), all); } };

const noDays = () => [[], [], [], [], [], [], []], keepItems = (o) => Object.fromEntries(Object.entries(o).map(([k, v]) => [k, new Set(v)]));
const copyFit = (f) => ({ ...f, born: f.born && { ...f.born }, free: f.free.map((d) => d.map((t) => [...t])), spots: [...f.spots], items: keepItems(f.items), had: keepItems(f.had || {}), fav: [...(f.fav || [])], easy: [...(f.easy || [])], keep: [...(f.keep || [])] });
const blankFit = () => ({ born: null, sex: null, h: 69, w: 165.3, free: noDays(), spots: [], items: {}, had: {}, hard: 1, mode: 0, course: true, lv: 1, start: 0, fav: [], easy: [], keep: [] });
const fit1 = me.fit = { born: { y: yearFor(me.age, 2, 14), m: 2, d: 14 }, sex: 'm', h: 70, w: me.w, free: [0, 1, 2, 3, 4, 5, 6].map((i) => ([0, 2, 4].includes(i) ? [[1080, 1140]] : [])), spots: ['home', 'gym'], items: keepItems({ home: ['mat', 'bar', 'bench', 'dumb'], gym: [...START4.gym, 'band', 'rings'] }), had: {}, hard: 1, mode: me.bySets ? 0 : 1, course: true };

/* free time of a day: times that touch become one */
const joinTimes = (xs) => xs.sort((a, b) => a[0] - b[0]).reduce((o, t) => { const z = o.at(-1); if (z && t[0] <= z[1]) z[1] = Math.max(z[1], t[1]); else o.push([...t]); return o; }, []);
/* the days to train: as many as the level asks for, as far apart as the free days allow */
/* Hard adds one day from level 5 to 20 */
const perWeek = (lv = level, hard = 1) => (lv < 21 ? (hard === 2 && lv > 4 ? 3 : 2) : lv < 81 ? 3 : 4);
const trainDays = (f = fit1) => {
  const free = f.free.map((t, i) => (t.length ? i : -1)).filter((i) => i >= 0), n = Math.min(free.length, perWeek(f.lv, f.hard)); if (free.length <= n) return free; let best = free.slice(0, n), top = -1;
  const pick = (xs, from) => { if (xs.length === n) { const gaps = xs.map((d, i) => (xs[(i + 1) % n] - d + 7) % 7 || 7), q = Math.min(...gaps) * 10 - xs[0] * .1; if (q > top) { top = q; best = xs; } return; } for (let i = from; i < free.length; i++) pick([...xs, free[i]], i + 1); }; pick([], 0); return best;
};
/* of several times of a day the one in the evening, else the longest */
const bestTime = (f, d) => f.free[d].reduce((a, t) => (!a || (t[1] - t[0] >= 30 && t[0] >= 1020 && a[0] < 1020) ? t : a), null);
const trainLine = (f) => trainLine1(f).replace(/ ([AP]M)/g, '\u00a0$1').replace(/(\w{3}) (\d)/g, '$1\u00a0$2'), trainLine1 = (f) => { const xs = trainDays(f).map((d) => [DAY3[d], t12(bestTime(f, d)[0], 1)]), same = new Set(xs.map(([, t]) => t.slice(-2))).size < 2; if (xs.length > 1 && new Set(xs.map(([, t]) => t)).size === 1) return `${xs.map(([d]) => d).join(', ')}, ${xs[0][1]}`; return xs.map(([d, t], i) => `${d} ${same && xs.length > 2 && i < xs.length - 1 ? t.slice(0, -3) : t}`).join(', '); };
const nextTrain = (from = D + 1) => { const xs = trainDays(); for (let d = from; d < from + 8; d++) if (xs.includes(wdOf(d))) { const t = bestTime(fit1, wdOf(d)); return { d, at: t[0] }; } return null; };
const nextText = () => { const n = nextTrain(); return n ? `${dayName(n.d)}, ${t12(n.at)}` : ''; };

/* My places of Settings get the same things, and new ones when a spot is new there */
const LIKE = { home: /home|house/i, outdoors: /out|park|garden|beach/i, gym: /gym|studio|club/i };
let lost = null; /* the spot of today while it is taken off in "Where": when it comes back at once, today is there again */
const shelf = {}, spotFor = (p) => p.spot || Object.keys(LIKE).find((k) => LIKE[k].test(p.n));
const toPlaces = (f) => {
  if (!me.places) return; for (const s of f.spots) if (shelf[s]) { me.places.push(...shelf[s]); delete shelf[s]; } for (const s of f.spots) { const g = kindsOf(f.items[s]), p = me.places.find((x) => x.spot === s); if (p) p.gear = g; else me.places.push({ id: Math.random(), n: SPOTS[s][0], spot: s, gear: g, bar: { lb: 45, kg: 20 }, plates: { lb: {}, kg: {} }, bells: [] }); }
  /* a spot that is taken off waits with its plates and dumbbells until it comes back */
  me.places = me.places.filter((x) => { const on1 = !x.spot || f.spots.includes(x.spot); if (!on1) (shelf[x.spot] = shelf[x.spot] || []).push(x); return on1; }); const nth = (x) => (Object.keys(SPOTS).indexOf(x.spot) + 4) % 4; me.places.sort((a, b) => nth(a) - nth(b)); const back0 = lost && me.places.find((x) => x.spot === lost); if (back0) { me.here = back0.id; lost = null; } if (!me.places.some((x) => x.id === me.here)) { if (!lost) lost = Object.keys(shelf).find((k) => shelf[k].some((x) => x.id === me.here)) || null; me.here = (me.places[0] || {}).id; } me.place = (me.places.find((x) => x.id === me.here) || { n: 'Anywhere' }).n; news1('place', me.places.find((x) => x.id === me.here));
};
/* the planned days of the base: the sheet "Move it to" shows them */
const toWeek = () => { const xs = trainDays(); me.days = xs.map((d) => DAY3[d]); TRAIN.splice(0, 99, 0, ...Array.from({ length: 13 }, (_, i) => i + 1).filter((d) => xs.includes((wdOf(0) + d) % 7))); };
/* from one's own level on. The number of workouts stays what it was */
const toLevel = (f) => { const [l, d] = f.to; f.to = null; levelAt(l, d); HS.swaps = {}; };
/* one part was changed: k says which */
const fitted = (k) => {
  const f = fit1; if (k === 'born') me.age = ageOf(f.born); if (k === 'height') me.feet = tall1(f.h); if (k === 'weight') me.w = f.w; if (k === 'sex') me.sex = f.sex; if (k === 'free') toWeek(); if (k === 'start' && f.to) toLevel(f); if (k === 'items') toPlaces(f); if (k === 'mode') { me.bySets = !f.mode; news1('bySets', me.bySets); }
  news1(k, k === 'weight' ? me.w : undefined); news1('fit', k);
};
/* only the two places of the start belong to the setup. One that is added in My places (also a "Park") stays what it is */
after(() => { (me.places || []).forEach((p) => { const s = spotFor(p); if (fit1.spots.includes(s) && !me.places.some((x) => x.spot === s)) p.spot = s; }); }, 0);
/* equipment changed in My places: the setup shows the same */
const ONE4 = { Dumbbell: 'dumb', Barbell: 'barbell', Kettlebell: 'kettle', Band: 'band', Rings: 'rings', Cable: 'cable', Weighted: 'plate', Other: 'rope', Machine: 'legpress' };
hear1('place', () => { for (const p of me.places || []) { const has = p.spot && fit1.items[p.spot]; if (!has) continue; const own = kindsOf(has); [...has].forEach((k) => { const g = kindOf(k); if (g && !p.gear.has(g)) has.delete(k); }); p.gear.forEach((g) => { if (!own.has(g) && ONE4[g]) has.add(ONE4[g]); }); } });
me.sex = 'm'; toWeek(); hear1('bySets', () => { fit1.mode = me.bySets ? 0 : 1; }); hear1('weight', () => { if (typeof me.w === 'number') fit1.w = me.w; });
/* the pictures of this folder, each unpacked once */
const PICS = Object.fromEntries(Object.entries(HI).map(([k, v]) => { const b = atob(v.split(',')[1]), q = new Uint8Array(b.length); for (let i = 0; i < b.length; i++) q[i] = b.charCodeAt(i); return [k, URL.createObjectURL(new Blob([q], { type: 'image/webp' }))]; }));
document.head.append(make(`<style>i.hi-th{background-image:url(${PICS.things})}</style>`));
/* two of them drawn by hand, so that nobody takes them for their neighbours: the exercise bike (one covered wheel, a screen, it stands on feet) and the EZ bar (bent in the middle) */
const DRAWN = {
  bike: '<path d="M10 75h22M52 75h22M21 75v-4M63 75v-4M21 71h42"/><path d="M27 71l6-34M33 37h-9M33 37h9M31 50l21 21"/><path d="M22 34h20v5H22z" fill="#fff"/><circle cx="56" cy="54" r="15"/><circle cx="56" cy="54" r="10" fill="#fff" fill-opacity=".28"/><path d="M58 39l-3-22M55 24c6 0 10 2 12 6"/><path d="M47 7h15l2 11H49z" fill="#fff" fill-opacity=".28"/><path d="M36 60h9"/><circle cx="36" cy="60" r="2.5" fill="#fff"/>',
  ez: '<path d="M2 42h6M76 42h6" stroke-width="4"/><rect x="8" y="22" width="6" height="40" rx="3"/><rect x="14" y="28" width="5" height="28" rx="2.5"/><rect x="70" y="22" width="6" height="40" rx="3"/><rect x="65" y="28" width="5" height="28" rx="2.5"/><path d="M19 42h6l8 9 9-18 9 18 8-9h6" stroke-width="4.5"/>',
};
/* a picture of one thing, s wide */
const thing = (k, s = 84) => { if (DRAWN[k]) return `<svg class="hi-th" width="${s}" height="${s}" viewBox="0 0 84 84" fill="none" stroke="#fff" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${DRAWN[k]}</svg>`; const i = THINGS.indexOf(k); return `<i class="hi-th" style="width:${s}px;height:${s}px;background-size:${s * 8}px auto;background-position:${-(i % 8) * s}px ${-Math.floor(i / 8) * s}px"></i>`; };
