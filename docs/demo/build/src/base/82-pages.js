/* pages inside Home, and the bell that goes along everywhere */
let courseSeen = null; const pc = $('#p-course'), atHome = $('#p-home .top').lastElementChild;
const carry = (id) => { const t = $(`#p-${id} .top`); freeBell(document); bell.style.translate = ''; id === 'home' ? t.insertBefore(bell, atHome) : t.append(bell); };
const moveBell = (put) => {
  const o = owner && owner.fly && !owner.fly.cut ? owner : null; put(); if (!o) return; const f = o.fly, a = phone.getBoundingClientRect(), d = dotEl.getBoundingClientRect(), X = d.left + d.width / 2 - a.left - a.width / 2, Y = d.top + d.height / 2 - a.top;
  f.tx = new Spring(f.X - X, f.in ? .18 : .34, 1).go(0); f.ty = new Spring(f.Y - Y, f.in ? .18 : .34, 1).go(0); f.X0 = X; f.Y0 = Y; o.b.s.push(f.tx, f.ty); wake(o.b);
};
const show = (id) => moveBell(() => { land(); $$('.page:not(.deep)').forEach((p) => { p.hidden = p.id !== 'p-' + id; }); carry(id); });
const slideTitle = (id, from) => { const h = $(`#p-${id} h1`), x = new Spring(from, .4, .85).go(0); wake(body([x], () => { h.style.translate = x.x + 'px 0'; }, () => { h.style.translate = ''; })); };
/* the pages one came from wait behind the course or the profile. again: opens the sheet that stood there */
let waiting = null;
const setAside = (again) => { const xs = path.splice(0), top = xs.at(-1), s = new Spring(1, .22, 1).go(0), b = body([s], () => { top.el.style.opacity = clamp(s.x, 0, 1); }, () => { top.el.style.opacity = ''; top.el.style.display = 'none'; }); live.delete(top.b); top.q.set(1); top.el.style.pointerEvents = 'none'; xs.forEach((p) => { p.veil.style.display = 'none'; if (p !== top) p.el.style.display = 'none'; }); xs[0].show(true); xs[0].veil.hidden = true; xs[0].under.forEach((n) => { n.style.transform = ''; }); wake(b); return { xs, b, tab: TABS[here][0], again }; };
const noWait = () => { if (!waiting) return; const w = waiting; waiting = null; live.delete(w.b); w.xs.forEach((p) => { p.gone = true; p.veil.remove(); p.el.remove(); }); const t = w.xs.at(-1); t.d.left && t.d.left(t, t.args); };
const comeBack = () => {
  const w = waiting; if (!w) return tab('home'); waiting = null; live.delete(w.b); buzz('Tap'); wentBack();
  moveBell(() => { if (fl) land(); sub = null; here = Math.max(0, TABS.findIndex((x) => x[0] === w.tab)); glide(here); $$('button', nav).forEach((b, j) => (j === here ? b.setAttribute('aria-current', 'page') : b.removeAttribute('aria-current'))); $$('.page:not(.deep)').forEach((p) => { p.hidden = p.id !== 'p-' + w.tab; }); path.push(...w.xs); w.xs.forEach((p) => { p.el.style.display = p.el.style.opacity = p.el.style.pointerEvents = p.veil.style.display = ''; p.el.style.transform = ''; p.show(false); }); freeBell(document); w.xs.forEach((p) => { const t = p.home[0], n = p.home[1]; const h = make('<i class="bhold" aria-hidden="true"></i>'); h.style.width = bell.offsetWidth + 'px'; t.insertBefore(h, n && n.parentElement === t ? n : null); }); bell.style.translate = ''; w.xs.at(-1).top.append(bell); });
  const t = w.xs.at(-1), x = new Spring(-9, .4, .85).go(0); wake(body([x], () => { t.h1.style.translate = x.x + 'px 0'; }, () => { t.h1.style.translate = ''; })); if (t.d.seen) t.d.seen(t); if (w.again) sheetBack(w.again); else arrive([...t.flow.children].slice(0, 9), { from: 22, gap: 26 });
};
const openSub = (id, then, again) => {
  const pic = !sheet && !sub && !here;
  const go = () => {
    let w = null; if (path.length) { if (sub || path.some((p) => p.d.stay && p.id !== 'settings')) dropPath(); else w = setAside(again); } if (sub === id) { then && then(); return; } const low = fl ? fl.low : $$('.page:not(.deep)').find((p) => !p.hidden); if (here) tab('home'); if (sub) noWait(); if (w) waiting = w; if (picking) endPick(); came(); sub = id; buzz('Tap');
    if (id === 'profile') { if (!fl) { pp.hidden = false; pro.scrollTop = 0; seg3.fit(); paintFeats(); } fly(1, pic, low); then && after(then, 420); return; }
    show(id); slideTitle(id, 26);
    if (id === 'course') { courseSeen && courseSeen(); lv.scrollTop = home2(); looked(); arrive([...pastL.children].slice(-1).concat(hero, [...nextL.children].slice(0, 5)), { from: 22, gap: 26 }); }
    then && after(then, 380);
  };
  sheet ? sheet?.close(0, go) : go();
};
/* the way into the profile: one value, 0 = Home, 1 = profile, draws everything and can be turned at any time */
const hp = $('#p-home'), pp = $('#p-profile'), fm = $('.mefc'), mug = $('.mug'), drop = make('<i id="drop"></i>'), seat = make('<span class="seat"></span>'), hole = make('<span style="flex:none"></span>');
const card = make('<i id="card"></i>'), who = $('.who'), inCard = [$('h2', who), $('.num3', who)], below = [...pro.children].slice(1);
const go1 = new Spring(0, .17, 1), fz = new Spring(0, .58, .76), jl = new Spring(0, .34, .6), lag = new Spring(0, .28, .85), ramp = (x, a, b) => { const c = clamp((x - a) / (b - a), 0, 1); return c * c * (3 - 2 * c); }, mid = (a, b, k) => a + (b - a) * k; let fl = null, goal = 0; fz.e = go1.e = jl.e = lag.e = .0012;
/* the picture swells like a drop and becomes the card; a soft circle goes ahead of it and opens the page around it */
const fzB = body([go1, fz, jl, lag], () => {
  /* jl: how far it is stretched along its way. It follows the speed like jelly, so it also swings out by itself. lag: what stands in it comes a little behind */
  if (!fl) return; fz.to = go1.x; jl.to = clamp(fz.v * .003, -.018, .018); lag.to = fz.x; const { A, B, pic, low, c } = fl, q = fz.x, t = clamp(q, 0, 1), e = q * q * (3 - 2 * q), j = q - e, ey = e + .26 * e * (1 - e), up = Math.min(fl.roll, c.y + c.h), y1 = B.y - up, p = presses.get(fm), d0 = pic ? A.r * 2 : B.r;
  const go = e + .5 * j, way = Math.atan2(y1 - A.y, B.x - A.x), deg = way * 57.3, st = jl.x, X = mid(A.x, B.x, go), Y = mid(A.y, y1, ey + .5 * j), S = mid(d0, B.r * 2, e + .35 * j) * (1 + ((pic && p ? p.s[0].x : 1) - 1) * (1 - t)), k = S / (B.r * 2), seen = pic ? 1 : ramp(t, .1, .45);
  const r = A.r * .9 + (fl.R - A.r) * t ** 1.55; drop.style.transform = `translate(${X}px,${Y}px) scale(${r / 100})`; drop.style.opacity = 1 - ramp(t, .62, .96);
  mug.style.translate = `${X - B.r}px ${Y - B.r}px`; mug.style.transform = `rotate(${deg}deg) scale(${k * (1 + st)},${k * (1 - st * .8)}) rotate(${-deg}deg)`; mug.style.opacity = seen; $('i', mug).style.transform = `scale(${Math.max(0, (q - .55) / .45)})`; if (fl.thick) fl.thick.style.opacity = 1 - ramp(t, .04, .45);
  const cut = fl.roll ? Math.max(0, B.top - (1 - t) * 420 - Y + B.r * k) / k : 0; mug.style.clipPath = cut ? `inset(${cut}px -9px -9px)` : '';
  // the drop: round around the picture, then wider and lower, at last the card
  const less = 1 - .62 * ramp(t, .3, 1), w = mid(d0 - 3, c.w, e + .22 * j) * (1 + st * less * .5), h = mid(d0 - 3, c.h, ey + .3 * j) * (1 - st * less * .6), T = mid(A.y - d0 / 2 + 1.5, c.y - up, ey + .25 * j), l = mid(A.x, c.x + c.w / 2, e + .2 * j) - w / 2, rd = Math.max(0, mid(Math.min(w, h) / 2, 42, ramp(q, .3, 1))), edge = fl.roll ? c.y * ramp(t, .8, 1) : 0, T1 = Math.max(T, edge), W = fl.W, H = fl.H;
  card.style.clipPath = `inset(${T1}px ${W - l - w}px ${H - T - h}px ${l}px round ${T1 > T ? 0 : rd}px ${T1 > T ? 0 : rd}px ${rd}px ${rd}px)`; card.style.opacity = seen * ramp(t, .1, .42);
  who.style.clipPath = `inset(${T - c.y + up}px ${c.x + c.w - l - w}px ${c.y - up + c.h - T - h}px ${l - c.x}px round ${rd}px)`;
  const o = ramp(t, .4, .86), hang = (lag.x - q) * 30; fl.in.forEach((m, i) => { const n = inCard[i], z = i ? Math.min(k, w / c.w) : k; n.style.transform = `translate(${X - B.x + (m.x - B.x) * (k - 1)}px,${Y - y1 + (m.y - B.y) * (k - 1) + hang * (.5 + i * .25)}px) scale(${z})`; n.style.opacity = o; });
  const late = ramp(t, .58, .95), sink = T + h - (c.y - up + c.h); below.forEach((n, i) => { n.style.transform = `translateY(${sink * mid(.28, 1, ramp(t, .8, 1)) + hang * (1 + i * .35)}px)`; n.style.opacity = late; });
  pro.style.clipPath = t > .97 ? '' : `circle(${r * .86}px at ${X - B.left}px ${Y - B.top}px)`;
  low.style.opacity = 1 - .3 * ramp(t, 0, .45) - .7 * ramp(t, .45, .8); low.style.transform = `scale(${1 - .05 * e})`; atHome.style.opacity = 1 - ramp(t, 0, .3);
  const [b1, h1] = fl.head; b1.style.opacity = h1.style.opacity = ramp(t, .42, .86); b1.style.transform = `translateX(${(1 - e) * 12}px)`; h1.style.transform = `translateX(${(1 - e) * 22}px)`;
  // the bell slides to its new place, and a message on its way goes along
  const d = fl.dx * (1 - e) * (fl.turn ? clamp(1 - q / fl.turn, 0, 1) : 1), g = owner && owner.fly; if (g && !g.cut) { g.X += d - fl.d; if (g.tx) g.X0 += d - fl.d; } fl.d = d; bell.style.translate = d + 'px 0';
}, () => show(goal ? 'profile' : 'home'));
const spots = () => {
  const c = pro.offsetLeft, top = pro.offsetTop, r = seat.offsetWidth / 2, W = app.clientWidth, H = app.clientHeight, B = fl.B = { x: c + seat.offsetLeft + r, y: top + seat.offsetTop + r, r, left: c, top }, a = fm.offsetWidth / 2;
  fl.A = fl.pic ? { x: fm.offsetLeft + a, y: fm.offsetTop + a - hp.scrollTop, r: a } : { x: W / 2, y: H / 2, r: 0 }; const wx = c + who.offsetLeft, wy = top + who.offsetTop; fl.W = W; fl.H = H; fl.c = { x: wx, y: wy, w: who.offsetWidth, h: who.offsetHeight }; fl.in = inCard.map((n) => ({ x: c + n.offsetLeft + n.offsetWidth / 2, y: top + n.offsetTop + n.offsetHeight / 2 })); fl.R = Math.hypot(Math.max(B.x, W - B.x), H - B.y + 40) * 1.3; fl.dx = hole.isConnected ? hole.offsetLeft - bell.offsetLeft : 0; fl.low.style.transformOrigin = `${fl.A.x}px ${fl.A.y}px`;
};
const land = () => {
  if (!fl) return; live.delete(fzB); if (fl.thick) fl.thick.remove(); seat.replaceWith(mug); drop.remove(); card.remove(); hole.remove(); fm.style.visibility = ''; pp.classList.remove('fly', 'off');
  for (const e of [fl.low, pro, who, ...inCard, ...below, mug, $('i', mug), bell, atHome, ...fl.head]) for (const k of ['opacity', 'transform', 'transformOrigin', 'translate', 'clipPath', 'zIndex', 'willChange']) e.style[k] = ''; fl = null;
};
const lay = (low) => { fl.low = low; low.hidden = false; low.style.zIndex = -1; low.style.willChange = 'transform,opacity'; if (low !== hp) return; hole.style.width = bell.offsetWidth + 'px'; hp.firstElementChild.insertBefore(hole, atHome); };
const fly = (to, pic = true, low = hp) => {
  if (!fl) moveBell(() => {
    fl = { pic, roll: pro.scrollTop, d: 0, head: $$('.top>.back,.top>h1', pp) }; fz.set(1 - to); go1.set(1 - to); lag.set(1 - to); jl.set(0); carry('profile'); $$('.page:not(.deep)').forEach((p) => { p.hidden = p !== pp && p !== low; }); lay(low);
    mug.replaceWith(seat); pp.prepend(drop, card); pp.append(mug); pp.classList.add('fly'); if (pic) { fm.style.visibility = 'hidden'; fl.thick = $('img', fm).cloneNode(); $('#pface').append(fl.thick); } spots(); const o = owner; owner = null; fzB.draw(); owner = o;
  });
  else if (!to && fl.low !== hp) { fl.low.hidden = true; fl.low.style.cssText = ''; lay(hp); fl.turn = Math.max(.01, fz.x); spots(); }
  goal = to; pp.classList.toggle('off', !to); go1.go(to); wake(fzB); if (owner && live.delete(owner.b)) live.add(owner.b);
};
addEventListener('resize', () => { if (fl) { spots(); fzB.draw(); } });
pro.addEventListener('scroll', () => { if (!fl || !goal) return; fl.roll = pro.scrollTop; if (fz.x > .9 && fl.roll) { fz.set(1); go1.set(1); lag.set(1); jl.set(0); show('profile'); } }, { passive: true });
mug.onclick = () => { if (!fl || (goal && fz.x > .9)) pickFace(); else if (!goal) openSub('profile'); };
$$('.back').forEach((b) => { b.innerHTML = ic('back', 24); b.setAttribute('aria-label', 'Back'); b.onclick = () => comeBack(); });
$('#hnow').onclick = () => {
  const a = atLevel(level), m = a.now, w = a.was, same = !m.fresh && !m.back; open(head(m.n) + `<div class="stack"><div class="row" data-in><img src="img/${picOf1(w)}.webp" alt=""><span><span>Before</span><b>${same ? w.d : `${w.n}, ${w.d}`}</b></span></div><div class="row" data-in style="background:#26392F"><img src="img/${picOf1(m)}.webp" alt=""><span><span>Now</span><b>${m.d}</b></span></div></div>`);
};
$$('.well button').forEach((b) => { b.onclick = better; });
const jump = (to, n, keep) => {
  if (!keep) pastOn.clear(); if (wait) { clearTimeout(wait.t); wait = null; } [...slides].forEach((f) => f()); level = base = to; did = n; doneOn.clear(); baseDay = D; ALL.forEach((a) => { if (a.key.startsWith('level') || a.key.startsWith('work')) a.d = a.have() >= a.of ? D - 20 : null; if (a.at) a.d = a.at < level ? D - 30 : null; }); today(); paintAll(); words2(); arcTo(shown(), true);
  const s = new Spring(1, .16, 1).go(0), b = body([s], () => { pastL.style.opacity = nextL.style.opacity = clamp(s.x, 0, 1); }, () => { buildLevels(); pastL.style.opacity = nextL.style.opacity = ''; if (sub === 'course') { lv.scrollTop = home2(); looked(); arrive([...pastL.children].slice(-1).concat([...nextL.children].slice(0, 5)), { from: 22, gap: 26 }); } }); wake(b);
};
/* the person goes on at another level: what was done keeps its day, what is jumped over was not done, and every workout and achievement stays */
const levelAt = (to, n) => {
  const from = level, all = workAll(), won = ALL.map((a) => a.d); for (let i = 1; i < from; i++) { if (pastOn.has(i) && !doneOn.has(i) || !doneOn.has(i) && i < startAt()) continue; const d = agoOf(i); if (d != null) pastOn.set(i, D - d); } for (let i = from; i < to; i++) if (!pastOn.has(i)) pastOn.set(i, 'skip');
  jump(to, n, true); extra = all - workouts(); ALL.forEach((a, i) => { if (won[i] != null && !(a.jumped && a.d == null)) { a.d = won[i]; return; } a.jumped = a.d != null; if (a.jumped) a.d = D; }); paintAll();
};
const nextDay = () => { D++; if (plan && plan.kind !== 'sick' && !(plan.kind === 'moved' && plan.to > D)) plan = null; showPlan(); kc.go(0); wake(kcB); paintAll(); check(); buzz('Tap'); };
buildLevels(); words2(did, level, true); sleptText(468); paintLines(true); paintFeats(); today(); setFace(true);

