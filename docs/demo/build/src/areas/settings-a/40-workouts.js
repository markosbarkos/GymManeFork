/* Workouts: one big break to set, then how a workout goes */
const clock1 = (s, zero) => (s ? `${Math.floor(s / 60)}:${String(s % 60).padStart(2, '0')}` : zero);
/* step: what minus and plus add, the ruler always has a mark every 5 s */
const RESTS = [
  { k: 'rest', t: 'Rest timer', s: 'Sets', zero: 'Auto', step: 15, max: 600, first: 60 },
  { k: 'restEx', t: 'Rest between exercises', s: 'Exercises', zero: 'Off', step: 15, max: 900, first: 60 },
  { k: 'restSide', t: 'Rest between sides', s: 'Sides', zero: 'Off', step: 5, max: 300, first: 15 },
  { k: 'restIn', t: 'Rest-pause and cluster rest', s: 'In a set', zero: '0:00', step: 5, min: 5, max: 180 },
];
/* a ruler that starts at 0, so that its marks are straight, but gives nothing below "low": there it springs back */
const rulerFrom = ({ low = 0, f, ...o }) => { let held = false, v = o.at; const e = ruler({ ...o, min: 0, f: (x) => { v = x; f(Math.max(low, x)); back1(); } }), back1 = () => { if (!held && v < low) after(() => !held && v < low && e.put(low), 60); }; e.addEventListener('pointerdown', () => { held = true; const up = () => { held = false; back1(); window.removeEventListener('pointerup', up); window.removeEventListener('pointercancel', up); }; window.addEventListener('pointerup', up); window.addEventListener('pointercancel', up); }); return e; };
/* a time typed in: minutes and seconds */
const typeTime = ({ t, at, min = 0, max, f }) => {
  let m = Math.floor(at / 60), s = at % 60; const box1 = make('<div class="join sa-ms"></div>'), two = [['min', m, (x) => { m = x; }], ['s', s, (x) => { s = x; }]].map(([u, v, set]) => { const e = make(`<label><input type="text" inputmode="numeric" maxlength="3" value="${v}" aria-label="${u === 's' ? 'Seconds' : 'Minutes'}"><span>${u}</span></label>`), n = $('input', e); n.onfocus = () => n.select(); n.oninput = () => { n.value = n.value.replace(/\D/g, ''); set(+n.value || 0); }; n.onkeydown = (k) => { k.stopPropagation(); if (k.key === 'Enter') { k.preventDefault(); done1(); } if (k.key === 'Escape') n.blur(); }; return e; }), done1 = () => sheet?.close(0, () => f(clamp(Math.round((m * 60 + s) / 5) * 5, min, max)));
  box1.append(...two); drawer({ t, make: () => box1, foot: () => keys([{ t: 'Cancel', tap: () => sheet?.close() }, { t: 'Set', main: 1, tap: done1 }]) }); after(() => $('input', two[m ? 0 : 1]).focus({ preventScroll: true }), 320);
};
/* four breaks, one ruler: the tile that is picked is the one that is set */
const restBox = (p) => {
  const e = make(`<section class="sa-hero"><div class="sa-four">${RESTS.map((r) => `<button data-s=".95" aria-label="${r.s}"><b>${clock1(me[r.k], r.zero)}</b>${r.s}</button>`).join('')}</div><div class="sa-name"></div><div class="sa-body"><button class="ik" data-s=".9" aria-label="Less">${ic('minus', 26)}</button><div class="hold"></div><button class="ik" data-s=".9" aria-label="More">${ic('plus', 26)}</button></div></section>`), four = $('.sa-four', e), [less, hold1, more] = $('.sa-body', e).children, tiles1 = $$('button', four); let at = p.rest1 || 0, r, tool, aim = 0;
  const shown = () => { const v = me[r.k]; less.setAttribute('aria-disabled', v <= (r.min || 0)); more.setAttribute('aria-disabled', v >= r.max); };
  const put = (i) => {
    at = p.rest1 = i; r = RESTS[i]; const mine1 = r, n = $('b', tiles1[i]); aim = me[r.k]; tool = rulerFrom({ at: me[r.k], low: r.min, max: r.max, step: 5, big: 6, show: (v) => clock1(v, mine1.zero), f: (v) => { put1(mine1.k, v); n.textContent = clock1(v, mine1.zero); if (r === mine1) shown(); } });
    const t = tool, old = $('.rn', t), k = make('<button class="rn" data-s=".94" aria-label="Type the time"></button>'); k.append(...old.childNodes); old.replaceWith(k); k.onclick = () => { const o = { t: mine1.t, at: me[mine1.k], min: mine1.min || 0, max: mine1.max, f: (v) => { aim = v; t.put(v); } }; DOORS.number ? go('number', { ...o, unit: 's' }) : typeTime(o); };
    $('.rt', t).addEventListener('pointerup', () => { aim = null; }); hold1.replaceChildren(t); say2($('.sa-name', e), r.t); shown();
  };
  const by = (n) => { const now = aim ?? me[r.k], v = clamp(!now && n > 0 ? r.first : (n > 0 ? Math.floor(now / r.step) + 1 : Math.ceil(now / r.step) - 1) * r.step, r.min || 0, r.max); if (v === now) return buzz('Tick'); aim = v; tool.put(v); };
  running(less, () => by(-1)); running(more, () => by(1)); put(at); framed(four, at); tiles1.forEach((b, i) => { b.onclick = () => { if (i === at) return; buzz('Tap'); four.put(i); put(i); arrive([tool], { from: 14 }); }; }); return e;
};
/* in the drawings: solid is the weight, light are the reps, one bar is one workout (or one week) */
const UPS = ['Off', 'Add weight', 'Add reps'], UPPIC = [[1, 1, 1, 1, 1, 1].map(() => [14, 10]), [0, 1, 2, 3, 4, 5].map((i) => [6 + i * 4, 10]), [0, 1, 2, 0, 1, 2].map((r, i) => [i < 3 ? 10 : 17, 5 + r * 6])], LIGHTS = [0, 4, 5, 6, 8], STEPS = { lb: [1, 2.5, 5, 10], kg: [.5, 1, 1.25, 2, 2.5, 5] };
page('training', {
  t: 'Workouts', seen: (p) => p.again(),
  make: (p) => {
    const pulse = row({ i: 'beat', c: R1, t: 'Heart rate monitor', v: me.monitor || 'Connect', tap: () => (me.monitor ? askBad({ t: 'Forget this monitor?', l: 'GymMane will stop reading its heart rate during workouts.', yes: 'Forget', f: () => { put1('monitor', ''); p.again(); tell('beat', R1, 'Monitor forgotten', ''); } }) : pairing(p)) });
    return [restBox(p),
      group('While you train', [
        line1({ i: 'repeat', t: 'Workouts go by', names: ['Sets', 'Time'], at: me.bySets ? 0 : 1, w: 138, f: (i) => put1('bySets', !i) }),
        choiceRow({ i: 'plusminus', t: 'Weight step', list: STEPS[me.unit].map((k) => ({ k, t: `${k} ${me.unit}` })), at: me.step[me.unit], f: (k) => { me.step[me.unit] = k; news1('step', k); } }),
        choiceRow({ i: 'trend', c: G1, t: 'Auto progression', list: UPS.map((t, k) => ({ k, t, pic: sketch(UPPIC[k], 13) })), at: me.up, help: '<b>Add weight</b>: heavier once you hit every rep.<br><b>Add reps</b>: up to 12 first, then heavier from 8.<br><b>Off</b>: only the big barbell lifts of a ready-made plan get heavier.', f: (k) => put1('up', k) }),
        choiceRow({ i: 'feather', c: G1, t: 'Light week', list: LIGHTS.map((k) => ({ k, t: k ? `Every ${k} weeks` : 'Never', pic: sketch(Array.from({ length: 16 }, (_, i) => [k && (i + 1) % k === 0 ? 10 : 26]), 9, 28) })), at: me.light, help: 'For your own workouts: half the sets, 10 % less weight. It doesn’t count for progression.', sub: (k) => (k ? `In ${k - 1} weeks` : ''), f: (k) => put1('light', k) }),
        pulse,
      ]),
      togs([{ i: 'wave', c: V1, t: 'Workout voice', at: me.voice, f: (v) => { put1('voice', v); if (v) after(() => go('voice'), 260); } }, { i: 'sun', c: Y1, t: 'Screen stays on', at: me.awake, f: yes1('awake') }, { i: 'headphones', c: R1, t: 'AirPods heart rate', at: me.airpods, f: yes1('airpods') }]),
      fold({ i: 'dots', t: 'More options' }, [pile([
        flick({ i: 'thumb', c: G1, t: 'Tune sets per muscle', at: me.tune, f: yes1('tune') }),
        choiceRow({ i: 'gauge', t: 'Log effort per set', list: [{ k: 0, t: 'Off' }, { k: 1, t: 'RPE' }, { k: 2, t: 'RIR' }], at: me.effort, help: 'RPE 10 is nothing left, 8 is two reps left. RIR counts the reps you had left.', f: (k) => put1('effort', k) }),
        row({ i: 'nfc', c: A1, t: 'NFC sticker', v: me.nfc ? 'On' : 'Off', tap: () => go('nfc', p) }),
        row({ i: 'squares', t: 'Quick Settings tiles', v: Object.keys(me.tiles).length || '', tap: () => go('tiles', p) }),
      ])], p.more),
      lab('Custom workouts'), togs([{ i: 'person', c: O1, t: 'Small body map', at: me.smallBody, f: yes1('smallBody') }, { i: 'stack', t: 'Several a day', at: me.several, f: yes1('several') }, { i: 'harder', c: G1, t: 'Harder versions', at: me.harder, f: yes1('harder') }]),
      pile([row({ i: 'mapPin', c: G1, t: 'My places', v: placeNow() ? esc(placeNow().n) : 'Anywhere', go: 'places' })]),
    ];
  },
  ready: (p) => { p.flow.addEventListener('click', () => after(() => { const f = $('.fo button', p.flow); if (f) p.more = f.getAttribute('aria-expanded') === 'true'; }, 0)); },
});
/* the pairing list of the phone */
const pairing = (p) => ofPhone('Bluetooth', ['Polar H10', 'Xiaomi Smart Band', 'COOSPO HW9'].map((t) => row({ i: 'bluetooth', c: B1, t, tap: () => { put1('monitor', t); sheet?.close(0, () => { p.again(); tell('beat', R1, 'Connected', t); }); } })));
/* the voice: one can hear it, and read along. Two tiles show what it talks about: the break, then the next exercise */
let engine = 'ok'; const NOVOICE = { off: 'Your phone has no voice engine turned on.', miss: 'Your language’s voice is missing. Download it in your phone’s voice settings.' };
const voiceOn = () => drawer({ t: 'Workout voice', left: () => hush(), make: () => {
  const next = NOW[1], m1 = /of (\d+)( s)?/.exec(next[1]) || [0, 10], text = `Rest ${me.rest ? say3(me.rest) : '1 minute and 30 seconds'}. Next: ${next[0]}, ${m1[1]} ${m1[2] ? 'seconds' : 'reps'}.`, ws = text.split(' '), pair = make(`<div class="sa-talk"><div><b>${clock1(me.rest || 90)}</b>${ic('timer', 26)}</div><div><img src="img/${next[2]}.webp" alt=""><span>${m1[1]}${m1[2] ? ' s' : ' reps'}</span></div></div>`), turn1 = [...pair.children].map((t) => { const s = new Spring(1, .34, 1); return [s, body([s], () => { t.style.opacity = s.x; t.style.scale = .94 + .06 * clamp((s.x - .3) / .7, 0, 1); })]; }), half = ws.indexOf('Next:'), e = make(`<div class="sa-say"><p>${ws.map((w) => `<span>${w}</span>`).join(' ')}</p></div>`); const wave1 = make(`<div class="sa-bars">${'<i></i>'.repeat(29)}</div>`), idle = (i) => .12 + .16 * Math.abs(Math.sin(i * .9)) * (1 - Math.abs(i - 14) / 18); e.prepend(pair, wave1); const out = [e]; if (engine !== 'ok') out.push(make(`<div class="sa-warn">${ic('bad', 24)}<span>${NOVOICE[engine]}</span></div>`));
  const sp = $$('p span', e), bars = [...wave1.children].map((i, k) => { const s = new Spring(idle(k), .2, .7); return [s, body([s], () => { i.style.transform = `scaleY(${Math.max(.08, s.x)})`; })]; }), lit1 = (n) => { turn1.forEach(([s, b], i) => { const to = n < 0 || (n < half) === !i ? 1 : .3; if (s.to !== to) { s.go(to); wake(b); } }); sp.forEach((w, i) => { const s = w.s1 || (w.s1 = new Spring(0, .3, 1)), b = w.b1 || (w.b1 = body([s], () => { w.style.color = mix([111, 122, 117], [255, 255, 255], clamp(s.x, 0, 1)); })), to = n < 0 || i <= n ? 1 : 0; if (s.to !== to) { s.go(to); wake(b); } }); }; bars.forEach(([, b]) => b.draw()); lit1(-1);
  hush = () => { clearInterval(talkT); talkT = 0; try { speechSynthesis.cancel(); } catch (x) {} bars.forEach(([s, b], i) => { s.go(idle(i)); wake(b); }); lit1(-1); if (key1) { $('span', key1).textContent = 'Try the voice'; $('svg', key1).outerHTML = ic('play', 24); } };
  tryIt = (k) => { key1 = k; if (talkT) return hush(); if (engine !== 'ok') { buzz('Problem'); sound('problem', .6); return bump($('.sa-warn', sheet.el), .94, .3); } $('span', k).textContent = 'Stop'; $('svg', k).outerHTML = ic('stop', 24); let n = 0, c = 0; lit1(0); try { if (on.snd) { const u = new SpeechSynthesisUtterance(text); u.lang = 'en-US'; speechSynthesis.cancel(); speechSynthesis.speak(u); } } catch (x) {} talkT = setInterval(() => { c++; if (c % 4 === 0) { n++; let more = 0; try { more = speechSynthesis.speaking && n < ws.length + 6; } catch (x) {} if (n >= ws.length && !more) return hush(); lit1(Math.min(n, ws.length - 1)); } bars.forEach(([s, b], i) => { s.go(.14 + .86 * Math.random() * (1 - Math.abs(i - 14) / 17)); wake(b); }); }, 115); };
  return out;
}, foot: () => [keys([{ t: 'Try the voice', i: 'play', grow: 1.4, tap: (e) => tryIt(e) }, { t: 'Settings', i: 'gearF', label: 'Voice settings', tap: () => { hush(); voicePhone(); } }]), keys([{ t: 'Done', main: 1, tap: () => sheet?.close() }])] });
let hush = () => {}, tryIt = () => {}, key1 = null, talkT = 0; door('voice', voiceOn);
const say3 = (s) => { const m = Math.floor(s / 60), q = s % 60; return [m && `${m} minute${m > 1 ? 's' : ''}`, q && `${q} seconds`].filter(Boolean).join(' and '); };
const voicePhone = () => drawer({ t: 'Text to speech', right: make('<span class="sub sa-os">Your phone</span>'), make: () => oneOf([{ k: 'ok', t: 'English voice' }, { k: 'miss', t: 'Voice not downloaded' }, { k: 'off', t: 'Turned off' }], engine, (k) => { engine = k; after(voiceOn, 220); }) });
