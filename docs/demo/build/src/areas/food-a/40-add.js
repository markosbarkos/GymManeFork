/* ---- food: adding. The page "add" is search, the usual foods and everything there is; with pick it gives the food back instead of logging it */
const USUAL = { breakfast: ['egg', 'banana', 'bread', 'greek-yogurt', 'apple', '2-milk', 'peanut-butter', 'orange'], lunch: ['chicken-breast', 'rice', 'avocado', 'bread', 'canned-tuna-water', 'tomato', 'apple', 'pasta'], dinner: ['salmon', 'potato', 'egg', 'broccoli', 'ground-beef', 'spinach', 'rice', 'greek-yogurt'], snacks: ['banana', 'apple', 'greek-yogurt', 'almonds', 'dark-chocolate', 'rice-cakes', 'peanut-butter', 'skyr'] };
const allFoods = () => [...ALLF.values()].filter((f) => !f.arch);
/* finds from the start of words, and forgives one wrong letter */
const near3 = (a, b) => { if (Math.abs(a.length - b.length) > 1) return false; let i = 0, j = 0, n = 0; while (i < a.length && j < b.length) { if (a[i] === b[j]) { i++; j++; continue; } if (n++) return false; if (a.length > b.length) i++; else if (b.length > a.length) j++; else { i++; j++; } } return n + a.length - i + b.length - j < 2; };
const score = (q, n, more = '') => { const W = `${n} ${more}`.toLowerCase().split(/[\s,()]+/), own = n.toLowerCase().split(/\s+/).length; let s = 0; for (const t of q.split(/\s+/)) { const i = W.findIndex((w) => w.startsWith(t)), j = i < 0 && t.length > 3 ? W.findIndex((w) => near3(w.slice(0, t.length + (w.length > t.length ? 0 : 0)), t) || near3(w, t)) : -1; if (i < 0 && j < 0) return 0; s += i >= 0 ? (i < own ? 10 - i : 3) : 2; } return s + 3 / (own + 1); };
const found = (q, xs, more) => xs.map((x) => [score(q, x.n, more(x)), x]).filter((x) => x[0]).sort((a, b) => b[0] - a[0]).map((x) => x[1]);
const dishes = () => [...DISH.values()].filter((d) => !d.arch), dishLine = (d) => { const s = dishSum(d); return `${kcals(s.k)} · ${Math.round(s.p)} g<i class="fa-w"> protein</i>${d.min ? ` · ${d.min} min` : ''}`; };
const AI1 = () => me.ai !== false;
/* a group of foods as a picture */
const catKey = (x, at) => { const f = !x.img && allFoods().find((y) => y.cat === x.k); return make(`<button data-s=".92" aria-pressed="${at}">${x.d ? plateOf(DISH.get(x.d), 52) : x.img ? `<img src="img/${x.img}.webp" alt="">` : f ? foodImg(f, 52) : `<span class="fa-no">${ic(x.i || 'folder-simple-fill', 26)}</span>`}<span${x.t.length > 9 ? ' style="font-size:12px"' : ''}>${esc(x.t)}</span></button>`); };

page('add', {
  t: (a) => (a && a.pick ? 'Add ingredient' : 'Add food'),
  make(p, a) {
    a = p.args = a || {}; a.meal = a.meal || openMeal(); a.d = a.d ?? F.at; if (!a.pick && a.d !== D) p.h1.append(make(`<span class="fa-day">${dayS(a.d)}</span>`)); const s = p.s = p.s || { long: !!a.pick || !!a.cat, q: a.q || '', cat: a.cat || null, star: false, n: {}, log: {} }, place = make('<div class="fa-add"></div>');
    /* one portion more or less, without a message: the badge counts. History keeps one line for each food */
    const more = (f, by) => {
      const L = s.log[f.id + a.meal] = s.log[f.id + a.meal] || { es: [] }, d = a.d, meal = a.meal; if (by > 0) { const e = mk(f.id, portionOf(f), { meal }); L.es.push(e); put1(d, [e]); lastMeal = { k: meal, at: Date.now() }; } else { const e = L.es.pop(); if (e) take1(d, [e]); }
      if (L.h) past = past.filter((h) => h !== L.h); const es = [...L.es]; L.h = es.length ? note('food', O1, f.n, `${kcals(addUp(es).k)}, ${mealT(meal)}`, () => take1(d, es), () => put1(d, es)) : null;
    };
    const count = (f) => { const L = s.log[f.id + a.meal]; return L ? L.es.filter((e) => day(a.d).includes(e)).length : 0; };
    const tile = (f) => {
      const g = portionOf(f), quick = easy(f) && !a.pick, e = make(`<div class="fa-t${f.arch ? ' arch' : ''}"><button class="fa-hit" data-s=".93" data-p=".fa-t" aria-label="${esc(f.n)}"></button>${foodImg(f, 58)}<b>${esc(f.n)}</b><span>${quick || easy(f) ? en(f.k * g / 100) : `${en(f.k)} <small>/ ${me.unit === 'lb' ? '3.5 oz' : '100 g'}</small>`}</span><button class="fa-n" data-s=".85" aria-label="One less"></button></div>`), b = $('.fa-n', e), z = new Spring(0, .36, .46), zb = body([z], () => { b.style.scale = Math.max(0, z.x); b.style.visibility = z.x < .02 ? 'hidden' : ''; }), show1 = (still) => { const n = count(f); if (n) b.textContent = n; if (still) z.set(n ? 1 : 0); else { z.v = n ? 5 : 0; z.go(n ? 1 : 0); } still ? zb.draw() : wake(zb); }; show1(true); (p.badges = p.badges || []).push(() => e.isConnected && show1());
      const log1 = () => go('food-log', { f: f.id, meal: a.meal, d: a.d, pick: a.pick && ((g1, ck, id = f.id) => { a.pick([[id, g1, null, ck]]); back(); }) });
      tie($('.fa-hit', e), { tap: () => { if (!quick) return log1(); more(f, 1); bump($('img,.fa-no', e), .7); buzz('Tap'); show1(); }, hold: () => (easy(f) ? log1() : go('food-info', { f: f.id, meal: a.meal, d: a.d })) }); b.onclick = (k) => { k.stopPropagation(); more(f, -1); buzz('Tick'); show1(); }; return e;
    };
    /* four in a row. Up to three share the whole width, and a corner is round where nothing stands beside it */
    const grid = (fs) => { const n = fs.length, w = Math.min(4, n), g = make(`<div class="fa-g n${w}"></div>`), low1 = Math.floor((n - 1) / w) * w; g.append(...fs.map((f, i) => { const e = tile(f), r = (y) => (y ? '30px ' : '12px '); e.style.borderRadius = r(!i) + r(i === w - 1) + r(i === n - 1 || i === low1 - 1 && n % w) + r(i === low1); return e; })); return g; };
    const dishRow = (d) => row2({ pre: plateOf(d, 56), t: esc(d.n), l: dishLine(d), say: d.n, tap: () => (a.pick ? (a.pick(items4(d)), back()) : go('recipe', { d: d.id, meal: a.meal, day: a.d })), ends: [plusEnd(() => { if (a.pick) { a.pick(items4(d)); return back(); } logDish(d, { meal: a.meal, d: a.d }); })] });
    const mineF = (c) => allFoods().filter((f) => f.own && (!c || f.cat === c)), archF = () => [...ALLF.values()].filter((f) => f.own && f.arch);
    const recent = () => [...new Set([0, 1, 2, 3].flatMap((i) => day(D - i).map((e) => e.f).filter(Boolean)))].slice(0, 12).map((id) => ALLF.get(id)).filter(Boolean);
    const usual = () => { const ids = (USUAL[a.meal] || USUAL.snacks); return (s.star ? [...F.star].map((id) => ALLF.get(id)) : ids.map((id) => ALLF.get(id))).filter((f) => f && !f.arch); };
    const quick2 = { t: 'Quick add', i: 'lightning', tap: () => go('quick', { meal: a.meal, d: a.d }) }, news2 = () => keys([{ t: 'New food', i: 'plus', tap: () => go('food-edit', { meal: a.meal, d: a.d }) }, !a.pick && quick2]);
    const groupsRow = () => { const c = make('<div class="cps fa-cs"></div>'), all = [!a.pick && { k: 'dishes', t: 'Dishes', d: 'chicken-rice-broccoli' }, ...CATS, ...F.own].filter(Boolean); c.append(...all.map((x) => { const b = catKey(x, s.cat === x.k); return tie(b, { tap: () => { s.cat = s.cat === x.k ? null : x.k; buzz('Tick'); if (s.q) { s.q = srch.input.value = ''; $('button:last-child', srch).hidden = true; } p.lit(); list(); }, hold: F.own.includes(x) ? () => go('food-group-menu', { cat: x, then: () => { s.cat = null; draw(); } }) : null }); })); p.lit = () => [...c.children].forEach((y, i) => y.setAttribute('aria-pressed', s.cat === all[i].k)); c.scrollLeft = s.cx || 0; c.onscroll = () => { s.cx = c.scrollLeft; }; return c; };
    /* what the list shows: the usual ones, one group, or what was found */
    const askAI = (a1) => pile([row({ i: 'spark', c: V1, t: 'Ask an AI', tap: () => go('ai-meal', a1) })]), none = (v) => requestAnimationFrame(() => { if (p.foot) p.foot.hidden = v; });
    const listOf = () => {
      none(false);
      if (s.q) {
        const fs = found(s.q, allFoods(), (f) => f.aka + ' ' + (CATS.find((c) => c.k === f.cat) || {}).t), ds = found(s.q, dishes(), (d) => d.items.map(([id]) => ALLF.get(id).n).join(' ')), own = ds.filter((d) => d.own), ready1 = ds.filter((d) => !d.own).slice(0, 12), first = ready1.length && !fs.some((f) => f.n.toLowerCase().startsWith(s.q)) && ready1[0].n.toLowerCase().startsWith(s.q);
        if (!fs.length && !ds.length) { none(true); return [empty1('find', `Nothing for “${esc(s.q)}”`), keys([!a.pick && quick2, { t: 'Create it', i: 'plus', main: 1, grow: 1.2, tap: () => go('food-edit', { n: s.q[0].toUpperCase() + s.q.slice(1), meal: a.meal, d: a.d }) }])]; }
        const A = fs.length ? grid(fs.slice(0, 8)) : null, B = [own.length ? group('Saved meals', own.map(dishRow)) : null, ready1.length ? group('Dishes', ready1.map(dishRow)) : null]; return [first ? B : A, first ? A : B, fs.length > 8 ? [lab('More foods', fs.length - 8), grid(fs.slice(8, 40))] : null, news2()];
      }
      if (s.cat === 'dishes') { const ks = a.meal === 'breakfast' ? [0, 1, 2, 3] : a.meal === 'snacks' ? [2, 3, 0, 1] : [1, 0, 2, 3]; return ks.map((i) => { const xs = dishes().filter((d) => d.kind === KIND[i][0] && !d.own); return group(KIND[i][1], xs.map(dishRow), xs.length); }); }
      if (s.cat) { const c = [...CATS, ...F.own].find((x) => x.k === s.cat) || {}, xs = allFoods().filter((f) => f.cat === s.cat && !f.own), own = mineF(s.cat); return [own.length ? [lab('My foods'), grid(own)] : null, xs.length ? [lab(c.t, xs.length), grid(xs)] : null, !xs.length && !own.length ? empty1('bowl-food-fill', 'No foods yet') : null, news2()]; }
      const ar = archF(), ad = a.pick ? dishes().filter((d) => d.own) : []; if (a.pick) return [AI1() ? askAI({ pick: (xs) => { a.pick(xs); p.got = true; } }) : null, ad.length ? group('Saved meals', ad.map(dishRow)) : null, lab('My foods'), grid(mineF()), lab('Recent'), grid(recent()), news2()];
      return [grid(usual()), lab('My foods'), grid(mineF()), ar.length ? fold({ i: 'archive-fill', c: W1, t: 'Archived', v: ar.length }, [grid(ar)]) : null, news2()];
    };
    const srch = search(a.pick ? 'Search foods' : 'What did you eat?', (q) => { s.q = q; if (q && s.cat) { s.cat = null; p.lit && p.lit(); } if (!s.long) { s.long = true; s.text = srch.input.value; draw(true); } else list(); }), bar1 = make('<div class="join fa-sr"></div>'), lead = make(`<button class="fa-ld" data-s=".85" aria-label="Back to the usual foods">${ic('back', 22)}</button>`); srch.input.value = s.q; $('button', srch).hidden = !s.q; srch.prepend(lead);
    srch.input.onfocus = () => { if (!s.long) { s.long = true; draw(true); } }; lead.onclick = (e) => { e.preventDefault(); short1(); };
    const cam = make(`<button data-s=".93" aria-label="Photo with AI">${ic('camera', 24)}</button>`), code = make(`<button data-s=".93" aria-label="Scan a barcode">${ic('barcode', 24)}</button>`); cam.onclick = () => go('ai-photo', { meal: a.meal, d: a.d }); code.onclick = () => go('scanner', { meal: a.meal, d: a.d }); bar1.append(srch, ...(a.pick ? [] : [AI1() && cam, code].filter(Boolean)));
    const short1 = p.short = () => { s.long = false; s.q = ''; s.cat = null; srch.input.value = ''; $('button:last-child', srch).hidden = true; srch.input.blur(); buzz('Tick'); draw(true); };
    const keysRow = a.pick ? null : mealKeys(a.meal, (k) => { a.meal = k; draw(); }); let listEl;
    const list = () => { const xs = els(listOf()); listEl.replaceChildren(...xs); arrive(xs.slice(0, 6), { from: 14, gap: 22 }); };
    const draw = (turn) => { p.badges = []; bar1.classList.toggle('long', s.long && !a.pick); listEl = make('<div class="fa-l"></div>'); const top = s.long ? [groupsRow(), listEl] : [grid(usual()), s.star && !usual().length ? empty1('star-line', 'No favorites yet') : null, pair2, AI1() ? askAI({ meal: a.meal, d: a.d }) : null]; none(false); place.replaceChildren(...els(top)); arrive(els(top).filter((x) => x !== listEl), { from: turn ? 20 : 12, gap: 24 }); if (s.long) list(); };
    const pair2 = keys([{ t: 'Favorites', i: 'star-line', tap: (e) => { s.star = !s.star; e.classList.toggle('on', s.star); draw(); } }, { t: 'Saved meals', i: 'bookmark-simple', tap: () => go('saved', { meal: a.meal, d: a.d }) }]); pair2.firstChild.classList.toggle('on', s.star);
    p.draw1 = draw;
    draw(); return [keysRow, bar1, place];
  },
  foot: (a) => (a && a.pick ? null : keys([{ t: 'Done', main: 1, tap: () => back() }])),
  stay: (p) => { if (p.s.long && !p.args.pick && !p.args.cat) { p.short(); return true; } return false; },
  seen: (p) => { if (p.got) { p.got = false; return after(() => path.at(-1) === p && back(), 500); } p.draw1 && p.draw1(); },
});

PAINT.push(() => { const p = path.at(-1); if (p && p.id === 'add' && p.badges) p.badges.forEach((f) => f()); });

/* saved meals: the own ones, the last days, all dishes, a new one */
page('saved', { t: 'Saved meals', make: (p, a) => {
  const meal = a && a.meal || openMeal(), d = a && a.d != null ? a.d : F.at, own = dishes().filter((q) => q.own), ar = [...DISH.values()].filter((q) => q.own && q.arch), line = (q) => `${kcals(dishSum(q).k)} · ${q.items.length} food${q.items.length === 1 ? '' : 's'}`, r1 = (q) => row2({ pre: plateOf(q, 60), t: esc(q.n), l: line(q), say: q.n, tap: () => go('recipe', { d: q.id, meal, day: d }), ends: [plusEnd(() => logDish(q, { meal, d }))] });
  const last = []; for (let x = d - 1; x > d - 8 && last.length < 2; x--) { const es = dayOf(x, meal); if (x <= D && es.length) last.push([x, es]); }
  /* each meal is its plate. The plus logs it, a tap opens it */
  const g = make('<div class="fa-sg"></div>'), card = (q) => { const e = make(`<div><button class="fa-hit" data-s=".96" data-p="div" aria-label="${esc(q.n)}"></button>${plateOf(q, 100)}<b>${esc(q.n)}</b><span class="sub">${line(q)}</span><button class="dot" data-s=".86" aria-label="Add ${esc(q.n)}">${ic('plus', 24)}</button></div>`); $('.fa-hit', e).onclick = () => go('recipe', { d: q.id, meal, day: d }); $('.dot', e).onclick = () => { bump($('.fa-pl', e), .8); logDish(q, { meal, d }); }; return e; }, new1 = tie(make(`<button class="new" data-s=".96">${ic('plus', 30)}<b>Create my dish</b></button>`), { go: 'dish-edit', args: {} });
  if (own.length % 2 === 0) new1.classList.add('wide'); g.append(...own.map(card), new1); return [g, last.length ? group('Again', last.map(([x, es]) => row2({ pre: plate(es, 60), t: `${dayWord(x)}`, l: `${mealT(meal)} · ${kcals(addUp(es).k)}`, say: dayWord(x), tap: () => copyMeal(es, meal, d), ends: [{ ...plusEnd(() => copyMeal(es, meal, d)), i: 'plus' }] }))) : null,
    pile([row({ i: 'bowl-food-fill', c: O1, t: 'Ready meals and shakes', v: dishes().filter((q) => !q.own).length, tap: () => go('add', { meal, d, cat: 'dishes' }) })]), ar.length ? fold({ i: 'archive-fill', c: W1, t: 'Archived', v: ar.length }, [pile(ar.map(r1))]) : null];
}, seen: (p) => p.again() });
const copyMeal = (es, meal, d) => { const xs = es.map((e) => ({ ...e, u: uid++, meal, at: undefined })); act('copy-fill', `${xs.length} foods copied`, mealT(meal), () => put1(d, xs), () => take1(d, xs)); };

/* an own group of foods */
door('food-group-menu', (a) => { a = a && a.cat ? a : { cat: F.own[0] || { k: '', t: 'Group' } }; const n = allFoods().filter((f) => f.cat === a.cat.k).length, again = () => a.then && a.then(); return menu([{ i: 'pencil-simple-fill', c: W1, t: 'Rename', stay: 1, tap: () => nameIt({ t: 'Rename', v: a.cat.t, f: (t) => { a.cat.t = t; again(); } }) }, { i: 'trash-fill', bad: 1, t: 'Delete', stay: 1, tap: () => ask({ t: `Delete ${esc(a.cat.t)}?`, l: 'Your foods stay, only the group goes.', yes: 'Delete', bad: 1, f: () => { F.own = F.own.filter((c) => c !== a.cat); again(); tell('trash-fill', R1, 'Group deleted', esc(a.cat.t)); } }) }], `${esc(a.cat.t)}<small class="fa-sm">${n} food${n === 1 ? '' : 's'}</small>`); });

/* everything one food has, for 100 g */
const tableOf = (f, edit) => { const rs = [['Calories', f.k, ''], ['Protein', f.p, 'g', '#FFD166'], ['Carbs', f.c, 'g', '#FF9E6B'], ['Fat', f.f, 'g', '#C98B6B'], ['Fiber', f.fi, 'g'], ['Sugar', f.su, 'g'], ['Sodium', f.na, 'mg'], ['Cholesterol', f.ch, 'mg'], ['Iron', f.ir, 'mg'], ['Potassium', f.ka, 'mg']].filter((x) => x[1] > 0); return [make(`<div class="fa-tb">${rs.map(([t, v, u, c]) => `<div><span>${c ? `<i style="background:${c}"></i>` : ''}${t}</span><b>${t === 'Calories' ? kcals(v) : `${d1(v)} ${u}`}</b></div>`).join('')}</div>`), edit && keys([{ t: f.own ? 'Edit food' : 'Edit values', i: 'pencil-simple', tap: edit }], 52)]; };
/* three colours in one bar: where the calories come from */
const PCF = [['Protein', '#FFD166', (s) => s.p * 4], ['Carbs', '#FF9E6B', (s) => s.c * 4], ['Fat', '#C77B58', (s) => s.f * 9]];
const split3 = (parts, fmt) => { const d = make(`<div class="fa-3"><div class="fa-bb">${parts.map((p) => `<i style="background:${p[1]}"></i>`).join('')}</div><div class="fa-lg">${parts.map((p) => `<span><em><i style="background:${p[1]}"></i>${p[0]}</em><b></b></span>`).join('')}</div></div>`), S = parts.map(() => new Spring(0, .6, .8)), I = $$('.fa-bb i', d), B = $$('.fa-lg b', d), b = body(S, () => S.forEach((s, i) => { I[i].style.flexGrow = Math.max(.0001, s.x); })); b.draw(); d.put = (vs, still) => { const all = vs.reduce((a, v) => a + v, 0) || 1; vs.forEach((v, i) => { I[i].hidden = false; S[i].go(v / all); B[i].textContent = fmt ? fmt(v, i) : `${Math.round(v / all * 100)}%`; }); wake(b); }; return d; };

/* the amount of one food, then into a meal */
const headPic = (f, l, r, s = 132) => { const d = make(`<div class="fa-hp"><span class="l"></span>${foodImg(f, s)}<span class="r"></span></div>`); l && $('.l', d).append(l); r && $('.r', d).append(r); const im = $('img,.fa-no', d); after(() => bump(im, .72, .5), 40); return d; };
/* picture and name on top of a sheet. On a low phone they stand side by side, so that the numbers below are in sight */
const topOf = (f, l, r, nw, s) => { if (!small1()) return [headPic(f, l, r, s), nw]; const d = make(`<div class="fa-hp low">${foodImg(f, 68)}</div>`), why = $('.fa-rm', nw); d.append(...[nw, l, r].filter(Boolean)); after(() => bump(d.firstChild, .72, .5), 40); return [d, why]; };
const roundKey = (i, label, tap) => { const e = make(`<button class="ik fa-sr2" data-s=".85" aria-label="${label}">${ic(i, 26)}</button>`); e.onclick = tap; return e; };
/* the bar of the day: what is eaten, and what this portion adds */
const dayBar = (d, was = 0) => { const e = make('<div class="fa-db"><div class="fa-bb"><i class="a"></i><i class="b"></i></div><div class="two3"><span></span><b></b></div></div>'), a = new Spring(0, .5, .8), b = new Spring(0, .5, .8), B = body([a, b], () => { $('.a', e).style.width = clamp(a.x, 0, 1) * 100 + '%'; $('.b', e).style.width = clamp(b.x, 0, 1) * 100 + '%'; }); B.draw(); e.put = (k) => { const g = goalOf(d, 'k'), base = addUp(day(d)).k - was, l = g - base - k; a.go(base / g); b.go((base + k) / g); wake(B); $('.b', e).style.background = l < 0 ? R1 : O1; $('b', e).textContent = l < 0 ? `${en(-l)} over` : `${en(l)} left`; $('b', e).style.color = l < 0 ? R1 : ''; $('.two3 span', e).textContent = dayWord(d); }; return e; };
const topVits = (f, g) => (f.vt ? VIT.map((v) => [v, f.vt[v.i] * g / 100 / v.need]).sort((a, b) => b[1] - a[1]).filter((x) => x[1] > .1) : []);

/* room for what stands below: a low phone gets a smaller picture, two rows of keys need a shorter list */
const small1 = () => phone.clientHeight < 700, bodyHigh = (s, two) => { $('.body', s.el).style.maxHeight = phone.clientHeight - (two ? 204 : 182) + 'px'; };
door('food-log', (a) => {
  a = a && ALLF.has(a.f) ? a : { ...a, f: 'chicken-breast', s: null };  const f = ALLF.get(a.f), s = a.s || { f, g: a.g || portionOf(f), ck: a.ck ?? (f.cy > 0 && /grain|legume/.test(f.cat)), meal: a.meal || openMeal(), d: a.d ?? F.at, full: !a.pick }; s.was = 0;
  const again = (id) => go('food-log', { ...a, f: id || f.id, s: { ...s, f: ALLF.get(id) || f } }), v = vals(), bar = a.pick ? null : dayBar(s.d), vt = make('<div class="fa-vt"></div>'); let am;
  const see = () => { const o = ofFood(f, s.g); v.put(o); bar && bar.put(o.k); const t = topVits(f, s.g).slice(0, 3), h = t.map(([x, q]) => `<span>${x.n.replace('Vitamin ', '')}<b>${Math.round(q * 100)}%</b></span>`).join(''); if (vt.h !== h) { vt.h = h; vt.innerHTML = h; } const b = sheet && $('.sfoot .big span', sheet.el); if (b) b.textContent = word1(o.k); }, word1 = (k) => (a.pick ? (a.save ? 'Save' : 'Add ingredient') : `Log · ${kcals(k)}`);
  const ex = flick({ i: 'target-fill', c: W1, t: 'Exact grams', at: F.exact.has(f.id), f: (y) => { y ? F.exact.add(f.id) : F.exact.delete(f.id); am.redo(); arrive([$('.rul', am)], { from: 10 }); } });
  const dr = drawer({ make: (sh) => { bodyHigh(sh, !a.pick); am = amount(s, () => see()); return [topOf(f, roundKey('info', 'Details', () => go('food-info', { f: f.id, from: again })), starKey(f), nameWhy(f.n, `${kcals(f.k)} ${small1() ? per100(f).replace('per', '/') : per100(f)}`, f.why), 112), am, v, bar, vt, pile([!f.ml && !/^t/.test(f.kind) ? ex : null, fold({ i: 'list-checks', c: W1, t: `Nutrition ${per100(f)}` }, tableOf(f, () => editFrom(f, again)))])]; },
    foot: () => [a.pick ? null : mealKeys(s.meal, (k) => { s.meal = k; }), keys([{ t: word1(ofFood(f, s.g).k), main: 1, tap: () => { if (!(s.g > 0)) { buzz('Problem'); return bump($('.rn', am), .9); } F.last[f.id] = s.g; if (a.pick) return sheet?.close(0, () => a.pick(s.g, s.ck, f.id)); sheet?.close(0, () => { logFood([mk(f.id, s.g, { ck: s.ck })], { meal: s.meal, d: s.d, l: `${esc(f.n)}, ${kcals(ofFood(f, s.g).k)}` }); a.then && a.then(); }); } }])] }); see(); return dr;
});
/* "Edit values" leads to the editor. Saved or not, the sheet it came from opens again: again(id of the new food) */
const editFrom = (f, again) => go('food-edit', { f: f.id, back: (id) => after(() => again(id), 380) });

/* one food in full */
door('food-info', (a) => {
  a = a && ALLF.has(a.f) ? a : { ...a, f: 'chicken-breast', s: null };  const f = ALLF.get(a.f), g = f.cy || !f.g ? 100 : f.g, s = ofFood(f, 100), sp = split3(PCF.map(([t, c]) => [t, c])), c = [...CATS, ...F.own].find((x) => x.k === f.cat), sat = f.sa + f.mu + f.po;
  const dr = drawer({ make: () => [headPic(f, null, starKey(f), 120), nameWhy(f.n, `${c ? esc(c.t) + ' · ' : ''}${kcals(f.k)} ${per100(f)}`, f.why), sp, f.g || f.cy ? pile([f.g ? row({ i: 'scales-fill', c: O1, t: 'Serving', l: kcals(f.k * f.g / 100), v: `1 ${pieceOf(f)} · ${weight(f.g, f.ml)}` }) : null, f.cy ? row({ i: 'cooking-pot-fill', c: O1, t: 'Cooked', v: `${f.cy}× the weight` }) : null]) : null,
    pile([fold({ i: 'list-checks', c: W1, t: `Nutrition ${per100(f)}` }, tableOf(f, () => editFrom(f, (id) => go('food-info', { ...a, f: id || f.id }))), true)]), sat > .5 ? [lab('Fat types', `${d1(f.f)} g`), fats(f)] : null, f.aa ? [lab('Protein quality'), proteinBox(addUp([{ f: f.id, g: 100 }]), true)] : null, topVits(f, g).length ? [lab('Vitamins and minerals', f.g && !f.cy ? weight(f.g, f.ml) : weight(100, f.ml)), make('<div class="fa-v6"></div>')] : null].map((x) => { els(x).forEach((e) => { if (e.classList && e.classList.contains('fa-v6')) e.append(...topVits(f, g).slice(0, 6).map(([v, q]) => { const r = make(`<div><span>${v.n}</span><b>${Math.round(q * 100)}%</b></div>`); r.insertBefore(meterT(q), r.lastChild); return r; })); }); return x; }),
    foot: () => [f.own ? keys([{ t: f.arch ? 'Restore' : 'Archive', i: 'archive', tap: () => sheet?.close(0, () => archFood(f, a.then)) }], 52) : null, keys([a.from ? { t: 'Done', main: 1, tap: () => a.from(f.id) } : { t: `Add to ${mealT(a.meal || openMeal()).toLowerCase()}`, main: 1, tap: () => go('food-log', { f: f.id, meal: a.meal, d: a.d }) }])] });
  sp.put(PCF.map((x) => x[2](s))); return dr;
});
const seeAgain = () => { const p = path.at(-1); if (p && p.d.seen) p.d.seen(p); };
const archFood = (f, then) => { const y = !f.arch; act('archive-fill', y ? 'Food archived' : 'Food restored', esc(f.n), () => { f.arch = y; seeAgain(); then && then(); }, () => { f.arch = !y; seeAgain(); then && then(); }); };

/* just the numbers */
door('quick', (a = {}) => {
  const s = { n: '', v: {}, per: 0, g: 100, meal: a.meal || openMeal() }, hint = make('<button class="fa-hint" data-s=".96" hidden><span></span><b>Use</b></button>'), room1 = room([nums([['g', () => (me.unit === 'lb' ? 'How much you had, oz' : 'How much you had, g')]], { g: me.unit === 'lb' ? 3.5 : 100 }, (v) => { s.g = (v.g || 0) * (me.unit === 'lb' ? 28.35 : 1); })]), N = nums(NUMS, s.v, () => see());
  const sum = () => (s.v.p || 0) * 4 + (s.v.c || 0) * 4 + (s.v.f || 0) * 9, see = () => { const k = sum(), off = k > 5 && (!s.v.k || Math.abs(s.v.k - k) > Math.max(25, k * .15)); hint.hidden = !off; $('span', hint).textContent = `About ${kcals(k)}`; }; hint.onclick = () => { N.put('k', Math.round(sum())); buzz('Tap'); see(); };
  return drawer({ t: 'Quick add', make: () => [pile([field({ ph: 'What was it?', f: (v) => { s.n = v; } })]), choice(['Per serving', me.unit === 'lb' ? 'Per 3.5 oz' : 'Per 100 g'], 0, (i) => { s.per = i; room1.put(!!i); }), N, hint, room1, mealKeys(s.meal, (k) => { s.meal = k; })], foot: () => keys([{ t: 'Add', main: 1, tap: () => { const k = s.v.k || sum(); if (!k) { buzz('Problem'); return bump(N, .97, .3); } sheet?.close(0, () => { logFood([mk(null, s.per ? s.g : 100, { n: s.n.trim() || 'Quick add', named: !!s.n.trim(), x: { k, p: s.v.p || 0, c: s.v.c || 0, f: s.v.f || 0 } })], { meal: s.meal, d: a.d, l: `${esc(s.n.trim() || 'Quick add')}, ${kcals(k * (s.per ? s.g / 100 : 1))}` }); a.then && a.then(); }); } }]) });
});
