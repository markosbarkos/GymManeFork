/* days in a row: one entry for each day, a later one takes the place of the earlier one */
const AMB = '#FFB04D', VIO = '#B79CFF', ORA = '#FF9E6B', GRN = '#3DDC84', BLU = '#6FB6FF';
let sleepGoal = 480, hoursDec = true; const SLACK = 15, KCAL = 2400, ROOM = .1;
const nights = new Map([372, 436, 501, 477, 485, 511, 468].map((v, i) => [i - 6, { v, g: 480 }])), meals = new Map([1720, 2950, 2280, 2510, 2390].map((v, i) => [i - 5, { v, g: KCAL }]));
const LINES = {
  sleep: { k: 'sleep', i: 'moon', c: VIO, xs: nights, ok: (x) => x.v >= x.g - SLACK, t: () => `Sleep goal, ${hrs(sleepGoal)}`, one: 'night' },
  food: { k: 'food', i: 'food', c: ORA, xs: meals, ok: (x) => Math.abs(x.v - x.g) <= x.g * ROOM, t: () => 'Close to your calories', one: 'day' },
};
const hm = (m) => `${Math.floor(m / 60)}:${String(m % 60).padStart(2, '0')}`, hrs = (m) => (!hoursDec ? `${Math.floor(m / 60)} h${m % 60 ? ` ${m % 60} min` : ''}` : `${+(m / 60).toFixed(2)} hours`);
/* today does not break a row while the day is still open */
const run = (l) => { const t = l.xs.get(D); let d = D, n = 0; if (!t || l.k === 'food' && !l.ok(t)) d--; while (l.xs.has(d) && l.ok(l.xs.get(d))) { n++; d--; } return n; };
const lineHtml = (l) => `<button class="fe" data-line="${l.k}" data-s=".98" style="--c:${l.c}"><span class="row">${dot(l)}<span><b></b><span></span></span></span><span class="wk">${'<i></i>'.repeat(7)}</span></button>`;
$('#p-health .two').after(make(lineHtml(LINES.sleep))); $('#p-food .ov').after(make(lineHtml(LINES.food)));
const bars = {}; Object.values(LINES).forEach((l) => { const f = $(`[data-line=${l.k}]`); f.onclick = () => weekSheet(l); bars[l.k] = $$('.wk i', f).map((e) => { const s = new Spring(0, .5, .8), b = body([s], () => { e.style.setProperty('--f', clamp(s.x, 0, 1)); }); return { s, b, e }; }); });
const paintLines = (still) => Object.values(LINES).forEach((l) => { const f = $(`[data-line=${l.k}]`), n = run(l); $('b', f).textContent = l.t(); $('.row b+span', f).textContent = `${n} ${l.one}${n === 1 ? '' : 's'} in a row`; bars[l.k].forEach((b, i) => { const x = l.xs.get(D - 6 + i), q = x && l.ok(x) ? 1 : 0; if (still) { b.s.set(q); b.b.draw(); } else if (b.s.to !== q) { b.s.go(q); wake(b.b); } }); });
const sleptText = (v) => { const s = `${Math.floor(v / 60)} h${v % 60 ? ` ${v % 60} min` : ''}`; $('#ovs').textContent = s; $('#ovl').textContent = `Slept ${s}, low stress`; };
const sleepDay = (v) => { nights.set(D, { v, g: sleepGoal }); sleptText(v); buzz('Set done'); paintLines(); check(); };
const foodDay = () => { meals.set(D, { v: kc.to, g: KCAL }); paintLines(); };
const WD = (d) => dateOf(d).toLocaleDateString('en-US', { weekday: 'short' }).slice(0, 2);
const weekSheet = (l) => {
  const S = l.k === 'sleep', lo = S ? 240 : 800, days = [0, 1, 2, 3, 4, 5, 6].map((i) => D - 6 + i + (S ? 1 : 0)), xs = days.map((d) => l.xs.get(d)), top = () => S ? Math.max(570, sleepGoal + 40, ...xs.map((x) => x ? x.g + 40 : 0)) : 3100, hz = new Spring(top(), .5, .9), H = 182, hOf = (v) => clamp((v - lo) / (hz.x - lo), .2, 1) * H, n = run(l), gap = (g) => S ? [g - SLACK, g] : [g * (1 - ROOM), g * (1 + ROOM)], ton = (i) => S && days[i] > D;
  open(head(`${n} ${l.one}${n === 1 ? '' : 's'} in a row`) + `<div class="ch" data-in>${xs.map((x, i) => ton(i) ? '<div class="ton"><u></u><i></i><span>Tonight</span></div>' : x ? `<div><u></u><b style="color:${l.ok(x) ? '#0A0A0A' : '#E4E8E6'}">${S ? hm(x.v) : big(x.v)}</b><i style="background:${l.ok(x) ? l.c : '#4A524F'}"></i><span>${days[i] === D && !S ? 'Today' : WD(days[i])}</span></div>` : `<div><span>${WD(days[i])}</span></div>`).join('')}</div>${S ? `<div class="lab" data-in style="padding-top:2px">Your sleep goal</div><div id="goal" class="join" data-in><button data-s=".93" aria-label="Half an hour less">${ic('minus', 24)}</button><div><span aria-live="polite">${hrs(sleepGoal)}</span></div><button data-s=".93" aria-label="Half an hour more">${ic('plus', 24)}</button></div>` : ''}`, (el) => {
    const cols = $$('.ch>div', el), gs = new Spring(sleepGoal, .5, .72), gr = xs.map(() => new Spring(0, .55, .64));
    const gb = body([gs, hz, ...gr], () => cols.forEach((c, i) => {
      const u = $('u', c); if (!u) return; const x = xs[i], g = ton(i) ? gs.x : x.g, [a, b] = gap(g).map(hOf); u.style.bottom = 26 + a + 'px'; u.style.height = Math.max(2, b - a) + 'px'; u.style.setProperty('--g', b - hOf(g) + 'px');
      if (ton(i)) $('i', c).style.height = hOf(g) + 'px'; else { $('i', c).style.height = Math.max(4, hOf(x.v) * gr[i].x) + 'px'; $('b', c).style.opacity = clamp(gr[i].x * 2 - 1, 0, 1); }
    })); gb.draw(); gr.forEach((s, i) => after(() => { s.go(1); wake(gb); }, 120 + i * 40)); if (!S) return;
    const keys = $$('#goal button', el), val = $('#goal span', el), edge = () => { keys[0].setAttribute('aria-disabled', sleepGoal <= 360); keys[1].setAttribute('aria-disabled', sleepGoal >= 840); };
    keys.forEach((k, i) => { k.onclick = () => { const g = clamp(sleepGoal + (i ? 30 : -30), 360, 840); if (g === sleepGoal) return; sleepGoal = g; val.textContent = hrs(g); bump(val, 1.12, .6); buzz('Tick'); gs.go(g); hz.go(top()); wake(gb); edge(); paintLines(); }; }); edge();
  });
};

