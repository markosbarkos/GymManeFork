/* ---- what came from the band, and when it reached the app. Measured: when the band took it. Received: when GymMane got it. Never one for the other */
/* minutes since the day 0 began */
const absOf = (d, m) => d * 1440 + m, dayIn = (t) => Math.floor(t / 1440), minIn = (t) => t - dayIn(t) * 1440;
const clockX = (m) => clock12(m).replace(/^(\d+) /, '$1:00 ');
const dayIs = (d) => (d === D ? 'Today' : d === D - 1 ? 'Yesterday' : dateOf(d).toLocaleDateString('en-US', { weekday: 'short', month: 'short', day: 'numeric' }));
const whenIn = (t) => (dayIn(t) === D ? '' : dayIs(dayIn(t)).replace('Yesterday', 'yesterday') + ', ') + clockX(minIn(t)), span1 = (a, b) => { const x = clockX(minIn(a)), y = clockX(minIn(b)); return `${x.slice(-2) === y.slice(-2) ? x.slice(0, -3) : x} to ${y}`; };
/* in: needs the account, wait: on its way, none, got and ok: arrived, allow and off: Health Connect or Mi Fitness keep it back */
const empty2 = () => !!(me.health && me.health.empty), howOf = (k) => (!isX(k) ? (ALLOW[k] !== 'ok' ? ALLOW[k] : X.s === 'empty' || empty2() ? 'none' : 'ok') : ['signing', 'first'].includes(X.s) ? (X.got.has(k) ? 'got' : 'wait') : X.got.has(k) && !empty2() ? 'ok' : signed() ? 'none' : 'in');
/* Xiaomi does not send the distance. All the others come from there while one is signed in and online, and from Health Connect otherwise */
const fromOf = (k) => (isX(k) || k !== 'far' && ['in', 'old', 'again', 'first'].includes(X.s) ? 'Xiaomi' : 'Health Connect');
/* the app fetches every hour in the background, and once more when it is opened */
const lastOf = (k) => absOf(D, fromOf(k) === 'Xiaomi' || X.s === 'old' ? syncAt() : Math.max(syncAt(), nowMin() - 4)), comes = (t, last) => { const h = Math.ceil((t - 31) / 60) * 60 + 31; return h <= last ? h : t <= last ? last : null; };
const val1 = (k, d, or) => { const v = me.health && me.health.get ? me.health.get(k, d, 1) : or; return v == null ? null : v; }, night1 = (d, v) => { const n = me.health && me.health.night && me.health.night(d); return n ? [n.from, n.to] : [-52, v - 38]; };
/* everything that arrived, the newest first: [{v: the value, w: what was measured when, in: when it came}] */
const arrivals = (k) => {
  const L = [], last = lastOf(k), add = (d, v, from, to, w) => { const t = comes(absOf(d, to), last); if (t !== null) L.push({ v, in: t, at: absOf(d, to), w: w || `Measured ${dayIn(absOf(d, to)) !== dayIn(t) ? dayIs(dayIn(absOf(d, to))) + ', ' : ''}${from === null ? clockX(to) : span1(absOf(d, from), absOf(d, to))}` }); };
  for (let d = D; d > D - 14; d--) {
    const wob = (i, n) => Math.round((dice1(d * 7.3 + i * 3.1 + k.length) - .5) * 2 * n), sl = val1('sleep', d, 468), nt = sl && night1(d, sl);
    if (k === 'stages' && sl) add(d, `${Math.floor(sl / 60)} h ${sl % 60} min of sleep`, ...nt);
    if (k === 'hrv' && nt && val1('hrv', d, 52)) add(d, `${val1('hrv', d, 52)} ms`, ...nt); if (k === 'breath' && nt && val1('br', d, 14.2)) add(d, `${val1('br', d, 14.2)} a minute`, ...nt);
    if (k === 'rhr' && nt && val1('rhr', d, 58)) add(d, `${val1('rhr', d, 58)} bpm`, null, nt[1] + 4, `Value for ${dayIs(d).replace('Today', 'today').replace('Yesterday', 'yesterday')}`);
    if (d <= D - 7) continue; const so = (v, f) => [600, 800, 1000, 1180, 1379].filter((m) => d < D || m < minIn(last) - 20).concat(d === D ? [minIn(last)] : []).forEach((m) => { const q = d === D ? clamp((m - 400) / Math.max(60, minIn(last) - 400), .02, 1) : clamp((m - 400) / 960, 0, 1); if (d === D || m === 1379) add(d, f(d === D ? v * q : v), null, m, d === D ? `Measured until ${clockX(m)}` : 'Measured all day'); });
    if (k === 'stress' && val1('stress', d, 23) !== null) [490, 585, 680, 800, 945, 1090, 1240].forEach((m, i) => add(d, String(d === 0 ? [21, 18, 26, 32, 22, 19, 23][i] : clamp(val1('stress', d, 23) + wob(i, 8), 5, 96)), null, m));
    if (k === 'hr') [60, 240, 420, 600, 780, 960, 1140, 1320].forEach((m, i) => { const day = m > 400, lo = (day ? 62 : 52) + wob(i, 3); add(d, `${lo} to ${lo + (day ? 34 : 14) + wob(i + 9, 8)} bpm`, m, m + 29); });
    if (k === 'o2' && val1('ox', d, 97)) [190, 415, 855].forEach((m, i) => add(d, `${Math.min(100, val1('ox', d, 97) + wob(i, 1))} %`, null, m));
    if (k === 'steps' && val1('steps', d, 6240)) so(val1('steps', d, 6240), (v) => `${big(Math.round(v))} steps`); if (k === 'cal' && val1('cal', d, 412)) so(val1('cal', d, 412), (v) => `${big(Math.round(v))} kcal`);
    if (k === 'far' && val1('dist', d, 2.87)) so(val1('dist', d, 2.87), (v) => (me.unit === 'kg' ? `${(v * 1.609).toFixed(2)} km` : `${v.toFixed(2)} mi`));
  }
  return L.sort((a, b) => b.in - a.in || b.at - a.at);
};
/* the record of one of them. What is still to do stands at its foot: sign in, allow, switch on, ask again */
door('band-log', ({ k }) => {
  const [, i, c, t, way] = ALLX.find((x) => x[0] === k), top = make('<div></div>'), list = make('<div class="sb-log"></div>'), foot = make('<div></div>'); let was = '';
  const act = () => {
    const a = howOf(k); if (isX(k) && !signed() && !WORKS.has(X.s)) return { t: 'Sign in', main: 1, tap: () => { bandEl = null; go('xiaomi-sign-in'); } };
    if (a === 'allow') return { t: 'Allow', main: 1, tap: () => ofPhone('Health Connect', make(`<p class="say sb-say">Allow GymMane to read ${t.toLowerCase()}?</p>`), () => keys([{ t: 'Don’t allow', tap: () => go('band-log', { k }) }, { t: 'Allow', main: 1, tap: () => { ALLOW[k] = 'ok'; buzz('Set done'); go('band-log', { k }); } }])) };
    if (a === 'off') return { t: 'Turn on', main: 1, tap: () => ofPhone('Mi Fitness', pile([flick({ i, c, t: `Share ${t.toLowerCase()}`, at: false, f: () => { ALLOW[k] = 'ok'; after(() => go('band-log', { k }), 320); } })]), () => keys([{ t: 'Done', main: 1, tap: () => go('band-log', { k }) }])) };
    return a === 'none' ? { t: X.s === 'again' ? 'Checking' : 'Check again', i: 'turnR', main: 1, off: X.s === 'again', tap: () => X.s !== 'again' && update1() } : null;
  };
  const see = (first) => {
    const a = howOf(k), L = a === 'ok' || a === 'got' ? arrivals(k) : [], key1 = [a, X.s, L.length, L[0] && L[0].in, D].join(); if (key1 === was) return; was = key1; const H = !first && sheet && sheet.el.contains(list) && sheet.el.offsetHeight, l = L[0];
    top.className = l ? 'sb-last' : ''; top.replaceChildren(...els(l ? [box({ s: 'Last received', t: `${dayIs(dayIn(l.in))}, ${clockX(minIn(l.in))}`, l: `From ${fromOf(k)}`, c: X.s === 'old' ? O1 : G1, end: `<span class="sb-tick" style="color:${X.s === 'old' ? O1 : G1}">${ic(X.s === 'old' ? 'clock' : 'done2', 30)}</span>` }), make('<p class="sub sb-what">Measured is when your band took it. Received is when it reached GymMane.</p>')]
      : empty1(i, a === 'wait' ? 'On its way' : 'Nothing received yet', { in: 'It only comes with your Xiaomi account.', allow: 'Health Connect needs your permission.', off: 'Sharing is off in Mi Fitness.', none: isX(k) ? `Turn it on, on the band<br><span class="sb-way">${way}</span>` : 'Wear your band and open Mi Fitness once.', wait: '' }[a] || '')));
    const days = []; L.forEach((x) => { const d = dayIn(x.in); if (!days.length || days.at(-1)[0] !== d) days.push([d, []]); days.at(-1)[1].push(x); });
    list.replaceChildren(...days.flatMap(([d, xs]) => [lab(dayIs(d)), pile(xs.map((x) => make(`<div class="row pl sb-arr"><span><b>${x.v}</b><span>${x.w}</span></span><span class="sb-in"><span>Received</span><b>${clockX(minIn(x.in))}</b></span></div>`)))]));
    foot.replaceChildren(keys([{ t: 'Back', i: 'left', tap: () => go('band', { at: k }) }, act()])); if (H) { const q = $('.body', sheet.el); sheet.size(H); q.style.touchAction = q.scrollHeight > q.clientHeight + 2 ? 'pan-y' : 'none'; q.dispatchEvent(new Event('scroll')); arrive([...top.children, ...list.children].slice(0, 8), { from: 14, gap: 24 }); }
  };
  see(true); const watch1 = () => (list.isConnected ? see() : ear.delete(watch1)); ear.add(watch1); bandEl = list; return rested(drawer({ t, left: () => ear.delete(watch1), make: () => [top, list], foot: () => foot }));
});
