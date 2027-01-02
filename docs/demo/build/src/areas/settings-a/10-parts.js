/* what these pages keep. Everything lives in "me", so that other pages can read it, and news1(name) tells them */
const START = {
  look: 'Dark', bg: 'Dots', photo: '', dark: 1, icon: 'default', text: 1, tall: 'in', weekStart: 0, dayStart: 'auto', calendar: 0, mapLabels: true, ai: true,
  perf: { blur: true, fine: false, hz: true, calm: false, plain: false },
  rest: 0, restEx: 0, restSide: 0, restIn: 20, step: { lb: 5, kg: 2.5 }, up: 0, light: 0, monitor: '', tune: true, effort: 0, tiles: {}, smallBody: true, several: false, harder: true,
};
for (const k in START) if (!(k in me)) me[k] = START[k];
const put1 = (k, v) => { me[k] = v; news1(k, v); };
/* the question before something that is gone for good: its key is red */
const askBad = (o) => { const s = ask({ ...o, bad: 1 }); $$('.sfoot .big', s.el).at(-1).classList.add('sa-bad'); return s; };
/* a key that runs on while it is held, faster and faster */
const running = (b, f) => { let t = 0, ran = false; const no = () => clearTimeout(t); b.addEventListener('pointerdown', () => { ran = false; let w = 130; const next = () => { ran = true; f(); w = Math.max(38, w * .9); t = setTimeout(next, w); }; no(); t = setTimeout(next, 420); }); for (const q of ['pointerup', 'pointercancel', 'pointerleave']) b.addEventListener(q, no); b.onclick = () => { if (!ran) f(); ran = false; }; };
const esc = (t) => t.replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
const short = (n) => String(+n.toFixed(2));

/* a white frame that glides from one tile to the next. at -1: none of them */
const framed = (host, at = 0) => {
  const f = make('<i class="sa-fr"></i>'), L = new Spring(0, .36, .86), T = new Spring(0, .36, .86), w = new Spring(0, .36, .86), h = new Spring(0, .36, .86), o = new Spring(0, .24, 1), r = [0, 0, 0, 0].map(() => new Spring(0, .34, 1)); let now = at; host.classList.add('sa-rel'); host.append(f);
  const b = body([L, T, w, h, o, ...r], () => { f.style.cssText = `left:${L.x}px;top:${T.x}px;width:${w.x}px;height:${h.x}px;opacity:${clamp(o.x, 0, 1)};border-radius:${r.map((s) => Math.max(0, s.x) + 'px').join(' ')}`; });
  const cells = () => [...host.children].filter((e) => e.tagName === 'BUTTON'), aim = (jump) => { const c = cells()[now]; cells().forEach((e, i) => e.setAttribute('aria-pressed', i === now)); o.go(c ? 1 : 0); if (c) { const q = getComputedStyle(c), g = [c.offsetLeft, c.offsetTop, c.offsetWidth, c.offsetHeight], R = ['TopLeft', 'TopRight', 'BottomRight', 'BottomLeft'].map((k) => parseFloat(q[`border${k}Radius`])); [L, T, w, h].forEach((s, i) => (jump || o.x < .05 ? s.set(g[i]) : s.go(g[i]))); r.forEach((s, i) => (jump || o.x < .05 ? s.set(R[i]) : s.go(R[i]))); if (jump) o.set(1); } jump ? b.draw() : wake(b); };
  new ResizeObserver(() => aim(true)).observe(host); host.put = (i) => { now = i; aim(); }; return host;
};
/* an on/off tile: three of them stand side by side */
const tog = ({ i, c = W1, t, at, f }) => {
  const e = make(`<button class="sa-tog" role="switch" aria-checked="${!!at}" aria-label="${t}" data-s=".95"><span class="sa-tt"><span class="dot">${ic(i, 23)}</span><span class="tg"><i></i></span></span><b>${t}</b></button>`), d = $('.dot', e), n = $('.tg i', e), x = new Spring(at ? 18 : 0, .36, .58), w = new Spring(20, .28, .7), q = new Spring(at ? 1 : 0, .34, 1);
  const from = [163, 168, 165], to = rgb(c), b = body([x, w, q], () => { const g = clamp(q.x, 0, 1); n.style.width = w.x + 'px'; n.style.transform = `translateX(${x.x - (x.to ? w.x - 20 : 0)}px)`; d.style.color = mix(from, to, g); d.style.background = mix(from, to, g).replace(')', ',.18)'); }); b.draw();
  e.addEventListener('pointerdown', () => { w.go(25); wake(b); }); for (const k of ['pointerup', 'pointercancel', 'pointerleave']) e.addEventListener(k, () => { w.go(20); wake(b); });
  e.put = (v) => { at = v; e.setAttribute('aria-checked', at); x.go(at ? 18 : 0); q.go(at ? 1 : 0); wake(b); }; e.onclick = () => { e.put(!at); bump(d, .8, .45); f && f(at); buzz('Tick'); }; return e;
};
const togs = (list) => { const d = make(`<div class="sa-togs" style="--n:${list.length}"></div>`); d.append(...list.map(tog)); return d; };
/* a row with the whole choice in it: two or three short words */
const line1 = ({ names, at, f, w = 132, ...o }) => { const e = row({ ...o, end: `<div class="sa-in" style="--w:${w}px"><div></div></div>` }), s = seg($('.sa-in>div', e), names, at, f); new ResizeObserver(() => s.fit()).observe($('.sa-in', e)); e.put = (i) => s.set(i); return e; };
/* "?" in the head of a sheet: the words that explain open below it */
const asked = (t) => { const p = make(`<div class="sa-help"><p class="say">${t}</p></div>`), s = new Spring(0, .42, .8); let up = false; const b = body([s], () => { p.style.height = Math.max(0, s.x) * p.firstChild.offsetHeight + 'px'; p.style.opacity = clamp(s.x, 0, 1); }); b.draw(); const k = make(`<button class="ik sa-q" data-s=".88" aria-label="What is that?" aria-expanded="false">${ic('help', 20)}</button>`); k.onclick = () => { up = !up; k.setAttribute('aria-expanded', up); const was = sheet && sheet.el.offsetHeight; s.go(up ? 1 : 0); wake(b); buzz('Tick'); if (sheet && was) after(() => sheet && (sheet.H = sheet.el.offsetHeight + 14), 500); }; return [k, p]; };
/* a small drawing of what a choice does: bars of two parts, [solid, light], that grow when they come */
const sketch = (xs, w = 11, h = 38) => `<span class="sa-sk"><svg width="${xs.length * w - 3}" height="${h}" fill="currentColor" aria-hidden="true">${xs.map(([a, b = 0], i) => `<rect x="${i * w}" y="${h - a}" width="${w - 3}" height="${a}" rx="2.5"/>${b ? `<rect x="${i * w}" y="${h - a - b - 2}" width="${w - 3}" height="${b}" rx="2.5" opacity=".38"/>` : ''}`).join('')}</svg></span>`;
const grow1 = (host) => $$('.sa-sk svg', host).forEach((v, i) => { const s = new Spring(0, .55, .62), b = body([s], () => { v.style.transform = `scaleY(${Math.max(0, s.x)})`; }); v.style.transformOrigin = '50% 100%'; b.draw(); after(() => { s.go(1); wake(b); }, 200 + i * 60); });
/* one choice: a tap takes it and closes. help: behind the "?". line: what it does, always seen */
const choose = ({ t, list, at, help, line, f }) => { const [k, p] = help ? asked(help) : []; return drawer({ t, right: k, make: (s) => { const xs = oneOf(list.map((o) => ({ ...o, end: o.pic })), at, (v) => { f(v); after(() => sheet === s && s.close(), 190); }); grow1(xs); return [line ? make(`<p class="say sa-line">${line}</p>`) : p, xs]; } }); };
door('choice', choose);
/* a row that shows its choice. names: what stands at the right if it is shorter than in the sheet */
const choiceRow = ({ list, at, help, line, more, f, names, sub, ...o }) => { const word1 = (k) => (names && names[k]) || (list.find((x) => x.k === k) || {}).t; const e = row({ ...o, l: sub ? sub(at) || ' ' : line || '', v: word1(at), tap: () => choose({ t: o.t, list, at, help, line: more || line, f: (k) => { at = k; const v = $('.v', e); v.textContent = word1(k); bump(v, .8, .6); if (sub) paint(); f(k); } }) }), paint = () => { const l = $('b+span', e); l.textContent = sub(at) || ''; l.hidden = !sub(at); }; if (sub) paint(); return e; };
/* rows glide to their new places, new ones come in */
const flow2 = (host, list) => { const was = new Map([...host.children].map((e) => [e, e.offsetTop])); host.replaceChildren(...list); if (!was.size) return arrive(list.slice(0, 12), { from: 18, gap: 22 }); const fresh = []; list.forEach((e) => { if (!was.has(e)) return fresh.push(e); const d = was.get(e) - e.offsetTop, s = e.sy1 || (e.sy1 = new Spring(0, .36, .9)); s.x += d; if (!s.x) return; s.go(0); wake(e.sb1 || (e.sb1 = body([s], () => { e.style.transform = `translateY(${s.x}px)`; }, () => { e.style.transform = ''; }))); }); arrive(fresh, { from: 12, gap: 16 }); };
/* words that change in place */
const say2 = (e, h) => { if (e.now1 === h) return; const first = e.now1 === undefined; e.now1 = h; if (first) { e.innerHTML = h; return; } const s = new Spring(1, .15, 1).go(0), b = body([s], () => { e.style.opacity = clamp(s.x, 0, 1); }, () => { e.innerHTML = h; const o = new Spring(0, .3, 1).go(1), y = new Spring(12, .36, .7).go(0); wake(body([o, y], () => { e.style.opacity = clamp(o.x, 0, 1); e.style.translate = `0 ${y.x}px`; }, () => { e.style.opacity = e.style.translate = ''; })); }); wake(b); };
/* a row that was looked for: the page glides to it and the row answers */
const point = (e, p) => { const f = e.closest('.fo'), h = f && $('button[aria-expanded]', f); if (h && h !== e && h.getAttribute('aria-expanded') === 'false') f.put(true); after(() => { const r = p.roll; p.glider.to(e.getBoundingClientRect().top - r.getBoundingClientRect().top + r.scrollTop - r.clientHeight * .36); after(() => { const four = e.closest('.sa-four'); if (four) e.click(); const i = make('<i class="sa-lit"></i>'), s = new Spring(.3, 1.1, 1).go(0); e.style.position = 'relative'; e.append(i); bump(e, .94, .4); buzz('Tick'); wake(body([s], () => { i.style.opacity = Math.max(0, s.x); }, () => i.remove())); }, 420); }, h ? 320 : 30); };
const seek = (id, text, args) => { go(id, args); if (!text) return; after(() => { const p = path.at(-1); if (!p || p.id !== id) return; const q = text.toLowerCase(), all = $$('button,.row,.sa-hero', p.flow), e = all.find((n) => (n.getAttribute('aria-label') || $('b', n)?.textContent || '').toLowerCase() === q) || all.find((n) => n.textContent.toLowerCase().includes(q)); if (e) point(e, p); }, 520); };
/* a window of the phone itself: says which one, and gives what it would give */
const ofPhone = (t, list, foot) => drawer({ t, right: make('<span class="sub sa-os">Your phone</span>'), make: () => pile(list), foot });
