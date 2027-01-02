/* ---- kit: pages on top of the four of the bar. page(id, {...}) says what a page is, go(id, args) opens it, back() leaves it.
   One value (q: 0 away, 1 there) draws the way in and out, and the finger can take it from the left edge. The bell always belongs to the page on top and glides to its place */
const PAGES = {}, path = [], deeps = make('<div id="deep"></div>'); app.append(deeps);
const page = (id, def) => { PAGES[id] = def; };
const els = (x) => (x == null || x === false ? [] : Array.isArray(x) ? x.flatMap(els) : typeof x === 'string' ? [...make(`<div>${x}</div>`).childNodes] : [x]);
const val = (x, ...a) => (typeof x === 'function' ? x(...a) : x);
const spotOf = () => { const a = app.getBoundingClientRect(), b = bell.getBoundingClientRect(); return (b.left - a.left) * app.clientWidth / a.width; };
/* the second tap of a double tap is not for the page that has just come: for a moment after one opens, its keys wait. The first tap is never late, and only a tap on the same spot counts as the second one, also after Back */
let newPage = 0, newAt = null, backAt = null, tapAt = [-99, -99]; const came = () => { newPage = performance.now(); newAt = tapAt; };
addEventListener('pointerdown', (e) => { const t = performance.now(), near1 = (a) => a && Math.hypot(e.clientX - a[0], e.clientY - a[1]) < 32; twice1 = t - newPage < 320 && near1(newAt) && !!e.target.closest('.page') || t - backT < 320 && near1(backAt); tapAt = [e.clientX, e.clientY]; }, true);
let twice1 = false, backT = 0; const wentBack = () => { backT = performance.now(); backAt = tapAt; };
addEventListener('click', (e) => { if (!twice1 || !e.isTrusted || !app.contains(e.target)) return; twice1 = false; e.stopImmediatePropagation(); e.preventDefault(); }, true);
/* where the bell has left a page, its place stays empty, so that nothing slides into it */
const holdBell = () => { const p = bell.parentElement, s = make('<i class="bhold" aria-hidden="true"></i>'); s.style.width = bell.offsetWidth + 'px'; freeBell(p); p.insertBefore(s, bell); }, freeBell = (p) => $$('.bhold', p).forEach((n) => n.remove());
class Deep {
  constructor(id, args) {
    const d = this.d = PAGES[id]; this.id = id; this.args = args; if (!d) throw Error('no page ' + id);
    this.el = make(`<div class="page inner deep" role="region"><div class="top"><button class="ik back" data-s=".88" aria-label="Back">${ic('back', 24)}</button><h1></h1></div><div class="roll"><div class="flow"></div></div></div>`);
    this.top = $('.top', this.el); this.h1 = $('h1', this.el); this.roll = $('.roll', this.el); this.flow = $('.flow', this.el); this.veil = make('<i class="veil"></i>'); this.glider = glider(this.roll);
    this.q = new Spring(0, .44, .9); this.q.e = .0006; this.b = body([this.q], () => this.draw(), () => this.rest()); this.roll.addEventListener('scroll', () => this.fade(), { passive: true }); this.grow = new ResizeObserver(() => this.fade()); [...this.roll.children].forEach((c) => this.grow.observe(c));
    $('.back', this.el).onclick = () => back(); this.fill();
    let from = 1; finger(this.el, { axis: 'x', can: (e) => path.at(-1) === this && !sheet && e.clientX - phone.getBoundingClientRect().left < 26, start: () => { from = this.q.x; }, move: (dx) => { this.show(true); this.q.set(clamp(from - dx / app.clientWidth, 0, 1)); this.draw(); }, end: (v) => { if (!v) return; const W = app.clientWidth, out = 1 - this.q.x + v.vx * .18 / W > .42; if (out) back(-v.vx / W); else { this.q.feel(.36, .9).go(1, -v.vx / W); wake(this.b); } } });
  }
  /* built anew: after something on the page has changed */
  fill() {
    const d = this.d, a = this.args; this.h1.textContent = val(d.t, a) || ''; this.el.setAttribute('aria-label', this.h1.textContent); $$('.tk', this.top).forEach((n) => n.remove()); els(val(d.keys, a, this)).forEach((n) => { n.classList.add('tk'); this.h1.after(n); });
    this.flow.replaceChildren(...els(d.make(this, a))); const foot = els(val(d.foot, a, this)); if (this.foot) this.foot.remove(); this.foot = foot.length ? make('<div class="foot"></div>') : null; if (this.foot) { this.foot.append(...foot); this.el.append(this.foot); } this.roll.classList.toggle('low', !!this.foot);
    requestAnimationFrame(() => { let n = 30; this.h1.style.fontSize = ''; while (this.h1.scrollWidth > this.h1.clientWidth + 1 && n > 19) this.h1.style.fontSize = --n + 'px'; this.fade(); });
  }
  again() { const y = this.roll.scrollTop; this.fill(); this.roll.scrollTop = y; }
  fade() { const e = this.roll, a = clamp(e.scrollTop, 0, 40), b = clamp(e.scrollHeight - e.clientHeight - e.scrollTop, 0, 40); e.style.maskImage = e.style.webkitMaskImage = `linear-gradient(transparent,#000 ${a}px,#000 calc(100% - ${b}px),transparent)`; }
  show(y) { this.under.forEach((n) => { n.style.visibility = y ? '' : 'hidden'; }); this.veil.hidden = !y; }
  draw() {
    const q = this.q.x, t = clamp(q, 0, 1), W = app.clientWidth, x = (1 - q) * W; this.el.style.transform = `translate3d(${Math.max(0, x)}px,0,0)`; this.el.style.borderRadius = `${44 * clamp((1 - t) * 6, 0, 1)}px 0 0 ${44 * clamp((1 - t) * 6, 0, 1)}px`; this.veil.style.opacity = t * .55; this.under.forEach((n) => { n.style.transform = `translate3d(${-t * W * .24}px,0,0)`; });
    this.h1.style.opacity = clamp((t - .5) / .4, 0, 1);
    /* the bell stays where it is seen and glides to its new place */
    if (!bell.isConnected || bell.parentElement !== this.top) return; const s = this.bx + (this.bto - this.bx) * t, d = s - (this.last ?? s), g = owner && owner.fly; this.last = s; bell.style.translate = `${s - this.bto - Math.max(0, x)}px 0`; if (g && !g.cut && d) { g.X += d; if (g.tx) g.X0 += d; }
  }
  enter() {
    const below = path.at(-2); this.under = below ? [below.el] : [$$('.page:not(.deep)').find((p) => !p.hidden), nav]; const was = spotOf(); deeps.append(this.veil, this.el); this.home = [bell.parentElement, bell.nextSibling]; came(); holdBell();
    moveBell(() => { bell.style.translate = ''; this.top.append(bell); this.bto = bell.offsetLeft; this.bx = was; this.q.set(0); this.draw(); }); this.show(true); this.q.go(1); wake(this.b); arrive([...this.flow.children].slice(0, 9), { from: 22, gap: 26, wait: 70 }); const s = new Spring(30, .44, .85).go(0); wake(body([s], () => { this.h1.style.translate = s.x + 'px 0'; }, () => { this.h1.style.translate = ''; }));
    this.d.ready && this.d.ready(this, this.args); if (still.matches) this.rest();
  }
  rest() { if (this.q.x > .5) { this.show(false); this.el.style.transform = this.h1.style.opacity = ''; bell.style.translate = ''; return; } this.drop(); }
  drop() { if (this.gone) return; this.gone = true; live.delete(this.b); this.under.forEach((n) => { n.style.visibility = n.style.transform = ''; }); if (bell.parentElement === this.top) { const o = owner; moveBell(() => { bell.style.translate = ''; let [p, n] = this.home; const d = p.closest('.page'); if (!p.isConnected || d && d.classList.contains('deep') && !path.some((x) => x.el === d)) { const u = path.at(-1); p = u ? u.top : $('.top', $$('.page:not(.deep)').find((x) => !x.hidden)); n = p.closest('#p-home') ? [...p.children].at(-1) : null; } freeBell(p); p.insertBefore(bell, n && n.parentElement === p ? n : null); }); } this.veil.remove(); this.el.remove(); this.d.left && this.d.left(this, this.args); }
}
/* a sheet or menu that other parts open too: door('x1', (args) => drawer({...})) */
const DOORS = {}, door = (id, f) => { DOORS[id] = f; };
/* go(id) opens everything: a page, a sheet with a door, a page of the bar, the course, the profile */
const go = (id, args) => { if (TABS.some((x) => x[0] === id)) return tab(id); if (id === 'course' || id === 'profile') return openSub(id); if (DOORS[id]) return DOORS[id](args); if (!PAGES[id]) { console.warn('door without a room: ' + id); return say({ i: 'dots', c: '#A3A8A5', t: 'Not in this demo yet', l: id, f: 'Tick' }); } /* the second tap of a double tap opens nothing twice */
  const up = path.at(-1); if (up && up.id === id && up.q.to === 1 && up.q.x < .8 && window.event && window.event.type === 'click') return up;
  const f = () => { if (picking) endPick(); buzz('Tap'); const p = new Deep(id, args); path.push(p); p.enter(); return p; }; return sheet ? void sheet?.close(0, f) : f(); };
/* in place of the page that is open now, without growing the way back */
const swapTo = (id, args) => {
  const old = path.at(-1); go(id, args); const up = path.at(-1), i = path.indexOf(old); if (!old || i < 0 || up === old) return; path.splice(i, 1); up.home = old.home;
  up.swap = () => { up.swap = null; const low = old.under; old.under = []; old.gone = true; old.veil.remove(); old.el.remove(); up.under = low; up.bx = old.bx; up.show(up.q.to < 1); if (up.q.to < 1) up.draw(); }; after(() => up.swap && up.swap(), 620);
};
const back = (v, all) => { const p = path.at(-1); if (!p) return; if (p.d.stay && p.d.stay(p)) { p.q.go(1); wake(p.b); return; } path.pop(); buzz('Tap'); wentBack(); p.swap && p.swap(); p.show(true); p.el.style.pointerEvents = 'none'; p.last = undefined; p.q.feel(.36, 1).go(0, v); wake(p.b); const u = path.at(-1); if (u && u.d.seen) u.d.seen(u); if (!all && p.d.going) p.d.going(p, p.args); };
/* all of them at once: the one on top goes, the others are already away */
const dropPath = () => { const t = path.at(-1); if (!t) return; path.splice(0, path.length - 1).forEach((p, i, a) => { const up = a[i + 1] || t; up.under = p.under; up.home = p.home; up.bx = p.bx; p.under = []; p.gone = true; p.veil.remove(); p.el.remove(); }); back(undefined, true); };
document.addEventListener('keydown', (e) => { if (e.key === 'Escape' && !e.defaultPrevented && !sheet && path.length) back(); });
document.addEventListener('click', (e) => { const b = e.target.closest('[data-go]'); if (b) go(b.dataset.go); });
