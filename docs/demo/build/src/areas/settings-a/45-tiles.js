/* what the phone shows when one taps the tile of today’s workout. kind: 'ready', 'done', 'rest' (else it follows the day). An open workout goes on without a sheet */
const nextDay1 = () => { if (!me.days.length) return 0; for (let d = D + 1; d < D + 8; d++) if (me.days.includes(dateOf(d).toLocaleDateString('en-US', { weekday: 'short' }))) return d; return 0; };
/* a big round mark that swells in, and the words below it */
const bigMark = (i, c, t, full) => { const e = make(`<div class="sa-big"><span class="${full ? 'full' : ''}" style="--c:${c}">${ic(i, full ? 60 : 52)}</span><h2>${t}</h2></div>`), d = $('span', e), g = $('svg', d), s = new Spring(0, .5, .5), q = new Spring(0, .5, .46), b = body([s, q], () => { d.style.scale = Math.max(0, s.x); g.style.scale = Math.max(0, q.x); }); b.draw(); after(() => { s.go(1); wake(b); }, 120); after(() => { q.go(1, 6); wake(b); }, 240); return e; };
/* a number that counts up to what it is */
const counted = (n, word1) => { const e = make(`<div class="nb"><b><span class="rd"></span></b>${word1}</div>`), r = roller($('.rd', e), 34), s = new Spring(0, .9, 1), b = body([s], () => r(Math.round(s.x))); r(0, true); after(() => { s.go(n); wake(b); }, 420); return e; };
/* the exercises of a level. When the last workout has filled a level, NOW already shows the next one */
const dayOf = (n) => { const a = atLevel(n); return [0, 1, 2, 3].map((i) => a.all[(a.slot + i) % 4]).map((m) => [m.n, `2 sets of ${m.d}`, m.id]); }, pic4 = (id) => (moveOf(id) ? 'x-' : '') + id;
door('today-tile', (o = {}) => {
  if (me.parked && !o.kind) return go('guide'); const done = $('#ht').textContent === 'Done for today', easy = plan && plan.kind === 'easy', kind = o.kind || (done ? (me.several ? 'ready' : 'done') : plan && !easy ? 'rest' : 'ready'); if (kind === 'none') return go('start');
  const day1 = done && !did ? dayOf(level - 1) : NOW; let list = day1, name = 'Full body'; const begin = () => sheet?.close(0, () => (DOORS.guide || PAGES.guide ? go('guide', list === NOW && !done ? undefined : { t: name, list }) : list === NOW && !done ? workout() : workout(list, name)));
  if (kind === 'ready') {
    const at = done ? 1 : 0, big1 = make(`<div${me.several ? ' style="margin-top:10px"' : ''}></div>`), n1 = make('<span class="sub"></span>'), put = (i, first) => { const was = sheet && !first && sheet.el.offsetHeight; list = i ? day1.slice(2) : day1; name = i ? 'Legs and core' : 'Full body'; n1.textContent = `${list.length} exercises`; if (go1) $('span', go1).textContent = !i && done ? 'Again' : 'Start'; const rows = pile(list.map((e) => row({ img: pic4(e[2]), t: e[0], l: e[1] }))); big1.replaceChildren(rows); if (was) sheet.size(was); if (!first) arrive([...rows.children], { from: 14, gap: 24 }); }; let go1;
    const two = me.several ? choice(['Full body', 'Legs and core'], at, (i) => put(i)) : null; if (two && done) $$('.ink', two).forEach((n) => { n.firstChild.classList.add('sa-did'); n.firstChild.prepend(make(ic('done', 18))); });
    put(at, true); const s = drawer({ t: me.several ? 'Today' : 'Full body', right: n1, make: () => [two, big1], foot: () => keys([{ t: 'Not now', tap: () => sheet?.close() }, { t: 'Start', i: 'play', main: 1, grow: 1.5, tap: begin }]) }); go1 = $('.sfoot .big:last-child', s.el); return s;
  }
  const rest = kind === 'rest', ill = rest && plan && plan.kind === 'sick', next = ill ? 0 : rest && plan && plan.kind === 'moved' ? plan.to : nextDay1(), xs = [];
  if (!rest) { const d = make('<div class="join num3 f3"></div>'); d.append(counted(+(/(\d+) min/.exec($('#hs').textContent) || [0, 12])[1], 'min'), counted(day1.reduce((a, e) => a + (+(/(\d+) sets?/.exec(e[1]) || [0, 1])[1]), 0), 'sets'), counted(day1.length, 'exercises')); xs.push(d, make(`<div class="sa-did4">${day1.map((e) => `<span><img src="img/${pic4(e[2])}.webp" alt="${e[0]}"></span>`).join('')}</div>`)); }
  else if (next) { const week = make(`<div class="sa-7">${[0, 1, 2, 3, 4, 5, 6].map((i) => { const d = D + i, on1 = d === next || (d > next && me.days.includes(dateOf(d).toLocaleDateString('en-US', { weekday: 'short' }))); return `<span class="${!i ? 'now' : d === next ? 'next' : on1 ? 'on' : ''}"><i>${!i ? ic('bed', 20) : on1 ? ic('lift', 20) : ''}</i>${dateOf(d).toLocaleDateString('en-US', { weekday: 'short' })}</span>`; }).join('')}</div>`); xs.push(week, pile([row({ img: pic4(NOW[0][2]), t: 'Full body', l: `${NOW.length} exercises`, v: dayName(next) })])); }
  drawer({ t: '', make: () => [bigMark(ill ? 'heart' : rest ? 'moonF' : 'done', ill ? R1 : rest ? V1 : G1, ill ? 'Get well' : rest ? 'Rest day' : 'Done for today', !rest), ...xs], foot: () => keys([{ t: rest ? 'Train anyway' : 'Train again', tap: begin }, { t: 'Done', main: 1, tap: () => sheet?.close() }]) });
});
/* the panel one pulls down from the top edge of the phone. The round grey signs are those of the phone, the two wide places are for the tiles of the app */
const passNow = () => (me.passes ? me.passes[0] : { n: 'City gym' }), tilesNow = () => { const x = passNow(); return { today: ['barbell', 'Today’s workout', 'Opens what is planned for today'], pass: ['qr', x ? esc(x.n || x.name || x.t || 'Gym pass') : 'Gym pass', x ? 'Opens your gym pass to scan at the door' : 'Add your gym pass first'] }; };
const tileOf = (i, t) => `<span class="sa-qm">${ic(i, 22)}<b>${t}</b></span>`;
/* a place of the panel: the tile drops into it and lifts out again */
const slot1 = (k, i, t, add) => {
  const e = make(`<button class="sa-qs" data-s=".96" aria-label="${t}"><i>${ic('plus', 24)}</i>${tileOf(i, t)}</button>`), m = e.lastChild, hole = e.firstChild, s = new Spring(me.tiles[k] === 2 ? 1 : 0, .44, .62), b = body([s], () => { m.style.transform = `translateY(${(1 - s.x) * -16}px) scale(${.8 + .2 * s.x})`; m.style.opacity = clamp(s.x * 1.6, 0, 1); hole.style.opacity = clamp(1 - s.x * 1.6, 0, 1); }); b.draw();
  e.put = (v) => { s.go(v ? 1 : 0); wake(b); }; e.onclick = () => (me.tiles[k] ? sheet?.close(0, () => go(k === 'today' ? 'today-tile' : 'pass-show')) : add()); return e;
};
door('tiles', (p) => { const TILE = tilesNow(); if (!passNow()) delete me.tiles.pass; const left = () => { if (p && p.again && path.at(-1) === p) p.again(); }, came = Date.now(); return drawer({ t: 'Quick Settings tiles', left, make: () => {
  const panel = make(`<div class="sa-qp"><div class="sa-qt"><span>6:05</span>${ic('wifi', 17)}${ic('battery', 19)}</div><div class="sa-qr">${['wifi', 'bluetooth', 'flashlight', 'plane'].map((i) => `<i>${ic(i, 21)}</i>`).join('')}</div></div>`), two = make('<div class="sa-q2"></div>'); panel.append(two);
  const rows = pile(Object.entries(TILE).map(([k, [i, t, l]]) => {
    const place = slot1(k, i, t, () => (k === 'pass' && !passNow() ? sheet?.close(0, () => go('passes')) : add())); two.append(place); if (k === 'pass' && !passNow()) return row({ i, t, l, tap: () => sheet?.close(0, () => go('passes')) });
    const r = row({ i, c: k === 'today' ? G1 : W1, t, l, end: '<button class="sm" data-s=".93"></button>' }), key2 = $('.sm', r), see = () => { key2.textContent = me.tiles[k] ? 'Remove' : 'Add'; key2.classList.toggle('w', !me.tiles[k]); key2.setAttribute('aria-label', `${key2.textContent} ${t}`); }; see();
    if (me.tiles[k] === 1) { me.tiles[k] = 2; after(() => { place.put(true); buzz('Landing'); }, 320); }
    /* the second tap of a double tap is not for the key that stands here now */
    let out = came; key2.onclick = () => { if (Date.now() - out < 450) return; if (me.tiles[k]) { out = Date.now(); delete me.tiles[k]; place.put(false); see(); bump(key2, .84, .5); return buzz('Tick'); } add(); }; return r;
    /* the window in which the phone itself asks */
    function add() { drawer({ t: `Add “${t}”?`, left, right: make('<span class="sub sa-os">Your phone</span>'), make: () => make(`<div class="sa-qp one">${tileOf(i, t)}</div>`), foot: () => keys([{ t: 'Not now', tap: () => go('tiles', p) }, { t: 'Add tile', main: 1, tap: () => { me.tiles[k] = 1; go('tiles', p); } }]) }); }
  })); rows.style.marginTop = '12px'; return [word3('Shortcuts to GymMane. Pull down from the top of your phone, then tap one.'), panel, rows];
} }); });
