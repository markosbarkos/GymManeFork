/* ---- Health: the page of the bar. The card of the day and the row of nights stay as they were approved; around them everything the band knows */
const pH = $('#p-health'), ov2 = $('.ov', pH), goalCard = $('.fe', pH), relay = make('<div hidden></div>');
/* the base still writes its numbers into the old places: they are kept out of sight and tell when a night came in */
{ const old = $('.two', pH), list = $('.stack', pH); ['ovq', 'ovl', 'ovr', 'ovs'].forEach((id) => relay.append($('#' + id))); pH.append(relay); const two = make('<div class="hb-two"></div>'); old.replaceWith(two); list.remove(); }
const twoH = $('.hb-two', pH);
const watchKey = topKey('hbWatch', 'Your band', () => go('band')), pickKey = topKey('sliders', 'Health data', () => go('health-picker')), wDot = make('<i class="hb-wd"></i>'); watchKey.append(wDot); $('h1', pH).after(watchKey, pickKey);
ov2.removeAttribute('data-do'); ov2.className = 'ov hb-ov'; ov2.innerHTML = '<span><span class="sub">Overall</span><b class="rd"></b><span class="sub hb-l"></span></span><span class="hb-rr"></span>'; ov2.onclick = () => go('overall');
const ovWord = roller($('.rd', ov2), 46), ovRing = ringy({ q: 0, c: '#A9DB62', s: 92, w: 11 }); $('.hb-rr', ov2).append(ovRing); const ovArc = $('.a', ovRing); ovArc.style.transition = 'none';
/* a ring whose colour flows with its word */
const flowInk = (f) => { let a = null, z = null; const s = new Spring(1, .5, 1), b = body([s], () => f(css3(blend(a, z, clamp(s.x, 0, 1))))); return (c) => { const n = num3(c); a = z ? blend(a, z, clamp(s.x, 0, 1)) : n; z = n; s.set(0); s.go(1); wake(b); }; };
const ovInk = flowInk((c) => { ovArc.style.stroke = $('.rd', ov2).style.color = ovFace.style.color = c; ov2.style.background = css3(blend([19, 19, 20], num3(c), .09)); });

/* the face in the ring: two eyes and a mouth. One set of numbers for each word, and it moves from one to the next. Without data there is no face.
   eyes: width, bend, tilt · mouth: width, bend of the upper and of the lower lip, height */
const FACES = { Great: [3.6, -5, 0, 10, 2, 17, 4], Good: [0, 0, 0, 9.5, 8.5, 8.5, 5.5], Okay: [0, 0, 0, 8.5, 0, 0, 8], Poor: [0, 0, 0, 8.5, -8, -8, 11], Terrible: [3.6, 0, 2.6, 9, -11, -11, 12.5] };
const faceOf = (s) => { const e = make(`<svg class="hb-fa" width="${s}" height="${s}" viewBox="-24 -24 48 48" fill="none" stroke="currentColor" stroke-width="4.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path/><path/><path fill="currentColor"/></svg>`), [l, r, m] = $$('path', e), S = FACES.Okay.map((v) => new Spring(v, .46, .74)), on = new Spring(0, .42, .72), n = (v) => v.toFixed(2); S.forEach((q) => { q.e = .01; }); on.e = .002;
  const b = body([...S, on], () => { const [w, t, k, a, u, d, y] = S.map((q) => q.x), W = Math.max(.01, w), eye = (x, z) => `M${n(x - W)} ${n(-6 + k * z)}Q${n(x)} ${n(-6 + t)} ${n(x + W)} ${n(-6 - k * z)}`; l.setAttribute('d', eye(-8.5, 1)); r.setAttribute('d', eye(8.5, -1)); m.setAttribute('d', `M${n(-a)} ${n(y)}Q0 ${n(y + u)} ${n(a)} ${n(y)}Q0 ${n(y + d)} ${n(-a)} ${n(y)}Z`); e.style.transform = `scale(${Math.max(0, on.x)})`; e.style.visibility = on.x < .01 ? 'hidden' : ''; }); b.draw();
  e.put = (word) => { const f = FACES[word]; if (f) S.forEach((q, i) => (on.x < .01 ? q.set(f[i]) : q.go(f[i]))); on.go(f ? 1 : 0); wake(b); }; return e; };
const ovFace = faceOf(50); ovRing.lastElementChild.append(ovFace);

/* Sleep and Muscles */
const tSleep = make(`<button class="hb-t" data-s=".96"><span class="sub">Sleep</span><b class="rd"></b><em></em><span class="hb-tp"></span></button>`), tMus = make(`<button class="hb-t g" data-s=".96"><span class="sub">Muscles</span><b class="rd"></b><em></em><span class="hb-tp"></span></button>`), rSleep = roller($('.rd', tSleep), 30), rMus = roller($('.rd', tMus), 30), rb0 = ribbon({ high: '74px', small: 1, back: '#1D1A26' }), sl7 = spark(64);
$('.hb-tp', tSleep).append(rb0, sl7); tSleep.onclick = () => (slept2(D) === null && !anyNight() ? go('daily', { k: 'sleep' }) : go('sleep')); tMus.onclick = () => go('recovery'); twoH.append(tSleep, tMus); let mapS = null;
const anyNight = () => { for (let d = D; d > D - 8; d--) if (slept2(d) !== null) return d; return null; }, lastNight = () => anyNight() ?? D;

/* Your usual: four small tracks, the white dot is last night */
const FOUR = [['sleep', 'moon'], ['rhr', 'heart'], ['hrv', 'hbWave'], ['stress', 'hbStress']], uCard = make(`<button class="hb-us" data-s=".98"><span class="row">${dot({ i: 'hbUsual', c: B1 })}<span><b>Your usual</b><span></span></span></span><span class="hb-u4"></span></button>`), uBars = FOUR.map(([k, i]) => { const e = make(`<span style="--c:${KIND[k].c}">${ic(i, 18)}</span>`), r = rangeBar(k === 'stress' ? B1 : KIND[k].c); e.append(r); $('.hb-u4', uCard).append(e); return [k, r, e]; }); uCard.onclick = () => go('usual');
const nightsBox = make('<div class="stack hb-st"></div>'); goalCard.before(nightsBox); nightsBox.append(goalCard, uCard);
/* what counts as a night, in one line. It follows the goal */
goalCard.onclick = () => { weekSheet(LINES.sleep); const t = make('<p class="say hb-from"></p>'), put = () => { t.textContent = `A night counts from ${dur(sleepGoal - SLACK)}.`; }; put(); $('.sh', sheet.el).after(t); $('#goal', sheet.el).addEventListener('click', put); sheet.H = sheet.el.offsetHeight + 14; sheet.y.x = sheet.H; };

/* when something needs the person */
const bandCard = make(`<button class="hb-band" data-s=".98">${bandArt(72)}<span><b>Mi Band</b><span></span></span><span class="sm w" role="button">Sign in</span></button>`), hcKey = make(`<button class="big hb-hc" data-s=".97">${ic('heartbeat-fill', 24)}<span>Use Health Connect</span></button>`);
bandCard.onclick = (e) => go(e.target.closest('.sm') ? 'xiaomi-sign-in' : 'band'); hcKey.onclick = () => askPhone(['steps', 'dist', 'cal'], () => { HB.empty = false; HB.half = true; tellH(); tell('heartbeat-fill', G1, 'Health Connect is on', 'Steps and sleep'); }); ov2.before(bandCard, hcKey);

/* the values: every one has the picture that fits it */
const gone2 = { rhr: 1, hrv: 1, br: 1, stress: 1 }, seenV = (k) => isOn(k) && !(HB.half && gone2[k]), valuesBox = make('<div class="hb-vs"></div>'), moveBox = make('<div class="hb-vs"></div>'); pH.insertBefore(valuesBox, relay); pH.insertBefore(moveBox, relay);
const ask0 = (k) => ['steps', 'dist', 'cal'].includes(k) && !HB.allow[k], week0 = (k) => [6, 5, 4, 3, 2, 1, 0].map((i) => get0(k, D - i)), lastOf = (k) => { for (let d = D; d > D - 8; d--) { const v = get0(k, d); if (v !== null) return [v, d]; } return [null, D]; };
/* one tile. wide: it has the whole line, and its picture stands beside the number */
const vTile = (k, wide) => {
  const q = KIND[k], e = make(`<button class="hb-v${wide ? ' w' : ''}" data-s=".97" data-k="${k}"><span class="hb-vt">${ic(q.i, 20)}<span>${wide ? q.t : q.s || q.t}</span><em></em></span><span class="hb-vn"><b class="rd"></b><small>${q.u}</small></span></button>`), r = roller($('.rd', e), 32), sp = spark(wide ? 62 : 28), em = $('em', e); e.append(sp); let first = true;
  e.put = () => {
    const no = ask0(k), [v, d] = no ? [null, D] : lastOf(k), z = v === null ? null : zoneOf(k, v), c = inkOf(k, v ?? 20), live1 = k === 'hr' && d === D ? dayLine('hr', D).at(-1)[1] : v; e.style.setProperty('--c', c); $('small', e).textContent = no || v === null ? '' : k === 'steps' && wide ? `of ${HB.goal.steps.toLocaleString('en-US')}` : q.u; r(no ? 'Tap to allow' : v === null ? '–' : txt0(k, live1), first); e.classList.toggle('ask', no);
    em.textContent = no ? '' : d !== D && v !== null ? dayW(d) : z && k !== 'stress' && !['Normal', 'Usual'].includes(z.n) ? z.n : v === null ? 'No data yet' : ''; em.style.color = em.textContent === (z && z.n) ? z.c : '';
    const xs = week0(k); sp.put(no || v === null ? () => {} : k === 'hr' ? spLine(dayLine('hr', d).filter((x, i) => i % 3 === 0).map((x) => x[1]), R1, true) : z && ['stress', 'ox'].includes(k) ? spZone(z) : ['steps', 'dist', 'cal'].includes(k) ? spBars(xs, c, k === 'steps' ? HB.goal.steps : 0) : spLine(xs, c)); first = false;
  };
  e.onclick = () => (ask0(k) ? askPhone([k], () => tellH()) : go(k === 'steps' ? 'steps' : k === 'dist' || k === 'cal' ? 'daily' : 'vital', { k })); e.again = sp.again; return e;
};
let tilesV = [], tilesKey = '';
const layV = () => {
  const a = ['rhr', 'stress', 'hrv', 'ox', 'br'].filter(seenV), b = ['dist', 'cal'].filter(seenV), key = [seenV('hr'), a, HB.empty, seenV('steps'), b].join('/'); if (key === tilesKey) return; tilesKey = key; tilesV = [];
  const put = (box1, first, rest) => { const xs = [...(first ? [first] : []), ...rest.map((x, i) => vTile(x, rest.length % 2 && i === rest.length - 1))]; box1.replaceChildren(...xs); box1.hidden = !xs.length; tilesV.push(...xs); const n = xs.length, head2 = first ? 1 : 0; xs.forEach((e, i) => { const w = e.classList.contains('w'), at = (i - head2) % 2, top1 = i === 0 || !head2 && i === 1 && !w && !xs[0].classList.contains('w'), low1 = i === n - 1 || i === n - 2 && !w && !xs[n - 1].classList.contains('w') && at === 0; const R = (y) => (y ? 30 : 12); e.style.borderRadius = `${R(top1 && (w || at === 0))}px ${R(top1 && (w || at === 1))}px ${R(low1 && (w || at === 1))}px ${R(low1 && (w || at === 0))}px`; }); };
  put(valuesBox, seenV('hr') ? vTile('hr', true) : null, HB.empty ? [] : a); put(moveBox, seenV('steps') ? vTile('steps', true) : null, b);
};
const paintH = (still1) => {
  const d = lastNight(), over = OVER(D), v = HB.empty ? null : slept2(d), n = v === null ? null : nightOf(d), st = get0('stress', D), out = me.band === false; layV();
  ov2.hidden = HB.empty || !isOn('sleep'); ovWord(over || 'No data yet', still1); ovInk(over ? Q[over][0] : '#8D9390'); ovRing.put(over ? Q[over][1] : 0); ovFace.put(over); $('.hb-l', ov2).textContent = over ? [`Slept ${dur(slept2(D))}`, st !== null && seenV('stress') && `${word3(st).toLowerCase()} stress`].filter(Boolean).join(', ') : ''; const u = usual0('sleep');
  tSleep.hidden = HB.empty || !isOn('sleep'); if (!tSleep.hidden) { rSleep(v === null ? '–' : dur(v), still1); $('em', tSleep).textContent = v === null ? 'No data yet' : d !== D ? dayW(d) : u && u.avg - v >= 120 ? `${dur(Math.round((u.avg - v) / 10) * 10)} less than usual` : ''; const st7 = n && n.p && !HB.half; rb0.hidden = !st7; sl7.hidden = !!st7 || v === null; if (st7) rb0.put(n); else if (n) sl7.put(spBars([6, 5, 4, 3, 2, 1, 0].map((i) => slept2(D - i)), V1, sleepGoal - SLACK)); }
  const m = weekMin(), got = Object.values(m).filter((v) => v >= .5).length; rMus(got ? `${got} of 14` : 'None yet', still1); const heat = heatWeek(m); if (!mapS) { mapS = bodyMap({ heat, high: 96 }); $('.hb-tp', tMus).append(mapS); } else mapS.put(heat); twoH.classList.toggle('one', tSleep.hidden); $('em', tMus).textContent = 'Trained in 7 days';
  const sleepOn = isOn('sleep'), usualOn = !HB.half && FOUR.some(([k]) => isOn(k)); nightsBox.hidden = HB.empty || !sleepOn && !usualOn; goalCard.hidden = !sleepOn; uCard.hidden = !usualOn; uCard.classList.toggle('solo', !sleepOn); uBars.forEach(([k, r, e]) => { const w = k === 'stress' ? get0(k, D - 1) : get0(k, d); if (k === 'stress') { const c = inkOf(k, w ?? 20); r.ink(c); e.style.setProperty('--c', c); } e.hidden = !isOn(k); r.put(w, usual0(k)); });
  tilesV.forEach((t) => t.put()); bandCard.hidden = !(out || HB.empty); $('.row>span>span, b+span', bandCard).textContent = HB.empty ? 'Nothing has arrived yet' : HB.out ? `No new data since ${HB.out}` : 'Sign in again'; watchKey.hidden = !bandCard.hidden; hcKey.hidden = !HB.empty; wDot.classList.toggle('busy', !!HB.busy);
};
/* pulled down: the band is asked for what is new. The ring fills with the finger and turns while it loads */
{ const e = make(`<div class="hb-pull" aria-hidden="true"><svg width="34" height="34" viewBox="0 0 34 34"><circle cx="17" cy="17" r="13" fill="none" stroke="#fff" stroke-opacity=".14" stroke-width="4"/><circle class="a" cx="17" cy="17" r="13" fill="none" stroke="${G1}" stroke-width="4" stroke-linecap="round"/></svg><b class="rd"></b></div>`), arc = $('.a', e), word1 = roller($('.rd', e), 22), y = new Spring(0, .42, .82), kids = () => [...pH.children].filter((n) => !n.classList.contains('top') && n !== relay); $('.top', pH).append(e); let busy = false, turn = 0, moving = [];
  const spin = { x: 0, to: 0, v: 0, step(h) { turn += h * (busy ? 420 : 0); }, set() {}, get calm() { return !busy; } }, b = body([y, spin], () => { const v = y.x, q = busy ? .28 : clamp(v / 68, 0, 1); moving.forEach((n) => { n.style.translate = Math.abs(v) < .1 ? '' : `0 ${v}px`; }); e.style.opacity = clamp(v / 50, 0, 1); e.style.transform = `translateY(${Math.min(0, v - 56) * .5}px) scale(${.7 + .3 * clamp(v / 60, 0, 1)})`; arc.setAttribute('stroke-dasharray', `${q * 81.7} 82`); arc.setAttribute('transform', `rotate(${turn - 90} 17 17)`); arc.style.visibility = q < .02 ? 'hidden' : ''; }); b.draw();
  const sync = () => { if (busy) return; busy = HB.busy = true; word1('Updating…'); wDot.classList.add('busy'); y.go(62); wake(b); buzz('Tap'); after(() => { busy = HB.busy = false; if (me.band !== false && !HB.empty) { HB.age = 0; HB.more.steps = (HB.more.steps || 0) + 60 + Math.round(Math.random() * 180); HB.more.now = Math.round(Math.random() * 12) - 4; me.steps = get0('steps', D); word1('Just now'); buzz('Set done'); } else { word1('Not signed in'); buzz('Problem'); } wake(b); tellH(); after(() => { y.go(0); wake(b); }, 700); }, 1300); }; HB.sync = sync;
  const ta = () => { pH.style.touchAction = pH.scrollTop <= 0 ? 'pan-x pan-down' : 'pan-y'; }; pH.addEventListener('scroll', ta, { passive: true }); ta(); pH.canMove = (dx, dy) => dy > 0 && pH.scrollTop <= 0 && !busy;
  finger(pH, { axis: 'y', start: () => { moving = kids(); word1(ago1(), true); }, move: (dx, dy) => { /* the card under the finger lets go: it is the page that moves */ if (held) { press(held, false); held = null; } y.set(pull(Math.max(0, dy) * 1.6, 150)); b.draw(); }, end: (v) => { if (!v || busy) return; if (y.x > 68) sync(); else { y.go(0); wake(b); } } });
}
hear1('health', () => paintH()); hear1('band', () => paintH()); hear1('unit', () => { tilesKey = ''; paintH(); }); for (const k of ['workout', 'log', 'heat']) hear1(k, () => paintH()); hear1('wipe-all', () => { HB.empty = true; READ.length = 0; paintH(); });
/* a new day begins (the key beside the phone) */
let dSeen = D; document.addEventListener('click', () => { if (D !== dSeen) { dSeen = D; HB.more = {}; tilesKey = ''; tellH(); } });
new MutationObserver(() => tellH()).observe($('#ovs', relay), { childList: true, characterData: true, subtree: true });
/* it draws itself again each time the page is opened */
new MutationObserver(() => { if (pH.hidden) return; paintH(); const o = OVER(D); ovRing.put(0); after(() => ovRing.put(o ? Q[o][1] : 0), 60); tilesV.forEach((t) => t.again()); }).observe(pH, { attributes: true, attributeFilter: ['hidden'] });
/* the row "Sleep" behind the bell opens the day of this folder */
document.addEventListener('click', (e) => { const r = e.target.closest('.sheet .sw[data-k=sleep] .row'); if (!r || r.closest('.sw').dataset.drag) return; e.stopPropagation(); const n = news.find((x) => x.k === 'sleep'); if (n) n.fresh = false; showDot(); tab('health'); go('overall'); }, true);
