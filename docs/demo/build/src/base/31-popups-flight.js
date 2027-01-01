/* an achievement lands on the bell as its own icon, is carried a little too far, and melts into the dot on its way back.
   Every shape is a field of distances to its edge, so one flows into the other at any point and stays sharp */
const FIELD = 192, REACH = 1.5, fields = {};
const fieldOf = (id) => {
  if (fields[id]) return fields[id]; const N = FIELD, c = make(`<canvas width="${N}" height="${N}"></canvas>`).getContext('2d', { willReadFrequently: true }), p = new Path2D(IC[id]);
  const probe = make('<canvas width="256" height="256"></canvas>').getContext('2d', { willReadFrequently: true }); probe.fill(p); const q = probe.getImageData(0, 0, 256, 256).data; let x0 = 256, x1 = 0, y0 = 256, y1 = 0; for (let i = 0; i < 65536; i++) if (q[i * 4 + 3] > 127) { const x = i & 255, y = i >> 8; x0 = Math.min(x0, x); x1 = Math.max(x1, x); y0 = Math.min(y0, y); y1 = Math.max(y1, y); }
  const half = Math.max(x1 - x0, y1 - y0) / 2, k = N / 2 / REACH / half; c.translate(N / 2, N / 2); c.scale(k, k); c.translate(-(x0 + x1 + 1) / 2, -(y0 + y1 + 1) / 2); c.fill(p); const a = c.getImageData(0, 0, N, N).data;
  const L = (f) => { const v = new Int32Array(N), z = new Float32Array(N + 1), o = new Float32Array(N); let n = 0; z[0] = -1e9; z[1] = 1e9; for (let i = 1; i < N; i++) { let s = (f[i] + i * i - f[v[n]] - v[n] * v[n]) / (2 * i - 2 * v[n]); while (s <= z[n]) { n--; s = (f[i] + i * i - f[v[n]] - v[n] * v[n]) / (2 * i - 2 * v[n]); } n++; v[n] = i; z[n] = s; z[n + 1] = 1e9; } n = 0; for (let i = 0; i < N; i++) { while (z[n + 1] < i) n++; o[i] = (i - v[n]) ** 2 + f[v[n]]; } return o; };
  const far = (m, inside) => { const g = new Float32Array(N * N), t = new Float32Array(N); for (let i = 0; i < N * N; i++) { const e = inside ? 1 - m[i] : m[i]; g[i] = e >= 1 ? 0 : e <= 0 ? 1e6 : Math.max(0, .5 - e) ** 2; } for (let x = 0; x < N; x++) { for (let y = 0; y < N; y++) t[y] = g[y * N + x]; const o = L(t); for (let y = 0; y < N; y++) g[y * N + x] = o[y]; } for (let y = 0; y < N; y++) g.set(L(g.slice(y * N, y * N + N)), y * N); return g; };
  const u = REACH * 2 / N, signed = (m) => { const o = far(m, false), n = far(m, true), d = new Float32Array(N * N); for (let i = 0; i < N * N; i++) d[i] = (Math.sqrt(o[i]) - Math.sqrt(n[i])) * u; return d; };
  const m = new Float32Array(N * N); for (let i = 0; i < N * N; i++) m[i] = a[i * 4 + 3] / 255; const d = signed(m), shut = id === 'lift' ? .4 : .2, wide = signed(d.map((v) => clamp(.5 + (shut - v) / u, 0, 1))), full = signed(wide.map((v) => clamp(.5 - (v + shut) / u, 0, 1)));
  const calm = (g, r) => { const t = new Float32Array(N * N); for (let p = 0; p < 6; p++) { const [A, B, sx, sy] = p % 2 ? [t, g, N, 1] : [g, t, 1, N]; for (let j = 0; j < N; j++) { let w = 0; for (let i = -r; i <= r; i++) w += A[clamp(i, 0, N - 1) * sx + j * sy]; for (let i = 0; i < N; i++) { B[i * sx + j * sy] = w / (2 * r + 1); w += A[Math.min(N - 1, i + r + 1) * sx + j * sy] - A[Math.max(0, i - r) * sx + j * sy]; } } } return g; };
  return fields[id] = [d, calm(full, id === 'lift' ? 15 : 11)];
};
const meltArt = make('<canvas></canvas>'), meltPen = meltArt.getContext('2d'); let meltD = new Float32Array(0), meltI = null;
/* the dot that is there: what the outline of the newcomer has passed over is gone for good */
class OldDot {
  constructor(x, y, color) { const d = this.d = Math.min(3, devicePixelRatio || 1) * 2, c = this.c = make(`<canvas width="${14 * d}" height="${14 * d}"></canvas>`).getContext('2d'); this.x = x; this.y = y; c.scale(d, d); for (const [r, f] of [[4, `rgb(${color})`]]) { c.fillStyle = f; c.beginPath(); c.arc(7, 7, r, 0, 2 * Math.PI); c.fill(); } c.globalCompositeOperation = 'destination-out'; }
  show(c, x, y, w, h, hole, ox, oy) { if (hole) { this.c.beginPath(); this.c.arc(ox - this.x + 7, oy - this.y + 7, hole, 0, 2 * Math.PI); this.c.fill(); } c.drawImage(this.c.canvas, this.x - 7, this.y - 7, 14, 14); this.c.drawImage(meltArt, x - this.x + 7, y - this.y + 7, w, h); }
}
/* the moon is a disc with a second disc in front of it, in parts of half its size: [x, y, radius]. It fills like a real one: the shadow slides away, and back in again */
const DISC = [.0191, -.0209, 1.0193], DARK = [.6475, -.6487, .8641];
const gently = (a) => { const c = clamp(a, 0, 1); return c * c * (3 - 2 * c); };
/* dumbbell and calendar are built of parts, in half their size. s 0 is the sign, 1 one closed block. The outer weights slide in under the big ones and these close on the bar; the rings of the calendar draw in and its page slides up until the window is shut */
const slab = (x, y, w, h, r) => { const a = Math.abs(x) - w + r, b = Math.abs(y) - h + r; return Math.hypot(Math.max(a, 0), Math.max(b, 0)) + Math.min(Math.max(a, b), 0) - r; };
const glue = (a, b, k) => { const h = Math.max(0, k - Math.abs(a - b)) / k; return Math.min(a, b) - h * h * k / 4; };
const PARTS = {
  lift: (x, y, s) => { const a = Math.abs(x), e = gently(s / .5), f = gently(s), c = .378 - .2 * f, w = .1875 + .14 * f, h = .625 - .05 * f, q = .125 + .2 * f, o = .783 - .4 * e; return Math.min(glue(glue(slab(x - c, y, w, h, q), slab(x + c, y, w, h, q), .01 + .5 * f), slab(a - o, y, .094, .4375 - .16 * e, .07), .01 + .1 * e), slab(x, y, .4 - .2 * f, .0625, .06), slab(a - o - .12 * (1 - e), y, .1, .0625, .06)); },
  cal: (x, y, s) => { const e = gently(s / .5), f = gently(s / .9), a = Math.abs(x) - .4615, t = .19 * (1 - f), post = slab(a, y + .77 + .02 * e, .077, .23 - .18 * e, .05); let d = slab(x, y - .077 * (1 - f), .923, .923, .154 + .4 * f); if (t > .02) d = Math.max(d, -slab(x, y + .692 - t, .77 * Math.min(1, t / .09), t, Math.min(.03, t))); return Math.min(d, post); },
};
const SHUT = { star: .9, lift: 1.1, cal: 1, moon: .6 }, TURN = { star: .5, lift: .4, cal: .4, moon: .32 };
/* x, y middle; w, h the pill; u pill to icon, v icon to dot (both 0 to 1); R half the icon; turn; old dot: dx, dy from the middle, r, stain */
const melt = (c, o) => {
  const phase = o.icon === 'moon' && o.v > 0 ? clamp(o.v, 0, 1) : 0; if (phase) o = { ...o, R: o.end / DISC[2], v: 0 };
  const dpr = Math.min(3, devicePixelRatio || 1), B = Math.ceil(Math.max(o.w / 2 * (1 - o.u) + o.R * 1.35 * o.u + 7, 14)), q = B > 50 ? 1 : B > 40 ? Math.min(1.5, dpr) : B > 30 ? Math.min(2, dpr) : dpr, n = Math.ceil(B * 2 * q), V = Math.min(B, Math.ceil(Math.max(o.h / 2 * (1 - o.u) + o.R * 1.35 * o.u + 7 + B * .12 * (1 - o.u), 14))), m2 = Math.ceil(V * 2 * q), [F, G] = fieldOf(o.icon), N = FIELD, part = PARTS[o.icon], open = part ? .65 : .4, shut = Math.max(o.v / SHUT[o.icon], 1 - gently((o.u - open) / (1 - open))), own = part ? gently(shut / .1) : 0, shut2 = part ? Math.min(1, shut) : gently(shut);
  if (meltArt.width !== n || meltArt.height !== m2) { meltArt.width = n; meltArt.height = m2; meltI = meltPen.createImageData(n, m2); } if (meltD.length < n * m2) meltD = new Float32Array(n * m2);
  const X0 = Math.round((o.x - B) * dpr) / dpr, Y0 = Math.round((o.y - V) * dpr) / dpr, ex = o.x - B - X0, ey = o.y - V - Y0, D = meltD, ca = Math.cos(-o.turn), sa = Math.sin(-o.turn), hw = o.w / 2, hh = o.h / 2, rr = Math.min(hw, hh), toF = N / 2 / REACH / o.R, cu = 1 - o.u, cv = gently((o.v - TURN[o.icon]) / (1 - TURN[o.icon])), la = Math.cos(o.way), lb = Math.sin(o.way), lo = 1 / (1 + o.long), sh = 1 + o.long;
  for (let j = 0, i = 0; j < m2; j++) { const py = (j + .5) / q - V - ey; for (let k = 0; k < n; k++, i++) {
    const px = (k + .5) / q - B - ex, e = (px * la + py * lb) * lo, t = (-px * lb + py * la) * sh, x = e * la - t * lb, y = e * lb + t * la; let d;
    const xr = x * ca - y * sa, yr = x * sa + y * ca; let fx = xr * toF + N / 2 - .5, fy = yr * toF + N / 2 - .5; const over = Math.max(0, -fx, fx - N + 1.001, -fy, fy - N + 1.001); fx = clamp(fx, 0, N - 1.001); fy = clamp(fy, 0, N - 1.001); const ix = fx | 0, iy = fy | 0, gx = fx - ix, gy = fy - iy, m = iy * N + ix;
    const at = (T) => (T[m] * (1 - gx) + T[m + 1] * gx) * (1 - gy) + (T[m + N] * (1 - gx) + T[m + N + 1] * gx) * gy; d = own ? (part(xr / o.R, yr / o.R, shut2) * own + (own < 1 ? at(F) * (1 - own) : 0)) * o.R : (shut2 < .001 ? at(F) : at(F) * (1 - shut2) + at(G) * shut2) * o.R + over / toF;
    if (cu > .001) { const ax = Math.abs(x) - hw + rr, ay = Math.abs(y) - hh + rr, dp = Math.hypot(Math.max(ax, 0), Math.max(ay, 0)) + Math.min(Math.max(ax, ay), 0) - rr; d = d * o.u + dp * cu; }
    if (phase) { const gx2 = xr / o.R + DISC[0] * phase, gy2 = yr / o.R + DISC[1] * phase, far = .745 * phase, a = Math.hypot(gx2 - DISC[0], gy2 - DISC[1]) - DISC[2], b = DARK[2] - Math.hypot(gx2 - DARK[0] - far, gy2 - DARK[1] + far), k = .07 + (1 - phase) * (.1 + .4 * phase), h = Math.max(0, k - Math.abs(a - b)) / (k || 1); d = Math.min(d + phase * 1.6 * o.R, (Math.max(a, b) + h * h * k / 4) * o.R); }
    if (cv > .001) d = d * (1 - cv) + (Math.hypot(x, y) - o.end) * cv;
    D[i] = d;
  } }
  const P = meltI.data, S0 = o.body || o.to, S1 = o.rim || o.to, sx = -o.w / 2 + o.h / 2, sl = 1 / (o.w * .9); let [r1, g1, b1] = o.to; const [rb, gb, bb] = [10, 10, 10];
  for (let j = 0, i = 0; j < m2; j++) for (let k = 0; k < n; k++, i++) {
    const d = D[i], a = i * 4; if (d > 4) { P[a + 3] = 0; continue; } const gx = (D[i + (k < n - 1 ? 1 : 0)] - D[i - (k > 0 ? 1 : 0)]) * q / 2, gy = (D[j < m2 - 1 ? i + n : i] - D[j > 0 ? i - n : i]) * q / 2, e = d / Math.max(.35, Math.hypot(gx, gy)), f = clamp(.5 - e * q, 0, 1), ring = o.ring > .01 ? clamp(.5 - (e - 2 * o.ring) * q, 0, 1) : 0, al = f + ring * (1 - f); if (al <= 0) { P[a + 3] = 0; continue; } const w = f / al; if (o.body) { const g = Math.min(1, Math.hypot((k + .5) / q - B - sx, (j + .5) / q - V) * sl); r1 = S0[0] + (S1[0] - S0[0]) * g; g1 = S0[1] + (S1[1] - S0[1]) * g; b1 = S0[2] + (S1[2] - S0[2]) * g; } P[a] = r1 * w + rb * (1 - w); P[a + 1] = g1 * w + gb * (1 - w); P[a + 2] = b1 * w + bb * (1 - w); P[a + 3] = al * 255;
  }
  meltPen.putImageData(meltI, 0, 0); c.clearRect(0, 0, 2000, 400);
  if (o.dot) o.dot.show(c, X0, Y0, n / q, m2 / q, ({ moon: .96, cal: 1.02, lift: .82 }[o.icon] || 0) * o.R, o.x, o.y); c.drawImage(meltArt, X0, Y0, n / q, m2 / q);
};
/* how big each sign has to be to look as big as the others next to the bell */
const LOOKS = { star: 1, lift: 1, cal: .78, moon: .86 };
/* each sign hangs on its own rubber band. beat: seconds of a whole swing, slack: how fast it dies out, speed: how fast it passes the dot (px a second), from: where on the way out it begins to change (0 the dot, .5 the farthest point, 1 the dot again),
   spin: how far it turns on the way out and back, always on and on, long and flat: how much it is drawn out by its speed and pressed by the pull, ball: the round shape of about the same amount of colour */
const BAND = {
  star: { beat: .46, go: .7, slack: .16, speed: 224, from: .29, spin: 1.1, long: .15, flat: .05, ball: .78 },
  lift: { beat: .52, go: .715, slack: .2, speed: 206, from: .2, spin: .5, long: .1, flat: .1, ball: .68 },
  cal: { beat: .47, go: .704, slack: .18, speed: 218, from: .29, spin: .44, long: .12, flat: .06, ball: .98 },
  moon: { beat: .48, go: .706, slack: .17, speed: 216, from: .28, spin: -.6, long: .13, flat: .05, ball: 1.0193 },
};
/* the way into the bell, one movement from the place of the sign in the pop-up to the dot. q is the part of the way that is left (1 to 0, below 0 it is past the dot), v its speed. A spring pulls the sign off and past the dot, there a short rubber band catches it and snaps it back.
   Place, size, shape and card all hang on q alone, nothing runs by a clock. om and ease: how strong and how softly it is pulled off, lean: a breath back before that */
const PULL = { om: 8.6, ease: .18, lean: .12 };
class Pull {
  constructor(k) { Object.assign(this, { k, q: 1, v: PULL.lean, t: 0, w: 0, at: 0, rate: 1, calm: false, to: 0 }); }
  feel(s) { if (s < .5) this.rate = 1.6; return this; } set() { return this; } go() { return this; }
  get x() { return 1 - this.q; }
  step(h) {
    h *= this.rate; const n = Math.ceil(h / .001), K = this.k; h /= n; for (let i = 0; i < n; i++) {
      this.t += h; let om = PULL.om, z = K.go, k = 1; if (this.home) { om = 8.4823 / K.beat; z = .62; } else if (this.out) { om = 6.2832 / K.beat; z = K.slack; } else { k = clamp(this.t / PULL.ease, 0, 1); k *= k * (3 - 2 * k); }
      this.v -= k * (om * om * this.q + 2 * z * om * this.v) * h; this.q += this.v * h;
      if (!this.out && this.q <= 0) { this.out = true; this.top = -this.v; } else if (this.out && !this.home) { this.at = Math.atan2(-this.q * om * Math.sqrt(1 - z * z), -this.v - z * om * this.q) / Math.PI; if (this.q >= 0 && this.v > 0) { this.home = true; this.back = this.v; this.at = 1; } const a = clamp((this.at - K.from) / (1 - K.from), 0, 1); this.w = Math.max(this.w, a * a * (2.1 - 1.1 * a)); } else if (this.home) { this.w = 1; if (Math.abs(this.q) < .0001 && Math.abs(this.v) < .004) this.calm = true; }
    }
  }
  /* where it is between its place in the pop-up and the dot: a straight way that hangs through a little */
  lay(sx, sy, X, Y) { const g = clamp(this.q, 0, 1); this.far = Math.hypot(X - sx, Y - sy); this.nx = (X - sx) / this.far; this.ny = (Y - sy) / this.far; this.px = X + (sx - X) * this.q; this.py = Y + (sy - Y) * this.q + 80 * (g * (1 - g)) ** 2; this.p = -this.q * this.far; this.g = -this.v * this.far; this.rush = Math.abs(this.g) / (this.top * this.far || 226); return g; }
}
/* one flight: the pop-up closes round its own sign, the sign shoots past the dot, the band catches it, and on the way back it becomes the dot, as fast as it is pulled */
class Melt {
  constructor(pop) { this.pop = pop; this.t = new Spring(-.24, .6, .6).set(-.24); this.j = new Spring(0, .3, .26); this.r = new Spring(0, .3, .3); this.looks = LOOKS[pop.k.i] || .9; this.k = BAND[pop.k.i] || BAND.star; }
  /* off: from now on the pull is what moves the pop-up */
  go() { const P = this.pop, s = P.b.s; s.splice(s.indexOf(P.q), 1, P.q = this.pull = new Pull(this.k)); s.push(this.t, this.j, this.r); }
  draw(c, s, f) {
    const X = f.mid + f.X, Y = f.Y, k = this.k, B = this.pull, g = B.lay(f.mid + f.x - f.w / 2 + 34, f.y, X, Y), fold = gently((1 - g) / .94), mid = gently((230 - (s.w = f.w + (24 - f.w) * fold)) / 150); s.h = f.h + (24 - f.h) * fold + s.tall;
    /* the sign leads, the card folds up round it */
    s.x = B.px + (s.w / 2 - 34 * s.k) * (1 - mid); s.y = B.py + s.tall / 2 * (1 - mid); this.pop.cast(s.x - s.w / 2, s.y - s.h / 2, s.w, s.h); if (this.t.to && B.t > .3) this.t.go(0);
    const u = gently((108 - s.w) / 74), R = s.h / 2 * (1.06 + (this.looks - 1.06) * u); if (f.had && f.near && !this.dot) this.dot = new OldDot(X, Y, f.old); if (this.dot) { this.dot.x = f.tx ? f.mid + f.X0 : X; this.dot.y = f.tx ? f.Y0 : Y; }
    /* the card stays dark while it is big and takes the colour only as it becomes the sign: never a big bright field, that would be a flash */
    const near = gently((132 - s.w) / 84), edge = gently((112 - s.w) / 76); s.body = mix(s.card, f.to, near); s.rim = mix(s.card, f.to, edge); s.even = false; s.icon *= 1 - gently((318 - s.w) / 96);
    if (s.w >= 108) { s.sign = true; blob(c, s, X, Y); this.sign(c, s, s.x, s.y, 0); return; }
    const px = s.x, py = s.y, rush = B.rush, w = B.w, pull = B.out && !B.home ? clamp(-B.q / (B.top * k.beat / 6.2832), 0, 1) : 0;
    if (B.out && !this.hit) { this.hit = true; pushTo = [B.nx, B.ny]; push.v += B.g * .032; swing.v -= B.g * .09; wake(bellBody); }
    if (B.home && !this.ripe) { this.ripe = true; this.j.x = k.long * B.back / B.top * .65; const b = B.back * B.far; this.j.v = -b * .012; this.r.v = -b * .036; push.v -= b * .02; wake(bellBody); }
    if (sheet && B.home && !this.left && Math.abs(B.p) < .3 && Math.abs(B.g) < 12) { this.left = true; dotS.set(1); bellBody.draw(); this.pop.end.go(0); }
    const ball = R * k.ball, turn = this.t.x * u + k.spin * B.at ** 1.4, long = (B.home ? 0 : k.long * (rush > 1 ? 1.3 - .3 / rush : rush) * u * (1 - w * .35) - k.flat * pull * (1 - Math.min(1, rush))) + this.j.x;
    melt(c, { icon: this.pop.k.i, to: f.to, x: px, y: py, w: s.w, h: s.h, u, v: w, R: R + (4.6 - R) * w, end: Math.max(2, (ball + (4 - ball) * w) * (1 + this.r.x)), turn, long, way: Math.atan2(B.ny, B.nx), ring: 0, dot: w > .02 ? null : this.dot, body: edge < 1 ? s.body.match(/\d+/g).map(Number) : null, rim: edge < 1 ? s.rim.match(/\d+/g).map(Number) : null });
    this.sign(c, s, px, py, u);
  }
  /* the sign of the pop-up stays to be seen: it turns light while the card takes its colour, and grows until the card is as big as it is */
  sign(c, s, px, py, u) {
    const a = 1 - gently((u - .5) / .5); if (a < .004) return; const mid = gently((230 - s.w) / 150), ix = (-s.w / 2 + 34 * s.k) * (1 - mid), iy = -s.tall / 2 * (1 - mid), k = (24 * s.k * (1 - u) + s.h * .8 * this.looks * u) / 256 * (1 + .25 * mid * (1 - u));
    c.save(); c.translate(px + ix, py + iy); c.rotate(this.t.x * u); c.globalAlpha = a; c.fillStyle = s.kind.c; c.scale(k, k); c.translate(-128, -128); const sign = new Path2D(IC[s.kind.i]); c.fill(sign); c.restore();
  }
}
/* made ready while nothing moves, so that the first landing is as smooth as the tenth */
const meltReady = () => { const c = make('<canvas width="8" height="8"></canvas>').getContext('2d'); ['star', 'lift', 'cal', 'moon'].forEach((icon, i) => after(() => { fieldOf(icon); for (const u of [.02, .1, .3, .5, .7, .9, .95, 1, 1, 1]) melt(c, { icon, to: [255, 176, 77], x: 20.5, y: 20.5, w: 24 + 90.5 * (1 - u), h: 24 + 30.5 * (1 - u), u, v: u < 1 ? 0 : .5, R: 14.5, end: 4.5, turn: .1, long: .02, way: .1, ring: u, dot: u < 1 ? new OldDot(20.5, 20.5, [255, 123, 123]) : null, body: u < 1 ? [54, 61, 58] : null, rim: u < 1 ? [90, 80, 60] : null }); }, 900 + i * 140)); };
after(meltReady, 0);
