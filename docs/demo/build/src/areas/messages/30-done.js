/* messages about something that worked: they come as their own sign and move only a little */
const TICK = [-5.3, .5, -1.7, 4.1, 5.5, -3.7];
const calOf = (c) => { box2(c, 0, -9.8, 22, 21.4, 4.4); hole(c, () => { box2(c, -5, -14, 5.6, 7.6, 2.8); box2(c, 5, -14, 5.6, 7.6, 2.8); c.fillRect(-12, -4.5, 24, 1.9); }); box2(c, -5, -12.4, 2.8, 5, 1.4); box2(c, 5, -12.4, 2.8, 5, 1.4); };
Object.assign(SIGNS, {
  /* the tick draws itself and gives the disc a push */
  saved: living({
    last: 1.35, springs: { tick: [0, 1, .5, .86], big: [1, 1, .36, .36] }, at: [[.26, (z) => z.tick.go(1)], [.46, (z) => { z.big.v += 1.9; }]],
    draw(c, z) { c.scale(z.big.x, z.big.x); disc(c, 0, 0, 11.8); if (z.tick.x > .01) hole(c, () => ink(c, 3, part(TICK, z.tick.x))); },
  }),
  /* the same in the cloud of the backup: its other end is the x of Backup failed */
  cloud: living({
    last: 1.35, springs: { tick: [0, 1, .5, .86], big: [1, 1, .36, .36] }, at: [[.26, (z) => z.tick.go(1)], [.46, (z) => { z.big.v += 1.7; }]],
    draw(c, z) { c.scale(z.big.x, z.big.x); cloudOf(c, 1); if (z.tick.x > .01) hole(c, () => ink(c, 2.5, part([-3.2, 1.6, -.6, 4.2, 4.6, -1.4], z.tick.x))); },
  }),
  /* the day hops over to another one. Where it stood stays a small dot */
  moved: living({
    last: 1.6, springs: { x: [0, 1, .5, .7], push: [0, 0, .34, .34] }, at: [[.44, (z) => z.x.go(1)], [.66, (z, q) => { q.turn.v += 1.6; }]],
    draw(c, z) { calOf(c); const m = z.x.x, u = in01(m), up = 11 * u * (1 - u); hole(c, () => { disc(c, -5.4, 4.5, 1.5); box2(c, lerp(-5.2, 4.7, m), .9 - up, 7.2, 7.2, 2.2); }); },
  }),
  /* the lid of the bin falls shut */
  removed: living({
    last: 1.5, springs: { lid: [1, 0, .34, .34], sit: [0, 0, .3, .36] }, at: [[.44, (z) => z.lid.go(0, -2)], [.53, (z) => { z.sit.v += 9; }]],
    draw(c, z) {
      const s = z.sit.x; c.translate(0, 12); c.scale(1 + s * .09, 1 - s * .12); c.translate(0, -12);
      c.beginPath(); c.moveTo(-8.4, -4.6); c.lineTo(8.4, -4.6); c.lineTo(7.5, 9.2); c.quadraticCurveTo(7.3, 12, 4.5, 12); c.lineTo(-4.5, 12); c.quadraticCurveTo(-7.3, 12, -7.5, 9.2); c.closePath(); c.fill(); hole(c, () => ink(c, 2, [-2.9, -.4, -2.6, 7.4], [2.9, -.4, 2.6, 7.4]));
      about(c, -10, -7.6, -.5 * Math.abs(z.lid.x), () => { box2(c, 0, -9.1, 22, 3, 1.5); ink(c, 2.4, [-3.6, -8.4, -3.6, -10.8, 3.6, -10.8, 3.6, -8.4]); });
    },
  }),
  /* a second page comes out from under the first */
  copied: living({
    last: 1.5, springs: { out: [0, 1, .46, .52] }, at: [[.44, (z) => z.out.go(1)]],
    draw(c, z) { const m = z.out.x, d = 3.4 * m, s = 15.4; slabOf(c, d - s / 2, -d - s / 2, s, s, 3.6); c.fill(); hole(c, () => box2(c, -d, d - s / 2 - 1.9, s + 3.8, s + 3.8, 5.2)); box2(c, -d, d - s / 2, s, s, 3.6); },
  }),
  /* something falls onto the line, bends it and becomes the other half of the plus */
  added: living({
    last: 1.5, springs: { y: [-10, 0, .34, .5], long: [0, 1, .36, .56], bend: [0, 0, .26, .26] }, at: [[.44, (z) => z.y.go(0)], [.54, (z) => { z.bend.v += 62; }], [.6, (z) => z.long.go(1)]],
    draw(c, z) { const b = z.bend.x, l = Math.max(0, 9.2 * z.long.x); c.lineWidth = 4.3; c.beginPath(); c.moveTo(-9.2, -b * .25); c.quadraticCurveTo(0, b * 1.6, 9.2, -b * .25); c.stroke(); ink(c, lerp(5.6, 4.3, in01(z.long.x)), [0, z.y.x - l, 0, z.y.x + l]); },
  }),
  /* three days of the week open, one after the other */
  times: living({
    last: 1.7, springs: { a: [0, 1, .36, .42], b: [0, 1, .36, .42], d: [0, 1, .36, .42] }, at: [[.44, (z) => z.a.go(1)], [.58, (z) => z.b.go(1)], [.72, (z) => z.d.go(1)]],
    draw(c, z) { calOf(c); hole(c, () => [z.a.x, z.b.x, z.d.x].forEach((m, i) => disc(c, -6 + 6 * i, 4.4, lerp(.9, 2.35, m)))); },
  }),
  /* the last hours of the ring close, then the tick */
  fast: living({
    last: 1.8, springs: { ring: [.74, 1, .56, .9], tick: [0, 1, .46, .86], big: [1, 1, .34, .36] }, at: [[.42, (z) => z.ring.go(1)], [.72, (z) => { z.big.v += 1.6; }], [.78, (z) => z.tick.go(1)]],
    draw(c, z) { c.scale(z.big.x, z.big.x); c.lineWidth = 3.3; c.globalAlpha = .3; c.beginPath(); c.arc(0, 0, 10.3, 0, 2 * PI); c.stroke(); c.globalAlpha = 1; c.beginPath(); c.arc(0, 0, 10.3, -PI / 2, -PI / 2 + 2 * PI * in01(z.ring.x)); c.stroke(); if (z.tick.x > .01) ink(c, 2.9, part([-4.3, .4, -1.4, 3.3, 4.4, -3], z.tick.x)); },
  }),
  /* it fills up to the top, sways, and the lid comes down on it */
  shaker: living({
    last: 1.8, springs: { level: [.4, 1, .5, .7], sway: [0, 0, .42, .2], lid: [1, 0, .32, .46], sit: [0, 0, .3, .36] }, at: [[.4, (z) => { z.level.go(1); z.sway.v += 9; }], [.8, (z) => z.lid.go(0)], [.92, (z) => { z.sit.v += 7; z.sway.v -= 4; }]],
    draw(c, z) {
      const s = z.sit.x, cup = (i) => { c.beginPath(); c.moveTo(-7.3 + i, -4.6 + i); c.lineTo(7.3 - i, -4.6 + i); c.lineTo(6.2 - i, 9.8 - i); c.quadraticCurveTo(6 - i, 12.6 - i, 3.4 - i, 12.6 - i); c.lineTo(-3.4 + i, 12.6 - i); c.quadraticCurveTo(-6 + i, 12.6 - i, -6.2 + i, 9.8 - i); c.closePath(); };
      c.translate(0, 12); c.scale(1 + s * .08, 1 - s * .1); c.translate(0, -12); cup(0); c.fill(); hole(c, () => { cup(1.9); c.fill(); });
      const y = lerp(11, -2, z.level.x), w = z.sway.x * 2.6; c.save(); cup(1.8); c.clip(); c.beginPath(); c.moveTo(-10, y - w); c.quadraticCurveTo(0, y + w * .6, 10, y + w); c.lineTo(10, 14); c.lineTo(-10, 14); c.fill(); hole(c, () => ink(c, 1.5, [2.6, 1.2, 9, 1.2], [2.6, 4.6, 9, 4.6], [2.6, 8, 9, 8])); c.restore();
      about(c, 8, -6, .2 * z.lid.x, () => { c.translate(0, -3.4 * z.lid.x); c.beginPath(); c.roundRect(-8.5, -9.6, 17, 3.9, [3, 3, 1.1, 1.1]); c.fill(); c.beginPath(); c.roundRect(1.6, -13.2, 5, 5, [1.5, 1.5, 0, 0]); c.fill(); });
    },
  }),
  /* a food, its picture and its name, hops from the upper meal into the lower one, and that gives way */
  over: living({
    last: 1.6, springs: { x: [0, 1, .5, .68], wide: [1, 1, .34, .34] }, at: [[.44, (z) => z.x.go(1)], [.68, (z) => { z.wide.v += 1.5; }]],
    draw(c, z) {
      const m = z.x.x, u = in01(m), w = z.wide.x; c.globalAlpha = lerp(1, .45, u); box2(c, 0, -10.3, 21, 8.6, 3.4); c.globalAlpha = 1; box2(c, 0, 6 - 4.3 * w, 21 * w, 8.6 * w, 3.4);
      const y = lerp(-6, 6, m) - 8 * u * (1 - u); turned(c, () => { box2(c, -5.3, y - 2.5, 5, 5, 1.5); box2(c, 2.9, y - 1, 7.4, 2, 1); });
    },
  }),
  /* it sinks into the box, and the lid closes */
  archived: living({
    last: 1.6, springs: { in: [0, 1, .36, .8], lid: [1, 0, .36, .4], sit: [0, 0, .3, .36] }, at: [[.34, (z) => z.in.go(1)], [.56, (z) => z.lid.go(0, -2)], [.68, (z) => { z.sit.v += 8; }]],
    draw(c, z) {
      const s = z.sit.x; c.translate(0, 11); c.scale(1 + s * .08, 1 - s * .11); c.translate(0, -11); box2(c, 0, lerp(-11.5, 0, z.in.x), 9, 7, 2); hole(c, () => c.fillRect(-9.4, -4.6, 18.8, 1.9 * in01(z.in.x * 2)));
      c.beginPath(); c.roundRect(-9.4, -2.9, 18.8, 14, [1, 1, 3.6, 3.6]); c.fill(); hole(c, () => ink(c, 2.1, [-2.8, 1.6, 2.8, 1.6])); about(c, -10.6, -7, -.62 * Math.abs(z.lid.x), () => box2(c, 0, -10.2, 22.6, 5.5, 1.9));
    },
  }),
  /* the arrow comes down into the cloud, and its tip becomes the tick */
  into: living({
    last: 1.6, springs: { y: [-17, 0, .44, .62], ok: [0, 1, .36, .7], big: [1, 1, .34, .36] }, at: [[.26, (z) => z.y.go(0)], [.62, (z) => z.ok.go(1)], [.72, (z) => { z.big.v += 1.7; }]],
    draw(c, z) {
      const m = z.ok.x, y = z.y.x * (1 - in01(m)), d = ([a, b]) => [a, b + y], tip = d(mixed([.6, 5], [-.6, 4.2], m)); c.scale(z.big.x, z.big.x); cloudOf(c, 1);
      turned(c, () => ink(c, 2.5, [...tip, ...d(mixed([.6, -3.4], [-.6, 4.2], m))], [...tip, ...d(mixed([-3, 1.4], [-3.2, 1.6], m))], [...tip, ...d(mixed([4.2, 1.4], [4.6, -1.4], m))]));
    },
  }),
  /* three bars change places, the longest first */
  order: living({
    last: 1.6, springs: { a: [7.6, -7.6, .5, .6], b: [0, 7.6, .46, .6], d: [-7.6, 0, .46, .6] }, at: [[.36, (z) => z.b.go(7.6)], [.44, (z) => z.d.go(0)], [.52, (z) => z.a.go(-7.6)]],
    draw(c, z) { [[z.b.x, 9], [z.d.x, 15.5], [z.a.x, 22]].forEach(([y, w]) => { hole(c, () => { slabOf(c, -12.8, y - 4.2, w + 3.6, 8.4, 4.2); c.fill(); }); slabOf(c, -11, y - 2.4, w, 4.8, 2.4); c.fill(); }); },
  }),
  /* the last of three sets shrinks away, the others settle */
  less: living({
    last: 1.5, springs: { m: [0, 1, .42, .56], sit: [0, 0, .3, .32] }, at: [[.38, (z) => z.m.go(1)], [.5, (z) => { z.sit.v += 26; }]],
    draw(c, z) { const m = z.m.x, d = z.sit.x; [-10.6, -2.6].forEach((y, i) => box2(c, 0, y + d * (.5 + .5 * i), 22, 5.2, 2.6)); c.globalAlpha = lerp(1, .45, in01(m)); box2(c, 0, 5.4 + d, lerp(22, 7, m), 5.2, 2.6); c.globalAlpha = 1; },
  }),
  /* two rings slide into one another and hold */
  pair: living({
    last: 1.6, springs: { x: [9.8, 4.1, .46, .42] }, at: [[.38, (z) => z.x.go(4.1, -40)], [.5, (z, q) => { q.turn.v += 1.8; }]],
    draw(c, z) {
      const x = z.x.x, ring = (x, w) => { c.lineWidth = w; c.beginPath(); c.arc(x, 0, 6.3, 0, 2 * PI); c.stroke(); };
      for (const s of [-1, 1]) { c.save(); c.beginPath(); c.rect(-32, s < 0 ? -32 : 0, 64, 32); c.clip(); ring(s * x, 3); hole(c, () => ring(-s * x, 4.9)); ring(-s * x, 3); c.restore(); }
    },
  }),
  /* the star empties */
  unpinned: living({
    last: 1.5, springs: { out: [0, 1, .42, .6], big: [1, 1, .36, .34] }, at: [[.34, (z) => { z.big.v -= 2.4; }], [.42, (z) => z.out.go(1)]],
    draw(c, z) { const star = (r) => { c.beginPath(); for (let i = 0; i < 10; i++) { const a = -PI / 2 + i * PI / 5, q = i % 2 ? r * .52 : r; c.lineTo(Math.cos(a) * q, Math.sin(a) * q); } c.closePath(); c.fill(); c.lineWidth = r * .36; c.stroke(); }; c.translate(0, .8); c.scale(z.big.x, z.big.x); star(10.4); if (z.out.x > .01) hole(c, () => star(7.1 * z.out.x)); },
  }),
  /* the hands go on to a later hour */
  later: living({
    last: 1.7, springs: { h: [0, 1, .62, .62], big: [1, 1, .36, .36] }, at: [[.34, (z) => z.h.go(1)], [.74, (z) => { z.big.v += 1.2; }]],
    draw(c, z) { const h = z.h.x, hand = (a, l) => [0, 0, Math.sin(a) * l, -Math.cos(a) * l]; c.scale(z.big.x, z.big.x); disc(c, 0, 0, 11.8); hole(c, () => ink(c, 2.5, hand(2 * PI * h, 7.3), hand(PI / 3 + PI / 3 * h, 4.9))); },
  }),
  /* it jumps up out of its tray */
  shared: living({
    last: 1.5, springs: { up: [1, 0, .42, .42] }, at: [[.36, (z) => z.up.go(0, -6)]],
    draw(c, z) { const y = 4.6 * z.up.x; ink(c, 3, [-9.6, 1, -9.6, 9.8, 9.6, 9.8, 9.6, 1]); ink(c, 3, [0, 4.2 + y, 0, -10.4 + y], [-5, -5.6 + y, 0, -10.6 + y, 5, -5.6 + y]); },
  }),
  /* the heart of Health beats twice */
  beat: living({
    last: 1.6, springs: { big: [1, 1, .3, .32] }, at: [[.4, (z) => { z.big.v += 2.6; }], [.66, (z) => { z.big.v += 3.6; }]],
    draw(c, z) { c.scale(z.big.x * 24 / 256, z.big.x * 24 / 256); c.translate(-128, -128); c.fill(new Path2D(IC.heart)); },
  }),
  /* every other small message: its own icon nods once */
  nod: living({
    last: 1.3, springs: { big: [1, 1, .36, .36] }, at: [[.36, (z, q) => { z.big.v += 1.5; q.hop.v += 2.6; }]],
    draw(c, z, q) { c.scale(z.big.x * 24 / 256, z.big.x * 24 / 256); c.translate(-128, -128); c.fill(new Path2D(IC[q.pop.k.i])); },
  }),
  /* the workout that is done: the same dumbbell as always, lifted once */
  lifted: living({
    last: 1.6, springs: { up: [0, 0, .4, .6], lean: [0, 0, .34, .3] }, at: [[.4, (z) => { z.up.go(1); z.lean.v += 3; }], [.78, (z) => z.up.feel(.3, .5).go(0)], [.92, (z) => { z.lean.v -= 2.4; }]],
    draw(c, z) { c.translate(0, -4 * z.up.x); c.rotate(.16 * z.lean.x); c.scale(24 / 256, 24 / 256); c.translate(-128, -128); c.fill(new Path2D(IC.lift)); },
  }),
});
