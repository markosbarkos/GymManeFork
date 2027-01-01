/* ---- the first introduction. One value (pos) is the place in it: it moves the pages, fills the seven bars and lets the key at the foot change. The finger can turn the pages too */
const STEPS = ['hello', 'you', 'times', 'where', 'items', 'hard', 'mode', 'band', 'done'];
/* the first page: somebody who runs, and the ground that goes by */
PANES.hello = (x) => {
  const el = make('<div class="hi-hello"><div class="hi-rb"><div class="hi-run"></div></div><canvas></canvas><div class="hi-nm"><h1>GymMane</h1><p>7 quick steps</p></div></div>'), host = $('.hi-run', el), cv = $('canvas', el); let fig = null, stop = null, W = 0, c = null, off = 0; const v = new Spring(0, 1.1, 1), marks = Array.from({ length: 16 }, (_, i) => [(i * .618) % 1, .25 + (i * .37 % 1) * .75, i % 3]);
  const step = (d) => { v.step(Math.min(d, .03)); off += d * v.x; if (!c) return; c.clearRect(0, 0, W, 60); const g = c.createLinearGradient(0, 0, W, 0); g.addColorStop(0, '#ffffff00'); g.addColorStop(.2, '#ffffffB0'); g.addColorStop(.8, '#ffffffB0'); g.addColorStop(1, '#ffffff00'); c.strokeStyle = g; c.lineCap = 'round'; c.lineWidth = 2.5; c.beginPath(); c.moveTo(0, 4); c.lineTo(W, 4); c.stroke(); marks.forEach(([a, l, k]) => { const s = [1, 1.25, 1.6][k], X = W + 90 - ((a * (W + 180) + off * s) % (W + 180)), q = Math.sin(Math.PI * clamp(X / W, 0, 1)); c.globalAlpha = q * [.55, .4, .25][k]; c.strokeStyle = '#fff'; c.lineWidth = 2.5; c.beginPath(); c.moveTo(X, 18 + k * 15); c.lineTo(X + 16 + l * 30 * s, 18 + k * 15); c.stroke(); }); c.globalAlpha = 1; };
  new ResizeObserver(() => { const q = Math.min(3, devicePixelRatio || 1); W = cv.clientWidth; if (!W) return; cv.width = W * q; cv.height = 60 * q; c = cv.getContext('2d'); c.scale(q, q); }).observe(cv);
  /* as big as the page allows, with the feet on the ground */
  new ResizeObserver(() => { const h = host.parentElement.clientHeight; if (!h) return; host.style.width = h / 1.075 + 'px'; }).observe(host.parentElement);
  return { el, ok: () => true, host, faster: () => v.go(620), enter: () => { v.go(330); if (!fig) fig = figure(host, 'outdoor-run', { pad: 0, flip: true }); if (!stop) stop = onward(el, step); }, leave: () => { if (fig) { fig.end(); fig = null; } if (stop) { stop(); stop = null; } } };
};
/* the last page: the check, the week, and the first workout, shown by somebody who does it. A touch on a picture shows that exercise */
PANES.done = (x) => {
  const el = make('<div class="hi-pane hi-end"></div>'), short1 = (t) => t12(t, 1).replace(/(:\d+) ..$/, '$1'); let was = false, fig = null, stop = null, show1 = null, at = 0, t = 0, ex = [];
  const build = () => {
    const f = x.f, train = trainDays(f), ck = tick1(104); ex = atLevel(x.fresh ? 1 : level).all; at = 0; t = 0;
    el.replaceChildren(make('<div class="hi-ok"><div><h1>All done</h1><p>Your course is ready</p></div></div>'), make(`<div class="hi-wd">${week7().map((d) => { const on1 = train.includes(d); return `<div class="${on1 ? 'on' : ''}"><span>${DAY3[d][0]}</span><i>${on1 ? ic('lift', 21) : ''}</i><em>${on1 ? short1(bestTime(f, d)[0]) : ''}</em></div>`; }).join('')}</div>`), make(`<div class="hi-fw"><div class="hi-cap"><b>Your first workout</b><span></span></div><div class="hi-fig"></div><div class="hi-fx">${ex.map((m, i) => `<button data-s=".94" aria-label="${m.n}" aria-pressed="${!i}"><img src="img/${m.id}.webp" alt=""></button>`).join('')}</div></div>`));
    const put = wordsIn($('.hi-cap span', el)), ks = $$('.hi-fx button', el), line = (q) => put(`${ex[at].n} · ${ex[at].d}`, q); line(true); $('.hi-ok', el).prepend(ck);
    show1 = (i) => { if (i === at) return; const way = i > at ? 1 : -1; at = i; t = 0; ks.forEach((k, j) => k.setAttribute('aria-pressed', i === j)); line(); if (fig) fig.show(ex[i].id, way); }; ks.forEach((k, i) => { k.onclick = () => { buzz('Tick'); bump($('img', k), .8); show1(i); t = -4; /* what was picked stays longer */ }; }); return ck;
  };
  new ResizeObserver(() => { if (el.clientHeight) el.classList.toggle('low', el.clientHeight < 600); }).observe(el);
  return { el, ok: () => true, enter: () => { const ck = build(); ck.go(); fig = figure($('.hi-fig', el), ex[0].id, { pad: .03 }); stop = onward(el, (d) => { t += d; if (t > 4) show1((at + 1) % ex.length); }); arrive([...$$('.hi-ok>div', el), ...$$('.hi-wd>div', el), $('.hi-fw', el), ...$$('.hi-fx button', el)], { from: 24, gap: 55, wait: was ? 0 : 480 }); $$('.hi-wd .on i', el).forEach((i, n) => after(() => bump(i, .4, .4), 820 + n * 110)); was = true; }, leave: () => { if (fig) { fig.end(); fig = null; } if (stop) { stop(); stop = null; } } };
};

const paleKey = (b, q) => { q = clamp(q, 0, 1); b.style.background = mix([62, 70, 66], [255, 255, 255], q); b.style.color = mix([165, 173, 169], [10, 10, 10], q); };
class Intro extends Deep {
  constructor(id, args) { super(id, args); this.el.classList.add('hi-in'); }
  draw() { const q = this.q.x, t = clamp(q, 0, 1); if (this.inn && path.includes(this)) { this.el.style.transform = ''; return; } this.el.style.transform = `translate3d(0,${Math.max(0, 1 - q) * app.clientHeight}px,0)`; this.el.style.borderRadius = `${44 * clamp((1 - t) * 8, 0, 1)}px ${44 * clamp((1 - t) * 8, 0, 1)}px 0 0`; this.veil.style.opacity = t * .6; this.under.forEach((n) => { n.style.transform = n === nav ? `translateY(${t * 20}px)` : `scale(${1 - t * .06})`; }); }
  fade() {} /* every page of it scrolls by itself */
  /* the bell stays where it is: nothing is told to somebody who is new */
  enter() { const low = path.at(-2); this.under = low ? [low.el] : [$$('.page:not(.deep)').find((p) => !p.hidden), nav]; { const t = $('.top', this.under[0]); this.home = [t, t.closest('#p-home') ? t.lastElementChild : null]; /* a page that was still closing may have left the bell here */ } deeps.append(this.veil, this.el); phone.classList.add('hi-quiet'); this.q.set(0); this.draw(); this.show(true); this.q.feel(.52, .9).go(1); wake(this.b); this.d.ready && this.d.ready(this, this.args); if (still.matches) this.rest(); }
  rest() { super.rest(); if (this.q.x > .5) this.inn = true; }
}
const LASTS = STEPS.length - 1;
page('hi-intro', {
  t: '', make: () => [], stay: (p) => { if (p.out || p.free) { p.inn = false; return false; } if (p.pos.to > (p.from1 || 0) && p.pos.to < LASTS) { p.turn(p.pos.to - 1); return true; } if (p.pos.to < LASTS) { p.inn = false; return false; } return true; },
  ready: (p, a) => {
    const el = p.el, x = { f: a.f, fresh: a.fresh, say: () => foot1(), next: () => next(), here: () => path.at(-1) === p && STEPS[p.pos.to] === 'band' && !sheet, foot: () => foot1() }, wrap = make(`<div class="hi-wrap"><div class="hi-top"><button class="ik hi-back" data-s=".88" aria-label="Back">${ic('back', 24)}</button><div class="hi-bars" role="progressbar" aria-valuemin="0" aria-valuemax="7">${'<i><u></u></i>'.repeat(7)}</div><span class="ik"></span></div><div class="hi-view"></div><div class="hi-foot"><button class="big alt hi-later" data-s=".96"><span>Later</span></button><button class="big hi-go" data-s=".97"><span></span></button></div></div>`), view = $('.hi-view', wrap), top = $('.hi-top', wrap), bars = $$('.hi-bars u', wrap), go1 = $('.hi-go', wrap), later = $('.hi-later', wrap), goW = wordsIn(go1.firstChild, 18);
    p.roll.remove(); p.top.remove(); el.append(wrap); p.from1 = a.at || 0; const pos = p.pos = new Spring(p.from1, .5, .92), made = []; pos.e = .0006; p.in1 = new Set();
    const paneAt = (i) => { if (made[i]) return made[i]; const o = PANES[STEPS[i]](x), h = make('<section class="hi-pg" hidden></section>'); if (o.t) h.append(make(`<h2 class="hi-t">${o.t}</h2>`)); if (o.sub) h.append(o.sub); h.append(o.el); view.append(h); return (made[i] = { ...o, h, parts: [...h.children] }); };
    /* the key at the foot: pale while something is missing, and it helps then instead of being dead */
    const pale = flow(1, (q) => paleKey(go1, q)), two = new Spring(0, .42, .8), twoB = body([two], () => { const q = clamp(two.x, 0, 1); later.style.width = q * 116 + 'px'; later.style.marginRight = q * 4 + 'px'; later.style.opacity = q; later.style.visibility = q < .02 ? 'hidden' : ''; go1.style.borderRadius = `${30 - 18 * q}px 30px 30px ${30 - 18 * q}px`; }); twoB.draw();
    const foot1 = (quiet) => { const i = pos.to, s = STEPS[i], o = paneAt(i), band = s === 'band' && o.state() !== 'in'; goW(s === 'hello' ? 'Let’s get started' : s === 'done' ? 'Let’s go' : band ? (o.state() === 'busy' ? '<span class="hi-dots"><i></i><i></i><i></i></span>' : 'Sign in with Xiaomi') : ic('right', 26), quiet); go1.setAttribute('aria-label', s === 'hello' ? 'Let’s get started' : s === 'done' ? 'Let’s go' : band ? 'Sign in with Xiaomi' : 'Next'); pale(o.ok()); two.go(band ? 1 : 0); wake(twoB); };
    const draw = () => {
      const W = view.clientWidth + 24, q = pos.x; STEPS.forEach((s, i) => { const far = i - q, near1 = Math.abs(far) < .999; if (!near1 && !made[i]) return; const m = paneAt(i); if (m.h.hidden === near1) { m.h.hidden = !near1; if (near1 && !p.in1.has(i)) { p.in1.add(i); m.enter && m.enter(); } if (!near1 && p.in1.has(i)) { p.in1.delete(i); m.leave && m.leave(); } } if (!near1) return; m.h.style.transform = `translate3d(${far * W}px,0,0)`; /* what stands lower comes a little later */ m.parts.forEach((n, j) => { n.style.transform = far ? `translateX(${far * (j + (s === 'hello' ? -6 : 0)) * 46}px)` : ''; }); m.h.style.opacity = clamp(1.25 - Math.abs(far) * 1.1, 0, 1); });
      bars.forEach((u, i) => { u.style.transform = `scaleX(${clamp(q - i, 0, 1)})`; u.style.opacity = q - i > .02 ? 1 : 0; }); const o = clamp(q * 2 - .6, 0, 1) * clamp((LASTS - q) * 2 - .6, 0, 1); top.style.opacity = o; top.style.pointerEvents = o < .5 ? 'none' : '';
    }, b = body([pos], draw); p.turn = (i, v) => { i = clamp(i, p.from1, LASTS); pos.feel(.5, .9).go(i, v); wake(b); foot1(); $('.hi-bars', top).setAttribute('aria-valuenow', Math.min(7, i)); $('.hi-bars', top).setAttribute('aria-label', `${Math.min(7, i)} of 7`); if (document.activeElement && view.contains(document.activeElement)) document.activeElement.blur(); };
    const next = (v) => { const i = pos.to, o = paneAt(i); if (!o.ok()) { o.help && o.help(); pos.go(i); wake(b); return false; } if (i === LASTS) return finish1(); if (STEPS[i] === 'hello') o.faster(); buzz('Tap'); p.turn(i + 1, v); return true; };
    const finish1 = () => { if (p.out) return; p.out = true; buzz('Finish'); a.end && a.end(x); p.inn = false; back(); };
    go1.onclick = () => { const o = paneAt(pos.to); if (STEPS[pos.to] === 'band' && o.state() !== 'in') return o.sign(); next(); }; later.onclick = () => next(); $('.hi-back', top).onclick = () => back();
    let at0 = 0; finger(view, { axis: 'x', can: (e) => !sheet && !e.target.closest('.rul,.cps,.seg,.hi-ts'), start: () => { at0 = pos.x; }, move: (dx) => { const q = at0 - dx / view.clientWidth, i = Math.round(at0), o = paneAt(clamp(i, 0, LASTS)), lo1 = p.from1, hi1 = o.ok() && i < LASTS ? i + 1 : i; live.delete(b); pos.set(q > hi1 ? hi1 + pull(q - hi1, .16) : q < Math.max(lo1, i - 1) ? Math.max(lo1, i - 1) - pull(Math.max(lo1, i - 1) - q, .16) : q); pos.to = i; draw(); }, end: (v) => { if (!v) return; const u = -v.vx / view.clientWidth, i = Math.round(at0), want = pos.x + u * .16 - i; if (want > .3) { if (i === LASTS) { p.turn(i); return; } if (!next(u)) p.turn(i, u); } else if (want < -.3) { buzz('Tap'); p.turn(i - 1, u); } else p.turn(i, u); } });
    new ResizeObserver(draw).observe(view); p.in1.clear(); draw(); foot1(true); p.pane = (i) => made[i];
  }, left: (p) => { phone.classList.remove('hi-quiet'); p.in1.forEach((i) => { const m = p.pane(i); m && m.leave && m.leave(); }); },
});
/* a key beside the phone that leads elsewhere closes it at once */
$('.try').addEventListener('click', () => { const p = path.find((q) => q.id === 'hi-intro'); if (p) { p.free = true; setTimeout(() => { p.free = false; }, 600); } }, true);
/* it starts with nothing known and ends with a new person on Home */
const openIntro = (at = 0, o = {}) => { const f0 = () => { if (path.some((q) => q.id === 'hi-intro')) return; if (picking) endPick(); buzz('Tap'); const p = new Intro('hi-intro', { at: typeof at === 'number' ? at : 0, fresh: true, f: blankFit(), end: (x) => asNew(x.f, x.signed), ...o }); path.push(p); p.enter(); return p; }; return sheet ? void sheet?.close(0, f0) : f0(); };
door('intro', () => openIntro(0)); ['you', 'times', 'where', 'items', 'hard', 'mode', 'band', 'done'].forEach((k, i) => { /* opened in the middle: what the pages before would have given is there */ door(k === 'done' ? 'intro-done' : `intro-${i + 1}`, () => openIntro(i + 1, { f: i ? { ...copyFit(fit1), lv: 1 } : blankFit(), fresh: true })); }); door('intro-0', () => openIntro(0));

/* one page of it alone, from "Your training". Changes count at once */
const ALONE = { times: 'free', where: 'items', items: 'items', hard: 'hard', you: 'born', mode: 'mode' };
page('setup-one', {
  t: ({ k } = {}) => ({ times: 'When are you free?', where: 'Where do you train?', items: 'What can you use?', hard: 'How hard should it be?', mode: 'By sets or by time?', you: 'About you' })[k || 'times'],
  make: (p, a) => { const k = (a && a.k) || 'times'; p.flow.classList.add('hi-alone'); p.was = copyFit(fit1); p.o = PANES[k]({ f: fit1, alone: true, say: (q) => { if (p.pale) p.pale(p.o.ok()); if (p.o.ok()) fitted(q); } }); return [p.o.sub, p.o.el]; },
  /* pale while something is missing, as in the introduction */
  foot: (a, p) => { const d = keys([{ i: 'done', label: 'Done', main: 1, grow: 1, tap: () => { if (!p.o.ok()) return p.o.help(); back(); } }]), b = d.firstChild; p.pale = flow(1, (q) => paleKey(b, q)); p.pale(p.o.ok(), true); return d; },
  ready: (p) => { after(() => p.o.enter && p.o.enter(), 60); }, left: (p) => { lost = null; p.o.leave && p.o.leave(); },
  /* back always leads back. What is not complete does not count: it is as it was before */
  stay: (p) => { if (!p.o.ok()) { Object.assign(fit1, p.was); ['free', 'items', 'born', 'sex'].forEach(fitted); } return false; },
});
