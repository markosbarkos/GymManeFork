/* the own photos: three tall ones in a row, or squares by date. The same tiles move from one to the other */
let byDate = 0; const partOf = (d) => (d === D ? 'Today' : d > D - 7 ? 'This week' : say2(d, { month: 'long', ...(dateOf(d).getFullYear() === dateOf(D).getFullYear() || d > D - 120 ? {} : { year: 'numeric' }) }));
const mosaic = ({ open: open1, picks }) => {
  const e = make('<div class="pb-mo"></div>'), T = new Map(), H = new Map(), tall = new Spring(0, .5, .9), pick = new Set(), tb = body([tall], () => { e.style.height = Math.max(0, tall.x) + 'px'; }); let W = 0, mode = false;
  const look = (o) => { const on1 = pick.has(o.p.id); o.m.style.opacity = mode ? 1 : 0; o.m.put(on1); o.s.go(on1 ? .86 : 1); o.n.setAttribute('aria-pressed', on1); wake(o.b); };
  const tile = (p) => {
    const n = make(`<button class="pb-ti" data-s=".96" data-ph="${p.id}" aria-label="Photo, ${near(p.d)}"><img src="${p.src}" alt=""><span class="pb-da">${near(p.d)}</span><span class="pb-ni" hidden>${ic('note-fill', 15)}</span></button>`), m = mark(false), x = new Spring(0, .5, .8), y = new Spring(0, .5, .8), h = new Spring(0, .5, .8), s = new Spring(1, .34, .7), o = { p, n, m, x, y, h, s, fresh: true }; n.append(m); m.style.opacity = 0;
    o.b = body([x, y, h, s], () => { n.style.transform = `translate3d(${x.x}px,${y.x}px,0) scale(${Math.max(0, s.x)})`; n.style.height = h.x + 'px'; }, () => { if (o.off) n.remove(); });
    n.onclick = () => { if (!mode) return open1(p); pick.has(p.id) ? pick.delete(p.id) : pick.add(p.id); look(o); buzz('Tick'); picks(pick); };
    holdFor(n, () => { if (mode) return n.click(); mode = true; pick.add(p.id); T.forEach(look); picks(pick); }); e.append(n); return o;
  };
  const headAt = (part, y) => { let h = H.get(part); if (!h) { const n = make(`<div class="pb-hd">${part}</div>`), a = new Spring(0, .3, 1), q = new Spring(y, .5, .8); h = { a, q, b: body([a, q], () => { n.style.opacity = clamp(a.x, 0, 1); n.style.transform = `translateY(${q.x}px)`; }) }; H.set(part, h); h.b.draw(); e.append(n); } h.a.go(1); h.q.go(y); wake(h.b); };
  const lay = (still1) => {
    if (!W) return; const w = (W - 8) / 3, hh = byDate ? w : w / .72, seen = new Set(), heads = new Set(); let y = 0, i = 0, part = '';
    FREE.forEach((p) => {
      if (byDate && partOf(p.d) !== part) { part = partOf(p.d); if (i) y += hh + 4; i = 0; heads.add(part); headAt(part, y); y += 42; }
      let o = T.get(p.id); if (!o) { o = tile(p); T.set(p.id, o); } seen.add(p.id); o.n.style.width = w + 'px'; $('.pb-ni', o.n).hidden = !p.note; const X = i * (w + 4);
      if (o.fresh || still1) { o.x.set(X); o.y.set(y); o.h.set(hh); if (o.fresh && !still1) { o.s.set(0); o.s.go(1); } o.fresh = false; } else { o.x.go(X); o.y.go(y); o.h.go(hh); } o.b.draw(); wake(o.b); if (++i === 3) { i = 0; y += hh + 4; }
    });
    if (i) y += hh + 4; H.forEach((h, k) => { if (!heads.has(k)) { h.a.go(0); wake(h.b); } });
    T.forEach((o, id) => { if (seen.has(id)) return; T.delete(id); o.off = true; o.s.feel(.28, 1).go(0); o.n.style.pointerEvents = 'none'; wake(o.b); });
    e.classList.toggle('pb-sq', !!byDate); if (still1) tall.set(y); else tall.go(y); tb.draw(); wake(tb);
  };
  new ResizeObserver(() => { const w = e.clientWidth; if (w && w !== W) { const f = !W; W = w; lay(true); if (f) arrive([...T.values()].slice(0, 12).map((o) => o.n), { from: 26, gap: 24 }); } }).observe(e);
  e.put = () => lay(); e.stop = () => { mode = false; pick.clear(); T.forEach(look); }; e.picked = () => (mode ? pick : null); return e;
};
page('photos', {
  t: 'Your photos', keys: (a, p) => { const x = topKey(byDate ? 'grid4' : 'rows2', 'Change the view', () => p.view()), y = topKey('camera', 'Take one', () => p.shoot()); p.k2 = [x, y]; return [x, y]; },
  make: (p) => {
    const f = make('<div class="join pb-f3"><div><span>photos</span></div><div><span>in 30 days</span></div><div><span>days</span></div></div>'), n = [0, 1, 2].map((i) => { const r = rolls('', 40); f.children[i].prepend(r); return r; }), none = pale(paleP(['o1', 'o4', 'o3']), 'Nothing here yet', { t: 'Take one', tap: () => go('photo-source') }); let picking1 = false;
    const face2 = (k, i, l) => { k.innerHTML = ic(i, 25); k.setAttribute('aria-label', l); bump(k.firstChild, .5); }, title = (t) => { p.h1.textContent = t; }, viewKey = () => face2(p.k2[0], byDate ? 'grid4' : 'rows2', 'Change the view');
    const grid = mosaic({ open: (q) => go('photo', { id: q.id }), picks: (s) => { if (!picking1) { picking1 = true; face2(p.k2[0], 'trash', 'Delete'); face2(p.k2[1], 'x', 'Done'); p.k2[0].style.color = R1; buzz('Landing'); } title(s.size ? `${s.size} selected` : 'Pick some'); p.k2[0].style.opacity = s.size ? 1 : .4; } });
    p.stop1 = () => { if (!picking1) return false; picking1 = false; grid.stop(); title('Your photos'); p.k2[0].style.color = p.k2[0].style.opacity = ''; viewKey(); face2(p.k2[1], 'camera', 'Take one'); return true; };
    p.view = () => { if (picking1) { const s = [...grid.picked()]; if (!s.length) return buzz('Problem'); return go('delete-photos-ask', { ids: s }); } byDate = byDate ? 0 : 1; buzz('Tap'); viewKey(); grid.put(); p.glider.to(0); }; p.shoot = () => (picking1 ? p.stop1() : go('photo-source'));
    p.see = () => { const c = FREE.length; n[0].put(c); n[1].put(FREE.filter((x) => x.d > D - 30).length); n[2].put(new Set(FREE.map((x) => x.d)).size); veil1(none, !!c); [f, grid, p.k2[0]].forEach((x) => veil1(x, !c)); if (!c) p.stop1(); grid.put(); }; p.see(); VIEWS.add(p.see); return [none, f, grid];
  },
  stay: (p) => p.stop1(), left: (p) => VIEWS.delete(p.see),
});
door('delete-photos-ask', (o) => { const n = o.ids.length; ask({ t: n === 1 ? 'Delete this photo?' : `Delete ${n} photos?`, yes: 'Delete', bad: 1, f: () => { const p = path.at(-1); if (p && p.stop1) p.stop1(); snaps(() => { FREE = FREE.filter((x) => !o.ids.includes(x.id)); }, ['trash', A1, n === 1 ? 'Photo deleted' : `${n} photos deleted`, '']); } }); });
/* keys beside the phone: what has no visible door, and the very first day */
after(() => { const seen1 = (id) => () => { const q = path.at(-1); sheet || !q || q.id !== id ? go(id) : bump(q.h1, .94, .5); }; tryKey('Pages', { i: 'camera', c: A1, t: 'Your photos', l: 'Your own pictures. Progress photos are in the timeline', goes: 1, f: seen1('photos') }); tryKey('Pages', { i: 'star', c: A1, t: 'Your month', l: 'The month as a story to swipe', goes: 1, f: () => go('recap') }); tryKey('Days', { i: 'camera', c: W1, t: 'No photos yet', l: 'Hides the sample photos and opens the empty page', sw: 1, at: () => !!kept, f: () => { kept ? show1() : hide1(); if (kept && path.at(-1)?.id !== 'photos') go('photos'); } }); pretend({ on: () => (kept && !me.fresh ? 'No photos yet' : ''), off: show1 }); }, 0);
