/* messages about something that did not work: they all begin as the same "!", and its line and its dot become the sign */
const hopUp = [.42, (z, q) => { q.hop.v += 5; }], no = (q, v = 9) => { q.turn.v += v; buzz('Problem'); };
/* the line widens to three heaps and a floor, the dot goes up into it */
const cloudOf = (c, m) => { const e = Math.max(0, m); c.beginPath(); const r = (x, y, w, h, q) => c.roundRect(x, y, w, h, Math.max(0, Math.min(q, w / 2, h / 2))), o = (x, y, a) => { c.moveTo(x + a, y); c.arc(x, y, a, 0, 2 * PI); }; r(lerp(-2.2, -12.4, e), lerp(-11, -.2, e), lerp(4.4, 25, e), lerp(15.4, 9.4, e), lerp(2.2, 4.6, e)); o(lerp(0, 1.9, e), lerp(-8.8, -2.3, e), lerp(2.2, 7.9, e)); o(lerp(0, -6.3, e), lerp(-3, 1.5, e), lerp(2.2, 4.9, e)); c.fill(); };
Object.assign(SIGNS, {
  /* sign-in failed: the dot opens into the ring of a key, the line gets its teeth. It goes in, will not turn, comes back and is crossed out */
  signin: living({
    last: 2.75, springs: { ring: [0, 1, .46, .56], bar: [0, 1, .44, .7], t1: [0, 1, .36, .52], t2: [0, 1, .36, .52], lean: [0, 1, .6, .62], into: [0, 0, .34, .7], twist: [0, 0, .3, .5], cut: [0, 1, .3, .74] },
    at: [hopUp, [.56, (z) => { z.ring.go(1); z.lean.go(1); }], [.62, (z) => z.bar.go(1)], [.72, (z) => z.t1.go(1)], [.8, (z) => z.t2.go(1)], [1.3, (z) => z.into.go(1)], [1.5, (z) => z.twist.go(1)], [1.78, (z, q) => { z.twist.feel(.24, .2).go(0); z.into.feel(.42, .6).go(0); z.cut.go(1, 6); no(q, 7); }]],
    draw(c, z) {
      const r = z.ring.x, b = z.bar.x, X = z.cut.x; c.save(); c.rotate(z.lean.x * PI / 4); c.translate(0, -z.into.x * 2.2); c.scale(1 - .34 * z.twist.x, 1);
      const R = lerp(2.5, 6.6, r), y = lerp(8.2, 6.6, r), hole1 = Math.max(0, 2.9 * r); c.beginPath(); c.arc(0, y, R, 0, 2 * PI); c.arc(0, y, hole1, 0, 2 * PI, true); c.fill();
      const top = lerp(-11, -13.4, b), w = lerp(4.4, 3.7, b); box2(c, 0, top, w, lerp(4.4, 2.2, b) - top, 2.2);
      for (const [k, at, long] of [[z.t1.x, -11.6, 6], [z.t2.x, -6, 4.8]]) if (k > 0) ink(c, 3.5 * Math.min(1, k * 3), [0, at, long * k, at]);
      c.restore(); if (X > .01) { const l = [-10.5, -10.5, -10.5 + 21 * X, -10.5 + 21 * X]; pale(c, .45 * X); hole(c, () => ink(c, 7.5, l)); ink(c, 3.2, l); }
    },
  }),
  /* backup failed: the line becomes a cloud, the dot an arrow that goes up into it, is pushed back and breaks to an x */
  backup: living({
    last: 2.75, springs: { cloud: [0, 1, .5, .6], dot: [0, 1, .46, .74], up: [0, 0, .34, .5], x: [0, 1, .36, .62] },
    at: [hopUp, [.56, (z) => z.cloud.go(1)], [.72, (z) => z.dot.go(1)], [1.3, (z) => z.up.go(1)], [1.56, (z) => z.up.feel(.3, .36).go(0)], [1.78, (z, q) => { z.x.go(1); no(q, 6); }]],
    draw(c, z) {
      cloudOf(c, z.cloud.x); const d = z.dot.x, x = z.x.x, y = -1.7 * z.up.x, at = [0, 8.2, 0, 8.2], h = 3.15;
      const stem = mixed(mixed(at, [.6, 6.1, .6, -2.9], d), [.6, 1.6, .6, 1.6], x), l = mixed(mixed(at, [.6, -2.9, -3, .7], d), [.6 + h, 1.6 - h, .6 - h, 1.6 + h], x), r = mixed(mixed(at, [.6, -2.9, 4.2, .7], d), [.6 - h, 1.6 - h, .6 + h, 1.6 + h], x);
      turned(c, () => { c.save(); c.translate(0, y * (1 - in01(x))); ink(c, lerp(5, 2.5, in01(d)), stem, l, r); c.restore(); });
    },
  }),
  /* the phone is full: the line widens to a phone, the dot lies in it and fills it up to the top, until it is stuffed: the last gap closes and it bulges */
  full: living({
    last: 2.75, springs: { phone: [0, 1, .48, .6], flat: [0, 1, .36, .66], level: [0, 1, .34, .7], fat: [0, .2, .36, .3], stuffed: [0, 1, .3, .7] },
    at: [hopUp, [.56, (z) => z.phone.go(1)], [.78, (z) => z.flat.go(1)], [1.06, (z) => z.level.go(.36)], [1.34, (z) => z.level.go(.7)], [1.62, (z) => z.level.go(1)], [1.74, (z, q) => { z.fat.go(.2, 19); z.stuffed.go(1); no(q, 5); }]],
    draw(c, z) {
      const m = z.phone.x, b = z.fat.x * 1.6, w = lerp(4.4, 16, m), h = lerp(15.4, 24, m), y = lerp(-11, -12, m), r = lerp(2.2, 4.4, m), x = w / 2, wall = lerp(2.2, 2.3, in01(m)), side = (x, y, h, r, b) => { c.moveTo(-x + r, y); c.lineTo(x - r, y); c.quadraticCurveTo(x, y, x, y + r); c.quadraticCurveTo(x + b * 2, y + h / 2, x, y + h - r); c.quadraticCurveTo(x, y + h, x - r, y + h); c.lineTo(-x + r, y + h); c.quadraticCurveTo(-x, y + h, -x, y + h - r); c.quadraticCurveTo(-x - b * 2, y + h / 2, -x, y + r); c.quadraticCurveTo(-x, y, -x + r, y); c.closePath(); };
      c.beginPath(); side(x, y, h, Math.max(.1, r), b); if (x > wall + .05) side(x - wall, y + wall, h - 2 * wall, Math.max(.1, Math.min(r - 1.6, x - wall)), b); c.fill('evenodd');
      const f = z.flat.x, v = z.level.x, g = 1.9 * z.stuffed.x, low = lerp(10.7, 8, f) + g, tall = lerp(lerp(5, 4, f), 16, v) + 2 * g, half = lerp(2.5, 4, f) + g; c.beginPath(); side(half, low - tall, tall, lerp(2.5, 2.2, in01(f)), b * in01(v)); c.fill();
      const n = in01(m * 2 - 1); if (n > 0) hole(c, () => box2(c, 0, -8.6, 5.4 * n, 1.9 * n, .95));
    },
  }),
  /* could not read it: the line widens to a page, the dot becomes its line of writing. That breaks, and the page with it */
  unread: living({
    last: 2.75, springs: { page: [0, 1, .48, .6], text: [0, 1, .42, .66], shake: [0, 0, .2, .3], crack: [0, 1, .34, .6], off: [0, 1, .46, .44] },
    at: [hopUp, [.56, (z) => z.page.go(1)], [.74, (z) => z.text.go(1)], [1.4, (z) => { z.shake.v += 26; }], [1.74, (z, q) => { z.crack.go(1); no(q, 4); }], [1.82, (z) => z.off.go(1)]],
    draw(c, z) {
      const m = z.page.x, k = z.crack.x, o = z.off.x, w = lerp(4.4, 18.5, m), h = lerp(15.4, 24, m), x = -w / 2, y = lerp(-11, -12, m), r = Math.max(.1, lerp(2.2, 3.4, m)), cut = Math.max(0, 6.4 * m), X = [-10.5, -6.3, -2.1, 2.1, 6.3, 10.5], far = in01(k * 2), yy = lerp(8.2, 1.2, z.text.x);
      const zig = X.map((a, i) => [lerp(lerp(0, a * .46, z.text.x), a, far), yy + (i % 2 ? -1 : 1) * (2.5 * k + z.shake.x * .9)]).flat();
      const page = () => { c.beginPath(); c.moveTo(x + r, y); c.lineTo(x + w - Math.max(cut, r), y); cut > r ? c.lineTo(x + w, y + cut) : c.quadraticCurveTo(x + w, y, x + w, y + r); c.lineTo(x + w, y + h - r); c.quadraticCurveTo(x + w, y + h, x + w - r, y + h); c.lineTo(x + r, y + h); c.quadraticCurveTo(x, y + h, x, y + h - r); c.lineTo(x, y + r); c.quadraticCurveTo(x, y, x + r, y); c.closePath(); c.fill(); };
      if (k < .5) { page(); (k > 0 ? hole : turned)(c, () => ink(c, lerp(lerp(5, 2.5, in01(z.text.x)), 1.9, far), zig)); return; }
      for (const s of [-1, 1]) { c.save(); c.translate(s * .5 * o, s * .7 * o); c.rotate(s * .07 * o); c.beginPath(); c.moveTo(-16, zig[1]); for (let i = 0; i < zig.length; i += 2) c.lineTo(zig[i], zig[i + 1]); c.lineTo(16, zig.at(-1)); c.lineTo(16, s * 30); c.lineTo(-16, s * 30); c.closePath(); c.clip(); page(); c.restore(); }
      hole(c, () => ink(c, 1.9, zig));
    },
  }),
  /* no code found: the line comes apart into the bars of a code, the dot becomes the light that runs over them and at last crosses them out */
  nocode: living({
    last: 2.9, springs: { a: [0, 1, .46, .6], b: [0, 1, .5, .6], scan: [0, 1, .4, .7], y: [8.2, 0, .62, .8], cross: [0, 1, .34, .66] },
    at: [hopUp, [.56, (z) => z.a.go(1)], [.62, (z) => z.b.go(1)], [.72, (z) => z.scan.go(1)], [.9, (z) => z.y.go(-7.6)], [1.3, (z) => z.y.go(7.4)], [1.72, (z) => z.y.feel(.4, .8).go(0)], [1.8, (z, q) => { z.cross.go(1); no(q, 7); }]],
    draw(c, z) {
      const X = in01(z.cross.x); c.globalAlpha = 1 - .5 * X;
      [[-9.4, 3.2, 'b'], [-4.6, 1.9, 'a'], [0, 3, 'a'], [4.6, 1.9, 'a'], [9.4, 3.2, 'b']].forEach(([x, w, k], i) => { const m = z[k].x, n = i === 2 ? z.a.x : m, top = lerp(-11, -9.6, n); box2(c, x * m, top, lerp(4.4, w, n), lerp(4.4, 9.6, n) - top, lerp(2.2, 1, n)); });
      c.globalAlpha = 1; const s = z.scan.x, half = lerp(.005, 13.2, s) + 1.6 * z.cross.x, a = z.cross.x * PI / 4, dx = Math.cos(a) * half, dy = Math.sin(a) * half, y = z.y.x, l = [-dx, y - dy, dx, y + dy];
      hole(c, () => ink(c, lerp(5, 7, in01(s)) , l)); ink(c, lerp(5, 3, in01(s)), l);
    },
  }),
  /* no permission: the line opens to the bow of a lock, the dot becomes its body. Someone pulls, it stays shut */
  noaccess: living({
    last: 2.75, springs: { bow: [0, 1, .46, .56], body: [0, 1, .46, .6], key: [0, 1, .36, .5], pull: [0, 0, .2, .46] },
    at: [hopUp, [.56, (z) => z.bow.go(1)], [.6, (z) => z.body.go(1)], [.86, (z) => z.key.go(1)], [1.3, (z) => z.pull.go(1)], [1.46, (z) => z.pull.go(0)], [1.64, (z) => z.pull.go(1.25)], [1.8, (z, q) => { z.pull.go(0); no(q, 9); }]],
    draw(c, z) {
      const m = z.bow.x, b = z.body.x, p = z.pull.x, half = Math.max(0, 5.5 * m), w = lerp(4.4, 3.2, m), top = lerp(-11, -12.2, m) + w / 2, low = lerp(2.2, 1, m); c.lineWidth = w;
      c.beginPath(); c.moveTo(-half, low - p * 1.9); c.lineTo(-half, top + half - p * 1.9); if (half > .05) c.arc(0, top + half - p * 1.9, half, PI, 0); else c.lineTo(0, top); c.lineTo(half, low - p * 1.9); c.stroke();
      const wide = lerp(5, 19.5, b), tall = lerp(5, 14, b), y = lerp(8.2, 4.8, b) + p * .7; box2(c, 0, y - tall / 2, wide, tall, lerp(2.5, 3.8, b)); const k = Math.max(0, z.key.x); if (k > .02) hole(c, () => { disc(c, 0, y - 1.3, 2.1 * k); ink(c, 1.9 * k, [0, y - 1, 0, y + 2.6 * k]); });
    },
  }),
  /* everything else that did not work: it hops and shakes its head */
  alert: living({
    last: 1.6, springs: {}, at: [hopUp, [.9, (z, q) => no(q, 7)]],
    draw(c) { box2(c, 0, -11, 4.4, 15.4, 2.2); disc(c, 0, 8.2, 2.5); },
  }),
});
