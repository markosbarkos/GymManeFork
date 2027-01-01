/* ---- workouts from any AI: copy, ask, paste. Text is really copied and really read */
const ai = { copied: false, text: '', wrong: '', missed: [], sent: '' };
const FORMAT = `{
 "program": "Upper Lower",
 "unit": "lb",
 "routines": [
  { "name": "Upper A",
    "days": ["Monday", "Thursday"],
    "exercises": [
     { "name": "Barbell Bench Press",
       "sets": 4, "reps": 8,
       "weight": 135, "rest": 90,
       "plan": [{ "type": "warmup",
         "reps": 10, "weight": 65 }] },
     { "name": "Barbell Bent Over Row",
       "reps": 8, "superset": true },
     { "name": "Dumbbell Biceps Curl",
       "sets": 3, "reps": "8-12" }
    ] },
  { "name": "Cardio and core",
    "days": ["Saturday"],
    "exercises": [
     { "name": "Outdoor Run",
       "time": 1800 },
     { "name": "Hollow Body Hold",
       "sets": 3, "time": 45 }
    ] }
 ]
}`;
const requestText = () => { const all = me.log && me.log.all ? me.log.all() : [], recent = all.filter((w) => (w.d ?? 99) > -30 && (w.d ?? 99) <= 0).length || 13, best = me.log && me.log.records ? [...me.log.records()].slice(0, 5).map(([n, r]) => `${n} ${r.s && r.s.w ? `${lbs(r.s.w)} × ${r.s.r}` : ''}`.trim()).join('; ') : 'Barbell Bench Press 145 lb × 6'; return [`GymMane · ${me.place}`, 'About me:', `- ${me.sex === 'female' ? 'Female' : 'Male'}, ${me.age} years old, ${me.feet} tall, ${lbs(me.w)}.`, `- I want to train ${me.days.length} days a week.`, `- ${recent} workouts logged in the last 30 days.`, `- Best recent sets: ${best}`, '- If you don’t know my goal (strength, muscle, fat loss or general fitness) or how long each session can last, ask me first in one short message. Once you have it, answer with JSON only.', '', 'Build me a training routine using only the exercises in this list.', 'Answer with JSON only, in this shape:', FORMAT, '', ...MOVES.filter((m) => placeHas(m.e)).map((m) => `${m.n} | ${m.m} | ${m.e} | ${m.d}`)].join('\n'); };
/* what an AI would say, for everybody who only looks */
const ANSWER = `Here is your plan:
{
  "program": "Stronger at home",
  "unit": "lb",
  "routines": [
    { "name": "Home push", "days": ["Monday"],
      "exercises": [
        {"name": "Dumbbell Bench Press", "sets": 4, "reps": "8-12", "weight": 20},
        {"name": "Push-up", "sets": 3, "reps": 12},
        {"name": "Seated Dumbbell Shoulder Press", "sets": 3, "reps": 10, "weight": 20},
        {"name": "Dumbbell Lateral Raise", "sets": 3, "reps": 12, "weight": 10},
        {"name": "Close-grip Push-up", "sets": 3, "reps": 10},
        {"name": "Plank", "sets": 3, "time": 45}
      ] },
    { "name": "Home pull", "days": ["Wednesday"],
      "exercises": [
        {"name": "Pull-up", "sets": 4, "reps": 6},
        {"name": "Dumbbell Bent Over Row", "sets": 4, "reps": 10, "weight": 20},
        {"name": "Incline Row", "sets": 3, "reps": 12},
        {"name": "Dumbbell Hammer Curl", "sets": 3, "reps": 12, "weight": 20},
        {"name": "Hanging Knee Raise", "sets": 3, "reps": 12}
      ] },
    { "name": "Home legs", "days": ["Friday"],
      "exercises": [
        {"name": "Dumbbell Goblet Squat", "sets": 4, "reps": 12, "weight": 20},
        {"name": "Bulgarian Split Squat", "sets": 3, "reps": 10},
        {"name": "Dumbbell Romanian Deadlift", "sets": 3, "reps": 12, "weight": 20},
        {"name": "Single-Leg Glute Bridge", "sets": 3, "reps": 12},
        {"name": "Sled Push", "sets": 3, "reps": 20},
        {"name": "Barbell Standing Calf Raise", "sets": 3, "reps": 15},
        {"name": "Side Plank", "sets": 3, "time": 30}
      ] }
  ]
}`;
const isOurs = (t) => t.includes('Build me a training routine using only'), isPlan = (t) => !!t && !isOurs(t) && readPlans(t).length > 0;
page('ai1', {
  t: 'Ask any AI', keys: () => [topKey('dots', 'More options', () => go('ai-more'))], ready: (p) => { p.flow.style.minHeight = '100%'; }, seen: (p) => p.paint && p.paint(),
  make: (p) => {
    const e = make(`<section class="card cb-ai"><div class="cb-way">${[['copy', 'Copy the request'], ['chat-circle-dots', 'Paste it into any AI and say what you want'], ['clipboard-text', 'Come back with its answer']].map(([i, t]) => `<div><i>${ic(i, 30)}</i><b>${t}</b></div>`).join('')}</div></section>`), discs = $$('.cb-way i', e), line = new Spring(ai.copied ? 1 : 0, .6, .9), b = body([line], () => e.style.setProperty('--f', clamp(line.x, 0, 1))); b.draw(); let was = ai.copied; const look = () => { discs[0].innerHTML = ic(ai.copied ? 'done' : 'copy', ai.copied ? 32 : 30); discs[0].classList.toggle('ok', ai.copied); }; look(); p.paint = () => { look(); if (ai.copied !== was) { was = ai.copied; bump(discs[0], .5); } line.go(ai.copied ? 1 : 0); wake(b); }; return [steps2(1, 0), e];
  },
  foot: (a, p) => keys([{ t: 'Copy request', i: 'copy', main: 1, tap: () => { copy1(ai.sent = requestText()); ai.copied = true; ai.wrong = ''; p.paint(); buzz('Set done'); after(() => path.at(-1) === p && go('ai2'), 480); } }], 66),
});
page('ai2', {
  t: 'Paste its answer', keys: () => [topKey('dots', 'More options', () => go('ai-more'))], ready: (p) => { p.flow.style.minHeight = '100%'; }, left: () => { ai.wrong = ''; ai.missed = []; },
  make: (p) => {
    const e = make(`<section class="card cb-ans"><label><span class="cb-hint">${ic('clipboard-text', 54)}<b>Paste the AI’s answer here</b></span><textarea aria-label="The answer of the AI" spellcheck="false"></textarea></label><div class="cb-bad" aria-live="polite"><div><b></b><span></span></div></div></section>`), n = $('textarea', e), hint = $('.cb-hint', e), bad = $('.cb-bad', e), inn = bad.firstChild, up = new Spring(0, .42, .76), x = new Spring(0, .3, .3), b = body([up, x], () => { bad.style.height = Math.max(0, up.x * inn.offsetHeight) + 'px'; bad.style.opacity = clamp(up.x * 1.4 - .3, 0, 1); e.style.translate = x.x + 'px 0'; }); n.value = ai.text; p.busy = false; /* a long answer fades out at the edges */
    const edge = () => { const a = clamp(n.scrollTop, 0, 40), z = clamp(n.scrollHeight - n.clientHeight - n.scrollTop, 0, 54); n.style.maskImage = n.style.webkitMaskImage = `linear-gradient(transparent,#000 ${a}px,#000 calc(100% - ${z}px),transparent)`; }; n.addEventListener('scroll', edge, { passive: true });
    const empty = () => !ai.text.trim(), paint = () => { hint.style.opacity = empty() ? 1 : 0; if (p.key) { const t = p.busy || ai.wrong || empty() ? 'Paste' : 'Import'; if (p.key.t !== t) { p.key.t = t; $('span', p.key).textContent = t; $('svg', p.key).outerHTML = ic(t === 'Paste' ? 'clipboard-text' : 'download'); bump($('span', p.key), .8, .6); bump($('svg', p.key), .6); } } edge(); $('b', inn).textContent = ai.wrong; $('span', inn).innerHTML = ai.missed.length ? `${ai.missed.length === 1 ? '1 name was' : `${ai.missed.length} names were`} not in your library<br>${ai.missed.map(esc).join(' · ')}` : ''; up.go(ai.wrong ? 1 : 0); wake(b); };
    const fail = (t, missed = []) => { ai.wrong = t; ai.missed = missed; buzz('Problem'); x.v = 900; paint(); };
    /* busy: an answer is read and put in by itself, and the key only waits */
    p.take = (t) => { ai.text = n.value = t; ai.wrong = ''; ai.missed = []; p.busy = true; n.blur(); n.scrollTop = 0; paint(); bump(n, .97, .6); clearTimeout(p.t1); p.t1 = after(() => { p.busy = false; p.run(); }, 750); };
    /* read, and put into Custom workouts. The days count only when no week is planned */
    p.run = () => { if (path.at(-1) !== p) return; if (!isPlan(ai.text)) return fail('Nothing changed. Copy your AI’s last answer, all of it, then paste again.'); const r = weigh(readPlans(ai.text)); if (!r.n) return fail('No exercise in that file matched your library', r.missed); const done1 = takeIn(r, { days: !own.week.some((d) => d.length), copies: r.owned === r.n && !r.notes }); ai.done = { ...done1, missed: r.missed, notes: done1.n ? 0 : r.notes }; ai.text = ''; ai.copied = false; skip1('ai1'); swapTo('ai3'); };
    p.paste = async () => { if (p.busy) return clip1.now ? clip1.now() : buzz('Tick'); const was = ai.text; p.busy = true; let t = await clip1(ai.wrong ? n : hint); p.busy = false; if (path.at(-1) !== p || ai.text !== was) return paint(); if (!t || !t.trim() || isOurs(t) || (ai.wrong && t === ai.text)) t = ANSWER; p.take(t); };
    n.onfocus = () => { hint.style.opacity = 0; }; n.onblur = paint; n.oninput = () => { ai.text = n.value; ai.wrong = ''; ai.missed = []; paint(); hint.style.opacity = 0; }; n.onkeydown = (k) => k.stopPropagation(); p.paint = paint; after(paint, 0); return [steps2(2, 1), e];
  },
  foot: (a, p) => { const k = keys([{ t: 'Paste', i: 'clipboard-text', main: 1, tap: () => (p.key.t === 'Import' ? p.run() : p.paste()) }], 66); p.key = k.firstChild; p.key.t = 'Paste'; return k; },
});
/* back in the app with the answer copied: it is read by itself */
addEventListener('focus', () => { const p = path.at(-1); if (!p || p.id !== 'ai2' || !ai.copied || sheet || p.busy) return; clip1().then((t) => { if (path.at(-1) === p && !p.busy && t !== ai.text && isPlan(t || '')) p.take(t); }); });
/* the check draws itself: first the ring, then the tick */
const check1 = (s = 132) => { const e = make(`<svg class="cb-check" width="${s}" height="${s}" viewBox="0 0 132 132" fill="none" stroke="${G1}" stroke-width="10" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path pathLength="1" d="M66 9a57 57 0 1 1-.01 0"/><path pathLength="1" d="M41 68l17 17 34-36"/></svg>`), [r, t] = e.children, a = new Spring(0, .9, 1), z = new Spring(0, .5, .86), put = (p, q) => { p.setAttribute('stroke-dasharray', `${clamp(q, 0, 1)} 2`); p.style.visibility = q > .003 ? '' : 'hidden'; }, b = body([a, z], () => { put(r, a.x); put(t, z.x); }); b.draw(); after(() => { a.go(1); wake(b); }, 220); after(() => { z.go(1); wake(b); buzz('Finish'); bump(e, .94, .4); }, 760); return e; };
page('ai3', {
  t: '', ready: (p) => { p.flow.style.minHeight = '100%'; $('.back', p.el).style.visibility = 'hidden'; },
  make: () => { const r = ai.done || { n: 0, ex: 0, ids: [], missed: [], notes: 0 }, ws = r.ids.map(own.find).filter(Boolean), e = make(`<section class="cb-end"><h2>All done</h2><p>${r.n ? `${many(r.n, 'workout')} added · ${many(r.ex, 'exercise')}` : `Workout notes added · ${many(r.notes, 'note')}`}</p></section>`); e.prepend(check1()); const list = pile(ws.map((w) => row({ pre: `<span class="cb-pic">${art1(w.ex[0].id)}</span>`, t: esc(w.n), l: sizeOf(w), cls: 'cb-dp', end: `<i class="cb-hue" style="background:${w.c}"></i>`, go: 'mine', args: { id: w.id } }))); if (ws.length) e.append(list); if (r.missed.length) e.append(make(`<div class="cb-miss"><b>${r.missed.length === 1 ? '1 name was' : `${r.missed.length} names were`} not in your library</b><span>${r.missed.map(esc).join(' · ')}</span></div>`)); arrive([...list.children], { wait: 900, gap: 90 }); return e; },
  /* the last tap on Paste does not hit Done */
  foot: () => { const born = performance.now(); return keys([{ t: 'Done', main: 1, tap: () => { if (performance.now() - born < 700) return; const r = ai.done; back(); r && show1(r); } }], 66); },
});
const PLANFILES = () => [{ n: 'answer-from-ai.json', l: '3 workouts', text: ANSWER }, { n: 'notes.txt', l: 'Text', i: 'file-text', text: 'Buy protein, call mum' }, { n: 'crossfit-box.json', l: '1 workout', text: '{"name":"Box day","exercises":["Sled Push","Wall Ball"]}' }];
door('ai-more', () => menu1('More options', [{ i: 'share', c: B1, t: 'Share as a file', stay: 1, tap: () => shareWin('gymmane-exercises.txt', `${MOVES.filter((m) => placeHas(m.e)).length} exercises`, 'file-text', () => { ai.copied = true; const p = path.at(-1); if (p && p.id === 'ai1') { p.paint(); go('ai2'); } }) }, { i: 'file-arrow-up', c: B1, t: 'Choose file', stay: 1, tap: () => fileWin(PLANFILES(), (x) => { const p = path.at(-1); if (p && p.id === 'ai2') return p.take(x.text); const q = go('ai2'); after(() => q && q.take && q.take(x.text), 420); }) }, { i: 'brackets-curly', c: W1, t: 'See the format', stay: 1, tap: () => go('ai-format') }]));
door('ai-format', () => drawer({ t: 'See the format', make: () => make(`<pre class="cb-code">${esc(FORMAT)}</pre>`), foot: () => keys([{ t: 'Copy', i: 'copy', tap: () => shut1(0, () => { copy1(FORMAT); tell('copy', W1, 'Format copied', ''); }) }]) }));
