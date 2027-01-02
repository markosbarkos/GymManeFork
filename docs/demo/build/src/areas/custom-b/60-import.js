/* ---- workouts from a friend’s file, an AI or a table, and the way out */
const SHARED = `{
  "program": "Push Pull",
  "unit": "lb",
  "routines": [
    { "name": "Push", "days": ["Monday"],
      "exercises": [
        {"name": "Barbell Bench Press", "sets": 4, "reps": 8},
        {"name": "Seated Dumbbell Shoulder Press", "sets": 3, "reps": 10},
        {"name": "Dumbbell Lateral Raise", "sets": 3, "reps": 12},
        {"name": "Cable Pushdown", "sets": 3, "reps": 12},
        {"name": "Push-up", "sets": 2, "reps": 15},
        {"name": "Plank", "sets": 3, "time": 45}
      ] },
    { "name": "Pull", "days": ["Thursday"],
      "exercises": [
        {"name": "Pull-up", "sets": 4, "reps": 6},
        {"name": "Cable Seated Row", "sets": 3, "reps": 10},
        {"name": "Face Pull", "sets": 3, "reps": 15},
        {"name": "Barbell Curl", "sets": 3, "reps": 10},
        {"name": "Dead Hang", "sets": 2, "time": 40}
      ] }
  ]
}`;
const filesNow = () => { const mine = own.list.filter((w) => !w.off && w.ex.length), a = mine.slice(0, 2), noted = mine.slice(0, 1).map((w) => ({ ...w, ex: w.ex.map((e, i) => ({ ...e, note: e.note || (i < 2 ? 'Slow on the way down' : '') })) })); return [{ n: 'push-pull.json', l: '2 workouts', text: SHARED }, { n: 'leg-day.csv', l: 'Table', text: 'Workout,Exercise,Sets,Reps,Weight (lb)\nLeg day,Goblet Squat,4,10,45\nLeg day,Dumbbell Lunge,3,12,20\nLeg day,Hip Thrust,3,10,95\nLeg day,Sled Push,3,20,90' }, a.length && { n: 'my-workouts.json', l: many(a.length, 'workout'), text: writeOut(a) }, noted.length && { n: 'with-notes.json', l: '1 workout', text: writeOut(noted) }, { n: 'holiday.txt', l: 'Text', i: 'file-text', text: 'Flights, hotel, sun cream' }].filter(Boolean); };
door('import-workouts', (a = {}) => {
  let text = a.text || '', name = a.name || '', r = null, days = false, s, told = !!text, late = 0, put0 = 0; const top = make('<div></div>'), low = make('<div class="cb-read"></div>'), foot = make('<div></div>');
  const read = () => { const ps = text.trim() ? readPlans(text) : []; r = ps.length ? weigh(ps) : null; if (r && !r.n) r = { ...r, none: true }; days = !!r && r.days && !own.week.some((d) => d.length); };
  /* put0: the second tap on Paste does not hit Add. told: that nothing can be read is said after a paste or a file, or when one stops typing */
  const add = (o) => performance.now() - put0 > 500 && shut1(0, () => { const done1 = takeIn(r, { ...o, days }); tell(done1.n ? 'download' : 'note', G1, done1.n ? `${many(done1.n, 'workout')} added` : 'Workout notes added', done1.n ? many(done1.ex, 'exercise') : many(r.notes, 'note'), done1.undo, done1.redo); show1(done1); });
  const put = (t, n = '') => { text = t; name = n; told = true; clearTimeout(late); put0 = performance.now(); grow1(s, () => { read(); head1(); paint(true); }); buzz(r && !r.none ? 'Set done' : 'Problem'); };
  const file1 = () => fileWin(filesNow(), (x) => go('import-workouts', { text: x.text, name: x.n })), paste = async () => { if (clip1.now) return clip1.now(); const was = text, t = await clip1(top); if (sheet !== s || text !== was) return; put(t && t.trim() && !isOurs(t) ? t : SHARED); };
  const head1 = () => { const f = name ? pile([row({ i: 'file', c: W1, t: esc(name), end: `<button class="cb-x" data-s=".85" aria-label="Remove the file">${ic('x', 20)}</button>` })]) : pile([field({ v: text, ph: '{ &quot;name&quot;: &quot;Push&quot;, &quot;exercises&quot;: [ … ] }', lines: 4, f: (v) => { text = v; told = false; clearTimeout(late); late = setTimeout(() => { if (sheet !== s || told) return; told = true; grow1(s, () => paint(true)); }, 1000); grow1(s, () => { read(); paint(); }); } })]); const x = $('.cb-x', f); if (x) x.onclick = () => put(''); top.replaceChildren(f); };
  const paint = (soft) => {
    const any = text.trim(), good = r && !r.none, allMine = good && r.owned === r.n, out = []; if (good) { out.push(lab(`${many(r.n, 'workout')} · ${many(r.ex, 'exercise')}`, r.plans.every((p) => p.g === r.plans[0].g) ? esc(r.plans[0].g) : ''), pile(r.plans.map((p) => row({ pre: `<span class="cb-pic">${art1(p.ex[0].id)}</span>`, t: esc(p.n), l: [p.mine ? '<em class="cb-own">Already yours</em>' : p.days.map((d) => DAY3[d]).join(', '), many(p.ex.length, 'exercise')].filter(Boolean).join(' · '), cls: 'cb-dp' })))); if (r.missed.length) out.push(make(`<div class="cb-miss"><b>${r.missed.length === 1 ? '1 name was' : `${r.missed.length} names were`} not in your library</b><span>${r.missed.map(esc).join(' · ')}</span></div>`)); if (r.days) out.push(make('<i class="cb-gap"></i>'), pile([flick({ i: 'week', c: B1, t: 'Use its days too', l: own.week.some((d) => d.length) ? `Replaces ${[...new Set(r.plans.flatMap((p) => p.days))].sort().map((d) => DAY3[d]).join(', ')}` : '', at: days, f: (v) => { days = v; } })])); } else if (any && told) out.push(make(`<div class="cb-miss"><b>Nothing here GymMane can import</b>${r ? `<span>${r.missed.map(esc).join(' · ')}</span>` : ''}</div>`)); low.replaceChildren(...out); if (soft) arrive(out, { from: 18, gap: 30 });
    foot.replaceChildren(good ? keys([allMine && !r.notes ? { t: 'Add as a copy', i: 'copy', main: 1, tap: () => add({ copies: true }) } : allMine ? { t: 'Add the notes', i: 'note', main: 1, tap: () => add({ notes: true }) } : { t: 'Add to Custom workouts', main: 1, tap: () => add({}) }]) : keys([{ t: 'Paste', i: 'clipboard-text', main: 1, tap: paste }, { t: 'Choose file', i: 'file-arrow-up', tap: file1 }]));
  };
  read(); return s = drawer({ t: 'Import workouts', make: () => { head1(); paint(); return [top, low]; }, foot: () => foot });
});
/* the whole week as a page to print, or one workout as a file. The paper shows what is really on it */
door('share-week', () => {
  const ws = sorted1().filter((w) => w.ex.length), sign = `<span class="cb-sh">${ic('share', 22)}</span>`, plan1 = planOf(own.plan), days = sevenOf().map((i) => { const w = alive1(own.week[i]).map(own.find); return `<span><u style="background:${w.length ? split1(w) : '#1A211D14'}">${DAY3[i][0]}</u>${w.length ? `<b>${esc(w[0].n)}${w.length > 1 ? ` + ${w.length - 1}` : ''}</b>` : courseOn((daysNow().find((o) => o.i === i) || { d: 0 }).d) ? '<b>Your course</b>' : '<s></s>'}</span>`; }).join('');
  return drawer({ t: 'Share my week', make: () => {
    const doc = make(`<button class="cb-doc" data-s=".97"><span class="cb-paper"><span><strong>${plan1 ? esc(plan1.n) : 'My week'}</strong>${days}</span></span><span><b>Plan as PDF</b><span>${many(ws.length, 'workout')}</span>${sign}</span></button>`), list = make('<div class="cb-sheets"></div>'); doc.onclick = () => shareWin('My week.pdf', `Your week and ${many(ws.length, 'workout')}`, 'pdf');
    list.append(...ws.map((w) => { const e = make(`<button data-s=".95" aria-label="Share ${esc(w.n)}">${art1(face1(w))}<span><b>${esc(w.n)}</b><span>${many(w.ex.length, 'exercise')}</span></span><i>${ic('share', 19)}</i></button>`); e.onclick = () => shareWin(w.n + '.json', many(w.ex.length, 'exercise')); return e; })); return [doc, lab('One workout'), list];
  } });
});
/* the drawing of a workout, so that two beside each other rarely look the same */
const face1 = (w) => { const twin = own.list.filter((x) => x.ex.length && x.ex[0].id === w.ex[0].id).indexOf(w); return (w.ex[twin] || w.ex[0]).id; };
