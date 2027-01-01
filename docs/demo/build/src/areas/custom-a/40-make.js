/* ---- a new workout in two steps: which exercises, what is it called. What was picked is kept for the next time */
const draft = { ids: [], n: '' };
const steps1 = (n, from) => { const d = make('<div class="ca-bars"><i><u></u></i><i><u></u></i></div>'); $$('u', d).forEach((u, i) => { const s = new Spring(i < from ? 1 : 0, .5, .9), b = body([s], () => { u.style.transform = `translateX(${(s.x - 1) * 100}%)`; }); b.draw(); after(() => { s.go(i < n ? 1 : 0); wake(b); }, 200); }); return d; };
page('make1', {
  t: 'Which exercises?', ready: seat, seen: seenAgain,
  make: (p) => {
    const s = p.sh = shelf({ ph: 'Search', scroller: () => p.roll, top: () => { p.roll.scrollTop = 0; }, has: (id) => +draft.ids.includes(id), add: (n) => go('ex-create', { name: n, then: (id, x) => { learn(id, x); if (!draft.ids.includes(id)) draft.ids.push(id); s.clear(); p.tray(); } }), tap: (id) => { const i = draft.ids.indexOf(id); i < 0 ? draft.ids.push(id) : draft.ids.splice(i, 1); draft.n = ''; buzz(i < 0 ? 'Set done' : 'Tick'); p.tray(id); } });
    const plus = make(`<button class="ca-sq" data-s=".9" aria-label="New exercise">${ic('plus', 24)}</button>`); plus.onclick = () => go('ex-create', { then: (id, x) => { learn(id, x); if (!draft.ids.includes(id)) draft.ids.push(id); s.clear(); p.tray(); } });
    if (p.hd) p.hd.remove(); p.hd = make('<div class="ca-stay"></div>'); const a = make('<div class="ca-sline"></div>'); a.append(s.find, plus); p.hd.append(steps1(1, 0), a, s.tags); p.roll.before(p.hd); return s.list;
  },
  /* what is picked stands above the key: a tap takes it out again */
  foot: (a, p) => {
    const t = make('<div class="ca-tray"><div></div></div>'), inn = t.firstChild, n = make('<div class="big alt ca-cnt"><span class="rd"></span></div>'), k = make('<button class="big" data-s=".96">Next</button>'), j = make('<div class="join btns2"></div>'), r = rolls($('.rd', n), 30), s = new Spring(draft.ids.length ? 1 : 0, .42, .76), b = body([s], () => { t.style.height = Math.max(0, s.x * 72) + 'px'; t.style.opacity = clamp(s.x * 1.4 - .3, 0, 1); }); b.draw(); j.append(n, k); r(draft.ids.length, true);
    const chip = (id) => { const e = make(`<button data-id="${id}" data-s=".9" aria-label="Remove ${moveOf(id).n}">${pict(id)}</button>`); e.onclick = () => { draft.ids.splice(draft.ids.indexOf(id), 1); draft.n = ''; buzz('Tick'); p.sh.paint(); p.tray(); }; return e; }; inn.append(...draft.ids.map(chip));
    p.tray = () => { [...inn.children].forEach((c) => { if (c.out || draft.ids.includes(c.dataset.id)) return; c.out = true; const w = new Spring(1, .3, 1).go(0), W = c.offsetWidth; wake(body([w], () => { c.style.width = clamp(w.x, 0, 1) * W + 'px'; c.style.marginRight = (w.x - 1) * 4 + 'px'; c.style.opacity = clamp(w.x, 0, 1); }, () => c.remove())); }); draft.ids.filter((id) => ![...inn.children].some((c) => c.dataset.id === id && !c.out)).forEach((id) => { const c = chip(id); inn.append(c); bump(c, .4, .5); inn.parentElement.scrollTo({ left: 1e4, behavior: 'smooth' }); }); s.go(draft.ids.length ? 1 : 0); wake(b); r(draft.ids.length); k.setAttribute('aria-disabled', !draft.ids.length); };
    k.setAttribute('aria-disabled', !draft.ids.length); k.onclick = () => (draft.ids.length ? step1('make2') : buzz('Problem')); return [t, j];
  },
});
page('make2', {
  t: 'What’s it called?', ready: (p) => { seat(p); p.flow.style.minHeight = '100%'; }, seen: seenAgain,
  make: (p) => { const heat = heatOf1({ ex: draft.ids.map((id) => newEx(id)) }), c = make(`<section class="card ca-name"><span class="sub">${count1(draft.ids.length, 'exercise')}</span><input type="text" placeholder="Workout name" autocomplete="off" aria-label="Workout name"></section>`), n = $('input', c); if (!draft.n) draft.n = nameFor(draft.ids); n.value = draft.n; n.oninput = () => { draft.n = n.value; p.ok(); }; n.onkeydown = (k) => { k.stopPropagation(); if (k.key === 'Enter') n.blur(); }; c.append(bodyMap({ heat, high: Math.min(350, phone.clientHeight * .41) })); return [steps1(2, 1), c]; },
  foot: (a, p) => { const k = keys([{ t: 'Save', i: 'done', main: 1, tap: () => { if (!draft.n.trim()) return buzz('Problem'); const w = own.add({ n: draft.n.trim(), ex: [...draft.ids] }); draft.ids = []; draft.n = ''; buzz('Finish'); sound('set_done'); own.changed(); swapAll('mine', { id: w.id }, ['make1', 'make2']); } }], 66); p.ok = () => k.firstChild.setAttribute('aria-disabled', !draft.n.trim()); return k; },
});
/* opens a page in place of the ones named: back then leads at once to what was there before them. The one that is still seen slides away below, and fades if one goes back before that */
const swapAll = (id, args, gone) => {
  go(id, args); const up = path.at(-1), i = path.length - 1; let j = i; while (j && gone.includes(path[j - 1].id)) j--; const out = path.splice(j, i - j); if (!out.length) return;
  const old = out.at(-1), o = new Spring(1, .22, 1), b = body([o], () => { old.el.style.opacity = clamp(o.x, 0, 1); }), base1 = out[0].under; up.under = [...base1, old.el]; base1.forEach((n) => { n.style.visibility = 'hidden'; }); up.home = out[0].home; up.bx = out[0].bx; homes.set(up.top, up.home); out.forEach((p) => { p.under = []; p.gone = true; live.delete(p.b); if (p !== old) { p.veil.remove(); p.el.remove(); } }); old.veil.remove();
  const t0 = performance.now(), see = () => { const here1 = path.includes(up), t = performance.now() - t0; if (!here1 && o.to) { o.go(0); wake(b); } if (here1 ? t < 620 : o.x > .01 && t < 2e3) return void requestAnimationFrame(see); up.under = base1; old.el.remove(); }; see();
};
