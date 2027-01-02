const WORK = [10, 25, 50, 100, 200, 300, 500, 750, 1000], FAR = [50, 100, 200, 300, 500, 750, 1000], TIME = [7, 30, 91, 182, 365, 730, 1095, 1825], TNAME = ['1 week', '1 month', '3 months', '6 months', '1 year', '2 years', '3 years', '5 years'];
/* the course: levels without end */
const LAD = [
  [['wall-push-up', 'Wall push-up', 8, 1, ''], ['incline-push-up', 'Incline push-up', 8, 1, ''], ['I4hDWkc', 'Push-up', 6, 1, ''], ['decline-push-up', 'Decline push-up', 7, 1, ''], ['A9qxk2F', 'Archer push-up', 4, 1, '']],
  [['vertical-row', 'Vertical row', 8, 1, ''], ['incline-row', 'Incline row', 8, 1, ''], ['negative-pull-up', 'Negative pull-up', 3, 1, ''], ['lBDjFxJ', 'Pull-up', 3, 1, ''], ['72BC5Za', 'Archer pull-up', 3, 1, '']],
  [['6YUfHPL', 'Squat', 10, 1, ''], ['9E25EOx', 'Split squat', 8, 1, ''], ['bulgarian-split-squat', 'Bulgarian split squat', 7, 1, ''], ['bodyweight-single-leg-deadlift', 'Single-leg deadlift', 8, 1, ''], ['pistol-squat', 'Pistol squat', 3, 1, '']],
  [['knee-plank', 'Knee plank', 20, 5, 's'], ['plank-hold', 'Plank', 25, 5, 's'], ['side-plank-hold', 'Side plank', 20, 5, 's'], ['uWpxD4v', 'Hanging knee raise', 6, 1, ''], ['l-sit-hold', 'L-sit', 8, 2, 's']],
];
const big = (n) => n.toLocaleString('en-US'), NB = '\u00a0';
const stand = (slot, t) => {
  const lap = t < 20 ? 0 : 1 + Math.floor((t - 20) / 12), at = t < 20 ? Math.floor(t / 4) : 2 + Math.floor((t - 20) / 4) % 3, m = LAD[slot][at], up = t % 4 + (lap ? 4 : 0), sec = m[4] === 's', num = m[2] + m[3] * up + (lap && sec ? lap : 0), kg = lap > 1 && !sec ? lap - 1 : 0;
  return { id: m[0], n: m[1], kg, fresh: t % 4 === 0 && t < 20, back: t % 4 === 0 && t >= 20, num, d: `${num}${NB}${m[4] || 'reps'}${kg ? `, ${kg}${NB}kg` : ''}` };
};
const turnOf = (n, slot) => Math.max(0, Math.floor((n - 1) / 4) + ((n - 1) % 4 >= slot ? 0 : -1) + slot);
/* what a level asks for. The coach (home-intro/12-coach.js) puts its own in this place: the moves one can really do with one's things */
let atLevel = (n) => { const slot = (n - 1) % 4, t = turnOf(n, slot); return { slot, now: stand(slot, t), was: stand(slot, Math.max(0, t - 1)), all: LAD.map((_, i) => stand(i, turnOf(n, i))) }; };
const dayText = (ago) => { if (!ago) return 'today'; return dateOf(D - ago).toLocaleDateString('en-US', { month: 'short', day: 'numeric', ...(ago < 300 ? {} : { year: 'numeric' }) }); };
let level = 29, did = 3, base = 29, baseDay = 0, mood = ''; const doneOn = new Map(), /* what is known of older levels after a change of the level: the day, or 'skip' */ pastOn = new Map(); let startAt = () => 1;
/* how many workouts a level takes (the coach decides), and how many of them are done. When it takes fewer all at once, the last one is still to do */
let need = () => 4; const shown = () => Math.min(did, need(level) - 1);
/* the workouts of all levels below: levels reached by training know it, the others count four each */
const belowOf = new Map(), below1 = (n) => belowOf.get(n) ?? (n - 1) * 4; let doneAgo = null, todayIs = null;
const agoOf = (n) => doneOn.has(n) ? D - doneOn.get(n) : typeof pastOn.get(n) === 'number' ? D - pastOn.get(n) : doneAgo ? doneAgo(n) : (base - 1 - n) * 9 + 4 + D - baseDay, workouts = () => below1(level) + did;
const what = (n) => { const a = atLevel(n); return n === 1 ? 'Where it all began' : a.now.fresh ? 'New exercise' : a.now.back ? `Back with ${a.now.d}` : a.now.more === '' ? a.now.d : `${a.now.d}, ${a.now.more || `${a.now.num - a.was.num} more`}`; }, picOf1 = (m) => m.pic || m.id;
/* only what was really trained is done */
const pastWord = (n) => { if (!doneOn.has(n) && typeof pastOn.get(n) !== 'number') { if (pastOn.get(n) === 'skip') return 'Skipped'; if (n < startAt()) return 'Below your start'; } const d = agoOf(n); return d == null ? 'Done' : `Done ${dayText(d)}`; };
const rowOf = (n) => { const a = atLevel(n), old = n < level, word = old ? pastWord(n) : what(n), ok = old && /^Done/.test(word); return `<div class="lvr" data-n="${n}"><button class="row" data-s=".98" data-p=".lvr" tabindex="-1" aria-expanded="false" aria-label="Level ${n}: ${a.now.n}, ${old ? word : what(n)}"><span class="num${FAR.includes(n) ? ' ten' : ''}${ok ? ' ok' : ''}">${big(n)}</span><span><b>${a.now.n}</b><span class="${a.now.fresh && !old ? 'nw' : ''}">${word}</span></span><img src="img/${picOf1(a.now)}.webp" alt=""></button><div class="in"></div></div>`; };
const lv = $('#lv'), pastL = $('#past'), nextL = $('#next'), hero = $('#hero'); let far = 0;
const more = (k) => { let h = ''; for (let i = 0; i < k; i++) h += rowOf(++far); nextL.insertAdjacentHTML('beforeend', h); };
const openRow = (r, up = $('.row', r).getAttribute('aria-expanded') !== 'true') => {
  const box = $('.in', r); $('.row', r).setAttribute('aria-expanded', up);
  if (up && !box.firstChild) { const a = atLevel(+r.dataset.n); box.innerHTML = `<div class="four">${a.all.map((m, i) => `<div class="${i === a.slot ? 'hit' : ''}"><img src="img/${picOf1(m)}.webp" alt="">${m.n}<em>${m.d}</em></div>`).join('')}</div>`; }
  if (!box.firstChild) return;
  const s = r.sp || (r.sp = new Spring(0, .42, .74)), H = box.firstChild.offsetHeight; s.feel(up ? .44 : .34, up ? .7 : 1).go(up ? 1 : 0);
  r.bd = r.bd || body([s], () => { box.style.height = Math.max(0, s.x * r.h) + 'px'; box.firstChild.style.opacity = clamp(s.x * 1.4 - .3, 0, 1); }); r.h = H; wake(r.bd);
  if (up) { const q = lv.getBoundingClientRect(), over = r.getBoundingClientRect().bottom + H - (q.bottom - 116); if (over > 0) glideTo(lv.scrollTop + over); }
};
lv.addEventListener('click', (e) => { const r = e.target.closest('.lvr'); if (r && e.target.closest('.row')) { buzz('Tick'); openRow(r); } });
lv.addEventListener('keydown', (e) => { const way = { ArrowDown: 1, ArrowUp: -1 }[e.key], r = e.target.closest('.lvr'); if (!way || !r) return; e.preventDefault(); const all = $$('.lvr', lv), to = all[all.indexOf(r) + way]; if (to) { const b = $('.row', to); b.focus({ preventScroll: true }); to.scrollIntoView({ block: 'center' }); } });

/* scrolling to a place */
const glider = (el) => {
  const s = new Spring(0, .5, 1), b = body([s], () => { el.scrollTop = s.x; });
  for (const q of ['pointerdown', 'wheel', 'touchstart']) el.addEventListener(q, () => live.delete(b), { passive: true });
  return { to: (y) => { s.set(el.scrollTop); s.go(clamp(y, 0, el.scrollHeight - el.clientHeight)); wake(b); }, by: (d) => { if (live.has(b)) { s.x += d; s.to += d; return true; } return false; } };
};
const lvG = glider(lv), glideTo = lvG.to;
const home2 = () => hero.offsetTop - (level > 1 ? 88 : 0);
const back2 = $('#back2'), bk = new Spring(0, .4, .66), bkB = body([bk], () => { back2.style.transform = `translate(-50%,${(1 - bk.x) * 74}px) scale(${.9 + bk.x * .1})`; back2.style.opacity = clamp(bk.x * 2, 0, 1); back2.style.pointerEvents = bk.to ? '' : 'none'; back2.style.visibility = bk.to || bk.x > .02 ? '' : 'hidden'; });
const fade = (el) => { const a = clamp(el.scrollTop, 0, 40); el.style.maskImage = el.style.webkitMaskImage = `linear-gradient(transparent,#000 ${a}px,#000 calc(100% - 104px),transparent calc(100% - 20px))`; };
const looked = () => {
  if (sub !== 'course') return; const most = lv.scrollHeight - lv.clientHeight; if (most - lv.scrollTop < 1200) more(24); fade(lv);
  const up = lv.scrollTop > hero.offsetTop + hero.offsetHeight - 40, down = lv.scrollTop + lv.clientHeight - 110 < hero.offsetTop + 30, want = up || down ? 1 : 0;
  if (want) { const t = ic(up ? 'up' : 'down', 18) + 'Level ' + big(level); if (back2.dataset.t !== t) { back2.dataset.t = t; back2.innerHTML = t; } } if (bk.to !== want) { bk.go(want); wake(bkB); }
}; bkB.draw();
lv.addEventListener('scroll', looked, { passive: true }); back2.onclick = () => { buzz('Tap'); glideTo(home2()); };

/* the ring: one arc for each workout of this level */
const R = 65, C = 2 * Math.PI * R, GAP = 25, ringE = $('#ring'); let arcs = [];
const ringFor = (k, full) => {
  const LEN = C / k - GAP, old = ringE.lastElementChild, g = document.createElementNS('http://www.w3.org/2000/svg', 'g'); g.innerHTML = Array.from({ length: k }, (_, i) => `<g transform="rotate(${-90 + i * 360 / k + GAP / 2 / C * 360} 74 74)"><circle cx="74" cy="74" r="${R}" stroke="#303835" stroke-dasharray="${LEN} ${C}"/><circle class="a" cx="74" cy="74" r="${R}" stroke="#3DDC84" stroke-dasharray="0 ${C}"/></g>`).join(''); ringE.append(g);
  arcs = $$('.a', g).map((a, i) => { const s = new Spring(i < full ? 1 : 0, .6, .62), b = body([s], () => { a.setAttribute('stroke-dasharray', `${Math.max(.01, LEN * Math.min(1.06, s.x))} ${C}`); a.style.opacity = clamp(s.x * 12, 0, 1); }); b.draw(); return { s, b }; });
  /* another number of parts: one ring flows into the other */
  if (old) { const s = new Spring(1, .3, 1).go(0); g.style.opacity = 0; wake(body([s], () => { const q = clamp(s.x, 0, 1); old.style.opacity = q; g.style.opacity = 1 - q; }, () => old.remove())); }
}; ringFor(need(level), did);
const arcTo = (n, soft, drain) => { const k = need(level); if (arcs.length !== k && n <= k) ringFor(k, drain ? k : n); arcs.forEach((a, i) => { const q = i < n ? 1 : 0; if (a.s.to === q) return; q ? a.s.feel(.62, .6).go(1, soft ? 0 : 2) : a.s.feel(.5, 1).go(0); wake(a.b); }); };

/* a number that rolls: the old one leaves at the top, the new one comes from below */
/* a number that rolls. Changed quickly (a held plus, a pulled ruler) the one that has hardly come in takes the new text, and the old ones really leave: never a pile */
const roller = (host, high, html) => {
  let now, neu, b = null; const put = (e, y) => { e.ry = y; e.style.transform = `translateY(${y}px)`; };
  return (t, still) => {
    t = String(t); if (t === now) return; now = t; if (still || !neu) { if (b) live.delete(b); b = null; neu = make(`<b>${t}</b>`); html && html(neu, t); host.replaceChildren(neu); return; }
    if (b && neu.ry > high * .5) { neu.innerHTML = t; html && html(neu, t); return; } if (b) live.delete(b);
    const old = [...host.children].filter((o) => (o.ry || 0) > -high * .6 || o.remove()).map((o) => { o.style.position = 'absolute'; return [o, o.ry || 0]; }), n = neu = make(`<b>${t}</b>`), s = new Spring(0, .55, .64); html && html(n, t); put(n, high); host.append(n);
    b = body([s], () => { old.forEach(([o, y]) => put(o, y - (y + high) * s.x)); put(n, (1 - s.x) * high); }, () => { old.forEach(([o]) => o.remove()); n.ry = 0; n.style.transform = ''; b = null; }); s.go(1); wake(b);
  };
};
const size = (t) => [60, 60, 60, 48, 48, 34, 30][t.length] || 28;
const rollNum = roller($('#lnum'), 92, (e, t) => { e.style.fontSize = size(t) + 'px'; });
$('#hn').innerHTML = '<span class="rd"></span><span id="hw"></span>'; $('#hl').innerHTML = '<span class="rd"></span> more to<br>level <span class="rd"></span>';
const rDid = roller($('#hn .rd'), 26), rLeft = roller($$('#hl .rd')[0], 36), rNext = roller($$('#hl .rd')[1], 36), heroNow = $('#hnow');
const words2 = (n = shown(), l = level, still = false) => {
  $('#hn .rd').hidden = !!mood; $('#hw').textContent = mood || ` of ${need(l)} workouts`; rDid(n, still); rLeft(need(l) - n, still); rNext(big(l + 1), still); rollNum(big(l), still);
  const a = atLevel(l), key = [l, a.now.id, a.now.d].join(), h = `<img src="img/${picOf1(a.now)}.webp" alt=""><span><b>${a.now.n}</b><span>${a.now.fresh ? `New, ${a.now.d}` : what(l)}</span></span>`; if (heroNow.dataset.l !== key) { heroNow.dataset.l = key; heroNow.innerHTML = h; if (!still) arrive([...heroNow.children], { from: 16, gap: 30 }); }
};
const buildLevels = () => { pastL.innerHTML = Array.from({ length: level - 1 }, (_, i) => rowOf(i + 1)).join(''); pastL.hidden = level < 2; nextL.innerHTML = ''; far = level; more(24); const first = $('.row', nextL); first.tabIndex = 0; };
const slides = new Set();
const slide = (el, from, to, end) => { const s = new Spring(from, .6, .74).go(to), b = body([s], () => { el.style.transform = `translateY(${s.x}px)`; }), fin = () => { slides.delete(fin); live.delete(b); end && end(); el.style.transform = ''; }; b.end = fin; slides.add(fin); el.style.transform = `translateY(${from}px)`; wake(b); };
const showLevel = (old) => {
  [...slides].forEach((f) => f()); const first = nextL.firstElementChild, seen = sub === 'course'; words2(did, level); arcTo(did, true, true); buzz('Finish'); pastL.hidden = false;
  const y = lv.scrollTop, was = hero.offsetTop; pastL.insertAdjacentHTML('beforeend', rowOf(old)); const last = pastL.lastElementChild; $('.row', first.nextElementSibling).tabIndex = 0;
  if (!seen) { first.remove(); return; }
  const dh = hero.offsetTop - was; if (!lvG.by(dh)) lv.scrollTop = y + dh; const h = $('.row', first).offsetHeight + 4; openRow(first, false); first.classList.add('gone'); first.nextElementSibling.classList.add('lead'); last.classList.add('gone2'); requestAnimationFrame(() => last.classList.remove('gone2'));
  slide(pastL, last.offsetHeight + 4, 0); slide(nextL, 0, -h, () => first.remove());
};
let wait = null; const flush = () => { if (!wait) return; clearTimeout(wait.t); const f = wait.f; wait = null; f(); };
const oneDone = () => {
  flush(); clearPlan(); { const k = shown(); belowOf.set(level, below1(level) + did - k); did = k + 1; } buzz('Set done'); const old = level, full = did >= need(level); let won = 0; words2(did, level); arcTo(did); if (full) { const n = workouts(); level++; did = 0; belowOf.set(level, n); doneOn.set(old, D); won = skills(old); } today(); paintAll(); wins = won ? 2400 : 880; won += check(); wins = 880; if (full && !won) K.level = { i: 'up', c: '#3DDC84', t: `Level ${big(level)}`, l: '', f: 'Landing', bell: 1, sw: 'course', lv: level };
  if (!full) return false; const f = () => { showLevel(old); }; if (!won) after(() => say('level'), 60); wait = { f, t: setTimeout(() => { wait = null; f(); }, still.matches ? 0 : won ? 620 : 580) }; return true;
};

/* the workout is the one of this level */
const today = () => {
  const a = atLevel(level), easy = plan && plan.kind === 'easy'; NOW = [0, 1, 2, 3].map((i) => a.all[(a.slot + i) % 4]).map((m, i) => [m.n, `${i === 0 && m.fresh ? 'New, ' : ''}${easy ? '1 set' : '2 sets'} of ${m.d}`, m.id]); doneSet = NOW.map(() => false); todayIs && todayIs();
  const p = a.all[0], f = $('#p-home .fig'), src = p.id === 'incline-push-up' ? 'img/live.webp' : `img/${moveOf(p.id) ? 'x-' : ''}${p.id}.webp`; if (f.getAttribute('src') !== src) { f.setAttribute('src', src); f.alt = p.n; $('#p-home picture source').srcset = src === 'img/live.webp' ? 'img/still.webp' : src; }
};
