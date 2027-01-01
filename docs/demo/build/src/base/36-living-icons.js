/* icons of messages that say what happened by changing. Each is drawn by a few springs on its own small canvas and goes along into the bell.
   wifi: the line of the "!" splits into three pieces that fan out to the waves, its dot stays the dot. They search from the inside to the outside, then a stroke crosses them out */
const SIGNS = {
  wifi: {
    last: 2.9, at: [[.42, (q) => { q.hop.v += 5; }], [.56, (q) => q.p[0].go(1)], [.61, (q) => q.p[1].go(1)], [.66, (q) => q.p[2].go(1)], [1.78, (q) => { q.cut.go(1, 6); q.turn.v += 9; buzz('Problem'); }]],
    draw(c, q, col) {
      const P = Math.PI, t = q.t, cut = clamp(q.cut.x, 0, 1), one = clamp(q.p[0].x, 0, 1), wave = (i) => { if (t < 1.02 || cut > .99) return 1; const a = (t - 1.02) / .38 - i * .3, b = a - Math.floor(Math.max(0, a)); return a < 0 ? 1 - .62 * clamp((t - 1.02) / .1, 0, 1) : .38 + .62 * Math.sin(P * clamp(b * 1.15, 0, 1)) ** 1.4; };
      c.fillStyle = c.strokeStyle = col; c.lineJoin = 'round'; c.beginPath(); c.arc(0, 8.2, 2.5, 0, 2 * P); c.fill();
      if (one < .3) { c.globalAlpha = 1 - one / .3; c.beginPath(); c.roundRect(-2.2, -11, 4.4, 15.4, 2.2); c.fill(); }
      [6.6, 11.5, 16.4].forEach((r, i) => { const m = q.p[i].x, t1 = 5.1 - 1.8 * clamp(m, 0, 1), rr = Math.min(1.5, t1 / 2 - .1), half = Math.max(.05, (2.2 - rr) / r + m * (P / 4 - .02)), a = -P / 2 - half, b = -P / 2 + half; c.globalAlpha = Math.max(one < .3 ? 1 : 0, wave(i)) * (1 - .5 * cut) + (one < .3 ? 0 : 0); c.lineWidth = rr * 2; c.beginPath(); c.arc(0, 8.2, r + t1 / 2 - rr, a, b); c.arc(0, 8.2, Math.max(.1, r - t1 / 2 + rr), b, a, true); c.closePath(); c.fill(); c.stroke(); });
      if (cut > .01) { const x = -11.5 + 23 * q.cut.x, y = -11 + 22 * q.cut.x; c.globalAlpha = 1; c.lineCap = 'round'; c.globalCompositeOperation = 'destination-out'; c.lineWidth = 8; c.beginPath(); c.moveTo(-11.5, -11); c.lineTo(x, y); c.stroke(); c.globalCompositeOperation = 'source-over'; c.lineWidth = 3.3; c.beginPath(); c.moveTo(-11.5, -11); c.lineTo(x, y); c.stroke(); } c.globalAlpha = 1;
    },
  },
};
class Sign {
  constructor(pop) {
    const S = this.S = SIGNS[pop.k.sign], d = this.d = $('.dot', pop.el); this.own = true; this.pop = pop; this.n = 0; this.clock = clockOf(S.last); this.grow = new Spring(1, .4, 1); this.hop = new Spring(0, .32, .34); this.turn = new Spring(0, .26, .2); this.cut = new Spring(0, .3, .74); this.p = [0, 1, 2].map(() => new Spring(0, .46, .56)); pop.b.s.push(this.clock, this.hop, this.turn, this.cut, ...this.p);
    d.textContent = ''; [this.art, this.pen] = canvas(64, 64); d.append(this.art); if (still.matches) { this.clock.set(S.last); this.p.forEach((s) => s.set(1)); this.cut.set(1); this.n = 9; }
  }
  get t() { return this.clock.x; }
  get more() { return 0; }
  get left() { return still.matches ? 2400 : Math.max(0, (this.S.last - this.t) * 1000); }
  quiet() {} away() { this.pop.el.style.scale = 1; } fold() {} tint(c) { return c; }
  draw() { const S = this.S, c = this.pen; while (this.n < S.at.length && this.t >= S.at[this.n][0]) S.at[this.n++][1](this); c.clearRect(0, 0, 64, 64); c.save(); c.translate(32, 32 - this.hop.x * 9); c.rotate(this.turn.x * .32); S.draw(c, this, this.pop.k.c); c.restore(); }
  /* on the way into the bell */
  ink(c, s, ix, iy) { if (s.icon < .004) return; c.save(); c.translate(ix, iy); c.scale(s.k, s.k); c.globalAlpha = s.icon; c.drawImage(this.art, -32, -32, 64, 64); c.restore(); }
}
