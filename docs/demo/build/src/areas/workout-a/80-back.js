/* ---- Welcome back: after more than a week away everything starts a little lighter, by the rules of the course.
   More than 7 days: one set less for 7 days. More than 28: weights at 80 %, more than 90: 60 %.
   Levels: the first week costs nothing. After it every level's worth of missed planned workouts is one level back, never under 1. Every workout brings one level until the old one is there.
   me.soft = {d: since when, until, days, far, part: what is left of a weight, was: the level before, set(w): the lighter weight} while it lasts */
const farOf = (n) => (n > 90 ? 3 : n > 28 ? 2 : n > 7 ? 1 : 0), softNow = () => me.soft && !me.soft.off && D < me.soft.until;
/* down to the next weight one can really load */
const lessW = (w, part) => { if (!w || part === 1) return w; const kg = me.unit === 'kg', v = (kg ? w / 2.2046 : w) * part, st = kg ? 2.5 : 5, r = Math.max(st, Math.floor(v / st + 1e-6) * st); return kg ? r * 2.2046 : r; };
/* to another level, and nothing of what was done is lost: the number of workouts and every achievement stay */
const levelTo = (n, k) => levelAt(n, k);
const backBy = (days) => { let l = level, m = Math.round(Math.max(0, days - 7) / 7 * (me.days ? me.days.length : 3)); while (l > 1 && m >= need(l)) { m -= need(l); l--; } return l; };
const softOn = (days) => { const far = farOf(days), was = [level, did], to = backBy(days); me.soft = { d: D, until: D + 7, days, far, part: [1, 1, .8, .6][far], was: to < was[0] ? was[0] : 0, sides: was, to, off: false }; me.soft.set = (w) => lessW(w, me.soft ? me.soft.part : 1); if (to < was[0]) levelTo(to, 0); news1('soft', me.soft); };
const softOff = () => { const s = me.soft; if (!s) return; me.soft = null; if (s.was && !s.off) levelTo(...s.sides); news1('soft', null); };
/* the lifts one did most, with their last weight */
const liftsBack = (n) => { const o = new Map(); me.log.all().forEach((w) => w.x.forEach((x) => { const top = Math.max(0, ...x.sets.map((s) => (s.k === 'Warm-up' ? 0 : s.w || 0))); if (!top) return; const e = o.get(x.m.id); e ? e.n++ : o.set(x.m.id, { m: x.m, w: top, n: 1 }); })); return [...o.values()].sort((a, b) => b.n * Math.sqrt(b.w) - a.n * Math.sqrt(a.w)).slice(0, n); };
/* ---- the card on Home, in the place of the card of today */
const homeP = $('#p-home'), backC = make('<section class="card wab-card" hidden></section>'); $('.card', homeP).after(backC); let backS = null, backK = '';
const backRow = (pre, t, l, v) => `<div class="wab-r">${pre}<span><b>${t}</b><span>${l}</span></span><em>${v}</em></div>`, imgB = (id) => `<img src="img/${picOf(id)}.webp" alt="">`;
const backFill = () => {
  const s = me.soft, all = workouts() + extra, first = NOW[0], rows = [backRow(`<i style="color:${G1}">${ic('lift', 24)}</i>`, 'Each exercise', '2 sets before', '1 set')]; if (s.was) rows.push(backRow(`<i style="color:${G1}">${ic('path', 24)}</i>`, 'Your course', `Level ${s.was} before`, `Level ${level}`)); if (s.part < 1) liftsBack(2).forEach(({ m, w }) => rows.push(backRow(imgB(m.id), m.n.replace(/^(Barbell|Dumbbell|Seated Dumbbell|Close-Grip) /, ''), `${lbs(w)} before`, lbs(s.set(w)))));
  backC.replaceChildren(make(`<div class="wab-h"><h2>Welcome back</h2><div><b>${big(all)}</b><span>workouts so far.<br>They all stay.</span></div></div>`), make('<div class="wab-art"></div>'), make(`<p class="wab-l">A little lighter to begin with</p>`), make(`<div class="wab-rs">${rows.join('')}</div>`), keys([{ t: 'As before', tap: asBefore }, { i: 'play', t: 'Start', main: 1, grow: 1.6, tap: () => go('guide') }], 70)); rise($('.wab-h b', backC), all);
  if (window.__stage && !still.matches) { const h = $('.wab-art', backC); backS = window.__stage(h).play(); backS.show(infoOf(first[2]).id, 0); } arrive([...backC.children], { from: 26, gap: 50 });
};
/* the person decides: everything as it was, at once */
const asBefore = () => { const s = me.soft; if (!s || s.off) return; const f = () => { s.off = true; if (s.was) levelTo(...s.sides); backLook(); news1('soft', s); }, undo = () => { s.off = false; if (s.was) levelTo(s.to, 0); backLook(); news1('soft', s); }; f(); tell('undo', G1, 'Everything as before', s.was ? `Level ${s.was}` : '', undo, f); };
const backLook = () => {
  const s = me.soft, on1 = !!(s && !s.off && me.log.all().length && Math.max(...me.log.all().map((w) => w.d)) < s.d && !WA.parked && !(plan && plan.kind === 'sick')), k = on1 ? [s.d, s.far, level, me.unit, workouts() + extra].join() : ''; if (k === backK) return; const was = backK; backK = k; if (backS) { const o = backS; backS = null; o.end(); }
  homeP.classList.toggle('wab-on', on1); backC.hidden = !on1; if (on1) backFill(); else { backC.replaceChildren(); if (was) arrive([$('.card', homeP)], { from: 30 }); }
};
/* looks at the days. Away even longer than it thought: it starts anew */
let busyB = false; const backSee = () => { if (busyB || !me.log || !me.log.gap) return; busyB = true; const n = me.log.gap(), s = me.soft; if (s && (s.d > D || (D >= s.until && n < 8) || (!s.off && farOf(n) > s.far))) softOff(); if (!me.soft && farOf(n)) softOn(n); backLook(); busyB = false; };
after(() => {
  for (const k of ['log', 'unit', 'parked', 'workout', 'wipe', 'free']) hear1(k, () => after(backSee, 0)); let day = D; setInterval(() => { if (D !== day) { day = D; if (me.log) me.log.today(); backSee(); } }, 300); backSee();
  /* every workout that starts meanwhile: the course with one set of each, weights lighter */
  const g = DOORS.guide; DOORS.guide = (o) => { if (!softNow() || WA.parked || V) return g(o); if (!o || o.course) { NOW = NOW.map((r) => { const q = [r[0], String(r[1]).replace(/\d+ sets? of/, '1 set of'), r[2]]; return Object.assign(q, { was: r.was, base: r.base }); }); return g(o); } if (me.soft.part === 1) return g(o); const w = planOf(o); if (!w.ex.some((e) => e.sets.some((s) => s.w))) return g(o); return g({ ...(Array.isArray(o) ? {} : o), light: 0, t: w.name, list: w.ex.map((e) => ({ id: e.id, n: e.n, rest: e.rest, side: e.side > 1, note: e.note, link: e.link, keep: e.keep, sets: e.sets.map((s) => ({ k: s.k, r: s.r, to: s.to, t: s.s, w: me.soft.set(s.w) })) })) }); };
  let un = null; const end1 = () => { const f = un; un = null; if (f) { softOff(); f(); backSee(); } }; tryKey('Days', { i: 'handF', c: G1, t: 'Back after a long break', l: 'As if the last workout was 5 weeks ago', sw: 1, at: () => !!un, f: () => { if (un) end1(); else un = me.log.shift(34); if (sheet) sheet?.close(); if (here !== 0 || sub || path.length) tab('home'); } }); pretend({ on: () => (un ? 'Back after 5 weeks' : ''), off: end1 });
}, 30);
