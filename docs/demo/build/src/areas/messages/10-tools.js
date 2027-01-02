/* tools for the living icons. A sign stands in a field of 24 x 24 round its middle (-12 to 12). Everything that moves is a spring:
   springs: { name: [start, end, speed, bounce] }, at: [[second, (z, q) => ...]], draw(c, z, q, col). Until they are sent off they wait at their start */
const PI = Math.PI, lerp = (a, b, m) => a + (b - a) * m, in01 = (x) => clamp(x, 0, 1);
const living = ({ springs, at, last, draw }) => {
  const zs = (q) => { if (!q.z) { q.z = {}; for (const k in springs) { const [a, b, speed, bounce] = springs[k]; q.z[k] = new Spring(still.matches ? b : a, speed, bounce); q.z[k].e = .0005; } q.pop.b.s.push(...Object.values(q.z)); } return q.z; };
  /* every spring goes home. True if one of them had moved */
  const back = (q) => { let far = 0; for (const k in springs) { const z = zs(q)[k], a = springs[k][0]; far = Math.max(far, Math.abs(z.x - a) / (Math.abs(springs[k][1] - a) || 1)); /ok/.test(k) ? z.feel(.3, 1).go(a) : z.feel(.95, .96).go(a); } return far > .08; };
  return { last, back, at: still.matches ? [] : at.map(([t, f]) => [t, (q) => f(zs(q), q)]), draw(c, q, col) { c.fillStyle = c.strokeStyle = col; c.lineCap = c.lineJoin = 'round'; draw(c, zs(q), q, col); } };
};
/* the same for something that worked: after its own movement the check comes to its corner, at the second t */
const OK1 = { okR: [0, 1, .42, .66], okT: [0, 1, .4, .9], okB: [1, 1, .36, .36] }, okAt = (t) => [[t, (z) => z.okR.go(1)], [t + .14, (z) => z.okT.go(1)], [t + .36, (z) => { z.okB.v += 1.5; }]];
const worked = (t, o) => living({ last: t + 1.35, springs: { ...o.springs, ...OK1 }, at: [...o.at || [], ...okAt(t)].sort((a, b) => a[0] - b[0]), draw(c, z, q, col) { okMark(c, z.okR.x, z.okT.x, z.okB.x, () => o.draw(c, z, q, col)); } });
/* an icon as it is */
const still1 = (c, i) => { c.scale(24 / 256, 24 / 256); c.translate(-128, -128); c.fill(new Path2D(IC[i])); };
/* shapes */
const slabOf = (c, x, y, w, h, r) => { c.beginPath(); c.roundRect(x, y, Math.max(0, w), Math.max(0, h), Math.max(0, Math.min(r, w / 2, h / 2))); };
const box2 = (c, mid, y, w, h, r) => { slabOf(c, mid - w / 2, y, w, h, r); c.fill(); };
const disc = (c, x, y, r) => { c.beginPath(); c.arc(x, y, Math.max(0, r), 0, 2 * PI); c.fill(); };
/* one stroke through all lines, so that they are one shape also as a hole. lines: [[x, y, x, y, ...], ...] */
const ink = (c, w, ...lines) => { c.lineWidth = w; c.beginPath(); for (const l of lines) { c.moveTo(l[0], l[1]); for (let i = 2; i < l.length; i += 2) c.lineTo(l[i] + (i === 2 && l[2] === l[0] && l[3] === l[1] ? .01 : 0), l[i + 1]); } c.stroke(); };
const mixed = (a, b, m) => a.map((v, i) => lerp(v, b[i], m));
/* the first part of a line, for what draws itself */
const part = (l, m) => { let all = 0; const s = []; for (let i = 2; i < l.length; i += 2) all += s[i] = Math.hypot(l[i] - l[i - 2], l[i + 1] - l[i - 1]); let left = all * in01(m); const o = [l[0], l[1]]; for (let i = 2; i < l.length; i += 2) { const k = Math.min(1, left / s[i]); o.push(lerp(l[i - 2], l[i], k), lerp(l[i - 1], l[i + 1], k)); left -= s[i]; if (left <= 0) break; } return o; };
/* a hole, and something that is a hole inside of a shape and solid outside of it */
const hole = (c, f) => { c.globalCompositeOperation = 'destination-out'; f(); c.globalCompositeOperation = 'source-over'; };
const turned = (c, f) => { c.globalCompositeOperation = 'xor'; f(); c.globalCompositeOperation = 'source-over'; };
/* what stands so far gets weaker, as one shape */
const pale = (c, m) => { if (m > .001) hole(c, () => { c.globalAlpha = in01(m); c.fillRect(-32, -32, 64, 64); c.globalAlpha = 1; }); };
const about = (c, x, y, a, f) => { c.save(); c.translate(x, y); c.rotate(a); c.translate(-x, -y); f(); c.restore(); };
