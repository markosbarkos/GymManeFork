/* ---- parts of these pages */
/* runs on every frame as long as the element stands on a page one can see. f(seconds since the last frame, all seconds) */
const onward = (el, f) => { let was = 0, all = 0, off = false; const g = (t) => { if (off) return; if (el.isConnected) { const d = was ? Math.min(.05, (t - was) / 1000) : 0; if (el.offsetParent && !document.hidden) { all += d; f(d, all); } } was = t; requestAnimationFrame(g); }; requestAnimationFrame(g); return () => { off = true; }; };
/* words that change: the old ones leave at the top, the new ones come from below. It can change again at any moment */
const wordsIn = (host, high = 14) => {
  let now; host.classList.add('hi-ws'); return (h, quiet) => {
    if (h === now) return; now = h; const old = [...host.children], top = old.at(-1); if (top && !top.out && !quiet && Math.abs(top.sp.x) > .4) { top.innerHTML = h; return; } /* changed again at once: the one that is just coming takes the new words */
    const neu = make(`<span>${h}</span>`), fast = quiet || !old.length || still.matches, s = neu.sp = new Spring(fast ? 0 : 1, .4, .76).go(0), b = neu.bd = body([s], () => { neu.style.transform = s.x ? `translateY(${s.x * high}px)` : ''; neu.style.opacity = clamp(1 - Math.abs(s.x), 0, 1); }, () => { if (neu.out) neu.remove(); });
    if (fast) { old.forEach((o) => live.delete(o.bd)); host.replaceChildren(neu); return; } old.forEach((o) => { if (o.out) return; o.out = true; o.style.position = 'absolute'; o.sp.feel(.2, 1).go(-1); wake(o.bd); }); host.append(neu); b.draw(); wake(b);
  };
};
/* no, something is missing here */
const shake = (el) => { buzz('Problem'); [].concat(el).forEach((e) => { const s = new Spring(0, .26, .16); s.v = 420; wake(body([s], () => { e.style.translate = s.x + 'px 0'; }, () => { e.style.translate = ''; })); }); };
/* a key that runs on while it is held */
const runOn = (b, f) => { let t = 0, ran = false; const stop = () => clearTimeout(t); b.addEventListener('pointerdown', () => { let w = 140; ran = false; const g = () => { ran = true; f(); t = setTimeout(g, w = Math.max(36, w * .9)); }; stop(); t = setTimeout(g, 420); }); for (const q of ['pointerup', 'pointercancel', 'pointerleave']) b.addEventListener(q, stop); b.onclick = () => { if (!ran) f(); ran = false; }; return b; };
/* a colour or any other value that flows from 0 to 1 */
const flow = (at, draw, speed = .36, bounce = 1) => { const s = new Spring(at ? 1 : 0, speed, bounce), b = body([s], () => draw(s.x)); b.draw(); return (v, quiet) => { if (quiet) { s.set(v ? 1 : 0); b.draw(); return; } s.go(v ? 1 : 0); wake(b); }; };
/* closes the sheet and then does it. A second quick tap does nothing */
const shut = (f) => { if (sheet) sheet?.close(0, f); };
/* a sheet inside a sheet: an arrow leads back to the one before */
const withBack = (t) => `<button class="ik hi-bk" data-s=".88" aria-label="Back">${ic('back', 22)}</button>${t}`, backKey = (s, f) => { const b = $('.hi-bk', (s || sheet).el); if (b) b.onclick = f; };
/* the sheet has become longer or shorter */
const sized = (was) => { const s = sheet; if (!s || s.gone) return; s.size(was); const b = $('.body', s.el); if (b) { b.style.touchAction = b.scrollHeight > b.clientHeight + 2 ? 'pan-y' : 'none'; b.dispatchEvent(new Event('scroll')); } };

/* the moving drawing of the app. In a build of this folder alone it is a still picture */
const figure = (host, id, o = {}) => {
  const pic1 = (x) => `img/${moveOf(x) ? 'x-' : ''}${x}.webp`; if (window.__stage) { const s = window.__stage(host, o).play(); s.show(id, 0, o); return { show: (x, way = 1, q) => s.show(x, way, q || {}), run: (y) => s.run(y), end: () => s.end(), stage: s }; }
  const im = make(`<img class="hi-still" src="${pic1(id)}" alt="">`); host.append(im); return { show: (x) => { im.src = pic1(x); arrive([im], { from: 10 }); }, run() {}, end: () => im.remove() };
};

/* wheels that can also be put to a place. cols: [{n: how many, text: (i) => …, at, w}], f(i, column) */
const wheel2 = (cols, f) => {
  const d = make('<div class="whs hi-whs"><u></u></div>'); d.put = []; cols.forEach((o, k) => {
    const H = 46, e = make(`<div class="wh">${'<span></span>'.repeat(9)}</div>`), xs = [...e.children], s = new Spring(o.at || 0, .36, .9); let L = o.n - 1, now = o.at || 0, from = 0; s.e = .003; if (o.w) e.style.flex = o.w;
    const b = body([s], () => { const m = Math.round(s.x); for (let j = m - 4; j <= m + 4; j++) { const n = xs[((j % 9) + 9) % 9], a = j - s.x, far = Math.abs(a); if (far > 3.2 || j < 0 || j > L) { n.style.visibility = 'hidden'; continue; } if (n.j !== j) { n.j = j; n.textContent = o.text(j); } const r = a * .36; n.style.visibility = ''; n.style.transform = `translateY(${Math.sin(r) * H * 2.72}px) scaleY(${Math.cos(r)})`; n.style.opacity = clamp(1 - far * .34, .05, 1); } const i = clamp(m, 0, L); if (i !== now) { now = i; if (!b.quiet) { buzz('Tick'); f && f(i, k); } } }, () => { b.quiet = false; }); b.draw();
    finger(e, { axis: 'y', start: () => { live.delete(b); b.quiet = false; from = s.x; }, move: (dx, dy) => { let v = from - dy / H; v = v < 0 ? -pull(-v, 1) : v > L ? L + pull(v - L, 1) : v; s.set(v); b.draw(); }, end: (v) => { const u = v ? -v.vy / H : 0; s.feel(clamp(.36 + Math.abs(u) * .02, .36, 1.1), 1).go(clamp(Math.round(s.x + u * .24), 0, L), u); wake(b); } });
    e.addEventListener('click', (q) => { const r = e.getBoundingClientRect(); s.feel(.36, .9).go(clamp(now + Math.round((q.clientY - r.top - r.height / 2) / 40), 0, L)); wake(b); }); e.canMove = () => true; e.style.touchAction = 'none'; d.append(e); d.put[k] = (i) => { b.quiet = true; s.feel(.3, 1).go(clamp(i, 0, L)); wake(b); };
  }); return d;
};
/* a ruler that stands: for the height. Pull it, throw it */
const upRuler = ({ at, min, max, show, big: every, name, f }) => {
  const e = make('<div class="hi-ur"><canvas></canvas></div>'), cv = $('canvas', e), P = 11, x = new Spring(at - min, .34, .9), L = max - min; x.e = .004; let now = Math.round(x.x), W = 0, H = 0, c, from = 0;
  const draw = () => { if (!c) return; c.clearRect(0, 0, W, H); const m = H / 2, a = Math.floor(x.x - m / P) - 1, z = Math.ceil(x.x + m / P) + 1; for (let i = Math.max(0, a); i <= Math.min(L, z); i++) { const y = m - (i - x.x) * P, q = 1 - (Math.abs(y - m) / m) ** 2, b = (i + min) % every === 0; c.globalAlpha = Math.max(0, q) * (b ? .95 : .4); c.fillStyle = '#fff'; c.beginPath(); c.roundRect(W - (b ? 44 : 27) - 8, y - 1.25, b ? 44 : 27, 2.5, 1.25); c.fill(); if (b) { c.font = '800 14px Nunito'; c.textAlign = 'right'; c.fillText(name(i + min), W - 62, y + 5); } } c.globalAlpha = 1; c.fillStyle = G1; c.beginPath(); c.roundRect(W - 70, m - 2, 70, 4, 2); c.fill(); const i = clamp(Math.round(x.x), 0, L); if (i !== now) { now = i; buzz('Tick'); f(i + min); } }, b = body([x], draw);
  new ResizeObserver(() => { const q = Math.min(3, devicePixelRatio || 1); W = e.clientWidth; H = e.clientHeight; if (!W) return; cv.width = W * q; cv.height = H * q; cv.style.width = W + 'px'; cv.style.height = H + 'px'; c = cv.getContext('2d'); c.scale(q, q); draw(); }).observe(e);
  finger(e, { axis: 'y', start: () => { live.delete(b); from = x.x; x.v = 0; }, move: (dx, dy) => { let v = from + dy / P; v = v < 0 ? -pull(-v, 6) : v > L ? L + pull(v - L, 6) : v; x.set(v); draw(); }, end: (v) => { const u = v ? v.vy / P : 0; x.feel(clamp(.34 + Math.abs(u) * .004, .34, 1), 1).go(clamp(Math.round(x.x + u * .2), 0, L), u); wake(b); } }); e.canMove = () => true; e.style.touchAction = 'none'; e.put = (v) => { x.feel(.4, .9).go(v - min); wake(b); }; return e;
};
/* a check that draws itself */
const tick1 = (s = 132, c = G1, wait = 180) => { const e = make(`<svg class="hi-ck" width="${s}" height="${s}" viewBox="0 0 150 150" fill="none" stroke="${c}" stroke-width="11" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="75" cy="75" r="66" transform="rotate(-90 75 75)"/><path d="M47 77l20 20 37-41"/></svg>`), x = new Spring(0, 1, .9), y = new Spring(0, .5, .62), b = body([x, y], () => { e.firstChild.setAttribute('stroke-dasharray', `${clamp(x.x, 0, 1) * 415} 420`); e.firstChild.style.opacity = x.x > .01 ? 1 : 0; e.lastChild.setAttribute('stroke-dasharray', `${Math.max(0, y.x) * 84} 200`); e.lastChild.style.opacity = y.x > .02 ? 1 : 0; }); b.draw(); e.go = () => { after(() => { x.go(1); wake(b); }, wait); after(() => { y.go(1); wake(b); buzz('Finish'); }, wait + 520); }; return e; };

/* ---- sheets that ask for one thing. Each one is opened from the introduction, the profile and "Your profile" */
/* birthday: three wheels, the age rolls along */
const askBorn = (at, f) => {
  const t = new Date(), v = { ...(at || { y: yearFor(25, t.getMonth(), 1), m: t.getMonth(), d: 1 }) }, Y0 = t.getFullYear() - 90; let age; const fix = () => ({ ...v, d: Math.min(v.d, new Date(v.y, v.m + 1, 0).getDate()) });
  return drawer({ t: 'Date of birth', right: () => { const e = make('<span class="hi-age"><span class="rd"></span></span>'); age = roller(e.firstChild, 32); age(ageOf(fix()), true); return e; }, make: () => wheel2([{ n: 12, text: (i) => MON[i], at: v.m, w: 1.5 }, { n: 31, text: (i) => i + 1, at: v.d - 1, w: .8 }, { n: 81, text: (i) => Y0 + i, at: clamp(v.y - Y0, 0, 80) }], (i, k) => { if (k === 0) v.m = i; if (k === 1) v.d = i + 1; if (k === 2) v.y = Y0 + i; age(ageOf(fix())); }), foot: () => keys([{ t: 'Save', main: 1, tap: () => { const b = fix(); shut(() => f(b)); } }]) });
};
const keyb = (tap) => topKey('keyboard', 'Type it', tap);
const askTall = (at, f) => {
  const cm = me.tall === 'cm'; let v = cm ? Math.round(at * 2.54) : Math.round(at), num; const out = (x) => (cm ? x / 2.54 : x), show = (x) => (cm ? `${x}<small>cm</small>` : `${Math.floor(x / 12)}′${x % 12}″`);
  drawer({ t: 'Height', right: () => keyb(() => typed('Height', cm ? 'cm' : '5′9″', (x) => { if (cm) { const n = parseFloat(x.replace(',', '.')); return n >= 100 && n <= 250 ? n : null; } const m = /^\s*(\d)\D*(\d{0,2})/.exec(x), n = m ? +m[1] * 12 + (+m[2] || 0) : 0; return n >= 39 && n <= 98 && +(m[2] || 0) < 12 ? n : null; }, () => askTall(out(v), f), (n) => shut(() => f(out(n))))), make: () => { const d = make('<div class="hi-tall"><div class="hi-big"><span class="rd"></span></div></div>'); num = roller($('.rd', d), 64); num(show(v), true); d.append(upRuler({ at: v, min: cm ? 100 : 39, max: cm ? 250 : 98, big: cm ? 10 : 12, name: (x) => (cm ? x : `${x / 12}′`), f: (x) => { v = x; num(show(x)); } })); return d; }, foot: () => keys([{ t: 'Set', main: 1, tap: () => shut(() => f(out(v))) }]) });
};
const askHeavy = (at, f) => {
  const kg = me.unit === 'kg'; let v = kg ? Math.round(kg1(at) * 2) / 2 : Math.round(at); const out = (x) => (kg ? x * 2.2046 : x);
  drawer({ t: 'Weight', right: () => keyb(() => typed('Weight', me.unit, (x) => { const n = parseFloat(x.replace(',', '.')); return n >= (kg ? 30 : 66) && n <= (kg ? 250 : 550) ? n : null; }, () => askHeavy(out(v), f), (n) => shut(() => f(out(n))))), make: () => ruler({ at: v, min: kg ? 30 : 66, max: kg ? 250 : 550, step: kg ? .5 : 1, big: 10, unit: me.unit, f: (x) => { v = x; } }), foot: () => keys([{ t: 'Set', main: 1, tap: () => shut(() => f(out(v))) }]) });
};
/* the same with the keyboard: read(text) gives the number, or null when it is none */
const typed = (t, unit, read, back1, f) => { let v = ''; const end = () => { const n = read(v); if (n == null) { shake(fe); return fe.input.focus(); } if (sheet) sheet.from = null; /* else the key behind gets a white frame, as after the Tab key */ f(n); }, fe = field({ ph: unit, kind: 'number', f: (x) => { v = x; }, done: () => setTimeout(end, 30) }), s = drawer({ t: withBack(t), make: () => pile([fe]), foot: () => keys([{ t: 'Set', main: 1, tap: end }]) }); backKey(s, back1); after(() => fe.input.focus({ preventScroll: true }), 260); return s; };
const askSex = (at, f) => drawer({ t: 'Sex', make: () => sexTiles(at, (k) => { f(k); const s = sheet; after(() => sheet === s && shut(), 210); }) });
const sexTiles = (at, f, cls = '') => { const d = make(`<div class="tiles join hi-sex ${cls}">${[['f', 'female', 'Female'], ['m', 'male', 'Male']].map(([k, i, t]) => `<button class="pick1" data-s=".95" data-k="${k}" aria-pressed="${at === k}"><span>${ic(i, 28)}</span><span>${t}</span></button>`).join('')}</div>`); [...d.children].forEach((b) => { b.onclick = () => { [...d.children].forEach((x) => x.setAttribute('aria-pressed', x === b)); bump($('svg', b), .7); buzz('Tap'); f(b.dataset.k); }; }); return d; };
