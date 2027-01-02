/* ---- What got better: every exercise against itself, then and now. Only what stands in the history: then is the first workout of the span, now the better one of the last two */
const SPAN2 = [['30 days', 30], ['3 months', 91], ['All', 1e4]]; let span2 = 1, top2 = null;
const isWeight = (p) => p.k === 'w', best2 = (x) => x.sets.reduce((a, s) => { const h = (q) => (q.k === 'Warm-up' ? -1 : q.w ? q.w * 1000 + Math.min(q.r || 0, q.r2 ?? 1e3) : worth(x.m, q)); return h(s) > h(a) ? s : a; }, x.sets[0]);
/* one line for each exercise: {key, m, n, k: 'w' 'r' 's' 'mi', p: [{d, v, s}]} oldest first */
const tracks = () => {
  const o = new Map(), add = (key, base, p) => { const t = o.get(key) || o.set(key, { key, ...base, p: [] }).get(key), z = t.p.at(-1); if (z && z.d === p.d) { if (p.v > z.v) Object.assign(z, p); } else t.p.push(p); };
  every().reverse().forEach((w) => { const loop1 = w.endless && !onlyRuns(w); if (loop1) add('endless', { m: w.x[0] && w.x[0].m, n: 'Endless', k: 's' }, { d: w.d, v: w.endless.s }); else w.x.forEach((x) => { if (isStretch(x.m)) return; const s = best2(x), c = byClock(x.m, s), k = isRun(x.m) ? 'mi' : s.w ? 'w' : s.s ? 's' : 'r', v = k === 'w' ? s.w * 1000 + Math.min(s.r || 0, s.r2 ?? 1e3) : worth(x.m, s); if (v > 0) add(x.m.id + k, { m: x.m, n: x.m.n + (c ? ', timer' : ''), k }, { d: w.d, v, s }); }); });
  return [...o.values()];
};
const sec2 = (s) => clock1(s), lb2 = (w) => numW(w), minus2 = (v) => (v < 0 ? '−' : '+');
/* in words: [from, to, unit, difference with its unit] */
const said2 = (t, a, b) => {
  if (t.k === 'w') { if (a.s.w === b.s.w) return [a.s.r, b.s.r, `reps with ${lbs(a.s.w)}`, Math.abs(b.s.r - a.s.r), 'reps']; return [lb2(a.s.w), lb2(b.s.w), me.unit, +Math.abs(lb2(b.s.w) - lb2(a.s.w)).toFixed(1), me.unit]; }
  if (t.k === 'mi') return [a.v, b.v, 'mi', +Math.abs(b.v - a.v).toFixed(1), 'mi']; if (t.k === 's') { const n = Math.abs(b.v - a.v); return [sec2(a.v), sec2(b.v), '', clock1(n), '']; } return [a.v, b.v, 'reps', Math.abs(b.v - a.v), 'reps'];
};
const better = (days = SPAN2[span2][1]) => {
  const all = tracks().map((t) => { const p = t.p.filter((x) => x.d >= D - days); if (p.length < 2) return null; const a = p[0], b = p.slice(1).slice(-2).reduce((x, y) => (y.v >= x.v ? y : x)), q = t.k === 'w' ? b.s.w * (1 + b.s.r / 90) / (a.s.w * (1 + a.s.r / 90)) : b.v / a.v; return { ...t, p, a, b, up: b.v - a.v, q }; }).filter(Boolean);
  return { up: all.filter((t) => t.up > 0).sort((x, y) => (y.b.d === D) - (x.b.d === D) || y.q - x.q), rest: all.filter((t) => t.up <= 0).sort((x, y) => y.p.length - x.p.length), all };
};
me.better = better;
/* for Welcome back: days since the last workout, and a key beside the phone that pretends they are more. It gives back the way out */
me.log.gap = () => { arrived(); return LOG.length ? D - Math.max(...LOG.map((w) => w.d)) : 0; };
/* another day has begun: what is counted from today is counted again */
me.log.today = () => fresh();
me.log.shift = (n) => { arrived(); const all = [...LOG], off = [...AWAY], move = (q) => { all.forEach((w) => { w.d -= q; }); AWAY.clear(); off.forEach(([d, k]) => AWAY.set(q > 0 ? d - q : d, k)); LOG.sort((a, b) => b.d - a.d || b.at - a.at); fresh(); }; move(n); return () => move(-n); };
const when2 = (d) => (d === D ? 'today' : d === D - 1 ? 'yesterday' : dayShort(d)), fromTo = (t) => { const [a, b, u] = said2(t, t.a, t.b); return [`${a}`, `${b}`, u]; };
const flow = (at, draw, speed = .5) => { const s = new Spring(at, speed, 1), b = body([s], () => draw(s.x)); b.draw(); return (v, quiet) => { if (quiet) { s.set(v); b.draw(); return; } s.go(v); wake(b); }; };
/* the big one: then, now, and the way between them. put() lets it flow into another exercise */
const hero2 = (p) => {
  const e = make(`<section class="pa-c pab-hero"><div class="pab-h1"><img alt=""><span class="rd pab-n"></span></div><div class="pab-h2"><span class="rd pab-a"></span>${ic('right', 30)}<span class="rd pab-b"></span><em class="rd pab-u"></em></div></section>`), im = $('img', e), n = roller($('.pab-n', e), 28), a = roller($('.pab-a', e), 56), b = roller($('.pab-b', e), 56), line = make('<div class="pab-wh"></div>'), ends = make('<div class="pab-e"><span class="rd"></span><span class="rd"></span></div>'), [d1, d2] = [...ends.children].map((x) => roller(x, 22)), more1 = make(`<button class="pa-all" data-s=".97"><span class="rd"></span>${ic('right', 20)}</button>`), cnt = roller($('span', more1), 24), unit1 = roller($('.pab-u', e), 22), row1 = ['.pab-h2 svg', '.pab-b', '.pab-u'].map((q) => { const n = $(q, e), s = new Spring(0, .5, .8), b = body([s], () => { n.style.transform = s.x ? `translateX(${s.x}px)` : ''; }); return { n, s, b }; }); let w = null, first = true, now = null;
  const tone = flow(1, (q) => { const g = clamp(q, 0, 1); e.style.background = mix(rgb('#171B19'), rgb('#18271F'), g); $('.pab-b', e).style.color = mix(rgb('#FFFFFF'), rgb(G1), g); });
  e.append(line, ends, more1); more1.onclick = () => { if (now.key !== 'endless') return go('ex-history', { id: now.m.id }); const w = LOG.find((x) => x.endless && !onlyRuns(x)); go('workout-view', { id: w.id, w, d: w.d }); };
  e.put = (t) => { const turn = now && now.key !== t.key; now = t; const [x, y, u] = fromTo(t), up = t.up > 0; if (im.dataset.i !== t.m.img) { im.dataset.i = t.m.img; im.src = `img/${t.m.img}.webp`; if (!first) bump(im, .8, .5); } n(safe(t.n), first); const was = row1.map((r) => r.n.getBoundingClientRect().left); $('.pab-h2', e).classList.toggle('pab-lo', (x + y).length > 7); a(x, first); b(y, first); unit1(u, first); if (!first) row1.forEach((r, i) => { r.n.style.transform = ''; r.s.x = was[i] - r.n.getBoundingClientRect().left; r.s.go(0); r.b.draw(); wake(r.b); }); /* the arrow and the second number glide to where there is room */ tone(up ? 1 : 0, first);
    if (!w || w.up !== up) { w = wire({ c: up ? G1 : '#C3CBC7', high: 118 }); w.up = up; line.replaceChildren(w); } w.put(t.p.map((q) => (t.k === 'w' ? q.s.w * (1 + q.s.r / 90) : q.v))); const up1 = (d) => when2(d).replace(/^t|^y/, (c) => c.toUpperCase()); d1(up1(t.p[0].d), first); d2(up1(t.p.at(-1).d), first); /* the number of what opens */ cnt(t.key === 'endless' ? `The last one, ${when2(t.p.at(-1).d)}` : `All ${me.log.of(t.m.id).length} times`, first); if (turn && p.roll.scrollTop > 60) p.glider.to(0); first = false; }; return e;
};
const lineRow = (t, f) => { const [x, y, u, diff, du] = said2(t, t.a, t.b), up = t.up > 0, same = !t.up, e = row({ img: t.m.img, t: safe(t.n), l: up ? `${`${x} to ${y} ${u}`.trim()}${t.b.d === D ? ', new today' : ''}` : same ? `${`${y} ${u}`.trim()}, as before` : `${`${y} ${u}`.trim()}, ${x} before`, end: up ? `<span class="pab-v">+${diff}<small>${du}</small></span>` : '', tap: f, cls: `pab-r${up ? '' : ' pab-q'}` }); return e; };
page('better', {
  t: 'What got better',
  make: (p) => {
    arrived(); const list = make('<div class="pa-ft"></div>'), hero = hero2(p), head = make('<p class="pa2-l pab-l"></p>'); let has = '';
    const put = (q) => {
      const { up, rest, all } = better(), none = !all.length, at = all.find((t) => t.key === top2) || up[0] || rest[0]; hero.hidden = none; if (!none) hero.put(at); const pick2 = (t) => () => { top2 = t.key; hero.put(t); mark(); }, mark = () => $$('.row', list).forEach((r) => r.setAttribute('aria-pressed', r.key === (all.find((t) => t.key === top2) || at).key));
      const one1 = (t) => { const r = lineRow(t, pick2(t)); r.key = t.key; return r; }; const key1 = JSON.stringify([...up, ...rest].map((t) => [t.key, t.a.v, t.b.v, me.unit])); if (key1 !== has) { has = key1; list.replaceChildren(...(none ? [empty1('trend', LOG.length ? 'Nothing to compare yet' : 'No workouts yet', LOG.length ? 'Do an exercise twice and it shows here' : 'It shows here once you trained twice')] : [up.length ? lab('Better', up.length) : null, up.length ? pile(up.map(one1)) : null, rest.length ? lab('Not yet', rest.length) : null, rest.length ? pile(rest.map(one1)) : null].filter(Boolean))); if (!q) arrive([...list.children].slice(0, 4), { from: 18, gap: 40 }); } mark();
    }; put(true); p.see = put; SEE.add(put);
    return [choice(SPAN2.map((x) => x[0]), span2, (i) => { span2 = i; put(); }), hero, list];
  }, seen: (p) => { if (arrived()) p.see(); }, left: (p) => { SEE.delete(p.see); top2 = null; },
});
/* the way in: one row that says the best of it. On Progress and in the profile */
const betterRow = () => { const e = row({ i: 'trend', c: G1, t: 'What got better', l: '&nbsp;', go: 'better', end: ic('right', 20), cls: 'pab-in' }), l = $('b+span', e); e.put = () => { const { up, all } = better(91), t = up[0], x = t && said2(t, t.a, t.b); e.hidden = !LOG.length; l.textContent = t ? `${t.n}, ${`${x[3]} ${x[4]}`.trim()} more` : all.length ? 'Each exercise, then and now' : 'Shows after two workouts'; }; e.put(); SEE.add(e.put); return e; };
{ const d = PAGES.progress, make1 = d.make; d.make = (p) => { const xs = make1(p), r = betterRow(); r.classList.add('pab-one'); p.row2 = r; xs.splice(3, 0, r); return xs; }; const left1 = d.left; d.left = (p) => { SEE.delete(p.row2.put); left1(p); }; }
after(() => { const r = betterRow(); r.classList.add('pab-one'); const f4 = $('.hi-f4', pp); (f4 || who).after(r); const i = below.indexOf(f4); below.splice(i < 0 ? 0 : i + 1, 0, r); for (const k of ['unit', 'workout']) hear1(k, () => after(r.put, 40)); tryKey('Pages', { i: 'trend', c: G1, t: 'What got better', l: 'Every exercise, then and now', goes: 1, f: () => go('better') }); }, 0);
