/* Workouts: one big break to set, then how a workout goes */
const clock1 = (s, zero) => (s ? `${Math.floor(s / 60)}:${String(s % 60).padStart(2, '0')}` : zero);
/* step: what minus and plus add, the ruler always has a mark every 5 s */
const RESTS = [
  { k: 'rest', t: 'Rest between sets', s: 'Sets', zero: 'Auto', step: 15, max: 600, first: 60, l: (v) => (v ? 'After every set of your own workouts. Your course picks its own rests.' : 'Longer after a heavy set, shorter after an easy one. Mostly 20 to 90 seconds.') },
  { k: 'restEx', t: 'Rest between exercises', s: 'Exercises', zero: 'Auto', step: 15, max: 900, first: 60, l: (v) => (v ? 'Before every new exercise of your own workouts. Your course picks its own rests.' : me.rest ? `The same as between sets, ${clock1(me.rest)} now.` : 'Shorter than between sets when the next exercise trains other muscles.') },
  { k: 'restSide', t: 'Rest between sides', s: 'Sides', zero: 'Off', step: 5, max: 300, first: 15, l: (v) => `${v ? 'Time to change sides.' : 'Straight on to the other side.'} Only for exercises with a left and a right.` },
  { k: 'restIn', t: 'Rest-pause and cluster rest', s: 'In a set', zero: '0:00', step: 5, min: 5, max: 180, l: () => 'The short stops inside one set. Only rest-pause and cluster sets have them.' },
];
/* a ruler that starts at 0, so that its marks are straight, but gives nothing below "low": there it springs back */
const rulerFrom = ({ low = 0, f, ...o }) => { let held = false, v = o.at; const e = ruler({ ...o, min: 0, f: (x) => { v = x; f(Math.max(low, x)); back1(); } }), back1 = () => { if (!held && v < low) after(() => !held && v < low && e.put(low), 60); }; e.addEventListener('pointerdown', () => { held = true; const up = () => { held = false; back1(); window.removeEventListener('pointerup', up); window.removeEventListener('pointercancel', up); }; window.addEventListener('pointerup', up); window.addEventListener('pointercancel', up); }); return e; };
/* a time typed in: minutes and seconds */
const typeTime = ({ t, at, min = 0, max, f }) => {
  let m = Math.floor(at / 60), s = at % 60; const box1 = make('<div class="join sa-ms"></div>'), two = [['min', m, (x) => { m = x; }], ['s', s, (x) => { s = x; }]].map(([u, v, set]) => { const e = make(`<label><input type="text" inputmode="numeric" maxlength="3" value="${v}" aria-label="${u === 's' ? 'Seconds' : 'Minutes'}"><span>${u}</span></label>`), n = $('input', e); n.onfocus = () => n.select(); n.oninput = () => { n.value = n.value.replace(/\D/g, ''); set(+n.value || 0); }; n.onkeydown = (k) => { k.stopPropagation(); if (k.key === 'Enter') { k.preventDefault(); done1(); } if (k.key === 'Escape') n.blur(); }; return e; }), done1 = () => sheet?.close(0, () => f(clamp(Math.round((m * 60 + s) / 5) * 5, min, max)));
  box1.append(...two); drawer({ t, make: () => box1, foot: () => keys([{ t: 'Cancel', tap: () => sheet?.close() }, { t: 'Set', main: 1, tap: done1 }]) }); after(() => $('input', two[m ? 0 : 1]).focus({ preventScroll: true }), 320);
};
/* four breaks, one ruler: the white tile is the one that is set. Its whole name and what it does stand above the time */
const inked = (b, on1) => { const s = new Spring(on1, .32, 1), v = body([s], () => { const q = clamp(s.x, 0, 1); b.style.color = mix([185, 196, 206], [10, 10, 10], q); b.firstChild.style.color = mix([255, 255, 255], [10, 10, 10], q); }); v.draw(); return (n) => { s.go(n); wake(v); }; };
const restBox = (p) => {
  const e = make(`<section class="sa-hero"><div class="sa-four">${RESTS.map((r) => `<button data-s=".95" aria-label="${r.s}"><b>${clock1(me[r.k], r.zero)}</b>${r.s}</button>`).join('')}</div><div class="sa-wn"><b></b><p></p></div><div class="sa-body"><button class="ik" data-s=".9" aria-label="Less">${ic('minus', 26)}</button><div class="hold"></div><button class="ik" data-s=".9" aria-label="More">${ic('plus', 26)}</button></div></section>`), four = $('.sa-four', e), [less, hold1, more] = $('.sa-body', e).children, tiles1 = $$('button', four); let at = p.rest1 || 0, r, tool, aim = 0; const inks = tiles1.map((b, i) => inked(b, i === at ? 1 : 0));
  const shown = () => { const v = me[r.k]; say2($('.sa-wn p', e), r.l(v)); less.setAttribute('aria-disabled', v <= (r.min || 0)); more.setAttribute('aria-disabled', v >= r.max); };
  const put = (i) => {
    at = p.rest1 = i; r = RESTS[i]; const mine1 = r, n = $('b', tiles1[i]); aim = me[r.k]; tool = rulerFrom({ at: me[r.k], low: r.min, max: r.max, step: 5, big: 6, show: (v) => clock1(v, mine1.zero), f: (v) => { put1(mine1.k, v); n.textContent = clock1(v, mine1.zero); if (r === mine1) shown(); } });
    const t = tool, old = $('.rn', t), k = make('<button class="rn" data-s=".94" aria-label="Type the time"></button>'); k.append(...old.childNodes); old.replaceWith(k); k.onclick = () => { const o = { t: mine1.t, at: me[mine1.k], min: mine1.min || 0, max: mine1.max, f: (v) => { aim = v; t.put(v); } }; DOORS.number ? go('number', { ...o, unit: 's' }) : typeTime(o); };
    $('.rt', t).addEventListener('pointerup', () => { aim = null; }); hold1.replaceChildren(t); say2($('.sa-wn b', e), r.t); shown();
  };
  const by = (n) => { const now = aim ?? me[r.k], v = clamp(!now && n > 0 ? r.first : (n > 0 ? Math.floor(now / r.step) + 1 : Math.ceil(now / r.step) - 1) * r.step, r.min || 0, r.max); if (v === now) return buzz('Tick'); aim = v; tool.put(v); };
  running(less, () => by(-1)); running(more, () => by(1)); put(at); framed(four, at); tiles1.forEach((b, i) => { b.onclick = () => { if (i === at) return; buzz('Tap'); four.put(i); inks.forEach((f, j) => f(j === i ? 1 : 0)); put(i); arrive([tool], { from: 14 }); }; }); return e;
};
/* in the drawings: solid is the weight, light are the reps, one bar is one workout (or one week) */
const UPS = ['Off', 'Add weight', 'Add reps'], UPPIC = [[1, 1, 1, 1].map(() => [14, 10]), [0, 1, 2, 3].map((i) => [6 + i * 6, 10]), [0, 1, 2, 0].map((r, i) => [i < 3 ? 10 : 17, 5 + r * 6])], LIGHTS = [0, 4, 5, 6, 8], STEPS = { lb: [1, 2.5, 5, 10], kg: [.5, 1, 1.25, 2, 2.5, 5] };
const stepNow = () => `${me.step[me.unit]} ${me.unit}`, word3 = (t) => make(`<p class="say sa-wl">${t}</p>`);
/* the light week counts calendar weeks from Monday of the week it was switched on: the last one of every four is light */
const lightDay = (k) => { const a = me.lightFrom ?? D, d = dateOf(a + k * 7 - 7 - (dateOf(a).getDay() + 6) % 7); return d.toLocaleDateString('en-US', { month: 'short', day: 'numeric' }); };
/* one setting: its name, in one line what it does now, its value. In the sheet every choice says what it does. top: what it is for, low: what else one should know */
const setting = ({ list, at, f, line, top, low, ...o }) => {
  const name = () => list().find((x) => x.k === at).t, e = row({ ...o, l: line(at), v: name(), tap: () => drawer({ t: o.t, make: (s) => { const xs = oneOf(list().map((x) => ({ ...x, end: x.pic })), at, (k) => { at = k; f(k); e.put(); bump($('.v', e), .8, .6); after(() => sheet === s && s.close(), 190); }); xs.classList.add('sa-wp'); grow1(xs); return [top && word3(top()), xs, low && word3(low())].filter(Boolean); } }) });
  e.put = () => { $('.v', e).textContent = name(); say2($('b+span', e), line(at)); }; say2($('b+span', e), line(at)); return e;
};
page('training', {
  t: 'Workouts', seen: (p) => p.again(),
  make: (p) => {
    const MINE = 'For custom workouts and ready-made plans.';
    const by1 = line1({ i: 'repeat', t: 'Workouts go by', l: ' ', names: ['Sets', 'Time'], at: me.bySets ? 0 : 1, w: 130, f: (i) => { put1('bySets', !i); by2(); } }), by2 = () => say2($('b+span', by1), me.bySets ? 'Do your reps, then tap Continue' : 'A clock runs every set'); by2();
    const up = setting({ i: 'trend', c: G1, t: 'Auto progression', at: me.up, f: (k) => put1('up', k), top: () => `${MINE} Your course gets harder by itself.`, line: (k) => ['You change the weight yourself', `${stepNow()} more once every rep is done`, `More reps first, then ${stepNow()} more`][k], list: () => [{ k: 0, l: 'You change the weight yourself. In ready-made plans the big barbell lifts still get heavier.' }, { k: 1, l: `Every rep done? Next time ${stepNow()} more.` }, { k: 2, l: `One rep more each time. After 12 it’s ${stepNow()} more and 8 reps again.` }].map((x) => ({ ...x, t: UPS[x.k], pic: sketch(UPPIC[x.k], 12) })) });
    return [restBox(p),
      group('While you train', [by1,
        setting({ i: 'plusminus', t: 'Weight step', at: me.step[me.unit], line: () => 'One tap on + or − at a weight', list: () => STEPS[me.unit].map((k) => ({ k, t: `${k} ${me.unit}`, v: me.unit === 'lb' ? `135 to ${135 + k} lb` : `60 to ${60 + k} kg` })), top: () => 'How much one tap on + or − changes a weight. Auto progression and your course use it too.', low: () => (me.unit === 'lb' ? 'Dumbbells under 25 lb never go up by more than 2.5 lb.' : 'Dumbbells under 10 kg never go up by more than 1 kg.'), f: (k) => { me.step[me.unit] = k; news1('step', k); up.put(); } }),
        row({ i: 'beat', c: R1, t: 'Heart rate monitor', l: 'Live while you train', v: me.monitor || 'Connect', go: 'monitor' }),
      ]),
      group('Custom workouts and ready-made plans', [up,
        setting({ i: 'feather', c: G1, t: 'Light week', at: me.light, f: (k) => { me.lightFrom = k ? D : undefined; put1('light', k); }, top: () => `${MINE} Half the sets, 10 % less weight, and it doesn’t count for progression.`, low: () => 'Counted in calendar weeks from the day you turn it on. It doesn’t matter how often you train.', line: (k) => (k ? `Next one ${lightDay(k)}` : 'A week with half the sets'), list: () => LIGHTS.map((k) => ({ k, t: k ? `Every ${k} weeks` : 'Never', l: k ? `First one from ${k === me.light ? lightDay(k) : (() => { const was = me.lightFrom; me.lightFrom = D; const t = lightDay(k); me.lightFrom = was; return t; })()}` : '', pic: sketch(Array.from({ length: 12 }, (_, i) => [k && (i + 1) % k === 0 ? 10 : 26]), 9, 28) })) }),
        flick({ i: 'thumb', c: G1, t: 'Tune sets per muscle', l: 'Rate each muscle after a workout, the sets change by one', at: me.tune, f: yes1('tune') }),
        flick({ i: 'stack', c: B1, t: 'Several workouts a day', l: 'Two or more on the same day', at: me.several, f: yes1('several') }),
        flick({ i: 'person', c: O1, t: 'Small body map', l: 'Muscles beside each workout', at: me.smallBody, f: yes1('smallBody') }),
      ]),
      group('After a workout', [
        flick({ i: 'harder', c: G1, t: 'Suggest harder versions', l: 'When a move like push-ups gets easy, you see the next one', at: me.harder, f: yes1('harder') }),
        setting({ i: 'gauge', t: 'Log effort per set', at: me.effort, f: (k) => put1('effort', k), line: () => 'In workouts you add by hand', top: () => 'When you add a past workout, every set gets one more number.', low: () => 'It stands beside the set in your history and helps to tell when a muscle is rested.', list: () => [{ k: 0, t: 'Off' }, { k: 1, t: 'RPE', l: 'How hard it was. 10 is nothing left, 8 is two reps left.' }, { k: 2, t: 'RIR', l: 'How many reps you had left.' }] }),
      ]),
      lab('More'), pile([
        row({ i: 'squares', t: 'Quick Settings tiles', l: 'Shortcuts at the top of your phone', v: Object.keys(me.tiles).length || '', tap: () => go('tiles', p) }),
        row({ i: 'mapPin', c: G1, t: 'My places', l: 'Where you train, and with what', v: placeNow() ? esc(placeNow().n) : 'Anywhere', go: 'places' })]),
    ];
  },
});
/* the one monitor of the whole app: what it is, where its number stands, and the way to connect or forget it. Your band opens the same sheet */
const workTop = () => { const e = make(`<div class="sa-wt" aria-hidden="true">${ic('chev', 20)}<span>Exercise 1 of 5</span><em>${ic('heartF', 19)}<b>${me.monitor ? 118 : '—'}</b></em>${ic('dots', 22)}</div>`), h = $('em svg', e), n = $('b', e), s = new Spring(1, .22, .5), b = body([s], () => { h.style.scale = s.x; }); let bpm = 118; if (me.monitor) { const beat = () => { if (!e.isConnected) return; s.v = 5; wake(b); bpm = clamp(bpm + Math.round(Math.random() * 4 - 2), 112, 124); n.textContent = bpm; after(beat, 60000 / bpm); }; after(beat, 500); } return e; };
const topNow = () => { const p = path.at(-1); if (p && p.id === 'training') p.again(); };
door('monitor', () => drawer({ t: me.monitor || 'Heart rate monitor', make: () => [workTop(), word3(me.monitor ? 'Connected for the whole app. In a workout the number stands at the top.' : 'A strap, band or watch over Bluetooth. Connect it once for the whole app, and the number stands at the top of your workout.')],
  foot: () => keys(me.monitor ? [{ t: 'Forget', tap: () => askBad({ t: 'Forget this monitor?', l: 'GymMane will stop reading its heart rate during workouts.', yes: 'Forget', f: () => { put1('monitor', ''); topNow(); tell('beat', R1, 'Monitor forgotten', ''); } }) }, { t: 'Done', main: 1, tap: () => sheet?.close() }] : [{ t: 'Not now', tap: () => sheet?.close() }, { t: 'Connect', i: 'bluetooth', main: 1, tap: () => pairing() }]) }));
/* the pairing list of the phone */
const pairing = () => ofPhone('Bluetooth', ['Polar H10', 'Xiaomi Smart Band', 'COOSPO HW9'].map((t) => row({ i: 'bluetooth', c: B1, t, l: t.startsWith('Xiaomi') ? 'First on the band, Settings › Share HR' : '', tap: () => { put1('monitor', t); sheet?.close(0, () => { topNow(); tell('beat', R1, 'Connected', t); }); } })));
