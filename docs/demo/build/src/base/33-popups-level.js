/* a new level: no pop-up. The dot of the bell opens into a ring of as many parts as the level had workouts, with the number in it, where the bell is. It runs full without a sound, and the moment it closes the chord strikes and the number rolls over. Then it opens into the parts of the new level and the green runs out of them: this level is still to be done. At last a rubber band snaps it back, and it is the green dot.
   o is the way from the dot (0) to the ring (1): place, size, hole and bell hang on it alone */
const CLIMB = { out: .03, go: .17, hit: .52, cut: 1.24, empty: 1.32, grey: 1.68, shut: 2.02, end: 3.2, big: 17 };
class Climb {
  constructor(n, was) {
    this.n = n; this.to = rgb(n.c); this.old = was ? was.ink : dotS.x > .5 ? rgb(dotColor) : null; this.num = [big(n.lv - 1), big(n.lv)]; this.size = Math.min(14.5, 33 / this.num[1].length); owner = this; dotS.set(0); bellBody.draw(); sky.style.opacity = 1; this.parts = 0;
    this.clock = clockOf(CLIMB.end); this.s = new Spring(this.old ? 1 : 0, .24, .7); this.o = new Spring(was ? was.o.x : 0, .4, .6); this.c = new Spring(0, .22, 1); this.join = new Spring(1, .22, .9); this.roll = new Spring(0, .38, .62); this.beat = new Spring(1, .34, .36); this.tone = new Spring(0, .3, 1); this.j = new Spring(0, .3, .26); this.r = new Spring(0, .3, .3); this.o.e = .0006;
    this.b = body([this.clock, this.s, this.o, this.c, this.join, this.roll, this.beat, this.tone, this.j, this.r], () => this.draw(), () => this.kill()); this.s.go(1); wake(this.b); this.bell = setTimeout(() => { if (!this.gone && !this.quick) sound('level_up'); }, CLIMB.hit * 1000);
  }
  /* how full the ring is: it gathers speed and is full exactly at the chord */
  get full() { return clamp((this.clock.x - CLIMB.go) / (CLIMB.hit - CLIMB.go), 0, 1) ** 1.3; }
  get rest() { return 1 - soft(this.clock.x, CLIMB.empty, CLIMB.grey); }
  /* the light: one glint runs once round the line of the ring, like on the glass of an achievement, and the line stays bright for a moment */
  get light() { const t = this.clock.x; return this.quick ? 0 : soft(t, CLIMB.hit - .03, CLIMB.hit + .06) * (1 - soft(t, CLIMB.hit + .3, CLIMB.cut + .05)); }
  get glint() { return this.quick ? 0 : clamp((this.clock.x - CLIMB.hit) / .56, 0, 1); }
  draw() {
    if (this.gone) return; if (sheet && this.o.x <= 0 || bell.closest('.page').hidden || !$('#lock').hidden) { this.kill(); return; } if (sheet && !this.quick) { this.quick = this.met = this.cut = this.shut = this.up = true; this.o.feel(.3, .7).go(0); this.join.go(1); this.tone.go(1); }
    const T = this.clock.x, at = (t, k, f) => { if (T >= t && !this[k]) { this[k] = true; f(); } }, N = Math.max(1, need(T < CLIMB.cut ? this.n.lv - 1 : this.n.lv)), parts = Math.min(N - 1, Math.floor(this.full * N));
    at(CLIMB.out, 'up', () => { this.o.go(1, 3); this.c.go(1); this.join.go(0); push.v += 20; pushTo = [-.5, .6]; wake(bellBody); buzz('Tap'); });
    if (parts > this.parts && !this.quick) { this.parts = parts; this.beat.v += .6; buzz('Tick'); }
    at(CLIMB.hit, 'met', () => { this.roll.go(1); this.join.feel(.16, 1).go(1); this.beat.v += 3.4; buzz('Finish'); }); at(CLIMB.cut, 'cut', () => { this.join.feel(.24, .8).go(0); buzz('Tick'); });
    at(CLIMB.shut, 'shut', () => { this.o.feel(.38, .46).go(0); this.join.feel(.3, 1).go(1); this.tone.go(1); });
    const a = phone.getBoundingClientRect(), d = bell.getBoundingClientRect(), h = dotEl.offsetWidth / 2, X = d.left - a.left + dotEl.offsetLeft + h, Y = d.top - a.top + dotEl.offsetTop + h, o = this.o.x, v = Math.max(0, o), P = Math.PI, c = pen;
    if (this.shut && o <= 0 && !this.ripe) { this.ripe = true; this.j.x = clamp(-this.o.v * .014, 0, .16); this.j.v = this.o.v * .12; this.r.v = this.o.v * .45; push.v += this.o.v * 3; pushTo = [.7, -.7]; swing.v -= 110; wake(bellBody); buzz('Landing'); }
    /* in the middle between its neighbours, so that the gaps on both sides are the same */
    const l = bell.previousElementSibling, n1 = bell.nextElementSibling, side = l && l.classList.contains('pill') && n1 ? (l.getBoundingClientRect().right + $('svg', n1).getBoundingClientRect().left + 1.5) / 2 - a.left : d.left - a.left + d.width / 2;
    const x = X + (side - X) * o, y = Y + (d.top - a.top + d.height / 2 - Y) * o, s = Math.max(0, this.s.x), out = Math.max(2, (4 + (CLIMB.big - 4) * v) * (1 + this.r.x)) * s, line = Math.min(out, (4 - .9 * clamp(v, 0, 1)) * s), hole = this.ripe ? 0 : out - line, seen = clamp(v * 2.5, 0, 1), k = clamp(this.c.x, 0, 1), on = clamp(this.tone.x, 0, 1), grey = [78, 84, 82];
    bellArt.style.opacity = 1 - seen; bellArt.style.scale = 1 - .45 * clamp(v, 0, 1); c.clearRect(0, 0, 2000, 400); if (s < .05) return;
    const base = this.ink = (this.old || this.to).map((q, i) => { const g = q + (grey[i] - q) * k; return g + (this.to[i] - g) * on; }), L = this.light, paint = `rgb(${base})`, green = pale(this.n.c, .34 * L);
    c.save(); c.translate(x, y); const e = clamp(Math.abs(this.o.v) * .012, 0, .12) * (this.ripe ? 0 : 1) + this.j.x, way = -P / 4; c.rotate(way); c.scale(1 + e, 1 / (1 + e)); c.rotate(-way); c.scale(this.beat.x, this.beat.x);
    /* near the dot it cuts the same gap into the bell as the dot itself. Gone before it is a ring */
    const near1 = 1 - clamp((v - .12) / .3, 0, 1); if (near1 > .01) { c.globalAlpha = near1; c.fillStyle = '#0A0A0A'; c.beginPath(); c.arc(0, 0, out + 2, 0, 2 * P); c.fill(); c.globalAlpha = 1; }
    if (hole < .3) { c.fillStyle = paint; c.beginPath(); c.arc(0, 0, out, 0, 2 * P); c.fill(); }
    else {
      const m = out - line / 2, g = .15 * (1 - clamp(this.join.x, 0, 1)) * clamp((hole - 3) / 8, 0, 1), f = this.full * N, left = this.rest, part = 2 * P / N, whole = part - 2 * g, arc = (i, a0, b0, q) => { c.strokeStyle = q; const z = -P / 2 + i * part + g; c.beginPath(); c.arc(0, 0, m, z + whole * a0, z + whole * b0); c.stroke(); }, round1 = (q) => { c.strokeStyle = q; c.beginPath(); c.arc(0, 0, m, 0, 2 * P); c.stroke(); }; c.lineWidth = line; c.lineCap = 'round';
      if (this.quick || f <= 0 || left < .01) { if (g < .004) round1(paint); else for (let i = 0; i < N; i++) arc(i, 0, 1, paint); }
      else if (f >= N && left > .999 && g < .004) round1(green);
      else { for (let i = 0; i < N; i++) arc(i, 0, 1, paint); c.save(); if (left < .999) c.globalAlpha = clamp(left * 7, 0, 1); for (let i = 0; i < N; i++) { const q = clamp(f - i, 0, 1); if (q > .01) left < .999 ? arc(i, 1 - left, 1, green) : arc(i, 0, q, green); } c.restore(); }
      const z = this.glint; if (z > 0 && z < 1) {
        const A = Math.sin(P * z) ** .5, w = rgb(this.n.c), g1 = c.createConicGradient(-P / 2 + 2 * P * (z * 1.16 - .16), 0, 0); for (const [q, r1, al] of [[0, w, 0], [.07, w, .5], [.13, [200, 255, 224], .9], [.16, [255, 255, 255], 1], [.19, [200, 255, 224], .9], [.25, w, .4], [.32, w, 0], [1, w, 0]]) g1.addColorStop(q, `rgba(${r1.join()},${al})`); c.strokeStyle = g1; c.globalAlpha = A; c.beginPath(); c.arc(0, 0, m, 0, 2 * P); c.stroke(); for (let i = 1; i <= 5; i++) { c.globalAlpha = A * .13 * (1 - i / 7); c.lineWidth = line + i * 2.2; c.beginPath(); c.arc(0, 0, m, 0, 2 * P); c.stroke(); } c.globalAlpha = 1; c.lineWidth = line;
      }
      this.count(c, clamp((v - .4) / .4, 0, 1), out / CLIMB.big);
    }
    c.restore();
  }
  /* the old number leaves at the top, the new one comes from below */
  count(c, see, z) {
    if (see < .01) return; const r = this.roll.x, H = 17; c.save(); c.scale(z, z); c.beginPath(); c.arc(0, 0, 13.5, 0, 2 * Math.PI); c.clip(); c.font = `900 ${this.size}px Nunito, system-ui, sans-serif`; c.textAlign = 'center'; c.textBaseline = 'alphabetic'; c.fillStyle = '#fff'; const m = c.measureText('0'), y = (m.actualBoundingBoxAscent - m.actualBoundingBoxDescent) / 2;
    [[0, 1 - r], [1, r]].forEach(([i, v]) => { if (v < .01) return; c.globalAlpha = see * clamp(v, 0, 1); c.fillText(this.num[i], 0, y + (i - r) * H); }); c.restore();
  }
  kill() { if (this.gone) return; this.gone = true; clearTimeout(this.bell); bellArt.style.opacity = bellArt.style.scale = ''; if (owner === this) { owner = null; pen.clearRect(0, 0, 2000, 400); arrived('level'); paintDot(this.n.c); dotS.set(news.some((n) => n.fresh && !n.air) ? 1 : 0); bellBody.draw(); showDot(); } live.delete(this.b); }
}
/* waits for a message that is there, and is only the dot where nobody would see it */
const climb = (n) => {
  news = news.filter((x) => x.k !== 'level'); news.unshift({ k: 'level', fresh: true, day: 'Today', air: true }); const plain = () => { arrived('level'); showDot(true); }, hid = () => sheet || bell.closest('.page').hidden || !$('#lock').hidden; if (sheet && sheet.busy) { sheet.missed = true; plain(); return; } if (still.matches || hid()) { plain(); if (!hid()) sound('level_up'); return; }
  const go = (i) => { if (K.level.lv !== n.lv) return; if (hid()) { plain(); return; } if (owner && !(owner instanceof Climb) || pops.some((p) => !p.gone)) { if (i < 60) setTimeout(() => go(i + 1), 200); else plain(); return; } const was = owner && owner.ink ? owner : null; if (owner) owner.kill(); new Climb(n, was); }; go(0);
};
