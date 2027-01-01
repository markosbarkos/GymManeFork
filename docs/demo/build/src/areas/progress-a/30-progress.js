/* the page Progress: time, muscles, days, then strength and body */
let span = 0; const SPANS = ['Week', 'Month', 'Year'], mon = (d = D) => d - col(d);
/* the month and the year roll along with the day, so the first of January is not an empty page: the last 5 weeks, the last 12 months */
const spanNow = () => {
  const go1 = (list) => ({ vals: list.map(([a, z]) => minutes(within(a, z))), labels: list.map((x) => x[2]), from: list[0][0], now: list.findIndex(([a, z]) => a <= D && z >= D), show: (v) => (v ? tight(v).replace(' min', '') .replace(' h', '') : ''), all: span < 2 });
  if (span === 0) return { ...go1([0, 1, 2, 3, 4, 5, 6].map((i) => [mon() + i, mon() + i, LETTERS()[i]])), reset: false };
  if (span === 1) return go1([4, 3, 2, 1, 0].map((i) => { const a = mon() - i * 7; return [a, a + 6, dayShort(a)]; }));
  const t = dateOf(D), at = (i) => Math.round((new Date(t.getFullYear(), t.getMonth() - i, 1, 12) - new Date(t.getFullYear(), t.getMonth(), t.getDate(), 12)) / 864e5) + D; return { ...go1(Array.from({ length: 12 }, (_, j) => { const i = 11 - j; return [at(i), at(i - 1) - 1, dstr(at(i), { month: 'short' })[0]]; })), show: (v) => (v ? tight(v) : '') };
};
const inSpan = () => within(spanNow().from, D);
const timeCard = () => {
  const e = make(`<section class="pa-c"><div class="pa-hd"><span class="rd pa-big"></span><div class="pa-rt"><div class="pa-wk"></div><div class="pa-n"><span class="rd"></span><span>workouts</span></div></div></div></section>`), time = roller($('.pa-big', e), 58), n = roller($('.pa-n .rd', e), 34), goal1 = me.goalDays || me.days.length, arc = ringy({ q: 0, s: 74, w: 9, mid: '<span class="rd"></span>' }), days = roller($('.rd', arc), 24), bars1 = beams(), s = new Spring(span ? 0 : 1, .4, .72); let first = true; $('.pa-wk', e).append(arc); e.append(bars1);
  const b = body([s], () => { const a = $('.pa-wk', e), z = $('.pa-n', e), q = s.x; a.style.transform = `scale(${Math.max(0, q)})`; a.style.opacity = clamp(q * 2 - .6, 0, 1); z.style.transform = `translateY(${q * 18}px)`; z.style.opacity = clamp(1 - q * 1.8, 0, 1); }); b.draw();
  e.put = () => { const o = spanNow(), ws = within(o.from, D), done = new Set(ws.map((w) => w.d)).size; time(long1(minutes(ws)), first); n(big(ws.length), first); days(`${done}<i>/${goal1}</i>`, first); $('.pa-wk', e).setAttribute('aria-label', `${done} of ${goal1} days`); bars1.put(o); if (!span) after(() => arc.put(Math.min(1, done / goal1)), first ? 200 : 0); s.go(span ? 0 : 1); wake(b); $('.pa-n span:last-child', e).textContent = ws.length === 1 ? 'workout' : 'workouts'; first = false; }; return e;
};
const muscleCard = () => {
  let picked = null, first = true; const e = make(`<section class="pa-c pa-mus"><b class="pa-tt">Muscles</b><button class="pa-key" data-s=".92" aria-label="The colours"><i></i><i></i><i></i><i></i>${ic('help', 15)}</button></section>`), map = bodyMap({ heat: {}, high: 268, tap: (k) => { picked = picked === k ? null : k; e.put(); } }), rows = pile([0, 1, 2, 3].map(() => band({ tap: () => go('all-muscles') }))), more1 = make(`<button class="pa-all" data-s=".97"><span></span>${ic('right', 20)}</button>`), none = make('<p class="pa-none">Your first workout lights it up</p>');
  $('.pa-key', e).onclick = () => go('trained-colours'); more1.onclick = () => go('all-muscles'); e.append(map, rows, more1, none); rows.classList.add('pa-rows');
  e.put = () => { const o = perMuscle(inSpan()), l = Object.entries(o).sort((a, b) => b[1] - a[1]), most = l[0][1]; $$('.pa-key i', e).forEach((n, i) => { n.style.background = EMBER[i + 1]; }); const h = {}; l.forEach(([k, v]) => { if (v >= .5) h[k] = v / most; }); map.put(h); map.pick(picked ? [picked] : []); const top = l.slice(0, 4); if (picked && !top.some((x) => x[0] === picked)) top[3] = [picked, o[picked]]; none.hidden = most > 0; rows.hidden = more1.hidden = !most; [...rows.children].forEach((r, i) => r.put(MUSCLE[top[i][0]], tight(top[i][1]), most ? top[i][1] / most : 0, top[i][0] === picked)); const zs = {}; l.forEach(([k, v]) => { zs[ZONE[k]] = (zs[ZONE[k]] || 0) + v; }); const miss = ZONES.filter((z) => zs[z] < 1); $('span', more1).textContent = miss.length && miss.length < 6 ? `Not yet: ${miss.join(', ').toLowerCase()}` : 'All muscles'; first = false; }; return e;
};
/* 12 weeks, or the whole year when the setting "Activity calendar" says so (me.calendar = 1) */
const dayCard = () => {
  const e = make(`<section class="pa-c"></section>`), low = make(`<div class="pa-lo"><span class="pa-fl">${ic('flame', 20)}<span class="rd"></span></span><button data-s=".95"><span class="rd"></span></button></div>`), row1 = roller($('.pa-fl .rd', low), 24), txt = roller($('button .rd', low), 24), key = $('button', low); let day1 = null, first = true;
  const words1 = (d) => { const ws = ofDay(d), m = minutes(ws); if (!ws.length) return `${dayShort(d)} · ${AWAY.has(d) ? OFFS[AWAY.get(d)][2] : 'Rest'}`; const w = ws[0]; return `${dayShort(d)} · ${w.n && w.kind !== 'course' ? safe(w.n) : w.kind === 'stretch' ? 'Stretch' : zonesOf(ws)[0] || 'Workout'}${m ? ` ${tight(m)}` : ''}`; };
  const grid = squares((d, again) => { day1 = d; if (again) go('day', { d }); say2(); }), say2 = () => { const year = !!me.calendar; txt(day1 === null ? (year ? 'Year' : '12 weeks') : `${words1(day1)}<i class="pa-arr">${ic('right', 15)}</i>`, first); key.classList.toggle('on', day1 !== null); row1(day1 === null ? `${inRow()} in a row` : inRow(), first); };
  key.onclick = () => { if (day1 !== null) go('day', { d: day1 }); else if (LOG.length) { me.calendar = me.calendar ? 0 : 1; buzz('Tick'); news1('calendar', me.calendar); } };
  e.append(grid, low); let wide1; e.put = () => { const w = me.calendar ? 53 : 12; if (w !== wide1) day1 = null; wide1 = w; grid.put(w); const n = inRow(); $('.pa-fl', low).style.visibility = n ? '' : 'hidden'; say2(); first = false; }; return e;
};
const KILOS = [186, 184.9, 183.6, 182.2, 181.4, 180.3, 179.4, 178.6, 178, 177.3, 176.6];
/* lifts that were done at least twice with weight, the big and often trained ones first */
const rank1 = (x) => x.l.length * Math.sqrt(Math.max(...x.l.map((q) => q[1].w || 1))); const lifts = () => { const o = new Map(); LOG.forEach((w) => w.x.forEach((x) => { if (x.sets.some((s) => s.w)) { const k = x.m.n; (o.get(k) || o.set(k, { m: x.m, l: [] }).get(k)).l.push([w.d, topSet(x)]); } })); return [...o.values()].filter((x) => x.l.length > 1).map((x) => ({ ...x, l: x.l.reverse() })).sort((a, b) => rank1(b) - rank1(a)); };
const shortLift = (n) => n.replace(/^(Barbell|Dumbbell|Seated Dumbbell|Close-Grip|Cable) /, '').replace(/ \(.*/, '');
const navTiles = () => {
  const l = lifts(), d = make('<div class="join pa-nav"></div>'), t = (i, c, name, v, sub1, xs, id) => { const e = make(`<button data-s=".96"><span class="pa-nt">${dot({ i, c }, 21)}<b>${name}</b></span><span class="pa-nv">${v}</span><span class="sub">${sub1}</span></button>`); if (xs) { const w = wire({ c, high: 54, thick: 3.5, soft: false }); w.put(xs); e.append(w); } e.onclick = () => go(id); return e; };
  if (BEST.size) { const a = l[0], r = [...BEST.values()].sort((x, y) => y.w.d - x.w.d)[0]; d.append(a ? t('trophy', A1, 'Strength', lbs(Math.max(...a.l.map((x) => x[1].w))), shortLift(a.m.n), a.l.map((x) => x[1].w), 'strength') : t('trophy', A1, 'Strength', setText(r.m, r.s, true), r.m.n, null, 'strength')); }
  d.append(t('scales', B1, 'Body', me.fresh && !me.weighed ? 'Add weight' : lbs(me.w, 1), me.goalW && !(me.fresh && !me.weighed) ? `Goal ${lbs(me.goalW)}` : '', me.fresh ? null : [...KILOS, me.w], 'body')); return d;
};
const startRows = () => group('Get started', [row({ i: 'bar1', c: G1, t: 'Do your first workout', go: 'focus', end: ic('right', 20) }), row({ i: 'scales', c: B1, t: 'Add your weight', ...(me.fresh && !me.weighed ? { go: 'log-weight', end: ic('right', 20) } : { end: ic('done', 22), cls: 'pa-ok' }) }), row({ i: 'camera', c: A1, t: 'Take your first photo', ...(me.pictured ? { end: ic('done', 22), cls: 'pa-ok' } : { go: 'timeline', end: ic('right', 20) }) })]);
let scroll1 = 0;
page('progress', {
  t: 'Progress', keys: () => [topKey('dots', 'More options', () => go('progress-more'))],
  make: (p) => {
    arrived(); const time = timeCard(), mus = muscleCard(), days = dayCard(), pick1 = choice(SPANS, span, (i) => { span = i; time.put(); mus.put(); }), foot1 = make('<div class="pa-ft"></div>'), top = make('<div class="pa-ft"></div>'); let was = '';
    const put = () => { time.put(); mus.put(); days.put(); const now = `${LOG.length ? 1 : 0}${BEST.size}${me.w}${me.unit}${me.fresh}${me.weighed}${me.pictured}${lifts().map((x) => x.l.at(-1)[1].w).join()}`; if (now !== was) { was = now; foot1.replaceChildren(navTiles()); top.replaceChildren(...(LOG.length ? [] : startRows())); top.hidden = !!LOG.length; } }; put(); p.see = put; SEE.add(put);
    return [top, pick1, time, mus, days, foot1];
  },
  ready: (p) => { after(() => { if (scroll1) p.glider.to(scroll1); }, 60); p.roll.addEventListener('scroll', () => { scroll1 = p.roll.scrollTop; }, { passive: true }); }, seen: (p) => { arrived(); p.see(); }, left: (p) => SEE.delete(p.see),
});
for (const k of ['calendar', 'mapLabels', 'weekStart', 'unit', 'weight', 'photo', 'goal']) hear1(k, () => { if (k === 'weight') me.weighed = true; if (k === 'photo') me.pictured = true; [...SEE].forEach((f) => f()); });
/* an empty history: after "Delete history" in Settings (news1('wipe')), or with the key beside the phone */
const wipe = () => { const was = LOG, off = [...AWAY]; LOG = []; AWAY.clear(); me.fresh = true; fresh(); return () => { LOG = was; off.forEach(([a, z]) => AWAY.set(a, z)); me.fresh = me.weighed = me.pictured = false; fresh(); }; }; hear1('wipe', wipe);
after(() => { const g = $('.chips[data-g=Days]'); if (!g) return; let back1 = null; const b = make(`<button data-s=".96">${dot({ i: 'flame', c: W1 }, 19)}<span>No workouts yet</span></button>`); b.onclick = () => { if (back1) { back1(); back1 = null; } else back1 = wipe(); b.lastChild.textContent = back1 ? 'Bring them back' : 'No workouts yet'; if (sheet) sheet?.close(); if (path.at(-1)?.id !== 'progress') go('progress'); else path.at(-1).glider.to(0); }; g.append(b); }, 0);

door('progress-more', () => menu([LOG.length && { i: 'clock', c: B1, t: 'Past workouts', v: big(LOG.length), tap: () => go('history') }, LOG.length && { i: 'report', c: W1, t: 'Report', tap: () => go('report') }, LOG.some((w) => w.kind !== 'stretch') && { i: 'export', c: G1, t: 'Share', tap: () => go('share') }, { i: 'palette', c: A1, t: 'Heat colour', stay: 1, tap: () => go('heat-colour') }]));
door('heat-colour', () => drawer({ t: 'Heat colour', make: () => {
  const o = perMuscle(within(D - 30, D)), most = Math.max(...Object.values(o), 1), h = LOG.length ? Object.fromEntries(Object.entries(o).map(([k, v]) => [k, v / most])) : { chest: 1, quads: .8, back: .6, shoulders: .45, triceps: .3, glutes: .5, abdomen: .2 }, map = bodyMap({ heat: h, high: 262 }), list = make('<div class="join pa-hc"></div>');
  list.append(...Object.entries(HEATS).map(([k, c]) => { const e = make(`<button class="pick1" data-s=".95" aria-pressed="${k === heat}"><span>${c.slice(1).map((x) => `<i style="background:${x}"></i>`).join('')}</span><b>${k}</b></button>`); e.onclick = () => { if (k === heat) return; buzz('Tap'); setHeat(k); [...list.children].forEach((n) => n.setAttribute('aria-pressed', n === e)); bump($('span', e), .8); map.put(h); [...SEE].forEach((f) => f()); }; return e; })); return [map, list];
} }));
