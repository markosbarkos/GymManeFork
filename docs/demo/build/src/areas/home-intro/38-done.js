/* The last page of the introduction. Once in a life: somebody jumps for joy in the middle of the ring that closes, every landing sends a wave over the page. Then the ring becomes the check, the days of the week light up one by one, and the first workout rises. A touch goes to the end at once.
   Under it the first workout, shown by somebody who does it. A touch on a picture shows that exercise */
PANES.done = (x) => {
  const el = make('<div class="hi-pane hi-end"></div>'), short1 = (t) => t12(t, 1).replace(/(:\d+) ..$/, '$1'); let was = false, fig = null, jump1 = null, stop = null, show1 = null, at = 0, t = 0, ex = [], T = [], cv = null, c = null, W = 0, H = 0, home = [0, 0, 46], waves = [], landed = false;
  const line1 = new Spring(0, 1.5, 1), up = new Spring(0, .62, .74), mark = new Spring(0, .5, .6), pop = new Spring(1, .4, .36), all = [line1, up, mark, pop]; all.forEach((s) => { s.e = .0006; });
  const build = () => {
    const f = x.f, train = trainDays(f); const spot = f.spots[0] || 'home'; ex = (x.fresh ? coach({ lv: BEGIN[f.start], spot, f }) : planAt(1, 0)).xs.slice(0, 4).map((m) => ({ id: m.id, n: nameOf1(m.id), d: doseOf(m) })); at = 0; t = 0;
    el.replaceChildren(make('<canvas class="hi-wv"></canvas>'), make('<div class="hi-jj"></div>'), make('<div class="hi-ok"><i class="hi-cr"></i><div><h1>All done</h1><p>Your course is ready</p></div></div>'), make(`<div class="hi-wd">${week7().map((d) => { const on1 = train.includes(d); return `<div class="${on1 ? 'on' : ''}"><span>${DAY3[d][0]}</span><i>${on1 ? ic('lift', 21) : ''}</i><em>${on1 ? short1(bestTime(f, d)[0]) : ''}</em></div>`; }).join('')}</div>`), make(`<div class="hi-fw"><div class="hi-cap"><b>Your first workout</b><span></span></div><div class="hi-fig"></div><div class="hi-fx">${ex.map((m, i) => `<button data-s=".94" aria-label="${m.n}" aria-pressed="${!i}"><img src="${imgOf(m.id)}" alt=""></button>`).join('')}</div></div>`));
    const put = wordsIn($('.hi-cap span', el)), ks = $$('.hi-fx button', el), line = (q) => put(`${ex[at].n} · ${ex[at].d}`, q); line(true); cv = $('.hi-wv', el); size();
    show1 = (i) => { if (i === at) return; const way = i > at ? 1 : -1; at = i; t = 0; ks.forEach((k, j) => k.setAttribute('aria-pressed', i === j)); line(); if (fig) fig.show(ex[i].id, way); }; ks.forEach((k, i) => { k.onclick = () => { buzz('Tick'); bump($('img', k), .8); show1(i); t = -4; /* what was picked stays longer */ }; });
  };
  const size = () => { if (!cv || !el.clientHeight) return; el.classList.toggle('low', el.clientHeight < 600); const q = Math.min(3, devicePixelRatio || 1); W = el.clientWidth; H = el.clientHeight; cv.width = (W + 24) * q; cv.height = (H + 60) * q; cv.style.width = W + 24 + 'px'; cv.style.height = H + 60 + 'px'; c = cv.getContext('2d'); c.scale(q, q); c.translate(12, 40); const r = $('.hi-cr', el); home = [r.offsetLeft + r.offsetWidth / 2, r.offsetTop + r.offsetHeight / 2, r.offsetWidth / 2 - 5]; };
  const big1 = () => Math.min(W * .4, H * .28, 158), ringAt = () => { const q = up.x, r = big1(); return [W / 2 + (home[0] - W / 2) * q, H * .42 + (home[1] - H * .42) * q, r + (home[2] - r) * q]; };
  const wave = (hard) => { const s = new Spring(0, hard ? 1.9 : 1.5, 1).go(1); s.e = .002; waves.push({ s, hard, from: ringAt()[1] }); pop.v = hard ? 1.6 : 1; };
  const draw = () => {
    if (!c) return; c.clearRect(-12, -40, W + 24, H + 60); const [cx, cy, r0] = ringAt(), q = clamp(up.x, 0, 1), r = Math.max(4, r0 * pop.x); c.lineCap = c.lineJoin = 'round';
    waves.forEach((w) => { const v = w.s.x, a = (1 - v) ** 1.4 * (w.hard ? .8 : .6); if (a < .01) return; c.globalAlpha = a; /* it thins out at the top, where the page ends */ const g = c.createLinearGradient(0, -6, 0, 60); g.addColorStop(0, '#3DDC8400'); g.addColorStop(1, G1); c.strokeStyle = g; c.lineWidth = 2 + 7 * (1 - v); c.beginPath(); c.arc(cx, w.from + (cy - w.from) * q, r + v * (w.hard ? H * 1.05 : W * .62), 0, 7); c.stroke(); });
    c.globalAlpha = 1; c.lineWidth = 11 - 3.5 * q; c.strokeStyle = '#26392F'; c.beginPath(); c.arc(cx, cy, r, 0, 7); c.stroke(); const l = clamp(line1.x, 0, 1); if (l > .004) { c.strokeStyle = G1; c.beginPath(); c.arc(cx, cy, r, -Math.PI / 2, -Math.PI / 2 + l * 2 * Math.PI); c.stroke(); }
    const m = Math.max(0, mark.x); if (m > .02) { const k = r / 66, L1 = 28.3, d = m * (L1 + 55.2), a = Math.min(1, d / L1), b = Math.max(0, d - L1) / 55.2; c.lineWidth = 11 * k; c.beginPath(); c.moveTo(cx - 28 * k, cy + 2 * k); c.lineTo(cx + (-28 + 20 * a) * k, cy + (2 + 20 * a) * k); if (b) c.lineTo(cx + (-8 + 37 * b) * k, cy + (22 - 41 * b) * k); c.stroke(); }
    const j = $('.hi-jj', el), s = big1() * 1.72; if (j) { j.style.width = j.style.height = s + 'px'; j.style.transform = `translate(${cx - s / 2}px,${cy - s / 2}px) scale(${Math.max(.01, 1 - q * .9) * (1 + (pop.x - 1) * .6)})`; j.style.opacity = clamp(1 - q * 2.2, 0, 1); j.style.visibility = q > .5 ? 'hidden' : ''; }
  };
  const hide = (v) => [$('.hi-ok>div', el), ...$$('.hi-wd>div', el), $('.hi-fw', el)].forEach((e) => { e.style.visibility = v ? 'hidden' : ''; });
  const step = (d) => { const k = Math.ceil(d / .004) || 1; for (let i = 0; i < k; i++) { all.forEach((s) => s.step(d / k)); waves.forEach((w) => w.s.step(d / k)); } waves = waves.filter((w) => w.s.x < .995); draw(); if (landed) { t += d; if (t > 4) show1((at + 1) % ex.length); } };
  const first = () => { fig = figure($('.hi-fig', el), ex[0].id, { pad: .03 }); };
  /* the second half: the ring goes to its place and everything else comes */
  const land = (quick) => {
    if (landed) return; landed = true; T.forEach(clearTimeout); T = []; line1.go(1); up.go(1); hide(false); first(); const g = (f, ms) => T.push(after(f, quick ? ms * .5 : ms)), h = $('.hi-ok>div', el);
    g(() => { mark.go(1); wave(true); buzz('Finish'); sound('achievement', .7); }, 260); g(() => { if (jump1) { jump1.end(); jump1 = null; } }, 700); h.style.visibility = 'hidden'; g(() => { h.style.visibility = ''; bump(h, .5, .42); }, 420);
    $$('.hi-wd>div', el).forEach((e, i) => { const on1 = e.classList.contains('on'); if (on1) e.classList.remove('on'); arrive([e], { from: 20, wait: quick ? 120 : 420 + i * 30 }); if (on1) g(() => { e.classList.add('on'); bump($('i', e), .3, .36); buzz('Tick'); }, 900 + i * 110); }); arrive([$('.hi-fw', el)], { from: 70, wait: quick ? 200 : 760 }); arrive($$('.hi-fx button', el), { from: 24, gap: 55, wait: quick ? 260 : 900 });
  };
  new ResizeObserver(() => { size(); draw(); }).observe(el); el.addEventListener('pointerdown', () => { if (!landed && was) land(true); });
  return { el, ok: () => true, enter: () => {
    build(); all.forEach((s) => s.set(s === pop ? 1 : 0)); waves = []; landed = false; stop = onward(el, step);
    if (was || still.matches) { [line1, up, mark].forEach((s) => s.set(1)); landed = was = true; first(); arrive([...$$('.hi-wd>div', el), $('.hi-fw', el)], { from: 24, gap: 40 }); draw(); return; }
    was = true; hide(true); jump1 = figure($('.hi-jj', el), 'jumping-jack', { pad: .02 }); T = [after(() => line1.go(1), 260), ...[700, 1500, 2300].map((ms) => after(() => { wave(); buzz('Landing'); }, ms)), after(() => land(), 2900)];
  }, leave: () => { T.forEach(clearTimeout); T = []; for (const g of [fig, jump1]) if (g) g.end(); fig = jump1 = null; if (stop) { stop(); stop = null; } } };
};
