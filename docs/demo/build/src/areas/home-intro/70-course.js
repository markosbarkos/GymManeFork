/* ---- the course: three dots, pause, the way back after a long break, and a look at one level */
const pcp = $('#p-course'), heroK = $('.keys', hero), resume = keys([{ t: 'Carry on with the course', main: 1, tap: () => courseOn(true) }], 70), wasAt = make('<div class="hi-was"><span class="sub"></span><div><i></i><u></u></div></div>'); resume.classList.add('hi-res'); resume.hidden = true; wasAt.hidden = true; $('.well', hero).after(resume); $('.nowm', hero).before(wasAt); $('.top', pcp).append(topKey('dots', 'More options', () => go('course-more')));
const courseOn = (v) => { const set1 = (x) => { fit1.course = x; news1('fit', 'course'); look(); }; set1(v); buzz(v ? 'Set done' : 'Tick'); v ? tell('play', G1, 'Course goes on', '', () => set1(false), () => set1(true)) : tell('pause', W1, 'Course paused', '', () => set1(true), () => set1(false)); };
courseLook = () => {
  const off = !fit1.course, ill = !!plan && plan.kind === 'sick', res = off && !ill; heroK.classList.toggle('hi-off', off); if (resume.hidden === res) { resume.hidden = !res; if (res && !still.matches) bump(resume, .93, .5); } const w = wasLv() > level; wasAt.hidden = !w; if (w) { $('.sub', wasAt).textContent = `You were at level ${wasLv()}`; $('i', wasAt).style.width = level / wasLv() * 100 + '%'; }
  const p = off ? 'Paused' : ''; if (off && $('#hw').textContent !== p) { mood = p; words2(); } if (!off && mood === 'Paused' && !ill) { mood = ''; words2(); }
  if (!wait) { words2(); arcTo(shown(), true); if (sub === 'course') courseSeen && courseSeen(); }
  const hz = $('.hero .hi-hd') || hero.appendChild(make('<span class="ez hi-hd" hidden>Harder</span>')); hz.hidden = hard1.hidden;
};
/* well again: the course goes on too, also when it was paused before */
$$('.well button').forEach((b) => { b.onclick = () => { const on1 = fit1.course; fit1.course = true; better(); if (!on1) news1('fit', 'course'); look(); }; });
door('course-more', () => menu([{ i: 'sliders', c: G1, t: 'Your training', stay: 1, tap: () => go('your-training') }, { i: 'starF', c: G1, t: 'Favourite muscles', tap: () => go('setup-one', { k: 'fav' }) }, fit1.course && !(plan && plan.kind === 'sick') && { i: 'pause', c: W1, t: 'Pause the course', tap: () => courseOn(false) }, { i: 'again', c: W1, t: 'Start over', stay: 1, tap: () => go('course-over') }]));
door('course-over', () => ask({ t: 'Start the course over?', l: `You go back to level ${HS.began || BEGIN[fit1.start]}. Your history stays.`, yes: 'Start over', f: () => { const L = HS.began || BEGIN[fit1.start], was = [level, did], again1 = () => levelAt(L, 0); again1(); HS.swaps = {}; HS.best = 0; if (sub === 'course') lv.scrollTop = 0; tell('again', W1, `Back to level ${L}`, '', () => { levelAt(...was); look(); }, () => { again1(); look(); }); look(); } }));
/* one level: its muscles and its four exercises */
const atPic = (id) => (LAD.flat().some((q) => q[0] === id) ? id : 'x-' + id);
door('course-step', ({ n = level, back: b1 } = {}) => { const a = atLevel(n), all1 = n === level ? planAt(1, 0).xs.map((m) => ({ id: m.id, n: nameOf1(m.id), set: setsOf({ ...m, fresh: false }), pic: atPic(m.id) })) : a.all, h = heatNow(all1.map((m) => [0, 0, m.id])), self = () => DOORS['course-step']({ n }), s = drawer({ t: `Level ${big(n)}`, right: () => make(`<span class="sub">${n < level ? pastWord(n).replace(/^Done.*/, 'Done') : n === level ? `${shown()} of ${need(n)} workouts` : `${need(n)} workouts`}</span>`), make: () => { const m = bodyMap({ heat: h, high: 190 }); m.classList.add('hi-lm'); return [m, pile(all1.map((m1, i) => { const r = row({ img: (moveOf(m1.id) ? 'x-' : '') + m1.id, t: m1.n, l: `${m1.fresh && i === a.slot ? 'New, ' : ''}${m1.set || `2 sets of ${m1.d.replace(/^(\S+\s(?:reps|s))/, BOTH.has(m1.id) ? '$1 each side' : '$1')}`}`, tap: () => go('ex-preview', { id: m1.id, back: self }) }); if (m1.id === a.now.id) r.classList.add('hi-hit'); return r; }))]; } }); return s; });
/* a level that is opened in its place: every exercise can be looked at, and its muscles too */
lv.addEventListener('click', (e) => {
  const r = e.target.closest('.lvr'); if (!r) return; const x = e.target.closest('.four>*'); if (x) { e.stopPropagation(); if (x.dataset.b) return go('course-step', { n: +r.dataset.n }); return go('ex-preview', { id: x.dataset.id }); }
  const b = $('.in', r); if (e.target.closest('.row') && !b.firstChild) { const n = +r.dataset.n, a = atLevel(n); b.innerHTML = `<div class="four hi-four">${a.all.map((m, i) => `<button data-id="${m.id}" data-s=".95" class="${i === a.slot ? 'hit' : ''}"><img src="img/${picOf1(m)}.webp" alt="">${m.n}<em>${m.d}</em></button>`).join('')}<button data-b="1" data-s=".97" class="hi-mk"><span></span><b>Muscles</b>${ic('caret-right', 20)}</button></div>`; $('.hi-mk span', b).append(bodyMap({ heat: heatNow(a.all.map((m) => [0, 0, m.id])), high: 54 })); }
}, true);

/* who did not start at level 1 has not done the levels before it */
startAt = () => HS.began || 1;
/* doors for other pages */
door('your-level', () => go('setup-one', { k: 'start' })); door('favourite-muscles', () => go('setup-one', { k: 'fav' })); door('go-easy-on', () => go('setup-one', { k: 'easy' }));

/* ---- Your training: the setup at a glance. Each part says its name, what is set now, and shows its own picture. hit: the part that was just changed */
door('your-training', (a = {}) => {
  const f = fit1, w = week7(), open1 = (k) => () => shut(() => go('setup-one', { k, sheet: { from: a.from } }));
  const names = (xs) => (xs.length > 1 ? `${xs[0]} +${xs.length - 1}` : xs[0] || ''), fav = f.fav.map((k) => MUSCLE[k]);
  return drawer({ t: 'Your training', make: () => {
    const d = make(`<div class="hk-t6"><button class="w" data-s=".97" data-k="times" aria-label="Schedule"><span>Schedule</span><b>${trainLine(f) || 'Not set'}</b><span class="hi-w7">${w.map((n) => `<span class="${f.free[n].length ? 'on' : ''}"><i></i>${DAY3[n][0]}</span>`).join('')}</span></button><button data-s=".96" data-k="start" aria-label="Your level"><span>Your level</span><b>Level ${big(level)}</b><em>Where you are</em><span class="hk-pc"><img src="${imgOf(['wall-push-up', 'I4hDWkc', 'lBDjFxJ'][rangeOf(level)])}" alt=""></span></button><button data-s=".96" data-k="hard" aria-label="Course difficulty"><span>Course difficulty</span><b>${PACE[f.hard][0]}</b><em>How fast it goes</em><span class="hk-pc">${pillars(f.hard, 44)}</span></button><button data-s=".96" data-k="fav" aria-label="Favourite muscles"><span>Favourite muscles</span><b>${names(fav) || 'None yet'}</b><span class="hk-bm"></span></button><button data-s=".96" data-k="easy" aria-label="Go easy on"><span>Go easy on</span><b>${names(f.easy) || 'Nothing'}</b><span class="hk-bm"></span></button><button class="w" data-s=".97" data-k="where" aria-label="Environment and items"><span>Environment and items</span>${f.spots.map((s) => `<span class="hi-tr2"><img src="${PICS[s]}" alt=""><span><b>${SPOTS[s][0]}</b><em>${nItems(f.items[s].size)}</em></span><span><b>${canDo(s, f.items[s])}</b><em>exercises</em></span></span>`).join('')}</button></div>`);
    const [b1, b2] = $$('.hk-bm', d); b1.append(bodyMap({ paint: favPaint(f.fav), high: 86 })); b2.append(jointMap(f.easy, 86));
    [...d.children].forEach((b) => { b.onclick = open1(b.dataset.k); if (a.hit && (a.hit === 'items' ? 'where' : a.hit) === b.dataset.k) after(() => bump(b, .9, .4), 420); });
    return [a.from === 'settings' ? pile([row({ pre: `<span class="num ok">${big(level)}</span>`, t: 'Your course', v: f.course ? `Level ${big(level)}` : 'Paused', tap: () => shut(() => openSub('course', null, () => go('your-training', { from: a.from }))) })]) : null, d].filter(Boolean);
  } });
});

/* the days the levels were finished stand in the history: so many workouts of the course ago. Alex took two for a level up to 20 and four after that. Further back than the history goes, the usual pace is counted on */
doneAgo = (n) => { const ws = me.log ? me.log.all().filter((w) => w.kind === 'course') : []; let k = did; for (let i = n + 1; i < level; i++) k += i < 21 ? 2 : 4; return ws.length ? D - (k < ws.length ? ws[k].d : Math.round(ws.at(-1).d - (k - ws.length + 1) * 2.25)) : null; };
after(() => { const ws = me.log ? me.log.all() : []; ALL.forEach((a) => { if (a.key.startsWith('work') && isDone(a) && ws.length >= a.of) a.d = ws[ws.length - a.of].d; }); }, 0);
/* the page is built anew when it would say something else: other things, another place, another difficulty, another day. Its place in view stays */
let built1 = ''; const courseKey = () => [placeKey(), level, fit1.hard, D, HS.began, me.log ? me.log.all().length : 0].join();
courseSeen = () => { const k = courseKey(); if (k === built1 || wait) return; built1 = k; const y = lv.scrollTop - hero.offsetTop; buildLevels(); lv.scrollTop = hero.offsetTop + y; };
