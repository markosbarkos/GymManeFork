/* a choice in joined keys: the white field glides, like in the bar at the bottom */
const seg = (host, names, at, f) => {
  const n = names.length, px = new Spring(0, .34, .9), qx = new Spring(0, .34, .9); host.className = 'seg'; host.style.setProperty('--n', n);
  const words = `<div class="ink" aria-hidden="true">${names.map((t) => `<span>${t}</span>`).join('')}</div>`; host.innerHTML = `<div class="bl">${'<u></u>'.repeat(n)}</div><i></i>${words}${words}${names.map((t) => `<button data-s="1" aria-label="${t}"></button>`).join('')}`;
  const field = $('i', host), ink = $$('.ink', host)[1], keys = $$('button', host), w = () => (host.clientWidth - 4 * (n - 1)) / n, x0 = (i) => (w() + 4) * i;
  const b = body([px, qx], () => { const W = w(), all = host.clientWidth, a = Math.max(0, px.x), z = Math.min(all, Math.max(qx.x, a + 20)), l = 12 + 13 * clamp(1 - a / W * 1.6, 0, 1), r = 12 + 13 * clamp(1 - (all - z) / W * 1.6, 0, 1); field.style.clipPath = ink.style.clipPath = `inset(0 ${all - z}px 0 ${a}px round ${l}px ${r}px ${r}px ${l}px)`; });
  const mark = () => keys.forEach((k, j) => k.setAttribute('aria-pressed', j === at)), fit = () => { px.set(x0(at)); qx.set(x0(at) + w()); b.draw(); };
  const go = (i) => { const right = i > at; at = i; (right ? qx : px).feel(.34, .74); (right ? px : qx).feel(.42, .84); px.go(x0(i)); qx.go(x0(i) + w()); wake(b); mark(); };
  keys.forEach((k, i) => { const u = $$('u', host)[i], s = new Spring(1, .3, .5), d = body([s], () => { u.style.transform = `scale(${s.x})`; }); k.addEventListener('pointerdown', () => { if (i !== at) { s.feel(.14, 1).go(.93); wake(d); } }); for (const q of ['pointerup', 'pointercancel', 'pointerleave']) k.addEventListener(q, () => { s.feel(.34, .48).go(1); wake(d); }); k.onclick = () => { if (i === at) return; buzz('Tap'); go(i); f(i); }; });
  mark(); fit(); return { fit, set: go };
};
