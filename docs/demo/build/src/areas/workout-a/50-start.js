/* ---- where workouts start, and the pill of one that waits */
const startList = (day) => {
  const today1 = day == null, dow = (dateOf(day || 0).getDay() + 6) % 7, all = mine.list.filter((x) => !x.off && x.ex.length), due = mine.kind === 'rotation' ? [] : (mine.week[dow] || []).map(mine.find).filter((x) => x && x.ex.length && !x.off), rest = all.filter((x) => !due.includes(x));
  const play = `<span class="wa-play">${ic(today1 ? 'play' : 'pencil', 22)}</span>`, run1 = (x) => () => shut(() => (today1 ? go('guide', ownPlan(x)) : go('log-page', { day, ...ownPlan(x) }))), sick = plan && plan.kind === 'sick', out = [];
  const card1 = (s, t, l, ids, tap, c) => { const e = box({ c, s, t: plain(t), l, end: c ? play : play.replace('wa-play', 'wa-play dim1'), tap }, [make(`<span class="wa-pics">${ids.slice(0, 4).map((id) => `<img src="img/${picOf(id)}.webp" alt="">`).join('')}${ids.length > 4 ? `<em>+${ids.length - 4}</em>` : ''}</span>`)]); e.classList.add('wa-big'); return e; };
  if (today1 && !sick && doneDay !== D) { const w = planOf(); out.push(card1('Your course', w.name, `${w.ex.length} exercises · ${w.plan} min`, w.ex.map((e) => e.id), () => shut(() => go('guide')), G1)); }
  due.forEach((x) => out.push(card1(today1 ? 'Planned for today' : 'Planned', x.n, [many(x.ex.length, 'exercise'), x.endless && 'Endless', agoText(x)].filter(Boolean).join(' · '), x.ex.map((e) => e.id), run1(x), out.length ? null : G1)));
  const rowOf1 = (x) => row({ img: picOf(x.ex[0].id), t: plain(x.n), l: [x.endless ? 'Endless' : many(x.ex.length, 'exercise'), agoText(x)].filter(Boolean).join(' · '), cls: 'wa-own', end: `<span class="wa-p2">${ic(today1 ? 'play' : 'pencil', 17)}</span>`, tap: run1(x) });
  for (const g of [...mine.groups, null]) { const xs = rest.filter((x) => (g ? x.g === g.id : !x.g)); if (xs.length) out.push(lab(g ? plain(g.n) : 'Your workouts'), pile(xs.map(rowOf1))); }
  if (out.length) out.push(lab('Or start from')); out.push(tiles([{ i: 'listplus', t: 'Pick exercises', tap: () => shut(() => go('review', { pick: 1, day })) }, { i: 'person', t: 'Choose a focus', tap: () => shut(() => go('focus', { day })) }]), /* these two run now, they write nothing down for another day */ ...(!today1 ? [] : [make('<div class="wa-g4"></div>'), tiles([{ i: 'timer', c: B1, t: 'Timer', tap: () => shut(() => go('timer')) }, { i: 'repeat', c: G1, t: 'Endless', tap: () => shut(() => go('endless')) }])])); return out;
};
const dateText = (d) => dateOf(d || 0).toLocaleDateString('en-US', { weekday: 'short', month: 'short', day: 'numeric' });
door('start', () => (WA.parked ? go('guide') : drawer({ t: 'Start workout', right: () => make(`<span class="sub">${dateText(0)}</span>`), make: () => startList(null) })));
door('start-log', (a) => { const day = a && a.day != null ? a.day : -1; return drawer({ t: 'Log a workout', right: () => make(`<span class="sub">${dateText(day)}</span>`), make: () => startList(day) }); });
/* the pill: on every page but Home, over the bar. Home says it in its own card */
const pill2 = make(`<button class="wa-pill" data-s=".97" aria-label="Back to the workout, hold to end it"><i class="wa-red"></i><span class="wa-pr"></span><span><span></span><b></b><span></span></span><span class="wa-play">${ic('play', 22)}</span></button>`), pillY = new Spring(1, .5, .74), word1 = wordsOf($('span span', pill2), 12);
let one1 = null, fromBar = 0; /* one1: the page that is just growing out of the bar or shrinking into it */
const pillDraw = () => { const q = one1 && clamp(one1.q.x, 0, 1), y = one1 ? -q * barTop() : pillY.x * 190, o = one1 ? clamp(1 - q * 5, 0, 1) : 1; pill2.style.transform = `translateY(${y}px)`; pill2.style.opacity = o; pill2.style.boxShadow = one1 ? 'none' : ''; pill2.style.visibility = !o || !one1 && pillY.x > .96 && pillY.to ? 'hidden' : ''; }, pillB = body([pillY], pillDraw, () => { if (pillY.to) redPut(0); }); app.append(pill2);
/* held: red comes in from the left for as long as the finger stays. Let go early and it goes back; full, and the workout ends with what was done */
const red = new Spring(0, .32, 1), redDraw = () => { $('.wa-red', pill2).style.transform = `translateX(${clamp(red.x, 0, 1) * 100 - 100}%)`; }, redB = body([red], redDraw), redPut = (v) => { live.delete(redB); red.set(v); redDraw(); if (!v) word1('Paused', true); };
let held1 = null, noTap = 0; const letGo = () => { const h = held1; held1 = null; if (!h || !h.on) return; noTap = performance.now(); if (h.end) return; word1('Paused'); red.go(0); wake(redB); };
const hold2 = () => { const h = held1; if (!h || h.end) return; const v = (performance.now() - h.t - 260) / 1000; if (v > 0) { if (!h.on) { h.on = true; word1('<span style="color:#fff">Hold to end</span>'); buzz('Tick'); live.delete(redB); } red.set(Math.max(red.x, clamp(v, 0, 1))); redDraw(); if (v >= 1) { h.end = true; buzz('Set done'); return endLow(); } } requestAnimationFrame(hold2); };
pill2.addEventListener('pointerdown', (e) => { if (e.button || one1 || held1 || !WA.parked || pillY.to) return; held1 = { t: performance.now(), x: e.clientX, y: e.clientY }; hold2(); }); for (const q of ['pointerup', 'pointercancel']) addEventListener(q, letGo); pill2.addEventListener('pointermove', (e) => { if (held1 && Math.hypot(e.clientX - held1.x, e.clientY - held1.y) > 44) letGo(); }); pill2.addEventListener('contextmenu', (e) => e.preventDefault());
pill2.onclick = () => { if (performance.now() - noTap < 200 || !WA.parked) return; go('guide'); }; redPut(0); pillDraw();
/* where it stands: over the bar of a page of the app, over the keys of a page on top */
const barTop = () => app.clientHeight - parseFloat(pill2.style.bottom || 102) - 74, pillFace = (top) => { const w = WA.now, n = w.ex.length, B = barsOf(w); pill2.style.bottom = (top ? (top.foot ? top.foot.offsetHeight + 12 : 14) : 102) + 'px'; $('b', pill2).textContent = w.ex[w.at].n; pill2.children[2].lastChild.textContent = whereText(w) || `Set ${w.set + 1} of ${w.ex[0].sets.length}`; $('.wa-pr', pill2).innerHTML = ringOf(B.reduce((a, b) => a + b, 0) / B.length, G1, 'bar', 46, 5, 20); };
const barOf = (p) => { const w = WA.now, i = path.indexOf(p), top = i < 0 ? path.at(-1) : path[i - 1]; if (!w || w.over || !top && !sub && here === 0 || !WA.parked && !didAny(w) && !w.side) return 0; redPut(0); pillFace(top); app.classList.add('wa-has'); return barTop(); };
/* exercises that were picked in the list stay picked when the workout is over */
let picks0 = null, picks1 = null; $('#pgo').addEventListener('click', () => { picks0 = [...picked]; }, true);
const picksBack = () => { const xs = picks1; picks1 = null; if (!xs || picking || path.length || sub || TABS[here][0] !== 'exercises') return; picking = true; xs.forEach((id) => picked.add(id)); paintPick(); };
const pillLook = () => {
  if (one1) return homeLook(); const top = path.at(-1), home1 = !top && !sub && here === 0, typing = /INPUT|TEXTAREA/.test((document.activeElement || {}).tagName || ''), yes = WA.parked && !V && !home1 && !picking && !typing; app.classList.toggle('wa-has', !!yes); if (yes) pillFace(top);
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
new MutationObserver(() => pillLook()).observe(app, { subtree: true, attributes: true, attributeFilter: ['hidden'] }); new MutationObserver(() => pillLook()).observe(deeps, { childList: true }); hear1('picking', () => pillLook()); /* it makes room for the keys while one picks exercises */ for (const q of ['focusin', 'focusout']) document.addEventListener(q, () => setTimeout(pillLook, 30));
/* the keys of Home and of the course: play starts at once, the list opens what one can start */
after(() => {
  DO.workout = () => (!WA.parked && doneDay === D && !sub ? go('start') : go('guide')); DO.start = () => (DOORS['today-list'] || PAGES['today-list'] ? go('today-list') : go('start')); $$('[data-do=workout]:not(.go)').forEach((b) => { b.dataset.do = 'start'; });
  /* Start on the lock screen called the old list */
  lock.addEventListener('click', (e) => { const b = e.target.closest('.ln .big:not(.alt)'); if (!b) return; e.stopPropagation(); unlock(0, () => { tab('home'); go('guide'); }); }, true);
});
window.__wa = { WA, zero, planOf, firstOf, nextOf, straightOn, now: () => V, skip: (ms) => { if (WA.now) WA.now.left = ms; } }; /* for tests: jump to the end of a phase */
