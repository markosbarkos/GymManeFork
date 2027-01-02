/* ---- the big drawing. The same engine as in the app draws it line by line, so it can be paused, turned and made slow at any moment.
   const s = stage(host); s.show('plank-hold'); s.run(true). Also there for others: window.__stage */
let figs = null; const spare = []; const breath = () => new Promise((f) => setTimeout(f)); /* unpacked in small pieces, so that nothing on the screen waits for it */
const figReady = () => figs || (figs = (async () => { const raw = []; for (let i = 0; i < FIGDATA.length; i += 131072) { const s = atob(FIGDATA.slice(i, i + 131072)), q = new Uint8Array(s.length); for (let j = 0; j < s.length; j++) q[j] = s.charCodeAt(j); raw.push(q); await breath(); } const all = await new Response(new Blob(raw).stream().pipeThrough(new DecompressionStream('gzip'))).arrayBuffer(); await breath(); figStart(); await breath(); const f = window.__fig; f.load(all); return f; })());
const SHADE = ['attribute vec2 p;attribute float a;uniform vec4 m;varying float v;void main(){v=a;gl_Position=vec4(p*m.xy+m.zw,0.,1.);}', 'precision mediump float;varying float v;uniform float o;void main(){float a=v*o;gl_FragColor=vec4(a,a,a,a);}'];
const stage = (host, { pad = .02 } = {}) => {
  const cv = make('<canvas class="wa-fig" aria-hidden="true"></canvas>'), gl = cv.getContext('webgl', { alpha: true, antialias: false, premultipliedAlpha: true }); host.append(cv);
  let F = null, W = 0, H = 0, dpr = 1, layers = [], dead = false; const S = { low: 0, rate: new Spring(1, .5, 1), dim: new Spring(1, .5, 1), n: 0 };
  const B = {}; if (gl) { const P = gl.createProgram(); SHADE.forEach((t, i) => { const s = gl.createShader(i ? gl.FRAGMENT_SHADER : gl.VERTEX_SHADER); gl.shaderSource(s, t); gl.compileShader(s); gl.attachShader(P, s); }); gl.linkProgram(P); gl.useProgram(P); B.m = gl.getUniformLocation(P, 'm'); B.o = gl.getUniformLocation(P, 'o'); B.xy = gl.createBuffer(); B.ink = gl.createBuffer(); B.ix = gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, B.xy); gl.enableVertexAttribArray(0); const p = gl.getAttribLocation(P, 'p'), a = gl.getAttribLocation(P, 'a'); gl.enableVertexAttribArray(p); gl.vertexAttribPointer(p, 2, gl.FLOAT, false, 0, 0); gl.bindBuffer(gl.ARRAY_BUFFER, B.ink); gl.enableVertexAttribArray(a); gl.vertexAttribPointer(a, 1, gl.UNSIGNED_BYTE, true, 0, 0); gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, B.ix); gl.enable(gl.BLEND); gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA); }
  const fit = () => { dpr = Math.min(3, devicePixelRatio || 1); W = host.clientWidth; H = host.clientHeight; if (!W || !H) return; cv.width = W * dpr; cv.height = H * dpr; if (gl) gl.viewport(0, 0, cv.width, cv.height); paint(0); };
  const ro = new ResizeObserver(fit); ro.observe(host);
  /* where in the move: there and back, round, or held with a slow breath */
  const phaseOf = (l) => { const [mode, lift, , still1] = l.f; if (still.matches) return still1; const t = l.turns; if (mode === 1) return t - Math.floor(t); const c = (x, k) => { const a = 2 * Math.PI * x; return (1 - Math.cos(a + k * (1 - Math.cos(a)))) / 2; }; if (!l.hold) return c(t, lift); const s = l.set, e = s * s * (3 - 2 * s); return e * (1 - .035 * c(t, 0)); };
  /* begins in the same pose as the still pictures of the lists, so that one can turn into the other */
  const stillAt = (l) => { l.from1 = false; l.set = 1; if (l.f[0] === 1) { l.turns = l.f[3]; return; } if (l.hold) return; const q = (t) => phaseOf({ ...l, turns: t }); let a = 0, z = .5; if (q(z) < q(a)) return; for (let i = 0; i < 22; i++) { const m = (a + z) / 2; q(m) < l.f[3] ? (a = m) : (z = m); } l.turns = a; };
  const paint = (dt) => {
    if (!gl || !F || !W || dead) return; gl.clearColor(0, 0, 0, 0); gl.clear(gl.COLOR_BUFFER_BIT); const high = H - S.low; cv.style.opacity = S.dim.x; /* as a whole, so that lines do not add up where they meet */
    for (const l of layers) {
      if (!l.f) { if (!F.has(l.id)) { if (!l.no) { l.no = make(`<span class="wa-no">${moveOf(l.id) ? `<img src="img/${moveOf(l.id).img}.webp" alt="">` : ic('lift', 150)}</span>`); host.append(l.no); } continue; } l.f = F.facts(l.id); l.pen = F.pen(); l.hold = l.hold || l.f[0] === 2; if (l.from1) { stillAt(l); } }
      const d = dt * Math.max(0, S.rate.x); if (d) { l.set = Math.min(1, l.set + d / 2.4); l.turns += d / (l.hold ? 4.2 : l.f[2] * (l.slow || 1)); l.at += d; }
      const o = clamp(l.o.x, 0, 1); if (o < .004 || high < 30) continue; const n = l.pen; n.draw(l.id, phaseOf(l), W, high, pad, dpr, d, still.matches); if (!n.corners) continue;
      const k = l.m.x, sx = 2 / W, sy = 2 / H, px = W / 2 + l.x.x * W - n.w / 2 * k, py = high / 2 - n.h / 2; gl.bindBuffer(gl.ARRAY_BUFFER, B.xy); gl.bufferData(gl.ARRAY_BUFFER, n.xy.subarray(0, n.points * 2), gl.STREAM_DRAW); gl.bindBuffer(gl.ARRAY_BUFFER, B.ink); gl.bufferData(gl.ARRAY_BUFFER, n.ink.subarray(0, n.points), gl.STREAM_DRAW); gl.bufferData(gl.ELEMENT_ARRAY_BUFFER, n.index.subarray(0, n.corners), gl.STREAM_DRAW);
      gl.uniform4f(B.m, sx * k, -sy, px * sx - 1, 1 - py * sy); gl.uniform1f(B.o, o); gl.drawElements(gl.TRIANGLES, n.corners, gl.UNSIGNED_SHORT, 0);
    }
  };
  const me1 = {
    el: cv,
    /* way: 1 comes from the right, -1 from the left, 0 just appears */
    show(id, way = 1, o = {}) { const top = layers.at(-1); if (top && top.id === id && !top.gone) return; layers.forEach((l) => { l.gone = true; l.o.go(0); l.x.go(-.3 * way); }); const l = { id, turns: o.turns || 0, set: o.set || 0, from1: o.still, at: 0, hold: o.hold, slow: o.slow, o: new Spring(way ? 0 : 1, .34, 1), x: new Spring(way * .34, .62, .8), m: new Spring(o.flip ? -1 : 1, .62, .78) }; l.o.go(1); l.x.go(0); layers.push(l); if (!way) layers = [l]; },
    /* how it stands there now: show() in another place can start from it */
    pose() { const l = layers.at(-1); return l ? { turns: l.turns, set: l.set, hold: l.hold, flip: l.m.to < 0 } : null; },
    flip(y) { const l = layers.at(-1); if (l) l.m.go(y ? -1 : 1); },
    run(y) { S.rate.go(y ? 1 : 0); }, dim(v) { S.dim.go(v); }, low(v) { S.low = v; }, /* how big the drawing stands there now */ size() { const l = layers.at(-1); fit(); return l && l.pen ? l.pen.w : 0; }, box() { if (!W) fit(); const l = layers.at(-1); return l && l.pen && l.pen.w ? [l.pen.w, l.pen.h] : null; },
    step(dt) { const n = Math.max(1, Math.ceil(dt / .004)), xs = [S.rate, S.dim, ...layers.flatMap((l) => [l.o, l.x, l.m])]; if (still.matches) xs.forEach((s) => s.set(s.to)); else for (let i = 0; i < n; i++) xs.forEach((s) => s.step(dt / n)); layers = layers.filter((l) => { const y = !l.gone || l.o.x > .01; if (l.no) { l.no.style.opacity = clamp(l.o.x, 0, 1) * S.dim.x; if (!y) l.no.remove(); } return y; }); paint(dt); },
    /* plays by itself, as long as it stands on a page */
    play() { let was = 0; const n = ++S.n, f = (t) => { if (dead || n !== S.n || was && !cv.isConnected) return; me1.step(was ? Math.min(.05, (t - was) / 1000) : .001); was = t; requestAnimationFrame(f); }; requestAnimationFrame(f); return me1; },
    /* to another place, and back to nothing: the big stages of the workout and of Home are used again and again */
    to(h) { ro.unobserve(host); host = h; h.prepend(cv); ro.observe(h); return me1; }, clear() { S.n++; layers.forEach((l) => l.no && l.no.remove()); layers = []; S.rate.set(1); S.dim.set(1); S.low = 0; W = 0; ro.unobserve(host); cv.remove(); return me1; },
    end() { dead = true; ro.disconnect(); cv.remove(); const x = gl && gl.getExtension('WEBGL_lose_context'); if (x) x.loseContext(); },
  };
  figReady().then((f) => { F = f; paint(0); }, (e) => console.warn('no drawing', e)); return me1;
};
window.__stage = stage;
const takeStage = (host) => (spare.pop() || stage(host)).to(host), giveStage = (s) => { spare.length < 2 ? spare.push(s.clear()) : s.end(); };
/* made ready while Home stands still: the first workout opens as smoothly as the second */
const calm = () => new Promise((f) => (window.requestIdleCallback ? requestIdleCallback(f, { timeout: 900 }) : setTimeout(f, 60)));
after(async () => { await calm(); await figReady(); for (let i = 0; i < 2; i++) { await calm(); if (spare.length > 1 || V) return; const h = make('<div style="position:absolute;width:300px;height:300px;visibility:hidden;pointer-events:none"></div>'); app.append(h); const s = stage(h); await calm(); s.show(infoOf(NOW[0][2]).id, 0); for (let k = i ? 1 : 8; k--;) { s.step(.04); await calm(); } h.remove(); giveStage(s); } }, 1300);
