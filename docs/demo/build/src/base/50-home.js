/* the other buttons of Home */
const EX = [['Incline push-up', '2 sets of 12', 'push'], ['Incline row', '2 sets of 9', 'row'], ['Split squat', '2 sets of 10', 'squat'], ['Single-leg glute bridge', '2 sets of 10', 'glute'], ['Plank', '2 sets of 35 s', 'plank']];
const title = (t, s) => { const a = [$('#ht').textContent, $('#hs').textContent]; $('#ht').textContent = t; $('#hs').textContent = s; if (a[0] !== t) arrive([$('#ht'), $('#hs')], { from: 14 }); return a; };
let NOW = EX, doneSet = [];
const workout = (list, name = 'Full body') => {
  const own = Array.isArray(list), rows = own ? list : NOW, ticks = own ? rows.map(() => false) : doneSet;
  return open(head(name, '<span id="brk" class="sub"></span>') + `<div class="body"><div class="stack">${rows.map((e, i) => `<button class="row" data-in data-s=".97" aria-pressed="${ticks[i]}"><img src="img/${e[2]}.webp" alt=""><span><b>${e[0]}</b><span>${e[1]}</span></span><span class="ck" style="flex:none"><i>${ic('done', 24)}</i></span></button>`).join('')}</div></div>`, (el, s) => {
    s.busy = true; pops.slice().forEach((p) => { if (!p.gone) { p.hurry = true; p.leave(); } });
    s.left = () => { clearInterval(s.clock); clearTimeout(s.soon); s.busy = false; if (s.missed) after(() => { ring(1.25); showDot(true); buzz('Tick'); }, 260); };
    $$('.row', el).forEach((r, i) => {
      const d = $('.ck i', r), z = new Spring(ticks[i] ? 1 : 0, .4, .4), b = body([z], () => { d.style.transform = `scale(${Math.max(0, z.x)})`; }); b.draw();
      r.onclick = () => {
        ticks[i] = !ticks[i]; r.setAttribute('aria-pressed', ticks[i]); z.go(ticks[i] ? 1 : 0, ticks[i] ? 8 : 0); wake(b); clearInterval(s.clock); clearTimeout(s.soon); $('#brk', el).textContent = '';
        if (!ticks[i]) { buzz('Tick'); return; }
        sound('set_done');
        if (ticks.every(Boolean)) { buzz('Finish'); setTimeout(() => { if (sheet === s) sheet?.close(0, () => { if (own) { extra++; ownDone(rows.map((x) => x[2])); skills(0); paintAll(); check(); say({ ...K.saved, l: `${rows.length} ${rows.length === 1 ? 'exercise' : 'exercises'}` }); return; } review(); }); }, 650); return; }
        buzz('Set done'); s.soon = setTimeout(() => sound('break_start'), 750); let left = 5; const next = rows[ticks.indexOf(false)][0], tell = () => { const q = $('#brk', el); q.textContent = `Break ${left} s`; q.style.color = ''; bump(q, 1.14, .6); }; tell();
        s.clock = setInterval(() => { left--; if (left > 0) { tell(); if (left < 4) sound('count'); return; } clearInterval(s.clock); const q = $('#brk', el); q.textContent = `Next: ${next}`; q.style.color = '#3DDC84'; bump(q, 1.14, .6); buzz('Set done'); sound('break_over'); }, 1000);
      };
    });
  });
};
const review = () => { let said = false; const end = () => { if (said) return; said = true; clearPlan(); title('Done for today', 'Full body · 12 min'); oneDone() || say('saved'); }; open(head('How was it?') + `<div class="tiles join">${[['feather', 'Too easy', '#3DDC84'], ['done', 'Just right', '#FFFFFF'], ['flame', 'Too hard', '#FF9E6B']].map(([i, t, c]) => `<button data-in data-s=".94"><span style="color:${c}">${ic(i, 30)}</span>${t}</button>`).join('')}</div>`, (el, s) => { s.left = () => after(end, 200); $$('.tiles button', el).forEach((b) => { b.onclick = () => { buzz('Tap'); sheet?.close(); }; }); }); };
const stack = (xs) => { const d = make('<div class="stack"></div>'); d.append(...xs); return d; };
const pick = (rows, f) => (el) => $$('.row', el).forEach((r, i) => { r.onclick = () => f(rows[i], i); });

const custom = () => open(head('Custom workouts') + `<div class="tiles join"><button data-in>${ic('plus', 30)}Create custom</button><button data-in>${ic('spark', 30)}Generate with AI</button></div>`, (el) => { const [a, b] = $$('.tiles button', el); a.onclick = () => sheet?.close(0, () => tab('exercises')); b.onclick = () => sheet?.close(0, () => say({ i: 'spark', c: '#B79CFF', t: 'Request copied', l: 'Paste it into your AI', f: 'Landing' })); });
const WK = [42, 55, 38, 61, 58, 72, 66, 80];
const progress = () => open(head('Progress') + `<div class="lab">Minutes a week</div><div class="bars">${WK.map((m) => `<div><i style="height:${m * 1.9}px"></i>${m}</div>`).join('')}</div>`, (el) => $$('.bars i', el).forEach((b, i) => { const s = new Spring(0, .5, .5), w = body([s], () => { b.style.transform = `scaleY(${Math.max(0, s.x)})`; }); w.draw(); after(() => { s.go(1); wake(w); }, 140 + i * 45); }));
const SET = [['On your phone', [['train', 'lift', '#3DDC84', 'Time to train'], ['rest', 'timer', '#6FB6FF', 'Break over'], ['photo', 'camera', '#FFB04D', 'Progress photo']]], ['In the notification centre', [['course', 'swap', '#3DDC84', 'Changes in your course'], ['sleep', 'moon', '#B79CFF', 'Sleep'], ['bad', 'bad', '#FF7B7B', 'Problems']]], ['In the app', [['small', 'done', '#3DDC84', 'Short messages'], ['snd', 'speaker', '#B79CFF', 'Sounds'], ['vib', 'phone', '#FFB04D', 'Vibrations']]]];
const settings = () => open(head('Settings') + `<div class="body"><div class="stack"><button class="row" data-in data-me><span class="face" style="width:54px;height:54px;flex:none"><img src="${photo || `img/pose-${pose}-s.webp`}" class="${photo ? 'ph' : ''}" alt=""></span><span><b>Alex</b></span></button></div>${SET.map(([g, xs]) => `<div class="lab" data-in>${g}</div><div class="stack">` + xs.map(([k, i, c, t]) => `<button class="row" role="switch" aria-checked="${on[k]}" data-k="${k}" data-in data-s=".98" style="min-height:64px;padding-block:8px">${dot({ i, c })}<span><b>${t}</b></span><span class="tg" style="flex:none"><i></i></span></button>`).join('') + '</div>').join('')}</div>`, (el) => { $('[data-me]', el).onclick = () => openSub('profile'); $$('[role=switch]', el).forEach((r) => {
  const k = r.dataset.k, n = $('.tg i', r), x = new Spring(on[k] ? 24 : 0, .36, .58), w = new Spring(26, .28, .7), b = body([x, w], () => { n.style.width = w.x + 'px'; n.style.transform = `translateX(${x.x - (x.to ? w.x - 26 : 0)}px)`; }); b.draw();
  r.addEventListener('pointerdown', () => { w.go(33); wake(b); }); for (const q of ['pointerup', 'pointercancel', 'pointerleave']) r.addEventListener(q, () => { w.go(26); wake(b); });
  r.onclick = () => { on[k] = !on[k]; r.setAttribute('aria-checked', on[k]); x.go(on[k] ? 24 : 0); wake(b); buzz('Tick'); };
}); });

