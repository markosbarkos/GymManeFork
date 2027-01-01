/* ---- where workouts start, and the pill of one that waits */
const startList = (day) => {
  const today1 = day == null, dow = (dateOf(day || 0).getDay() + 6) % 7, all = mine.list.filter((x) => !x.off && x.ex.length), due = mine.kind === 'rotation' ? [] : (mine.week[dow] || []).map(mine.find).filter((x) => x && x.ex.length && !x.off), rest = all.filter((x) => !due.includes(x));
  const play = `<span class="wa-play">${ic('play', 22)}</span>`, run1 = (x) => () => shut(() => (today1 ? go('guide', ownPlan(x)) : go('log-page', { day, ...ownPlan(x) }))), sick = plan && plan.kind === 'sick', out = [];
  const card1 = (s, t, l, ids, tap, c) => { const e = box({ c, s, t: plain(t), l, end: c ? play : play.replace('wa-play', 'wa-play dim1'), tap }, [make(`<span class="wa-pics">${ids.slice(0, 4).map((id) => `<img src="img/${picOf(id)}.webp" alt="">`).join('')}${ids.length > 4 ? `<em>+${ids.length - 4}</em>` : ''}</span>`)]); e.classList.add('wa-big'); return e; };
  if (today1 && !sick && doneDay !== D) { const w = planOf(); out.push(card1('Your course', w.name, `${w.ex.length} exercises · ${plan && plan.kind === 'easy' ? 8 : 12} min`, w.ex.map((e) => e.id), () => shut(() => go('guide')), G1)); }
  due.forEach((x) => out.push(card1(today1 ? 'Today’s workout' : 'Planned', x.n, [many(x.ex.length, 'exercise'), agoText(x)].filter(Boolean).join(' · '), x.ex.map((e) => e.id), run1(x), out.length ? null : G1)));
  const rowOf1 = (x) => row({ img: picOf(x.ex[0].id), t: plain(x.n), l: [many(x.ex.length, 'exercise'), agoText(x)].filter(Boolean).join(' · '), cls: 'wa-own', end: `<span class="wa-p2">${ic('play', 17)}</span>`, tap: run1(x) });
  for (const g of [...mine.groups, null]) { const xs = rest.filter((x) => (g ? x.g === g.id : !x.g)); if (xs.length) out.push(lab(g ? plain(g.n) : 'Your workouts'), pile(xs.map(rowOf1))); }
  if (out.length) out.push(lab('Or start from')); out.push(tiles([{ i: 'listplus', t: 'Pick exercises', tap: () => shut(() => go('review', { pick: 1, day })) }, { i: 'person', t: 'Choose a focus', tap: () => shut(() => go('focus', { day })) }])); return out;
};
const dateText = (d) => dateOf(d || 0).toLocaleDateString('en-US', { weekday: 'short', month: 'short', day: 'numeric' });
door('start', () => (WA.parked ? go('guide') : drawer({ t: 'Start workout', right: () => make(`<span class="sub">${dateText(0)}</span>`), make: () => startList(null) })));
door('start-log', (a) => { const day = a && a.day != null ? a.day : -1; return drawer({ t: 'Log a workout', right: () => make(`<span class="sub">${dateText(day)}</span>`), make: () => startList(day) }); });
/* the pill: on every page but Home, over the bar. Home says it in its own card */
const pill2 = make(`<button class="wa-pill" data-s=".97" aria-label="Back to the workout"><span class="wa-pr"></span><span><span>Paused</span><b></b><span></span></span><span class="wa-play">${ic('play', 22)}</span></button>`), pillY = new Spring(1, .5, .74), pillB = body([pillY], () => { pill2.style.transform = `translateY(${pillY.x * 190}px)`; pill2.style.visibility = pillY.x > .96 && pillY.to ? 'hidden' : ''; }); app.append(pill2); pillB.draw(); pill2.onclick = () => go('guide');
const pillLook = () => {
  const top = path.at(-1), home1 = !top && !sub && here === 0, typing = /INPUT|TEXTAREA/.test((document.activeElement || {}).tagName || ''), yes = WA.parked && !V && !home1 && !picking && !typing; app.classList.toggle('wa-has', !!yes);
  if (yes) { const w = WA.now, n = w.ex.length, B = barsOf(w), x = $$('span span', pill2); pill2.style.bottom = (top ? (top.foot ? top.foot.offsetHeight + 12 : 14) : 102) + 'px'; $('b', pill2).textContent = w.ex[w.at].n; pill2.children[1].lastChild.textContent = whereText(w) || `Set ${w.set + 1} of ${w.ex[0].sets.length}`; $('.wa-pr', pill2).innerHTML = ringOf(B.reduce((a, b) => a + b, 0) / B.length, G1, 'bar', 46, 5, 20); }
  const to = yes ? 0 : 1; if (pillY.to !== to) { pillY.go(to); wake(pillB); } homeLook();
};
/* Home: the card says it itself. If the page of Home listens to 'parked', it does this on its own */
let homeWas = null, homeArt = null, homeT = 0;
const homeLook = () => {
  if ((ears1.parked || []).length) return; const w = WA.parked && WA.now, pic1 = $('#p-home picture'); clearTimeout(homeT);
  if (w) { const e = w.ex[w.at], t = ['Paused', e.n.length > 18 ? e.n : `${e.n} · ${w.at + 1} of ${w.ex.length}`]; /* one line */ if ($('#ht').textContent !== t[0] || $('#hs').textContent !== t[1]) { const was = title(...t); homeWas = homeWas || was; } if (!pic1) return;
    if (!homeArt) { const h = make('<div class="wa-home"></div>'); pic1.after(h); homeArt = { h, art: takeStage(h) }; $('.fig', pic1).style.display = 'none'; } const q = V && V.art.pose(); if (q || homeArt.id !== e.id) { homeArt.id = e.id; homeArt.art.clear().to(homeArt.h).show(e.id, 0, q || {}); } } /* the drawing stands still just as it was left */
  else if (homeWas) homeT = setTimeout(() => { const was = homeWas; homeWas = null; if ($('#ht').textContent === 'Paused') title(...was); if (homeArt) { giveStage(homeArt.art); homeArt.h.remove(); homeArt = null; $('.fig', pic1).style.display = ''; } }, V ? 620 : 0); /* back again when the workout covers it */
};
new MutationObserver(() => pillLook()).observe(app, { subtree: true, attributes: true, attributeFilter: ['hidden'] }); new MutationObserver(() => pillLook()).observe(deeps, { childList: true }); for (const q of ['focusin', 'focusout']) document.addEventListener(q, () => setTimeout(pillLook, 30));
/* the keys of Home and of the course: play starts at once, the list opens what one can start */
after(() => {
  DO.workout = () => (!WA.parked && doneDay === D && !sub ? go('start') : go('guide')); DO.start = () => (DOORS['today-list'] || PAGES['today-list'] ? go('today-list') : go('start')); $$('[data-do=workout]:not(.go)').forEach((b) => { b.dataset.do = 'start'; });
  /* Start on the lock screen called the old list */
  lock.addEventListener('click', (e) => { const b = e.target.closest('.ln .big:not(.alt)'); if (!b) return; e.stopPropagation(); unlock(0, () => { tab('home'); go('guide'); }); }, true);
});
window.__wa = { WA, zero, skip: (ms) => { if (WA.now) WA.now.left = ms; } }; /* for tests: jump to the end of a phase */
