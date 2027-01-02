/* ---- small moving parts of the workout page */
/* a page that comes from below and can be pulled down again. Everything else is as on the other pages */
class Up extends Deep {
  constructor(id, args) { super(id, args); this.el.classList.add('wa-up'); this.q.e = .002; this.skin = make('<i class="wa-skin" hidden></i>'); this.el.append(this.skin); let from = 1; finger(this.el, { axis: 'y', can: (e) => !sheet && !e.target.closest('.wa-hold'), start: () => { from = this.q.x; }, move: (dx, dy) => { this.show(true); this.q.set(clamp(from - dy / (this.low() || app.clientHeight), 0, 1)); this.draw(); }, end: (v) => { if (!v || path.at(-1) !== this) return; const H = this.low() || app.clientHeight; if (1 - this.q.x + v.vy * .18 / H > .3) back(-v.vy / H); else { this.q.feel(.36, .9).go(1, -v.vy / H); wake(this.b); } } }); }
  fade() {}
  /* the top of the bar this page grows out of and shrinks into, 0: none, it slides over the lower edge. Asked anew each time it starts to move */
  low() { return this.bar ??= barOf(this); }
  /* page and bar are one thing: the same round field grows from the one to the other, and its top goes with the finger */
  draw() {
    const top = this.low(), q = clamp(this.q.x, 0, 1); if (!top) return this.slide(); const H = app.clientHeight, y = (1 - q) * top, x = 12 * (1 - q), r = 37 + 7 * q; one1 = this; this.skin.hidden = false; this.skin.style.opacity = 1 - clamp((q - .05) / .4, 0, 1);
    this.el.style.transform = `translate3d(0,${y}px,0)`; this.el.style.borderRadius = '0'; this.el.style.clipPath = `inset(0 ${x}px ${(H - 74) * (1 - q)}px ${x}px round ${r * clamp((1 - q) * 8, 0, 1)}px)`; this.veil.style.opacity = q * .3; this.under.forEach((n) => { n.style.transform = n === nav ? `translateY(${q * 20}px)` : `scale(${1 - q * .04})`; }); pillDraw();
  }
  rest() { const up = this.q.x > .5, was = this.bar; this.bar = undefined; if (was) { one1 = null; pillY.set(up ? 1 : 0); pillDraw(); } if (up) { this.skin.hidden = true; this.el.style.clipPath = ''; } super.rest(); if (up) pillLook(); }
  slide() { const q = this.q.x, t = clamp(q, 0, 1); this.el.style.transform = `translate3d(0,${Math.max(0, 1 - q) * app.clientHeight}px,0)`; this.el.style.borderRadius = `${44 * clamp((1 - t) * 8, 0, 1)}px ${44 * clamp((1 - t) * 8, 0, 1)}px 0 0`; this.veil.style.opacity = t * .35; this.under.forEach((n) => { n.style.transform = n === nav ? `translateY(${t * 20}px)` : `scale(${1 - t * .06})`; }); }
  enter() { const low = path.at(-2); this.under = low ? [low.el] : [$$('.page:not(.deep)').find((p) => !p.hidden), nav]; deeps.append(this.veil, this.el); this.bar = fromBar; this.q.set(0); this.draw(); this.show(true); this.q.feel(.5, .86).go(1); wake(this.b); this.d.ready && this.d.ready(this, this.args); if (still.matches) this.rest(); }
}
const openUp = (id, args) => { const f = () => { if (path.some((x) => x.id === id)) return; if (picking) endPick(); buzz('Tap'); const p = new Up(id, args); path.push(p); p.enter(); return p; }; return sheet ? void sheet?.close(0, f) : f(); };
/* words that change: the old ones leave at the top, the new ones come from below. Can be changed again at any moment */
const wordsOf = (host, high = 16) => {
  let now; return (html, quiet) => {
    if (html === now) return; now = html; const old = [...host.children], neu = make(`<span class="wa-wd">${html}</span>`), fast = quiet || !old.length || still.matches, s = neu.sp = new Spring(fast ? 0 : 1, .42, .74).go(0), b = neu.bd = body([s], () => { neu.style.transform = s.x ? `translateY(${s.x * high}px)` : ''; neu.style.opacity = clamp(1 - Math.abs(s.x), 0, 1); }, () => { if (neu.out) neu.remove(); });
    if (fast) { old.forEach((o) => live.delete(o.bd)); host.replaceChildren(neu); return; } old.forEach((o) => { if (o.out) return; o.out = true; o.style.position = 'absolute'; o.sp.feel(.24, 1).go(-1); wake(o.bd); }); host.append(neu); b.draw(); wake(b);
  };
};
/* a number of which only the digits roll that change. A digit that comes or goes opens and closes its place, and the whole number shrinks by itself when it gets longer than most (in letter heights) */
const digits = (host, high, most = 1.55) => {
  const cells = [], wide = {}, size = new Spring(1, .42, .82), wideOf = (c) => { if (wide[c]) return wide[c]; const x = make(`<b class="wa-em">${c}</b>`); phone.append(x); const w = x.offsetWidth / 100; x.remove(); return (wide[c] = w); };
  const b = body([size], () => { cells.forEach((c) => { const o = clamp(c.on.x, 0, 1); c.e.style.width = o * c.w.x + 'em'; c.e.style.opacity = o; }); host.style.transform = size.x > .998 ? '' : `scale(${size.x})`; }, () => { while (cells.length && !cells.at(-1).on.to) { const c = cells.pop(); c.e.remove(); b.s = b.s.filter((s) => s !== c.on && s !== c.w); } });
  return (t, quiet) => { /* counted from the right: the last digit is always the same one */
    const xs = [...String(t)].reverse(); xs.forEach((c, i) => { let q = cells[i]; if (!q) { const e = make('<span class="rd"></span>'); host.prepend(e); q = cells[i] = { e, roll: roller(e, high), on: new Spring(0, .36, 1), w: new Spring(wideOf(c), .36, 1) }; b.s.push(q.on, q.w); } q.w.go(wideOf(c)); q.on.go(1); q.roll(c, quiet); }); cells.slice(xs.length).forEach((q) => q.on.go(0)); size.go(Math.min(1, most / xs.reduce((a, c) => a + wideOf(c), 0)));
    if (quiet) { b.s.forEach((s) => s.set(s.to)); b.draw(); live.delete(b); b.end(); } else wake(b);
  };
};
/* a key that can be held: runs on, faster and faster */
const holdRun = (b, f) => { let t = 0, ran = false; const stop = () => clearTimeout(t); b.addEventListener('pointerdown', () => { let n = 150; ran = false; const go1 = () => { ran = true; f(); t = setTimeout(go1, n = Math.max(45, n * .9)); }; stop(); t = setTimeout(go1, 420); }); for (const x of ['pointerup', 'pointercancel', 'pointerleave']) b.addEventListener(x, stop); b.onclick = () => { if (!ran) f(); ran = false; }; return b; };
/* a line that answers on the page itself, with Undo */
const msgRow = ({ i = 'feather', t, undo }) => { const r = make(`<div class="wa-msg"><span style="color:${G1}">${ic(i, 20)}</span><b>${t}</b>${undo ? '<button data-s=".94">Undo</button>' : ''}</div>`); if (undo) $('button', r).onclick = undo; return r; };
/* a colour that flows */
const flow1 = (c, draw) => { let a = rgb(c), z = a; const s = new Spring(1, .55, 1), at = () => a.map((v, i) => v + (z[i] - v) * clamp(s.x, 0, 1)), b = body([s], () => draw(at().map(Math.round))); b.draw(); return (n, quiet) => { a = at(); z = rgb(n); if (quiet) { a = z; b.draw(); return; } s.set(0); s.go(1); wake(b); }; };
/* opens and closes in height. put(elements or null) */
const room1 = (host) => { const s = new Spring(0, .42, .8), inn = make('<div style="display:flow-root"></div>'), b = body([s], () => { host.style.height = Math.max(0, s.x) + 'px'; inn.style.opacity = s.to ? clamp(s.x / s.to * 1.4 - .4, 0, 1) : clamp(s.x / 40, 0, 1); }, () => { if (s.to) host.style.height = 'auto'; else inn.replaceChildren(); }); host.append(inn); host.style.overflow = 'hidden'; host.style.height = '0px'; return (xs, quiet) => { if (xs) inn.replaceChildren(...els(xs)); if (quiet) { live.delete(b); host.style.height = xs ? 'auto' : '0px'; inn.style.opacity = 1; requestAnimationFrame(() => s.set(xs ? inn.offsetHeight : 0)); return; } s.go(xs ? inn.offsetHeight : 0); wake(b); }; };
/* the ring: one piece for each set, or one that empties. Both are the same ring, the gaps only close and open */
const ring3 = (cv) => {
  let N = 1, need = 1, col = [61, 220, 132], W = 0, c; const gap = new Spring(0, .36, .9), a = new Spring(0, .3, 1), z = new Spring(1, .5, .74), mk = new Spring(0, .5, 1), mo = new Spring(0, .4, 1), lean = new Spring(0, .9, .13); mk.e = lean.e = .0008; let hot = false; a.e = z.e = gap.e = .0004;
  const draw = () => {
    if (!c) return; const S = W, w = S * 10 / 122, r = S / 2 - w * .6, T = 2 * Math.PI, g = N > 1 ? Math.min(Math.PI / N, w * 1.7 / r) * clamp(gap.x, 0, 1) : 0; c.clearRect(0, 0, S, S); c.lineWidth = w; c.lineCap = 'round'; const A = clamp(a.x, 0, 1) * T, Z = clamp(z.x, 0, 1) * T, arc = (x, y) => { c.beginPath(); c.arc(S / 2, S / 2, r, x - Math.PI / 2, y - Math.PI / 2); c.stroke(); };
    for (let i = 0; i < N; i++) { const p = T * i / N + g / 2, q = T * (i + 1) / N - g / 2; c.strokeStyle = '#ffffff1a'; g < .01 && N > 1 ? 0 : arc(p, q); const lo = Math.max(p, A), hi = Math.min(q, Z); if (hi > lo + .002) { c.strokeStyle = `rgb(${col})`; arc(lo, hi); } } if (g < .01 && N > 1) { c.strokeStyle = '#ffffff1a'; c.globalCompositeOperation = 'destination-over'; arc(0, T); c.globalCompositeOperation = 'source-over'; }
    if (mo.x > .01 && window.__time) window.__time.mark(c, S / 2, S / 2, r, w, mk.x, lean.x, hot ? `rgb(${col})` : '#fff', clamp(mo.x, 0, 1));
  };
  const step = (dt) => { const n = Math.ceil(dt / .004) || 1; for (let i = 0; i < n; i++) for (const s of [gap, a, z, mk, mo, lean]) s.step(dt / n); if (need !== N && (gap.x < .04 || N === 1)) { N = need; gap.go(N > 1 ? 1 : 0); } draw(); };
  new ResizeObserver(() => { const q = Math.min(3, devicePixelRatio || 1); W = cv.clientWidth; if (!W) return; cv.width = cv.height = W * q; c = cv.getContext('2d'); c.scale(q, q); draw(); }).observe(cv);
  return { step, color: (x) => { col = x; }, /* the own record on it: q from 0 to 1, or null. push: it is passed just now */ mark(q, quiet) { if (q == null) { mo.go(0); if (quiet) mo.set(0); return; } if (mo.x < .02 || quiet) mk.set(q); mk.go(q); mo.go(1); if (quiet) mo.set(1); }, push(v) { if (v && !hot) { lean.v = 3.4; lean.go(0); } hot = v; }, set(n, from, to, quiet) { need = n; if (n !== N && N > 1) gap.go(0); if (n === N) gap.go(n > 1 ? 1 : 0); a.go(from); z.go(to); if (quiet || still.matches) { N = need; gap.set(N > 1 ? 1 : 0); a.set(from); z.set(to); } }, from(x) { a.go(x); if (still.matches) a.set(x); } };
};
/* a check that draws itself */
const check1 = (s = 150, c = G1) => { const e = make(`<svg class="wa-ck" width="${s}" height="${s}" viewBox="0 0 150 150" fill="none" stroke="${c}" stroke-width="11" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="75" cy="75" r="66" transform="rotate(-90 75 75)" stroke-dasharray="0 420"/><path d="M47 77l20 20 37-41" stroke-dasharray="0 90"/></svg>`), x = new Spring(0, 1, .9), y = new Spring(0, .5, .62), b = body([x, y], () => { e.firstChild.setAttribute('stroke-dasharray', `${clamp(x.x, 0, 1) * 415} 420`); e.lastChild.setAttribute('stroke-dasharray', `${Math.max(0, y.x) * 84} 200`); e.lastChild.style.opacity = y.x > .02 ? 1 : 0; }); b.draw(); after(() => { x.go(1); wake(b); }, 200); after(() => { y.go(1); wake(b); buzz('Finish'); }, 720); return e; };
/* counts up to a number */
const rise = (e, to, show = (v) => big(Math.round(v)), wait = 260) => { const s = new Spring(0, .95, 1), b = body([s], () => { e.textContent = show(s.x); }, () => { e.textContent = show(s.to); }); b.draw(); after(() => { s.go(to); wake(b); }, wait); e.put = (v) => { s.go(v); wake(b); }; return e; };
/* closes the sheet, then does it. A second tap on a sheet that is already leaving does nothing, and nothing is done to a workout that is over by then */
const shut = (f) => { if (!sheet) return; const w = WA.now; sheet?.close(0, f && (() => { if (!w || WA.now === w) f(); })); };
const menu = (list, t = '') => drawer({ t, make: () => pile(list.filter(Boolean).map((o) => row({ ...o, tap: () => (o.stay ? sheet && o.tap() : shut(o.tap)) }))) });
/* four big answers, two beside two: for questions one answers out of breath. n: a number in place of the icon */
const four = (t, list) => drawer({ t, make: () => { const d = make('<div class="wa-4"></div>'); d.append(...list.map((o) => { const e = make(`<button data-s=".95"><span style="color:${o.c}">${o.n ? `<em>${o.n}</em>` : ic(o.i, 34)}</span><b>${o.t}</b></button>`); e.onclick = () => (o.stay ? sheet && o.tap() : shut(o.tap)); return e; })); return d; } });
