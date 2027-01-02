/* ---- food flies into its meal: no pop-up. The picture goes from where it was tapped to the row or the key of its meal, and that one answers with a bounce and its new number.
   Undo stands in History, for some seconds on the row of the meal, and on the key that was tapped */
const HOLD = new Map(), held = (d, m) => HOLD.get(d + '|' + m) > 0, hold = (d, m, by) => HOLD.set(d + '|' + m, (HOLD.get(d + '|' + m) || 0) + by), holding = () => [...HOLD.values()].some((v) => v > 0);
const sky1 = make('<div class="fa-fl" aria-hidden="true"></div>'); phone.append(sky1);
/* where something stands on the phone: its middle and its size */
const spotAt = (e) => { const a = sky1.getBoundingClientRect(), k = sky1.clientWidth / a.width || 1, r = e.getBoundingClientRect(); return { x: (r.left + r.width / 2 - a.left) * k, y: (r.top + r.height / 2 - a.top) * k, s: Math.min(r.width, r.height) * k }; };
const inView = (e) => { if (!e) return false; const a = sky1.getBoundingClientRect(), r = e.getBoundingClientRect(); return r.width > 14 && r.top + r.height / 2 > a.top && r.top + r.height / 2 < a.bottom; };
/* the picture that belongs to the key that was tapped: on its card, in its sheet, or the big one of its page */
const PIC1 = '.fa-pl,.fb-cf,.fb-cup,.fa-cup,.rgy,img,.fa-no'; let tapped = null;
document.addEventListener('click', (q) => { const t = q.target; if (!t.closest) return; const p = path.at(-1), c = t.closest('.fa-t,.fa-4 button,.fb-d,.fb-y,.fa-sg>div,.fa-r2,.row,.fa-pn,.fa-tl'), s = sheet && sheet.el.contains(t) ? $('.fa-hp', sheet.el) : null, e = [c && $(PIC1, c), s && $('img,.fa-no', s), !s && p && $$('.fa-pl,.rgy,.fb-cup', p.flow).find((n) => n.offsetWidth > 99)].find(inView), b = t.closest('button') || t, o = spotAt(e || b); tapped = { ...o, s: e ? Math.min(o.s, 150) : 52, at: performance.now() }; }, true);
/* one value from start to end, with a small toss. off() says it was taken back on the way: then it turns around. to() is asked in every frame, so the meal may move meanwhile */
const fly = F.fly = (html, a, to, land, off) => {
  const n = make(`<i>${html}</i>`), q = new Spring(0, 1.2, .84); let z = a, over = false, back1 = false; q.e = .002; sky1.append(n); const e0 = to(); if (e0) z = spotAt(e0); const toss = clamp(Math.hypot(z.x - a.x, z.y - a.y) * .2, 26, 84), end = () => { if (over) return; over = true; live.delete(b); n.remove(); land && land(); };
  const b = body([q], () => { if (over) return; if (!back1 && off && off()) { back1 = true; q.go(0); } const e = to(); if (e && e.isConnected) z = spotAt(e); const v = q.x, h = Math.sin(clamp(v, 0, 1) * Math.PI), s = (a.s + (clamp(z.s * .74, 30, 58) - a.s) * clamp(v, 0, 1)) * (1 + .14 * h); n.style.transform = `translate3d(${a.x + (z.x - a.x) * v - 32}px,${a.y + (z.y - a.y) * v - toss * h - 32}px,0) scale(${s / 64})`; if (back1) n.style.opacity = clamp(v * 2.5, 0, 1); if (back1 ? v < .03 : v > .982) end(); }, end);
  b.draw(); q.go(1); wake(b);
};
/* the meals of the page roll into view. What already rolls counts as where it will stand */
const pgRoll = { to: null, t: 0 }; let pgG;
const showRows = (os) => { pgG = pgG || glider(pg); const now = performance.now() - pgRoll.t < 900 ? pgRoll.to : pg.scrollTop, b = pg.getBoundingClientRect(), k = pg.offsetWidth / b.width || 1, at = (e) => (e.getBoundingClientRect().top - b.top) * k + pg.scrollTop, top = Math.min(...os.map((o) => at(o.el))), low1 = Math.max(...os.map((o) => at(o.el) + o.el.offsetHeight)), a = top - 76, z = low1 - pg.clientHeight + 124, y = now > a ? a : now < z ? Math.min(z, a) : now; if (Math.abs(y - pg.scrollTop) < 2) return; pgRoll.to = y; pgRoll.t = performance.now(); pgG.to(y); };
/* where the food of a meal goes on the page that is open: what the page itself names, the key with the name of the meal, or its row on Food. Added from elsewhere, Food opens */
const mealSpot = (m, d) => {
  const p = path.at(-1); if (p) { const own = p.takes && p.takes(m, d); if (own) return own; const k = $$('.fa-mk', p.el).find((x) => x.spot && x.day === d && x.spot(m)); if (!k) return null; if (!inView(k)) p.glider.to(Math.max(0, k.offsetTop - 20)); return { e: () => k.spot(m), hit: () => k.hit(m) }; }
  const o = !pg.hidden && F.at === d && MR.find((x) => x.k === m); if (!o) return null; showRows([o]); return { e: () => $('.fa-pt', o.el), hit: () => bump(o.el, .968, .5), row: o };
};
/* adds entries. They count at once, the meal shows them when the picture has landed. o: {t, l: words for History, from, quiet: no line in History, bare: Undo stands on the key that was tapped, not on the rows, pic: another picture that flies, land} */
const send = F.send = (es, d, o = {}) => {
  const ms = [...new Set(es.map((e) => e.meal))], from = o.from || (tapped && performance.now() - tapped.at < 2600 ? tapped : { x: sky1.clientWidth / 2, y: sky1.clientHeight * .8, s: 56 }), k = addUp(es).k; let h = null; lastMeal = { k: ms.at(-1), at: Date.now() };
  ms.forEach((m) => hold(d, m, 1)); put1(d, es); if (!o.quiet) h = note('food', O1, o.t || `Added to ${mealT(ms[0]).toLowerCase()}`, o.l || `${es.length > 1 ? es.length + ' foods' : esc(foodOfE(es[0]).n)}, ${kcals(k)}${d === D ? '' : ', ' + dayWord(d)}`, () => take1(d, es), () => put1(d, es));
  const start = () => {
    if (ms.length > 1 && !path.length && !pg.hidden) showRows(MR.filter((x) => ms.includes(x.k)));
    ms.forEach((m, i) => after(() => { const mine = es.filter((e) => e.meal === m), s = mealSpot(m, d), end = () => { hold(d, m, -1); paint(); if (h && h.off) return; if (s) { s.hit(); buzz('Landing'); if (s.row && h && !o.bare) s.row.undo(h); } if (i === ms.length - 1 && o.land) o.land(); }; if (!s) { end(); return i || say({ i: 'food', c: O1, t: `Added to ${mealT(m).toLowerCase()}`, l: d === D ? '' : dayWord(d), f: 'Landing' }); } fly(o.pic ? o.pic : mine.length === 1 ? foodImg(foodOfE(mine[0]), 64) : plate(mine, 64), from, s.e, end, () => h && h.off); }, i * 150));
  };
  after(() => { if (path.length || !pg.hidden || d !== D) return start(); tab('food'); after(start, 120); }, 0); return es;
};
/* a key that adds. It says done for a moment: a tap then takes it back, and the second tap of a double tap counts as one */
const once = F.once = (b, run) => {
  if (b.h) { if (performance.now() - b.t0 < 380) return; const h = b.h; b.off(); if (!h.off) { flip(h); buzz('Tick'); } return; }
  const was = b.innerHTML, name = b.getAttribute('aria-label'); run(); b.h = past[0]; b.t0 = performance.now(); b.innerHTML = ic('done', 24) + (b.classList.contains('fa-ad') ? 'Added' : ''); b.classList.add('ok'); b.setAttribute('aria-label', 'Added. Tap to undo'); bump(b.firstChild, .3); buzz('Tap');
  b.off = () => { clearTimeout(t); b.h = null; b.innerHTML = was; b.classList.remove('ok'); b.setAttribute('aria-label', name); bump(b.firstChild, .5); }; const t = after(() => b.h && b.off(), 3200);
};
/* the meal something goes to. With a day each key also says what is in that meal, and takes in what flies to it */
const mealKeys = F.mealKeys = (at, f, d) => {
  const ms = F.meals, n = ms.length, i = Math.max(0, ms.findIndex((m) => m.k === at)), num = d != null, name = (m) => esc(m.t) + (num ? '<em class=fa-mn></em>' : ''), line = n > 1 && n < 5, c = line ? choice(ms.map(name), i, (j) => f(ms[j].k)) : chips(ms.map(name), i, (j) => f(ms[j].k)); c.classList.add('fa-mk'); c.day = d; c.setAttribute('role', 'group'); c.setAttribute('aria-label', 'Meal');
  const bs = $$('button', c), of1 = (j) => (line ? $$('.ink', c).map((x) => x.children[j]) : [bs[j]]), R = ms.map((_, j) => of1(j).map((x) => (num ? roller($('.fa-mn', x), 17) : null))); if (line) bs.forEach((b, j) => b.setAttribute('aria-label', ms[j].t)); if (!num) return c; c.classList.add('fa-mq');
  c.put1 = (still) => ms.forEach((m, j) => { if (held(c.day, m.k)) return; const t = kcals(addUp(dayOf(c.day, m.k)).k); R[j].forEach((r) => r(t, still)); if (line) bs[j].setAttribute('aria-label', `${m.t}, ${t}`); }); c.put1(true); c.spot = (k) => bs[ms.findIndex((m) => m.k === k)]; c.hit = (k) => of1(ms.findIndex((m) => m.k === k)).forEach((x) => bump(x, .72, .36)); return c;
};
/* one small key with the name of a meal: it only takes in */
const mealTag = F.mealTag = (k, d) => { const e = make(`<span class="fa-mk fa-mt"><b>${esc(mealT(k))}</b><em class="fa-mn"></em></span>`), r = roller($('.fa-mn', e), 17); e.day = d; e.put1 = (still) => { if (!held(d, k)) r(kcals(addUp(dayOf(d, k)).k), still); }; e.put1(true); e.spot = (m) => (m === k ? e : null); e.hit = () => bump(e, .82, .36); return e; };
PAINT.push(() => $$('.fa-mk', phone).forEach((c) => c.put1 && c.put1()));
/* stands over the list of a page and does not roll away */
const pin = F.pin = (p, e) => { const first = !p.pinned; if (p.pinned) p.pinned.remove(); p.pinned = e; p.roll.before(e); e.classList.add('fa-pd'); if (first) arrive([e], { from: 22, wait: 50 }); return null; };
/* the person means this meal now */
F.pickMeal = (k) => { lastMeal = { k, at: Date.now() }; paint(); };
/* a recipe as one big card: what goes in, then how to make it. rows: the ingredients, as rows or as [food, grams, own values, cooked] */
const rx = F.rx = (rows, steps, min, cook) => {
  const e = make('<section class="fa-rx"></section>'), xs = rows && rows.map((x) => (Array.isArray(x) ? (() => { const f = ALLF.get(x[0]); return make(`<div class="fa-ri">${foodImg(f, 38)}<span>${esc(f.n)}</span><b>${amt(f, x[1], ckOf(x, cook))}</b></div>`); })() : x)); if (xs && xs.length) e.append(make('<h3>Ingredients</h3>'), ...xs);
  if (steps && steps.length) e.append(make(`<h3>How to make it${min ? `<span>${min} min</span>` : ''}</h3>`), ...steps.map((s, i) => { const m = /^(.*?[.!?:])\s*(.*)$/s.exec(s) || [0, s, '']; return make(`<div class="fa-rs"><i>${i + 1}</i><p><b>${esc(m[1].replace(/[.:]$/, ''))}</b>${m[2] ? `<span>${esc(m[2])}</span>` : ''}</p></div>`); })); return e;
};
