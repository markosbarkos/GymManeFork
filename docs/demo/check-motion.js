// Animation checker: node check-motion.js <name> [fps]. Own clock, one step per frame, data of every layer, pictures of every 2nd step.
const { chromium } = require('playwright'); const fs = require('fs');
const [name = 'now', fps = 120] = process.argv.slice(2); const step = 1000 / fps;
const shim = () => { let now = 0, id = 1; const raf = new Map(), tim = new Map(); performance.now = () => now; Date.now = () => 1.8e12 + now;
  window.requestAnimationFrame = (f) => { raf.set(id, f); return id++; }; window.cancelAnimationFrame = (i) => raf.delete(i);
  window.setTimeout = (f, ms = 0, ...a) => { tim.set(id, { at: now + ms, f: () => f(...a) }); return id++; }; window.clearTimeout = (i) => tim.delete(i);
  window.setInterval = (f, ms) => { const i = id++; const g = () => { f(); if (tim.has(i)) tim.get(i).at = now + ms; }; tim.set(i, { at: now + ms, f: g, keep: true }); return i; }; window.clearInterval = window.clearTimeout;
  window.__tick = (ms) => { now += ms; for (const [i, t] of [...tim]) if (t.at <= now && tim.has(i)) { if (!t.keep) tim.delete(i); t.f(); } const r = [...raf.values()]; raf.clear(); r.forEach((f) => f(now)); }; };
(async () => { const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 390, height: 780 }, deviceScaleFactor: 2 }); const errs = []; p.on('pageerror', (e) => errs.push(e.message)); await p.addInitScript(shim); await p.goto('file://' + __dirname + '/index.html');
  const run = (ms) => p.evaluate(([n, s]) => { for (let i = 0; i < n; i++) __tick(s); }, [Math.ceil(ms / step), step]); await run(2500);
  if (name === 'nodot') { await p.evaluate(() => document.querySelector('#bell').click()); await run(900); await p.evaluate(() => document.querySelector('#clear').click()); await run(1500); await p.evaluate(() => document.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape' }))); await run(2500); }
  await p.evaluate(() => [...document.querySelectorAll('#chips button')][0].click()); await run(1500); await p.evaluate(() => { window.__q = window.__pops.at(-1); window.__q.leave(); });
  const D = []; fs.mkdirSync('lab/' + name, { recursive: true }); const N = Math.round(2400 / step);
  for (let i = 0; i < N; i++) { D.push(await p.evaluate((s) => { __tick(s); const q = window.__q, on = window.__pops.includes(q), R = (e) => { const g = e.getBoundingClientRect(); return [g.left + g.width / 2, g.top + g.height / 2, g.width, g.height]; }; const o = { on };
      if (on && q.shape) { const s = q.shape; const r0 = Math.min(s.w, s.h) / 2, R = Math.sqrt(Math.max(4, r0 * r0 + s.m)) - r0; o.card = [s.x, s.y, s.w + 2 * R, s.h + 2 * R, s.o]; o.e = s.e; o.size = 2 * (R + r0); o.tint = s.g; o.body = s.body; o.ddot = getComputedStyle(document.querySelector('#bdot')).backgroundColor; o.way = [s.x, s.y, s.q]; o.icon = s.icon; o.text = s.text; o.even = s.even; o.mixed = s.mixed && s.q > .7; }
      o.dot = R(document.querySelector('#bdot')); return o; }, step));
    if (i < 190 && i % 2 === 0) await p.screenshot({ path: `lab/${name}/${String(i).padStart(3, '0')}.png`, clip: { x: 20, y: 0, width: 350, height: 96 } }); }
  fs.writeFileSync(`lab/${name}.json`, JSON.stringify({ step, D })); console.log(name, 'steps', D.length, 'errors', errs); await b.close(); })();
