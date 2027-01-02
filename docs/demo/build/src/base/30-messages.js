/* what can be said */
const K = {
  course: { i: 'swap', c: '#3DDC84', t: 'New exercise', l: 'Split squat is now Bulgarian split squat', f: 'Set done', bell: 1, sw: 'course' },
  sleep: null,
  bad: { i: 'bad', c: '#FF7B7B', t: 'Backup failed', l: 'Choose the folder again', f: 'Problem', bell: 1, sw: 'bad' },
  photo: { i: 'camera', c: '#FFB04D', t: 'Progress photo', get l() { const n = photoAge(); return n === null ? '' : n < 1 ? 'The last one is from today' : `${n} day${n === 1 ? '' : 's'} since the last one`; }, f: 'Landing', bell: 1, sw: 'photo' },
  rest: { i: 'timer', c: '#6FB6FF', t: 'Break over', l: 'Next: Incline row', f: 'Set done', sw: 'rest' },
  saved: { i: 'lift', c: '#3DDC84', t: 'Workout saved', l: '12 min, 2 more reps than last time', f: 'Finish', sw: 'small' },
  backup: { i: 'cloud', c: '#6FB6FF', t: 'Backup saved', l: '', f: 'Landing', sw: 'small' },
  train: { i: 'lift', c: '#3DDC84', t: 'Time to train', l: 'Full body, 12 min', sw: 'train' },
};
/* days since the last progress photo, asked where the photos are kept */
const photoAge = () => { const x = (me.photos ? me.photos.poses : []).reduce((a, p) => Math.max(a, p.d), -1e9); return x < -1e8 ? null : D - x; };
/* a night as Health knows it, against the last 30 days. Two hours less is the line of the real app. m: the minutes the test keys pretend */
const NIGHT = [['Poor sleep', 290, '#FF9E6B'], ['Okay sleep', 380, '#FFD166'], ['Good sleep', 468, '#B79CFF']].map(([t, m, c]) => ({ i: 'moon', c, t, l: '', m, f: 'Landing', bell: 1, sw: 'sleep' }));
const nightNow = () => { const H = me.health, v = H ? H.get('sleep', D) : null, u = v === null ? null : H.usual('sleep'); if (!u) return null; const less = u.avg - v, i = less >= 120 ? 0 : less >= 30 ? 1 : 2; return { ...NIGHT[i], key: `${D}/${v}`, l: H.say('sleep', v) + (i < 2 ? `, ${H.say('sleep', Math.round(less / 10) * 10)} less than usual` : '') }; };
K.sleep = NIGHT[2];
/* a key that waits for something says what is missing, in a word */
/* the check of a key that said Undo, drawn on its way into the bell */
const tickPen = (c) => { c.save(); c.strokeStyle = '#0A0A0A'; c.lineWidth = 3.2; c.lineCap = c.lineJoin = 'round'; c.beginPath(); c.moveTo(-7, .6); c.lineTo(-2, 5.4); c.lineTo(7, -4.6); c.stroke(); c.restore(); };
const needs = (t) => say({ i: 'bad', c: '#FF9E6B', t, l: '', f: 'Problem', bell: 0 });
const dot = (k, s = 23) => `<span class="dot" style="background:${k.c}2E;color:${k.c}">${ic(k.i, s)}</span>`;

/* pop-ups */
const pops = window.__pops = [];
const rgb = (h) => [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16)), mix = (a, b, g) => `rgb(${a.map((v, i) => Math.round(v + (b[i] - v) * g))})`, CARD = [54, 61, 58];
const blob = (c, s, X, Y) => {
  const P = Math.PI, r0 = Math.min(s.w, s.h) / 2, r1 = Math.sqrt(Math.max(r0 < 4 ? r0 * r0 : 4, r0 * r0 + (r0 < 4 ? 0 : s.m))), grow = r1 - r0, w = s.w + grow * 2, h = s.h + grow * 2, long = 1 + s.e, thin = 1 / long;
  const rr = Math.min(r1, 34 * s.k + grow); const a = Math.atan2(Y - s.y, X - s.x), far0 = r1 + s.r + 9, d0 = Math.hypot(X - s.x, Y - s.y), lean = s.r ? 2.4 * clamp((far0 + 4 - d0) / 13, 0, 1) ** 2 : 0, r2 = s.r;
  X -= Math.cos(a) * Math.min(lean, d0); Y -= Math.sin(a) * Math.min(lean, d0);
  const ex = s.x + Math.cos(a) * Math.max(0, w / 2 - r1), ey = s.y, d = Math.hypot(X - ex, Y - ey), far = r1 + r2 + 9;
  const oval = (more) => { c.save(); c.translate(s.x, s.y); c.rotate(s.turn); c.scale(long, thin); c.rotate(-s.turn); c.beginPath(); c.roundRect(-w / 2 - more, -h / 2 - more, w + more * 2, h + more * 2, rr + more); c.restore(); c.fill(); };
  c.clearRect(0, 0, 2000, 400);
  const touch = clamp((r1 + r2 + 6 - d) / (r2 * 2 + 6), 0, 1), on = touch * touch * (3 - 2 * touch); if (d > 9) blob.dir = a; const ux = Math.cos(blob.dir || 0), uy = Math.sin(blob.dir || 0);
  let all = s.to;
  if (s.mixed && w < 110) { const p = r1 * (1 - on * 1.1), q2 = 4 * (on * 1.7 - 1); all = c.createLinearGradient(ex + ux * p, ey + uy * p, X + ux * q2, Y + uy * q2); all.addColorStop(0, s.to); all.addColorStop(1, s.dot); }
  if (r2 > .05) { c.fillStyle = s.mixed ? (w < 110 ? all : s.dot) : s.to; c.beginPath(); c.arc(X, Y, r2, 0, 2 * P); c.fill(); }
  const ix = s.x - w / 2 + 34 * s.k, iy = s.y - s.tall / 2;
  if (s.even) c.fillStyle = all; else { const gr = c.createRadialGradient(ix, iy, 0, ix, iy, w * .9); gr.addColorStop(0, s.body); gr.addColorStop(1, s.rim); c.fillStyle = gr; }
  oval(0);
  if (s.text > .004 || s.icon > .004) {
    c.save(); c.beginPath(); c.roundRect(s.x - w / 2, s.y - h / 2, w, h, rr); c.clip(); c.textBaseline = 'alphabetic';
    if (s.keys && s.keyed > .004) { const q = s.keys, top = iy + q.top * s.k, high = s.y + h / 2 - q.low * s.k - top, full = w - q.side * 2 * s.k; if (high > 3) { c.save(); c.textAlign = 'center'; c.textBaseline = 'middle'; let x = s.x - full / 2; q.all.forEach((y) => { const wide = full * y.part, z = Math.min(1, high / (y.h * s.k)); c.globalAlpha = s.keyed * q.seen; c.fillStyle = y.back; c.beginPath(); c.roundRect(x, top, wide, high, y.round.map((v) => Math.min(v * s.k, high / 2, wide / 2))); c.fill(); c.save(); c.translate(x + wide / 2, top + high / 2); c.scale(s.k * (.7 + .3 * z), s.k * (.7 + .3 * z)); c.globalAlpha = s.keyed * q.seen * z * z; c.fillStyle = y.ink; c.font = y.font; if (y.done) tickPen(c); c.fillText(y.s, 0, 1); c.restore(); x += wide + full * q.gap; }); c.restore(); } }
    c.save(); c.translate(ix, iy); c.scale(s.k, s.k); c.globalAlpha = s.icon; c.fillStyle = s.kind.c + '2E'; c.beginPath(); c.arc(0, 0, 24, 0, 2 * P); c.fill(); c.fillStyle = s.kind.c; c.scale(24 / 256, 24 / 256); c.translate(-128, -128); if (!s.sign && !(s.light && s.light.own)) c.fill(new Path2D(IC[s.kind.i])); c.restore(); if (s.light) s.light.ink(c, s, ix, iy, w);
    c.translate(s.x - w / 2 - s.slide * s.k, iy); c.scale(s.k, s.k); c.globalAlpha = s.text; for (const l of s.face) { c.font = l.font; c.fillStyle = l.color; c.fillText(l.s, l.x, l.y); } c.restore();
    for (const q of s.small || []) { if (s.text * q.seen < .004) continue; const z = s.k * (.82 + .18 * s.text); c.save(); c.beginPath(); c.roundRect(s.x - w / 2, s.y - h / 2, w, h, rr); c.clip(); c.globalAlpha = s.text * q.seen; c.translate(s.x + w / 2 - (q.right + q.w / 2) * s.k, iy); c.scale(z, z); c.fillStyle = q.done ? '#3DDC84' : '#ffffff2d'; c.beginPath(); c.roundRect(-q.w / 2, -q.h / 2, q.w, q.h, q.h / 2); c.fill(); if (q.done) tickPen(c); c.fillStyle = '#fff'; c.font = q.font; c.textAlign = 'center'; c.textBaseline = 'middle'; c.fillText(q.s, 0, 1); c.restore(); }
  }
  if (r2 < .3 || w > 70) return;
  if (d >= far || d <= Math.abs(r1 - r2) + .01 || d < .5) return;
  const near = clamp((far - d) / 9, 0, 1), v = .6 * near * near * (3 - 2 * near) * clamp((70 - w) / 30, 0, 1), hit = d < r1 + r2, t = Math.atan2(Y - ey, X - ex), b = Math.acos(clamp((r1 - r2) / d, -1, 1));
  const u1 = hit ? Math.acos(clamp((r1 * r1 + d * d - r2 * r2) / (2 * r1 * d), -1, 1)) : 0, u2 = hit ? Math.acos(clamp((r2 * r2 + d * d - r1 * r1) / (2 * r2 * d), -1, 1)) : 0;
  if (v < .04) return;
  const A = t + u1 + (b - u1) * v, B = t - u1 - (b - u1) * v, C = t + P - u2 - (P - u2 - b) * v, D = t - P + u2 + (P - u2 - b) * v, at = (x, y, w, q) => [x + Math.cos(w) * q, y + Math.sin(w) * q];
  const p1 = at(ex, ey, A, r1), p2 = at(X, Y, C, r2), p3 = at(X, Y, D, r2), p4 = at(ex, ey, B, r1), m = Math.min(v * 2.4, Math.hypot(p1[0] - p2[0], p1[1] - p2[1]) / (r1 + r2)) * Math.min(1, d * 2 / (r1 + r2));
  c.fillStyle = all; c.beginPath(); c.moveTo(...p1); c.bezierCurveTo(...at(...p1, A - P / 2, r1 * m), ...at(...p2, C + P / 2, r2 * m), ...p2); c.lineTo(...p3); c.bezierCurveTo(...at(...p3, D - P / 2, r2 * m), ...at(...p4, B + P / 2, r1 * m), ...p4); c.lineTo(ex, ey); c.closePath(); c.fill();
};
/* whatever flies over the bell cuts the same small gap into it as the dot does: what stands on the canvas, two points wider, in the colour of the page, lies under it. g is how wide. This is the only place that draws the gap of a pop-up: drawn twice it is too wide, and shrinks in view as the dot takes over */
let gapArt = null; const gap = (g) => {
  if (g < .05) return; const [el, c] = gapArt = gapArt || canvas(48, 48), o = phone.getBoundingClientRect(), b = $('svg', bell).getBoundingClientRect(), x = b.left - o.left + b.width / 2 - 24, y = b.top - o.top + b.height / 2 - 24, d = sky.width / phone.clientWidth, sx = Math.round(x * d), sy = Math.round(y * d); if (!b.width || sx < 0) return;
  c.globalCompositeOperation = 'source-over'; c.clearRect(0, 0, 48, 48); const top = Math.max(0, -sy); for (let i = 0; i < 12; i++) { const a = i * Math.PI / 6; c.drawImage(sky, sx, sy + top, 48 * d, 48 * d - top, Math.cos(a) * g, top / d + Math.sin(a) * g, 48, 48 - top / d); }
  c.globalCompositeOperation = 'source-in'; c.fillStyle = '#0A0A0A'; c.fillRect(0, 0, 48, 48); pen.save(); pen.globalCompositeOperation = 'destination-over'; pen.beginPath(); pen.rect(b.left - o.left - 2, b.top - o.top - 2, b.width + 4, b.height + 4); pen.clip(); pen.drawImage(el, sx / d, sy / d, 48, 48); pen.restore();
};
const sky = make('<canvas class="ink2" aria-hidden="true"></canvas>'), pen = sky.getContext('2d'); let owner = null;
const fitSky = () => { const dpr = Math.min(3, devicePixelRatio || 1), w = phone.clientWidth; sky.width = w * dpr; sky.height = 150 * dpr; sky.style.width = w + 'px'; sky.style.height = '150px'; pen.scale(dpr, dpr); };
$('#pops').append(sky); fitSky(); addEventListener('resize', fitSky);
