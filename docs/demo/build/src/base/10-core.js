const IC = @ICONS@;
const ic = (n, s = 24) => `<svg width="${s}" height="${s}" viewBox="0 0 256 256" fill="currentColor" aria-hidden="true"><path d="${IC[n]}"/></svg>`;
const $ = (q, r = document) => r.querySelector(q), $$ = (q, r = document) => [...r.querySelectorAll(q)];
const make = (h) => { const t = document.createElement('template'); t.innerHTML = h.trim(); return t.content.firstChild; };
const clamp = (x, a, b) => Math.max(a, Math.min(b, x));
const phone = $('#phone'), app = $('#app');
const still = matchMedia('(prefers-reduced-motion: reduce)');
const on = { vib: true, snd: true, train: true, rest: true, photo: true, course: true, sleep: true, bad: true, small: true };

/* physics: every moving thing is a body made of springs, and one loop drives them all */
class Spring {
  constructor(x, speed = .4, bounce = .8) { this.x = this.to = x; this.v = 0; this.speed = speed; this.bounce = bounce; this.e = Math.abs(x) > 3 ? .03 : .001; }
  step(h) { const w = 6.2832 / this.speed; this.v += (-w * w * (this.x - this.to) - 2 * this.bounce * w * this.v) * h; this.x += this.v * h; }
  go(to, v) { if (Math.abs(to) > 3 || Math.abs(this.x) > 3) this.e = .03; this.to = to; if (v !== undefined) this.v = v; return this; }
  set(x) { this.x = this.to = x; this.v = 0; return this; }
  feel(speed, bounce) { this.speed = speed; this.bounce = bounce; return this; }
  get calm() { return Math.abs(this.x - this.to) < this.e && Math.abs(this.v) < this.e * 30; }
}
const live = new Set(); let raf = 0, last = 0;
const tick = (now) => {
  const dt = last ? Math.min(.034, (now - last) / 1000) : .008, n = Math.ceil(dt / .004); last = now;
  for (const b of [...live]) {
    for (let i = 0; i < n; i++) for (const s of b.s) s.step(dt / n);
    const done = b.s.every((s) => s.calm);
    if (done) { b.s.forEach((s) => s.set(s.to)); live.delete(b); }
    try { b.draw(); if (done && b.end) b.end(); } catch (x) { live.delete(b); console.error('moving part stopped: ' + (x.stack || x)); }
  }
  raf = live.size ? requestAnimationFrame(tick) : 0;
};
const wake = (b) => {
  if (still.matches) { b.s.forEach((s) => s.set(s.to)); b.draw(); if (b.end) b.end(); return; }
  live.add(b); if (!raf) { last = 0; raf = requestAnimationFrame(tick); }
};
const body = (s, draw, end) => ({ s, draw, end });
const after = (f, ms) => setTimeout(f, still.matches ? 0 : ms);
const pull = (d, most) => Math.sign(d) * (1 - 1 / (Math.abs(d) * .55 / most + 1)) * most;

/* vibrations */
const BUZZ = { Tick: [[8, 0, .35]], Tap: [[14, 0, .6]], Landing: [[10, 34, .8], [18, 0, .4]], 'Set done': [[12, 60, .5], [26, 0, 1]], Finish: [[12, 50, .4], [16, 50, .7], [44, 0, 1]], Problem: [[26, 46, .9], [26, 46, .9], [34, 0, .7]] };
const SND = @SOUNDS@, heard = {}, voice = {}; let ears = null;
const wakeEars = () => { if (!ears) { try { ears = new AudioContext({ latencyHint: 'interactive' }); } catch (e) { return; } for (const k in SND) { const b = Uint8Array.from(atob(SND[k]), (c) => c.charCodeAt(0)); ears.decodeAudioData(b.buffer).then((x) => { heard[k] = x; }, () => {}); } } if (ears.state === 'suspended') ears.resume(); };
for (const q of ['pointerdown', 'keydown']) document.addEventListener(q, wakeEars, true);
const sound = (k, loud = .8, pitch = 1) => { if (!on.snd || !ears) return; if (!heard[k]) { setTimeout(() => heard[k] && sound(k, loud, pitch), 60); return; } const s = ears.createBufferSource(), g = ears.createGain(); g.gain.value = loud; s.buffer = heard[k]; s.playbackRate.value = pitch; s.connect(g).connect(ears.destination); const was = voice[k], t = ears.currentTime; if (was) { was.gain.setValueAtTime(was.gain.value, t); was.gain.linearRampToValueAtTime(0, t + .15); } voice[k] = g; s.start(); };
const buzz = (n) => {
  if (!on.vib) return;
  try { navigator.vibrate && navigator.vibrate(BUZZ[n].flatMap(([a, b]) => b ? [a, b] : [a])); } catch (e) {}
  $('#felt').innerHTML = `Vibration <b>${n}</b><span>${BUZZ[n].map(([a, b, h]) => `<i style="width:${3 + a * .22}px;height:${8 + h * 20}px;margin-right:${2 + b * .1}px"></i>`).join('')}</span>`;
};

/* a finger: follows, and knows its speed when it lets go */
const finger = (el, { can = () => true, start, move, end, axis }) => {
  let f = null;
  el.addEventListener('pointerdown', (e) => { if (e.button || !can(e)) return; f = { x: e.clientX, y: e.clientY, id: e.pointerId, t: e.target, t0: performance.now(), log: [[performance.now(), e.clientX, e.clientY]] }; hear(true); start && start(e); });
  const moved = (e) => {
    if (!f || e.pointerId !== f.id) return;
    const dx = e.clientX - f.x, dy = e.clientY - f.y; f.far = Math.max(f.far || 0, Math.hypot(dx, dy));
    if (!f.on) {
      if (Math.hypot(dx, dy) < 6) return;
      if (axis === 'x' && Math.abs(dy) > Math.abs(dx) || axis === 'y' && Math.abs(dx) > Math.abs(dy) * 1.4) { f = null; end && end(null); return; }
      if (el.canMove && !el.canMove(dx, dy, f.t)) { f = null; return; }
      f.on = true; el.dataset.drag = 1; try { el.setPointerCapture(e.pointerId); } catch (x) {}
    }
    f.log.push([performance.now(), e.clientX, e.clientY]); if (f.log.length > 6) f.log.shift();
    move(dx, dy);
  };
  const up = (e) => {
    if (f && e.pointerId !== f.id) return; hear(false); if (!f) return; const a = f.log[0], b = f.log.at(-1), t = (b[0] - a[0]) / 1000, late = performance.now() - b[0] > 90, was = f.on, on1 = f.t, tap = f.far < 13 && b[0] - f.t0 < 400; f = null;
    end && end(was ? (t > .004 && !late ? { vx: (b[1] - a[1]) / t, vy: (b[2] - a[2]) / t } : { vx: 0, vy: 0 }) : null);
    if (was) setTimeout(() => { delete el.dataset.drag; }, 30);
    /* a hand that trembles a little still taps. The browser gives that click to el, so the key gets its own */
    const key = was && tap && !e.tapped && e.type === 'pointerup' && on1.closest && on1.closest('button,label,[role=button]'); if (key && el.contains(key)) { e.tapped = true; if (twice1) { twice1 = false; return; } const list = $$('[data-drag]').filter((n) => n.contains(key)); list.forEach((n) => { delete n.dataset.drag; }); key.click(); list.forEach((n) => { n.dataset.drag = 1; setTimeout(() => { delete n.dataset.drag; }, 30); }); }
  };
  const hear = (y) => { const q = y ? 'addEventListener' : 'removeEventListener'; window[q]('pointermove', moved); window[q]('pointerup', up); window[q]('pointercancel', up); };
  el.addEventListener('click', (e) => { if (el.dataset.drag) { e.stopPropagation(); e.preventDefault(); } }, true);
};

document.addEventListener('dragstart', (e) => e.preventDefault());
/* every button gives way under the finger */
const presses = new WeakMap();
const press = (b, down) => {
  let p = presses.get(b);
  if (!p) { const s = new Spring(1, .3, .42), on = b.dataset.p ? b.closest(b.dataset.p) : b; p = body([s], () => { on.style.scale = s.x; }); presses.set(b, p); }
  p.s[0].feel(down ? .16 : .36, down ? 1 : .42).go(down ? +(b.dataset.s || .95) : 1); wake(p);
};
let held = null;
document.addEventListener('pointerdown', (e) => { const b = e.target.closest('button'); if (b) { held = b; press(b, true); } });
for (const n of ['pointerup', 'pointercancel']) document.addEventListener(n, () => { if (held) press(held, false); held = null; });

/* things that come in one after another */
const comes = new WeakMap();
const arrive = (list, { from = 34, gap = 42, wait = 0 } = {}) => list.forEach((el, i) => {
  if (still.matches) return;
  let c = comes.get(el); if (c) clearTimeout(c.t); else { const y = new Spring(from, .46, .62), o = new Spring(0, .3, 1); c = { y, o, b: body([y, o], () => { el.style.translate = `0 ${y.x}px`; el.style.opacity = clamp(o.x, 0, 1); }, () => { comes.delete(el); el.style.translate = el.style.opacity = el.style.willChange = ''; }) }; comes.set(el, c); el.style.willChange = 'translate,opacity'; c.b.draw(); c.d = $('.dot', el); }
  if (live.has(c.b)) return; c.t = setTimeout(() => { c.y.go(0); c.o.go(1); wake(c.b); if (c.d) bump(c.d, .3); }, wait + i * gap);
});
const bump = (el, from = .6, bounce = .42) => { const s = new Spring(from, .42, bounce).go(1); wake(body([s], () => { el.style.scale = Math.max(0, s.x); }, () => { el.style.scale = ''; })); };

