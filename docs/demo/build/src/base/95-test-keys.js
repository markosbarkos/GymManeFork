/* ---- the keys beside the phone. They are no part of the app. Five tabs say what a key does, a short line says what one will see, and whatever is pretended stands in white (or as a switch) as long as it lasts.
   tryKey(group, {i, c, t: title, l: line, f: tap, at: () => on now?, sw: a switch, goes: opens a page}) adds a key from anywhere. pretend({on: () => the words or '', off}) tells the line "On the phone now" and the key "Back to today" */
const bandOn = () => TRY.band && TRY.band(), TRY = { band: null, keys: [], lies: [], over: [], back: [] };
/* what lies on top of the phone (the month as a story, a photo, a pass) closes before a key shows something. Something that runs, like a timer, closes only for a key that opens a page. Each part puts its own way to close in TRY.over: f(opens a page?) */
const clearTop = (page1) => TRY.over.forEach((f) => f(page1));
/* Back, like the key of an Android phone: what lies on top closes (a sheet goes back to the one it came from first), then one page goes back, then Home comes. A part whose layer is no sheet and no page puts its own way in TRY.back: f() gives true when it has closed something.
   look: only asks whether there is something to go back from */
const goBack = (look) => {
  if (!lock.hidden) return false; const up = pops.findLast((p) => p.wide && !p.gone), does = (f) => { if (!look) f(); return true; }, typing = document.activeElement;
  if (!look && typing && phone.contains(typing) && typing.matches('input,textarea')) typing.blur();
  if (up) return does(() => { up.seen = true; up.leave(); }); if (sheet) return does(() => sheet.stepBack() || sheet.close()); if (!look && TRY.back.some((f) => f())) return true;
  if (path.length) return does(() => window.__back()); if (sub) return does(() => comeBack()); if (picking) return does(() => { endPick(); buzz('Tap'); }); return here ? does(() => tab('home')) : false;
};
const slept = (m) => () => { bandOn(); const was = here === 2 && !sub; if (sheet) sheet?.close(); tab('health'); after(() => sleepDay(m), was ? 0 : 420); };
const ate = (n) => () => { const was = here === 3 && !sub; if (sheet) sheet?.close(); tab('food'); after(() => { kc.go(n); wake(kcB); foodDay(); buzz('Set done'); }, was ? 0 : 420); };
const hear = (k) => () => { wakeEars(); sound(k); };
const undoOne = () => say({ i: 'cal', c: '#6FB6FF', t: 'Moved to Saturday', l: 'Full body', f: 'Landing', act: 'Undo', do: () => buzz('Tick') });
const winTest = (key) => () => { const a = ALL.find((x) => x.key === key), k = 'feat:' + key; K[k] = { i: a.i, c: a.c, t: a.time ? `${a.t} with GymMane` : a.t, l: 'New achievement', feat: 1, a, f: 'Landing', bell: 1, sw: 'course' }; say(k); };
const old1 = ([i, c, t, f]) => ({ i, c, t, f });
const TABS5 = [
  ['Pages', 'Opens a page', '', [['Pages', '', '', 'rows']]],
  ['Home', 'Changes Home', '', [['Card', 'Today’s card', 'Pretends a kind of day. White is the one you see now', 'three'], ['Below', 'Sections below the card', 'All at once. Home rolls down and shows them', 'two']]],
  ['Days', 'Changes the day', '', [['Course', '', '', 'rows'], ['Level', 'Your level', 'Your course jumps there', 'four'], ['Sleep', 'Last night', 'Opens Health with this night', 'three'], ['Eaten', 'Eaten today', 'Opens Food. The goal is 2,400 kcal', 'three']]],
  ['Pretend', 'Pretends that something is missing or wrong', '', [['Days', '', '', 'rows'], ['Health', 'Health', 'Opens Health, so you see it there', 'rows'], ['Band', 'Your band', 'Pretends how the band is doing and opens its page', 'two']]],
  ['Messages', 'Shows a message at the top of the phone', '', [['Pop-ups', '', '', 'two'], ['Sounds', 'Only the sound', '', 'two'], ['Awards', 'New achievement', '', 'two'], ['All', 'All other messages', '', 'two']]],
];
const tryEl = $('.try'), [cats0, chips0, felt0] = ['#cats', '#chips', '#felt'].map((q) => $(q)), tyIn = make(`<div class="ty-in"><i class="ty-gr"></i><div class="ty-hd"><div><h1>Try the app</h1><button class="ty-return" data-s=".94" aria-label="Back, like the key of the phone">${ic('back', 24)}Back</button></div><p>The phone is the app, and everything in it works. These keys are only here to test it.</p></div><button class="ty-first" data-s=".97"><span class="ty-go">${ic('play', 24)}</span><span><b>First start</b><em>The introduction in 8 steps</em></span></button><div class="ty-now"><div aria-live="polite"><span>On the phone now</span><b></b><em></em></div><button class="ty-back" data-s=".94">${ic('cal', 20)}Back to today</button></div></div>`);
const tyBar = make(`<div class="ty-bar"><button class="ty-return" data-s=".92" aria-label="Back, like the key of the phone">${ic('back', 26)}</button><button class="ty-last" data-s=".95"><span><small hidden>Again</small><b>First start</b></span></button><button class="ty-open" data-s=".95" aria-expanded="false"><span>Try the app</span></button><button class="ty-back" data-s=".95"><span>Back to today</span></button></div>`);
tryEl.replaceChildren(tyIn, tyBar); tyIn.append(cats0, chips0, felt0); chips0.innerHTML = '';
const hosts = {}, panes = TABS5.map(([name, t, , secs], i) => {
  const p = make(`<div class="ty-p" data-t="${name}"><h2>${t}</h2></div>`); p.hidden = i > 0;
  secs.forEach(([g, t2, l, kind]) => { const e = make(`<section class="ty-s">${t2 ? `<h3>${t2}<i></i></h3>` : ''}${l ? `<p>${l}</p>` : ''}<div class="chips ty-${kind}" data-g="${g}"></div></section>`); hosts[g] = $('.chips', e); p.append(e); });
  const fade1 = () => { const a = clamp(p.scrollTop, 0, 30), b = clamp(p.scrollHeight - p.clientHeight - p.scrollTop, 0, 30); p.style.maskImage = p.style.webkitMaskImage = `linear-gradient(transparent,#000 ${a}px,#000 calc(100% - ${b}px),transparent)`; }; p.addEventListener('scroll', fade1, { passive: true }); new ResizeObserver(fade1).observe(p); chips0.append(p); return p;
});
const cats = seg(cats0, TABS5.map((x) => x[0]), 0, (i) => { panes.forEach((p, j) => { p.hidden = j !== i; }); panes[i].scrollTop = 0; arrive([...panes[i].children], { from: 14, gap: 22 }); });
/* on a phone the keys stand in a sheet under the app: it goes down with every key, so one sees what happens */
const low1 = matchMedia('(max-width:819px)'), tyY = new Spring(1, .42, .84); let tyOpen = false;
const tyB = body([tyY], () => { tyIn.style.transform = low1.matches ? `translateY(${tyY.x * 100}%)` : ''; tyIn.style.visibility = low1.matches && tyY.x > .995 && !tyOpen ? 'hidden' : ''; });
tyB.draw(); low1.addEventListener('change', () => { tyOpen = false; tyY.set(1); tyB.draw(); cats.fit(); });
const tyShow = (v, speed) => { tyOpen = v; const b = $('.ty-open', tyBar); b.setAttribute('aria-expanded', v); b.firstChild.textContent = v ? 'Close' : 'Try the app'; tyY.go(v ? 0 : 1, speed); wake(tyB); if (v) { cats.fit(); seeTry(); } };
$('.ty-open', tyBar).onclick = () => { buzz('Tap'); tyShow(!tyOpen); };
phone.addEventListener('pointerdown', () => { if (tyOpen) tyShow(false); });
tyIn.canMove = (dx, dy, on1) => { const p = on1.closest && on1.closest('.ty-p'); return low1.matches && !(p && (dy < 0 || p.scrollTop > 0)); };
{ let at = 0; finger(tyIn, { axis: 'y', can: () => low1.matches, start: () => { at = tyY.x; }, move: (dx, dy) => { const H = tyIn.offsetHeight, y = at * H + dy; tyY.set((y < 0 ? 0 : y) / H); wake(tyB); tyB.draw(); }, end: (v) => { if (!v) return; const H = tyIn.offsetHeight; tyShow(!(tyY.x + v.vy * .2 / H > .35), v.vy / H); } }); }
/* one key. The title stays its only text, so it is found by it */
let last1 = null; const lastB = $('.ty-last', tyBar), used = (b, t) => { last1 = b; $('b', lastB).textContent = t; $('small', lastB).hidden = false; if (tyOpen) tyShow(false); };
const tryKey = (g, o) => {
  const h = hosts[g] || hosts.Days, b = make(`<button data-s=".96"${o.sw ? ' role="switch"' : ''}>${o.i ? dot({ i: o.i, c: o.c }, 19) : ''}<span${o.l ? ` data-l="${o.l}"` : ''}>${o.t}</span>${o.sw ? '<u class="tg"><i></i></u>' : o.goes ? ic('right', 18) : ''}</button>`); b.classList.toggle('ty-pick', !!o.at && !o.sw);
  if (o.sw) { const n = $('.tg i', b), x = new Spring(o.at() ? 24 : 0, .36, .58), d = body([x], () => { n.style.transform = `translateX(${x.x}px)`; }); d.draw(); b.turn = (v) => { x.go(v ? 24 : 0); wake(d); }; }
  b.onclick = () => { if (!lock.hidden) { unlock(); if (o.t === 'Lock screen') return; } used(b, o.t); landed(); if (!['Pop-ups', 'Sounds', 'Awards', 'All'].includes(g)) clearTop(!!o.goes); o.f(b); seeTry(); after(seeTry, 470); }; if (o.at) TRY.keys.push([b, o]); o.first ? h.prepend(b) : h.append(b); return b;
};
/* the picture on its way to or from the profile is there at once */
const landed = () => { if (fl) { for (const s of [fz, go1, lag]) s.set(goal); jl.set(0); show(goal ? 'profile' : 'home'); } };
const pretend = (o) => TRY.lies.push(o);
/* what is true now: read again twice a second, because the app itself can change it too */
const nowB = $('.ty-now b', tyIn), nowL = $('.ty-now em', tyIn), put5 = (e, t) => { if (e.textContent !== t) { e.textContent = t; arrive([e], { from: 8 }); } };
const backKeys = $$('.ty-return', tryEl); backKeys.forEach((b) => { b.onclick = () => { if (tyOpen) tyShow(false); if (!goBack()) { buzz('Tick'); $('#felt').textContent = 'This is the first page'; } seeTry(); after(seeTry, 480); }; });
const seeTry = () => {
  { const v = goBack(true); backKeys.forEach((b) => b.classList.toggle('on', v)); }
  for (const [b, o] of TRY.keys) { const v = !!o.at(), k = o.sw ? 'aria-checked' : 'aria-pressed'; if (b.getAttribute(k) === String(v)) continue; b.setAttribute(k, v); b.turn && b.turn(v); }
  const on1 = TRY.lies.map((x) => x.on()).filter(Boolean), days1 = dateOf(D).toLocaleDateString('en-US', { weekday: 'long' }); put5(nowB, D ? `${days1}, ${D} day${D === 1 ? '' : 's'} later` : `${days1}, today`); put5(nowL, on1.length ? on1.join(', ') : D ? 'Nothing else is pretended' : 'Nothing is pretended');
  $$('.ty-back', tryEl).forEach((b) => b.classList.toggle('on', !!(on1.length || D))); for (const s of TRY.sums || []) put5(s[0], s[1]());
};
setInterval(seeTry, 500);
/* everything that is pretended ends, and Home comes back */
const backToday = (b) => {
  landed();  if (!lock.hidden) unlock(); if (tyOpen) tyShow(false); buzz('Tap'); clearTop(true); if (sheet) sheet?.close(); const xs = TRY.lies.filter((x) => x.on()); if (xs.some((x) => x.last)) return xs.find((x) => x.last).off();
  if (here !== 0 || sub || path.length) tab('home'); xs.forEach((x) => x.off()); if (D) { D = 0; clearPlan(); showPlan(); if (me.food) me.food.paint(); else { kc.go(820); wake(kcB); } paintAll(); news1('log'); } seeTry(); bump($('.ty-now>div', tyIn), .96, .5);
};
$$('.ty-back', tryEl).forEach((b) => { b.onclick = () => backToday(b); }); pretend({ on: () => (plan ? { easy: 'Easy today', moved: 'Workout moved', sick: 'Sick' }[plan.kind] : ''), off: () => clearPlan() });
const first1 = $('.ty-first', tyIn); first1.onclick = () => { if (!lock.hidden) unlock(); used(first1, 'First start'); clearTop(true); go('intro'); }; lastB.onclick = () => (last1 || first1).click();

let level0 = null; const page1 = (t, id, l, i, c, f) => tryKey('Pages', { i, c, t, l, goes: 1, f: f || (() => { const p = path.at(-1); if (!sheet && p && p.id === id) return bump(p.h1, .94, .5); go(id); }) });
page1('Settings', 'settings', 'All settings of the app', 'sliders', '#FFFFFF'); page1('Your training', 'your-training', 'Course, schedule, place and how hard', 'lift', '#3DDC84'); page1('Your course', 'course', 'All levels, and what comes next', 'path', '#3DDC84'); page1('Profile', 'profile', 'Picture, numbers and achievements', 'userF', '#FFFFFF'); page1('Progress', 'progress', 'Time, muscles and records', 'trend', '#3DDC84');
page1('Change the day', '', 'Go easy, another day, or sick', 'cal', '#6FB6FF', () => DO.day()); page1('How was it?', '', 'The question after a workout', 'done', '#FFFFFF', () => review()); page1('Lock screen', '', 'The messages while the phone is locked', 'phone', '#6FB6FF', () => lockUp());
tryKey('Course', { i: 'cal', c: '#6FB6FF', t: 'Next day', l: 'Goes on to the next morning', f: () => nextDay() }); tryKey('Course', { i: 'lift', c: '#3DDC84', t: 'Workout done', l: 'Counts one workout in your course and opens it', f: () => { wakeEars(); if (level0 === null) level0 = [level, did]; openSub('course', oneDone); } });
for (const n of [29, 49, 99, 812]) tryKey('Level', { t: `Level ${n}`, at: () => level === n, f: () => { if (level0 === null) level0 = [level, did]; openSub('course', () => jump(n, 3)); } }); pretend({ on: () => (!level0 ? '' : level !== level0[0] ? `Level ${big(level)}` : did !== level0[1] ? 'One workout more' : ''), off: () => { jump(...level0); level0 = null; } });
const night0 = nights.get(0); for (const [t, m] of [['Slept 7 h 57', 477], ['Slept 9 h 30', 570], ['Slept 5 h', 300]]) tryKey('Sleep', { t, at: () => (nights.get(D) || {}).v === m, f: slept(m) }); pretend({ on: () => (!D && nights.get(0) && nights.get(0).v !== night0.v ? 'Another night' : ''), off: () => { nights.set(0, { ...night0 }); paintLines(); news1('health', me.health); } });
let ate0 = null; for (const [t, n] of [['Ate 2,310 kcal', 2310], ['Ate 3,200 kcal', 3200]]) tryKey('Eaten', { t, at: () => Math.round(kc.to) === n, f: () => { const F = me.food; if (!ate0) ate0 = [D, F ? [...F.days.get(D) || []] : 0]; ate(n)(); } }); pretend({ on: () => (ate0 ? 'More eaten' : ''), off: () => { const F = me.food; if (F) { F.days.set(ate0[0], ate0[1]); after(() => F.paint(), 0); } else { kc.go(820); wake(kcB); } ate0 = null; } });
[
    ['up', '#3DDC84', 'New level', () => { K.level = { i: 'up', c: '#3DDC84', t: `Level ${big(level)}`, l: '', f: 'Landing', bell: 1, sw: 'course', lv: level }; say('level'); }],
    ['swap', '#3DDC84', 'New exercise', () => say('course')],
    ['cal', '#6FB6FF', 'Moved to Saturday', undoOne],
    ['lift', '#3DDC84', 'Workout saved', () => say('saved')],
    ['cloud', '#6FB6FF', 'Backup saved', () => say('backup')],
    ['camera', '#FFB04D', 'Progress photo', () => say('photo')],
    ['bad', '#FF7B7B', 'Problem', () => say('bad')],
    ['bad', '#FF7B7B', 'No internet', () => say({ i: 'bad', c: '#FF7B7B', t: 'No internet', l: 'Try again later', f: 'Problem', sign: 'wifi' })],
    ...NIGHT.slice(0, 2).map((n, i) => ['moon', n.c, n.t, () => { bandOn(); const was = here === 0 && !sub && !sheet; if (sheet) sheet?.close(); if (here !== 0 || sub) tab('home'); setTimeout(() => nightly(i), was ? 0 : 600); }]),
    ['swap', '#FFFFFF', 'Two in a row', () => { say('course'); after(undoOne, 900); }]
].forEach((x) => tryKey('Pop-ups', old1(x)));
[['Set done', 'set_done', '#B79CFF'], ['Break starts', 'break_start', '#6FB6FF'], ['Break over', 'break_over', '#6FB6FF'], ['3, 2, 1', 'count', '#6FB6FF'], ['Level up', 'level_up', '#3DDC84'], ['Achievement', 'achievement', '#FFB04D'], ['Pop-up', 'popup', '#FFFFFF'], ['Problem', 'problem', '#FF7B7B']].map(([t, k, c]) => ['speaker', c, t, hear(k)]).forEach((x) => tryKey('Sounds', old1(x)));
ALL.forEach((a) => tryKey('Awards', { i: a.i, c: a.c, t: a.t, f: winTest(a.key) }));
/* every message of the real app, in the form it has here */
[
    ...[
      ['cal', '#6FB6FF', 'Workout moved', 'Legs, to tomorrow', 1], ['lift', '#3DDC84', 'Removed', 'Barbell Curl', 1], ['swap', '#3DDC84', 'Put in order', 'Big exercises first', 1], ['lift', '#3DDC84', 'Workout archived', 'Push day', 1],
      ['minus', '#3DDC84', 'Set deleted', 'Bench press, set 3', 1], ['plus', '#3DDC84', 'Set added', 'Bench press, set 4', 1], ['minus', '#3DDC84', 'One set less each', 'That was hard', 1], ['star', '#3DDC84', 'Unpinned', 'Deadlift', 1],
      ['food', '#FF9E6B', 'Removed', 'Banana', 1], ['food', '#FF9E6B', 'Added to lunch', 'Chicken and rice', 1], ['food', '#FF9E6B', 'Moved', 'To dinner', 1], ['food', '#FF9E6B', '4 foods copied', 'To today', 1], ['food', '#FF9E6B', 'Meal cleared', 'Breakfast', 1], ['food', '#FF9E6B', 'Food archived', 'Oat bars', 1], ['food', '#FF9E6B', 'Plan archived', 'High protein', 1],
      ['phone', '#FFFFFF', 'Pass deleted', 'City gym', 1],
      ['lift', '#3DDC84', 'Workout updated', 'Push day'], ['lift', '#3DDC84', 'Workouts added', '3 new'], ['lift', '#3DDC84', 'Superset', 'No rest between them'], ['timer', '#6FB6FF', 'Finish it later', 'It waits on Home'], ['lift', '#3DDC84', 'Saved', 'In Custom workouts'], ['cal', '#6FB6FF', 'Free times are in', 'Mon, Wed, Fri'],
      ['food', '#FF9E6B', 'Meal saved', 'Overnight oats'], ['food', '#FF9E6B', 'Saved to My foods', 'Oat bars'], ['food', '#FF9E6B', '5 foods logged', 'From your plan'], ['food', '#FF9E6B', 'Plan set', 'For Monday'], ['timer', '#FFB04D', 'Fast saved', '16 hours'], ['food', '#FF9E6B', 'The shaker is full', ''],
      ['spark', '#B79CFF', 'Request copied', 'Paste it into your AI'], ['spark', '#B79CFF', '4 foods added', 'With AI'], ['done', '#FFFFFF', 'Copied', ''],
      ['cloud', '#6FB6FF', 'Backup saved', 'Just now'], ['cloud', '#6FB6FF', 'Changes are in', 'From your other device'], ['heart', '#FF7B7B', 'Signed in', 'Xiaomi'], ['heart', '#FF7B7B', 'Xiaomi data is in', 'Sleep, heart rate, steps'],
    ].map(([i, c, t, l, u]) => [i, c, ['Removed', 'Saved', 'Moved'].includes(t) ? `${t} ${l[0].toLowerCase()}${l.slice(1)}` : t, () => say({ i, c, t, l, f: u ? 'Landing' : 'Set done', ...(u ? { act: 'Undo', do: () => buzz('Tick') } : {}) })]),
    ...[['Could not save', 'Your phone is full'], ['Could not read it', 'A copy is kept'],  ['Sign in failed', 'Try again'], ['No code found', 'Try a sharper picture'], ['Backup failed', 'Pick the folder again'], ['No permission', 'Health Connect']].map(([t, l]) => ['bad', '#FF7B7B', t, () => say({ i: 'bad', c: '#FF7B7B', t, l, f: 'Problem' })])
].forEach((x) => tryKey('All', old1(x)));
after(seeTry, 30);

