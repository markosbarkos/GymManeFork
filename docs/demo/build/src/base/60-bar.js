/* the bar at the bottom */
const TABS = [['home', 'Home', 'house'], ['exercises', 'Exercises', 'lift'], ['health', 'Health', 'heart'], ['food', 'Food', 'food']];
const nav = $('#nav'), pill = $('i', nav), px = new Spring(0, .34, .9), qx = new Spring(0, .34, .9), cx = new Spring(0, .3, .5); let here = 0;
let ink = null;
const wide = () => (nav.clientWidth - 14 - 12) / 4, slot = (i) => (wide() + 4) * i;
const navB = body([px, qx, cx], () => {
  const w = wide(), all = 4 * w + 12, a = Math.max(-3, px.x), b = Math.min(all + 3, Math.max(qx.x, a + 20)), c = cx.x, l = 12 + 16 * clamp(1 - a / w * 1.6, 0, 1), r = 12 + 16 * clamp(1 - (all - b) / w * 1.6, 0, 1);
  const cut = (more) => `inset(${c}px ${all - b + c + more}px ${c}px ${a + c + more}px round ${l}px ${r}px ${r}px ${l}px)`;
  pill.style.clipPath = cut(4); if (ink) ink.style.clipPath = cut(0);
});
const dips = $$('.bl u', nav).map((u) => { const s = new Spring(1, .3, .5), b = body([s], () => { u.style.transform = `scale(${s.x})`; }); return (down) => { s.feel(down ? .14 : .34, down ? 1 : .48).go(down ? .93 : 1); wake(b); }; });
const glide = (i, v) => { const w = wide(), x = slot(i), right = x > px.x + .5; (right ? qx : px).feel(.34, .74); (right ? px : qx).feel(.42, .84); px.go(x, v); qx.go(x + w, v); wake(navB); };
nav.append(...TABS.map(([id, t, i], n) => { const b = make(`<button data-s="1" aria-label="${t}"></button>`); b.onclick = () => tab(id); return b; }));
const words = `<div class="ink" aria-hidden="true">${TABS.map(([, t, i]) => `<span>${ic(i + 'R', 25)}${t}</span>`).join('')}</div>`; nav.append(make(words)); ink = make(words); nav.append(ink);
$$('button', nav).forEach((b, i) => {
  b.addEventListener('pointerdown', () => { buzz('Tick'); if (i === here) { cx.feel(.14, 1).go(2.5); wake(navB); } else dips[i](true); });
  for (const q of ['pointerup', 'pointercancel', 'pointerleave']) b.addEventListener(q, () => { dips[i](false); cx.feel(.32, .45).go(0); wake(navB); });
});
const near = () => clamp(Math.round(px.x / (wide() + 4)), 0, 3);
let from = 0, over = -1, fling = 0;
finger(nav, { axis: 'x', start: () => { from = px.x; over = here; }, move: (dx) => { const w = wide(), most = slot(3), x = from + dx; px.set(x > most ? most + pull(x - most, 12) : Math.max(0, x)); qx.set(x < 0 ? w - pull(-x, 12) : Math.min(most + w, x + w)); wake(navB); if (near() !== over) { over = near(); buzz('Tick'); $$('button', nav).forEach((b, j) => j === over ? b.setAttribute('aria-current', 'page') : b.removeAttribute('aria-current')); } }, end: (v) => { if (v) { const i = clamp(Math.round((px.x + v.vx * .08) / (wide() + 4)), 0, 3); fling = v.vx * .5; tab(TABS[i][0]); } } });
let sub = null;
const tab = (id) => {
  if (path.length) dropPath(); noWait();
  if (picking) endPick();
  if (sub) { const p = sub === 'profile'; sub = null; if (TABS[here][0] === id) { buzz('Tap'); glide(here); if (p) return fly(0); show(id); slideTitle(id, -22); arrive($$('#p-' + id + ' > :not(.top)'), { from: 22, gap: 26 }); return; } }
  const i = TABS.findIndex((x) => x[0] === id), way = Math.sign(i - here), same = i === here; here = i; $$('button', nav).forEach((b, j) => j === i ? b.setAttribute('aria-current', 'page') : b.removeAttribute('aria-current'));
  glide(i, fling || undefined); fling = 0; cx.feel(.32, .45); cx.x = Math.max(cx.x, 2.5); cx.go(0); if (same) return; buzz('Tap'); show(id);
  const p = $('#p-' + id); arrive($$(':scope > :not(.top)', p), { from: 22, gap: 26 }); const h = $('h1', p), x = new Spring(way * 14, .36, .9).go(0); wake(body([x], () => { h.style.translate = x.x + 'px 0'; }, () => { h.style.translate = ''; }));
  if (id === 'health') { const s = new Spring(0, .8, .6).go(.79); wake(body([s], () => $('#ovr').setAttribute('stroke-dasharray', `${238.8 * clamp(s.x, 0, 1)} 239`))); }
};

