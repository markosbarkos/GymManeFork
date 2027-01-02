/* ---- the keys of Home, and the keys beside the phone */
paintP(); look(true); blocks(); streak1();
after(() => {
  Object.assign(DO, { workout: () => { const s = HS.now; if (s === 'parked') return go('guide'); if (s === 'done' && !sub) return trainAgain(); if (sub === 'course' && !fit1.course) return go('guide'); return startNow(); }, day: () => dayKeys(), start: () => go('today-list') }); look(true);
  DO.day = () => { if (HS.demo) { HS.demo = null; look(); } dayKeys(); };
}, 60);
/* the gear always opens the settings, also while the picture still flies to or from the profile: for that moment the bell stands over the gear. The flight ends first, else it would take the bell away from the page that opens */
const gear = $('[data-do=settings]', hpg); const place1 = () => { if (bell.parentElement === gear.parentElement && gear.offsetWidth) hpg.style.setProperty('--hj-b', gear.offsetLeft - bell.offsetLeft + 'px'); }; new ResizeObserver(place1).observe(hpg); document.addEventListener('click', (e) => {
  if (!fl || (goal ? fz.x > .6 : sheet)) return; const r = gear.getBoundingClientRect(), on1 = e.clientX > r.left - 4 && e.clientX < r.right + 4 && e.clientY > r.top - 4 && e.clientY < r.bottom + 4, k = e.target.closest('#p-home [data-do]:not([data-do=profile])');
  if (on1) { e.stopPropagation(); e.preventDefault(); if (goal) tab('home'); landed(); DO.settings(); } else if (k && !goal) landed();
}, true);
/* ---- the keys beside the phone for Home */
const homeR = new Spring(0, .5, 1), homeB = body([homeR], () => { hpg.scrollTop = homeR.x; }), rollH = (y, speed = .5) => { homeR.x = hpg.scrollTop; homeR.feel(speed, 1).go(clamp(y, 0, hpg.scrollHeight - hpg.clientHeight)); wake(homeB); }; for (const q of ['pointerdown', 'wheel', 'touchstart']) hpg.addEventListener(q, () => live.delete(homeB), { passive: true });
const onHome = (f) => { if (sheet) sheet?.close(); if (here !== 0 || sub || path.length) { tab('home'); after(f, 420); } else f(); };
/* all sections at once. Home rolls past them while they come and back to the first one; when they go it rolls there first, lets them go and rolls up to the card */
let turnH = 0, mineH = false; const allOn = () => me.home.order.every((k) => me.home.on[k]), noneOn = () => !me.home.order.some((k) => me.home.on[k]), setAll = (v) => me.home.order.forEach((k) => { me.home.on[k] = v; }), firstB = () => blks.offsetTop - 62;
const sections = (v) => onHome(() => {
  const me1 = ++turnH, ok = (f, ms) => after(() => me1 === turnH && f(), ms), clear1 = () => [...blks.children].forEach((e) => { e.style.opacity = e.style.scale = ''; }); mineH = v; clear1();
  if (v) { const was = allOn(); setAll(true); news1('home'); if (!was) arrive([...blks.children], { from: 60, gap: 130, wait: 160 }); rollH(1e5, 1.9); ok(() => rollH(firstB(), 1), 2100); return; }
  if (noneOn()) { rollH(0); bump(card0, .97, .5); return; } const far = Math.abs(hpg.scrollTop - firstB()) > 90; if (far) rollH(firstB(), .6); setAll(false); const xs = [...blks.children].reverse();
  xs.forEach((e, i) => ok(() => { const s = new Spring(1, .34, 1).go(0); wake(body([s], () => { if (me1 !== turnH) return; e.style.opacity = clamp(s.x, 0, 1); e.style.scale = .9 + .1 * s.x; })); }, (far ? 620 : 120) + i * 90)); ok(() => rollH(0, .7), (far ? 620 : 120) + xs.length * 90 + 160); ok(() => { clear1(); news1('home'); }, (far ? 620 : 120) + xs.length * 90 + 1100);
});
/* whoever turns the suggestion on or off sees what really happens, and not what a key beside the phone pretends */
let sug0 = me.home.on.suggest; hear1('home', () => { const v = me.home.on.suggest; if (v === sug0) return; sug0 = v; if (!HS.demo) return; HS.demo = HS.demo === 'free' || HS.demo === 'none' ? (v ? 'free' : 'none') : null; look(true); });
after(() => {
  const S = [[null, 'As it is today'], ['rest', 'Rest day'], ['ask', 'Train today?'], ['later', 'Later today'], ['done', 'Done for today'], ['parked', 'Left halfway'], ['plan', 'Own workout'], ['ownrest', 'Own rest day'], ['free', 'No course or plan'], ['none', 'Nothing planned']];
  const kind1 = () => HS.demo || (HS.light ? 'light' : HS.best ? 'back' : HS.later && HS.later.demo ? 'later' : null), /* Left halfway: the workout page really has one that was left after its first exercise, so Carry on goes on there */ half = (v) => DOORS['guide-half'] && DOORS['guide-half']({ on: v }), put = (k) => { if ((k === 'parked') !== (HS.demo === 'parked')) half(k === 'parked'); HS.light = k === 'light'; HS.best = k === 'back' ? level + 3 : 0; HS.demo = ['light', 'back', null].includes(k) ? null : k; HS.later = k === 'later' ? { d: D, at: 1210, demo: 1 } : null; look(); };
  S.forEach(([k, t]) => tryKey('Card', { t, at: () => kind1() === k, f: () => onHome(() => { rollH(0); if (kind1() === k) bump(card0, .97, .5); put(k); }) }));
  tryKey('Below', { t: 'Only the card', at: noneOn, f: () => sections(false) }); tryKey('Below', { t: 'All six sections', at: allOn, f: () => sections(true) }); (TRY.sums = TRY.sums || []).push([$('i', hosts.Below.parentElement), () => `${me.home.order.filter((k) => me.home.on[k]).length} of ${me.home.order.length} on now`]);
  pretend({ on: () => (path.some((p) => p.id === 'hi-intro') ? 'The introduction' : ''), off: () => {} }); pretend({ on: () => (HS.from != null ? 'Somebody new' : ''), last: 1, off: () => location.reload() }); pretend({ on: () => (kind1() ? S.find((x) => x[0] === kind1())[1] : ''), off: () => put(null) }); pretend({ on: () => (mineH && allOn() ? 'All sections on Home' : ''), off: () => sections(false) });
  pretend({ on: () => (!HS.demo && (HS.done === D || HS.later && !HS.later.demo) ? CARD[HS.now] && HS.now === 'done' ? 'Done for today' : 'Later today' : ''), off: () => { HS.done = HS.later = HS.yes = null; HS.pace = 0; look(); } });
}, 0);
