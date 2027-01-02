/* ---- the pages of the introduction alone, from Settings. Where and what belong together: first "Where do you train?", then "What can you use?". Nothing counts before Apply, and then one is back where one came from.
   setup-one {k: 'times' 'where' 'items' 'start' 'hard' 'mode' 'fav' 'easy' 'you', sheet: what the sheet "Your training" was opened with, when one comes from there} */
const ALONE = { times: ['free', ['free']], where: ['items', ['spots', 'items', 'had']], items: ['items', ['spots', 'items', 'had']], hard: ['hard', ['hard']], mode: ['mode', ['mode']], you: ['born', ['born', 'sex', 'h', 'w']], start: ['start', ['start', 'to']], fav: ['fav', ['fav']], easy: ['easy', ['easy', 'keep']] }, SAVED = { times: ['calF', 'Schedule saved'], where: ['mapPin', 'Environment saved'], items: ['mapPin', 'Environment saved'], hard: ['gauge', 'Difficulty saved'], mode: ['timer', 'Saved'], you: ['userF', 'Profile saved'], start: ['stairs', 'Level saved'], fav: ['starF', 'Favourites saved'], easy: ['swap', 'Exercises swapped'] };
const textOf = (f, k) => JSON.stringify(ALONE[k][1].map((q) => (q === 'items' ? f.spots.map((s) => [s, [...f.items[s]].sort()]) : q === 'had' ? 0 : ['fav', 'easy', 'keep'].includes(q) ? [...f[q]].sort() : f[q] ?? null)));
const putFit = (k, from) => { const g = copyFit(from); ALONE[k][1].forEach((q) => { fit1[q] = g[q]; }); (k === 'you' ? ['born', 'height', 'weight', 'sex'] : [ALONE[k][0]]).forEach(fitted); };
const NEXT = `<span class="hi-nx">Next${ic('right', 24)}</span>`, second = (p) => p.kind === 'items' && !!(p.args && p.args.draft); /* the page after "Where" */
page('setup-one', {
  t: ({ k } = {}) => ({ times: 'When are you free?', where: 'Where do you train?', items: 'What can you use?', hard: 'How hard should it be?', mode: 'By sets or by time?', you: 'About you', start: 'Your level', fav: 'Favourite muscles', easy: 'Go easy on' })[k || 'times'],
  make: (p, a) => { a = a || {}; const k = p.kind = a.k || 'times'; p.flow.classList.add('hi-alone'); p.roll.classList.add('hi-full'); p.draft = p.draft || a.draft || copyFit(fit1); p.o = PANES[k]({ f: p.draft, alone: true, say: () => { if (p.pale) p.pale(p.o.ok()); } }); return [p.o.sub, p.o.el]; },
  foot: (a, p) => { const d = keys([p.kind === 'where' ? { t: NEXT, main: 1, tap: () => (p.o.ok() ? go('setup-one', { ...a, k: 'items', draft: p.draft }) : p.o.help()) } : { i: 'done', t: 'Apply', main: 1, tap: () => apply1(p) }]), b = d.firstChild; p.pale = flow(1, (q) => paleKey(b, q)); p.pale(p.o.ok(), true); return d; },
  ready: (p) => { after(() => p.o.enter && p.o.enter(), 60); }, seen: (p) => { p.o.again && p.o.again(); },
  going: (p, a) => { if (p.led && a && a.sheet) sheetBack(() => go('your-training', { ...a.sheet, hit: p.did1 && p.kind })); },
  left: (p) => { lost = null; p.o.leave && p.o.leave(); },
  /* back without Apply: what was changed is not thrown away in silence */
  stay: (p) => {
    if (p.did1 || second(p) || textOf(p.draft, p.kind) === textOf(fit1, p.kind)) { p.led = p.did1 || !second(p); return false; }
    after(() => { if (!sheet) drawer({ t: 'Keep your changes?', make: () => [], foot: () => keys([{ t: 'Discard', tap: () => shut(() => { p.draft = copyFit(fit1); back(); }) }, { t: 'Keep', main: 1, tap: () => shut(() => apply1(p)) }]) }); }, 0); return true;
  },
});
const apply1 = (p) => {
  if (!p.o.ok()) return p.o.help(); if (p.did1 || path.at(-1) !== p) return; const k = p.kind, was = copyFit(fit1), now = copyFit(p.draft), diff = textOf(now, k) !== textOf(was, k); p.did1 = true; /* Undo leads back to the level of now */ if (k === 'start' && now.to) was.to = [level, did]; putFit(k, now); buzz('Set done');
  /* the page "Where" under this one goes too, so that one step leads back */
  const low = second(p) && path[path.indexOf(p) - 1]; if (low && low.id === 'setup-one') { path.splice(path.indexOf(low), 1); p.home = low.home; p.under = low.under; low.under = []; low.gone = true; p.bx = low.bx; low.o.leave && low.o.leave(); low.veil.remove(); low.el.remove(); }
  /* the second tap of a double tap must not reach what lies under this page */ wentBack();
  back(); if (diff && !(p.args && p.args.sheet)) after(() => tell(SAVED[k][0], G1, k === 'easy' && !now.easy.length ? 'Nothing swapped any more' : SAVED[k][1], k === 'start' && now.to ? `You go on at level ${now.to[0]}` : '', () => putFit(k, was), () => putFit(k, now)), 420);
};
