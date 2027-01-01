/* an achievement: one light in its own colour wakes at the icon, runs through the pop-up, draws its picture and fills everything at the big chord */
const BEAT = { wake: .5, across: 1.62, meet: 1.7, full: 1.8, rest: 2, calm: 2.95, close: 2.6, home: 3.2 }, INK = {"award-work50": [351, 624, 335, 608, 8, 8], "award-work750": [491, 624, 467, 608, 12, 8], "award-work25": [496, 624, 474, 608, 8, 8], "award-level100": [563, 624, 543, 606, 8, 8], "award-skilllBDjFxJ": [440, 624, 424, 608, 8, 8], "award-skillbar-muscle-up": [238, 624, 222, 608, 8, 8], "award-work200": [580, 624, 564, 608, 8, 8], "award-time7": [686, 624, 660, 608, 13, 8], "award-night100": [817, 624, 801, 608, 8, 8], "award-time1825": [649, 624, 628, 608, 13, 8], "award-work100": [649, 624, 633, 608, 8, 8], "award-night365": [586, 624, 570, 608, 8, 8], "award-level300": [526, 624, 510, 605, 8, 8], "award-skillfreestanding-handstand": [131, 624, 115, 608, 8, 8], "award-level750": [578, 624, 558, 605, 12, 8], "award-time30": [580, 624, 555, 608, 12, 8], "award-level50": [638, 624, 615, 606, 11, 8], "award-skillpistol-squat": [761, 624, 745, 608, 8, 8], "award-skillfull-planche": [912, 396, 896, 380, 8, 8], "award-time182": [444, 624, 424, 608, 12, 8], "award-work300": [812, 624, 786, 608, 13, 8], "award-time365": [721, 624, 698, 608, 11, 8], "award-work500": [418, 624, 402, 608, 8, 8], "award-night7": [557, 624, 541, 608, 8, 8], "award-work10": [730, 624, 706, 608, 12, 8], "award-time91": [486, 624, 466, 608, 12, 8], "award-skillfull-front-lever": [912, 474, 896, 458, 8, 8], "award-work1000": [435, 624, 411, 608, 12, 8], "award-skillchest-dip": [423, 624, 407, 608, 8, 8], "award-skillhuman-flag-hold": [677, 624, 661, 608, 8, 8], "award-skillI4hDWkc": [912, 375, 896, 359, 8, 8], "award-level500": [633, 624, 611, 603, 10, 8], "award-level1000": [593, 624, 569, 604, 12, 8], "award-night30": [632, 624, 608, 608, 12, 8], "award-skilll-sit-hold": [673, 624, 657, 608, 8, 8], "award-level200": [639, 624, 613, 603, 13, 8], "award-time1095": [629, 624, 610, 599, 9, 8], "award-time730": [536, 624, 516, 608, 12, 8]};
const soft = (t, a, b) => { const q = clamp((t - a) / (b - a), 0, 1); return q * q * (3 - 2 * q); };
const clear = (c, a) => `rgba(${rgb(c).join()},${a})`, pale = (c, g) => mix(rgb(c), [255, 255, 255], g);
/* the colour a little deeper, so that it shines on the grey of the card instead of turning dull */
const deep = (c) => { const v = rgb(c), m = Math.max(...v); return '#' + v.map((x) => Math.round(m * (x / m) ** 1.55).toString(16).padStart(2, '0')).join(''); };
/* a soft round glow as one small picture, made large */
const mist = (c, most, w, h, top) => { const e = make('<canvas aria-hidden="true"></canvas>'), g = e.getContext('2d'); e.width = 128; e.height = top ? 64 : 128; e.style.width = w + 'px'; e.style.height = h + 'px'; const s = g.createRadialGradient(64, top ? 0 : 64, 0, 64, top ? 0 : 64, 64); for (let i = 0; i <= 24; i++) { const q = i / 24; s.addColorStop(q, clear(c, +(most * (Math.exp(-4.2 * q * q) - Math.exp(-4.2)) / (1 - Math.exp(-4.2))).toFixed(4))); } g.fillStyle = s; g.fillRect(0, 0, 128, 128); return e; };
/* how far the light and the ring are, and how much of everything glows */
const ahead1 = (t) => { const q = clamp((t - BEAT.wake) / (BEAT.across - BEAT.wake), 0, 1); return q * (1.4 - .4 * q); };
const round1 = (t) => { const q = clamp((t - BEAT.wake) / (BEAT.meet - BEAT.wake), 0, 1); return q * (.8 + .2 * q); };
const swell = (t) => soft(t, 1.56, BEAT.full) * (1 - soft(t, BEAT.rest, BEAT.calm));
/* the time of the sound, as one more spring of a body */
const clockOf = (end) => { const late = ears ? clamp((ears.outputLatency || 0) - .045, 0, .25) : 0, from = performance.now() + late * 1000; return { x: 0, to: end, step() { this.x = Math.max(0, (performance.now() - from) / 1000); }, set(x) { this.x = x; }, get calm() { return this.x >= end; } }; };
const canvas = (w, h) => { const e = make('<canvas aria-hidden="true"></canvas>'), d = Math.min(3, devicePixelRatio || 1); e.width = Math.ceil(w * d); e.height = Math.ceil(h * d); e.style.width = w + 'px'; e.style.height = h + 'px'; const c = e.getContext('2d'); c.scale(d, d); return [e, c]; };
/* the ring round the icon, like the rings of the profile */
const ringInk = (c, t, col) => {
  const p = round1(t); c.lineWidth = 3.5; c.lineCap = 'round'; c.strokeStyle = 'rgba(255,255,255,.1)'; c.beginPath(); c.arc(0, 0, 22.25, 0, 2 * Math.PI); c.stroke(); if (p <= 0) return;
  c.save(); c.globalAlpha *= soft(p, 0, .05); c.strokeStyle = col; c.beginPath(); c.arc(0, 0, 22.25, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * p); c.stroke(); c.restore();
};

/* every achievement has a white drawing of its own */
setTimeout(() => ALL.forEach((a) => { new Image().src = `img/${a.pic}.webp`; }), 2500);
const PAD = 4;
const picture = (a, room) => {
  const id = a.pic, q = INK[id]; if (!q) return null; const z = Math.min(Math.min(152, room) / q[2], 104 / q[3]), at = `left:${PAD - q[4] * z}px;top:${PAD - q[5] * z}px;width:${q[0] * z}px;height:${q[1] * z}px`;
  return { w: q[2] * z, h: q[3] * z, els: [0, 1].map(() => make(`<span><img src="img/${id}.webp" alt="" decoding="sync" style="${at}"></span>`)), put: (c, e) => e.firstChild.naturalWidth && c.drawImage(e.firstChild, PAD - q[4] * z, PAD - q[5] * z, q[0] * z, q[1] * z) };
};

/* the glow of the page: it has its own time to go, whatever happens to the pop-up */
class Dawn {
  constructor(c) {
    c = deep(c); const wide = phone.clientWidth * 1.4, mk = (most, high) => { const e = mist(c, most, wide, high, true); e.className = 'dawn'; e.style.left = (phone.clientWidth - wide) / 2 + 'px'; return e; };
    this.back = mk(.34, 620); this.front = mk(.09, 520); app.prepend(this.back); app.append(this.front);
    this.clock = clockOf(3.3); this.dim = new Spring(1, .5, 1); this.b = body([this.clock, this.dim], () => this.draw(), () => { this.back.remove(); this.front.remove(); }); wake(this.b);
  }
  go() { if (this.left) return; this.left = true; this.dim.go(0); Object.defineProperty(this.clock, 'calm', { value: true }); wake(this.b); }
  draw() {
    const t = this.clock.x, o = (soft(t, .5, 1.5) * .14 * (1 - soft(t, 1.56, 1.8)) + soft(t, 1.52, 1.86) * (1 - soft(t, 2.02, 3.15))) * clamp(this.dim.x, 0, 1), z = .8 + .24 * soft(t, 1.3, 2.3);
    for (const e of [this.back, this.front]) { e.style.opacity = o; e.style.transform = `scale(${z})`; }
  }
}
const SOFT = 34, RIM = 6;
class Light {
  constructor(pop) {
    const k = pop.k, a = k.a || {}, W = pop.W; this.pop = pop; this.c = k.c; this.clock = clockOf(BEAT.home); this.grow = new Spring(1, .46, .66); this.up = new Spring(0, .5, .74); this.dim = new Spring(1, .32, 1); pop.b.s.push(this.clock, this.grow, this.up, this.dim); pop.el.classList.add('feat');
    this.tx = $('.tx', pop.el); this.under = $('.tx span', pop.el); const cut = a.time && k.t.indexOf(' with '); if (cut > 0) { $('b', this.tx).textContent = k.t.slice(0, cut); this.under.textContent = k.t.slice(cut + 1); }
    const dp = deep(k.c), hi = `rgb(${rgb(k.c).map((v) => Math.round(v + (255 - v) * .34)).join()})`; this.room = make('<em class="room"></em>'); this.tone = make(`<em class="tone" style="background:linear-gradient(180deg,${clear(k.c, .5)} 0,${clear(dp, .3)} 34%,${clear(dp, .26)} 60%,${clear(dp, .44)} 100%)"></em>`);
    this.band = make(`<em class="band" style="background:linear-gradient(90deg,${clear(k.c, 0)} 0,${clear(k.c, .05)} 20%,${clear(k.c, .2)} 42%,${clear(k.c, .46)} 56%,${hi.replace('rgb', 'rgba').replace(')', ',.72)')} 62.5%,rgba(255,255,255,.82) 64.5%,${hi.replace('rgb', 'rgba').replace(')', ',.6)')} 66%,${clear(k.c, .2)} 69%,${clear(k.c, .07)} 74%,${clear(k.c, .22)} 79%,${clear(k.c, .05)} 82%,${clear(k.c, 0)} 100%)"></em>`); this.glint = make('<em class="glint"></em>'); this.room.append(this.tone, this.band, this.glint); pop.glass.prepend(this.room);
    this.halo = make(`<em class="halo" style="box-shadow:0 0 14px ${clear(k.c, .5)},0 0 44px 2px ${clear(k.c, .34)}"></em>`); pop.glass.before(this.halo); [this.edge, this.pen] = canvas(W + 2 * RIM, 150 + 2 * RIM); this.edge.className = 'edge'; this.edge.style.left = 30 - RIM + 'px'; this.edge.style.top = -RIM + 'px'; pop.el.append(this.edge);
    const d = $('.dot', pop.el); [this.rim, this.rimPen] = canvas(64, 64); d.append(this.rim); this.d = d; this.tall = 32;
    const q = this.pic = picture(a, Math.min(152, W - 70 - this.tx.offsetWidth - 16 - 24)); if (q) {
      this.tall = clamp(q.h + 28 - 68, 32, 62); this.mid = Math.max(24, 46 - q.w / 2) + q.w / 2; this.small = Math.min(1, 50 / q.h); const box = `left:${-q.w / 2 - PAD}px;top:${-q.h / 2 - PAD}px;width:${q.w + 2 * PAD}px;height:${q.h + 2 * PAD}px`, full = q.w + 2 * PAD;
      this.art = make(`<span class="art" style="right:${this.mid}px"><span style="${box}"></span><span class="lit" style="${box};width:${full + SOFT}px"></span></span>`); [this.faint, this.lit] = this.art.children; q.els[0].style.opacity = .2; this.faint.append(q.els[0]); this.lit.append(q.els[1]); pop.glass.append(this.art);
    }
    if (still.matches) { pop.w.set(W); pop.h.set(68); pop.o.set(1); pop.y.set(0); this.clock.set(BEAT.home); this.up.set(1); this.woke = this.met = this.slow = true; }
  }
  get more() { return this.tall * Math.max(0, this.up.x); }
  get left() { return still.matches ? 2400 : (BEAT.home - this.clock.x) * 1000; }
  get size() { return this.small + (1 - this.small) * this.up.x; }
  /* where the light is, from the left end of the pop-up, and in the picture */
  front() { return 34 + (this.pop.W + 2 - 34) * ahead1(this.clock.x); }
  inPic() { return (this.front() - this.pop.W + this.mid) / this.size + this.pic.w / 2; }
  /* another one comes, or it is thrown away */
  quiet() { this.dim.go(0); this.grow.feel(.34, 1).go(1); if (this.pop.behind) this.up.feel(.34, 1).go(0); }
  /* sent into the bell while it still glows: the glow and the size go along and calm down on the way */
  away() { const P = this.pop, f = P.fly; this.at = { x: f.mid + f.x, y: f.y + (this.more + f.tall) / 2, more: this.more, high: P.h.x + this.more, side: (P.W + 60 - f.w) / 2 }; this.shine = swell(this.clock.x) * this.dim.x; this.dim.feel(.34, 1).go(0); this.grow.feel(.34, 1).go(1); this.up.feel(.34, 1).go(0); this.pop.el.style.scale = 1; P.melt.go(); }
  fold(f) { if (f.h0 === undefined) { f.h0 = f.h; f.y0 = f.y; } f.h = f.h0 + this.more; f.y = f.y0 + this.more / 2; }
  tint(from, to) { const g = this.shine * clamp(this.dim.x, 0, 1) * .44; return from.map((v, i) => v + (to[i] - v) * g); }
  draw(w, h, in2, o) {
    const t = this.clock.x, P = this.pop, W = P.W, calm = clamp(this.dim.x, 0, 1), g = swell(t) * calm, mid = this.more / 2;
    if (t >= BEAT.wake - .01 && !this.woke) { this.woke = true; if (t < BEAT.meet && !P.gone) { P.ds.feel(.5, .62); P.ds.v += 2.1; buzz('Tick'); } }
    if (t >= 1.6 && !this.met) { this.met = true; if (t < 2 && !P.gone) { this.grow.go(1.03); buzz('Set done'); } }
    if (t >= 2.06 && !this.slow) { this.slow = true; this.grow.feel(1, 1).go(1); }
    if (!P.gone && !still.matches) { const up = t >= .455 && t < BEAT.close && P.h.to < 74 ? 1 : 0; if (up !== this.up.to) { up ? this.up.feel(.5, .74) : this.up.feel(P.h.to < 74 ? .6 : .34, 1); this.up.go(up); } }
    P.el.style.scale = this.grow.x; this.d.style.translate = this.tx.style.translate = `0 ${mid}px`;
    const on = still.matches ? 1 : soft(t, .44, .51), ink = mix([158, 166, 162], rgb(this.c), on), top = [...(g > 0 ? pale(this.c, .92 * g) : ink).matchAll(/\d+/g)].map(Number); this.d.style.color = `rgb(${top})`; this.d.style.background = ink.replace('rgb', 'rgba').replace(')', `,${.18 * (1 - g)})`);
    if (this.under) this.under.style.color = mix([211, 216, 213], [255, 255, 255], g);
    const c = this.rimPen; c.clearRect(0, 0, 64, 64); c.save(); c.translate(32, 32); ringInk(c, t, pale(this.c, .92 * g)); c.restore();
    const x = this.front(), on2 = soft(t, .44, .54) * calm * o, run = on2 * (1 - soft(t, 1.66, 1.84)), peak = soft(t, 1.58, 1.76) * (1 - soft(t, 2, BEAT.calm)) * calm * o, wide = 210;
    this.tone.style.opacity = peak; this.band.style.opacity = run; this.band.style.transform = `translate3d(${30 + x - wide * .6}px,0,0) skewX(-20deg)`;
    const q = soft(t, 1.66, 2.16); this.glint.style.opacity = q > 0 && q < 1 ? calm * o * Math.sin(Math.PI * q) ** .6 : 0; this.glint.style.transform = `translate3d(${30 - 130 + (W + 200) * q}px,0,0) skewX(-20deg)`;
    this.halo.style.transform = `scale(${w / W},${h / 68})`; this.halo.style.opacity = Math.max(peak, soft(t, .44, .56) * (1 - soft(t, .66, 1.2)) * .42 * calm * o); this.shineOn(w, h, x, run, peak, q, calm * o);
    const back = P.behind ? .35 + .65 * calm : 1; this.d.style.opacity = back; this.tx.style.opacity = o * back;
    if (this.pic) {
      const u = this.inPic(), full = this.pic.w + 2 * PAD, s = Math.min(0, u + PAD + SOFT / 2 - full - SOFT); this.art.style.transform = `translate3d(${-in2}px,${34 + mid}px,0) scale(${this.size})`; this.art.style.opacity = o * back * soft(w, W * .84, W); this.faint.style.opacity = 1 - soft(t, 1.6, 1.85);
      this.lit.style.transform = `translate3d(${s}px,0,0)`; this.lit.firstChild.style.transform = `translate3d(${-s}px,0,0)`; this.lit.style.visibility = u > -SOFT ? '' : 'hidden';
    }
  }
  /* the edge of the glass: it flashes as the pop-up opens, catches the light where the light passes, and at the sparkle all of it shines */
  shineOn(w, h, x, run, peak, q, seen) {
    const c = this.pen, W = this.pop.W, t = this.clock.x, wake = soft(t, .44, .55) * (1 - soft(t, .66, 1.15)) * .8 * seen, full = Math.max(peak, wake); if (run < .003 && full < .003 && !(q > 0 && q < 1)) { if (!this.bare) { this.bare = true; c.clearRect(0, 0, W + 2 * RIM, 150 + 2 * RIM); } return; } this.bare = false; c.clearRect(0, 0, W + 2 * RIM, 150 + 2 * RIM);
    const l = RIM + (W - w) / 2, top = RIM, r = Math.min(34, h / 2), ink = rgb(this.c), col = ink.join(), bright = ink.map((v) => Math.round(v + (255 - v) * .5)).join(), my = top + h / 2, way = (k) => { c.beginPath(); c.roundRect(l + k, top + k, w - 2 * k, h - 2 * k, Math.max(4, r - k)); }, line = (s, width) => { c.strokeStyle = s; c.lineWidth = width; way(width / 2); c.stroke(); };
    /* a light that lies across the glass at the slant of the reflection, so that it meets the edge above and below at its own places */
    const across = (mid, half, list) => { const g = c.createLinearGradient(mid - half * .94, my - half * .34, mid + half * .94, my + half * .34); list.forEach(([a, k, v]) => g.addColorStop(a, `rgba(${k},${v})`)); return g; }, flare = (v) => [[0, col, 0], [.26, col, .34 * v], [.44, bright, .8 * v], [.5, '255,255,255', v], [.56, bright, .8 * v], [.74, col, .34 * v], [1, col, 0]];
    if (full > .003) {
      c.globalAlpha = full; const g = c.createLinearGradient(l, top, l + w * .96, top + h * 1.3); [[0, '255,255,255', 1], [.16, bright, .8], [.36, col, .5], [.62, col, .42], [.84, bright, .74], [1, '255,255,255', .95]].forEach(([a, k, v]) => g.addColorStop(a, `rgba(${k},${v})`)); line(g, 1.5);
      const down = c.createLinearGradient(0, top, 0, top + h); [[0, bright, 1], [.32, col, .45], [.62, col, .3], [1, col, .85]].forEach(([a, k, v]) => down.addColorStop(a, `rgba(${k},${v})`)); for (let i = 1; i <= 11; i++) { c.globalAlpha = full * .062 * (1 - i / 14); line(down, 1.5 + i * 2.6); }
    }
    if (run > .003) { const mid = RIM + x + 9; c.globalAlpha = run; line(across(mid, 120, flare(1)), 1.6); for (let i = 1; i <= 5; i++) { c.globalAlpha = run * .1 * (1 - i / 7); line(across(mid, 104, flare(1)), 1.6 + i * 2); } }
    if (q > 0 && q < 1) { const mid = (W + 200) * q - 62; c.globalAlpha = seen * Math.sin(Math.PI * q); line(across(mid, 84, flare(1)), 2.2); for (let i = 1; i <= 4; i++) { c.globalAlpha = seen * Math.sin(Math.PI * q) * .13 * (1 - i / 6); line(across(mid, 70, flare(1)), 2 + i * 2.2); } }
    c.globalAlpha = 1;
  }
  /* on the way into the bell the ring and the picture are part of the drop */
  ink(c, s, ix, iy, w) {
    const P = this.pop, at = this.at, g = .92 * this.shine * clamp(this.dim.x, 0, 1);
    if (P.veil.x > .01) { const cut = (at.more - this.more) / 2; P.el.style.translate = `${s.x - at.x}px ${s.y - at.y}px`; P.el.style.scale = this.grow.x; P.glass.style.clipPath = `inset(${cut}px ${at.side}px ${Math.max(0, 150 - at.high + cut)}px ${at.side}px round ${Math.min(34, at.high / 2 - cut)}px)`; if (this.art) this.art.style.transform = `translate3d(${-at.side}px,${34 + at.more / 2}px,0) scale(${this.size})`; }
    c.save(); c.translate(ix, iy); c.scale(s.k, s.k); c.globalAlpha = s.icon; ringInk(c, this.clock.x, pale(this.c, g)); if (g > .01 && !s.sign) { c.fillStyle = pale(this.c, g); c.scale(24 / 256, 24 / 256); c.translate(-128, -128); c.fill(new Path2D(IC[s.kind.i])); } c.restore();
    const q = this.pic; if (!q || s.text < .004) return; const z = s.k * this.size * (.82 + .18 * s.text), u = this.inPic(); c.save(); c.translate(s.x + w / 2 - this.mid * s.k, iy); c.scale(z, z); c.translate(-q.w / 2 - PAD, -q.h / 2 - PAD);
    if (u < q.w + SOFT / 2) { c.globalAlpha = s.text * .2; q.put(c, q.els[0]); c.beginPath(); c.rect(0, 0, u + PAD, q.h + 2 * PAD); c.clip(); } c.globalAlpha = s.text; q.put(c, q.els[1]); c.restore();
  }
}
