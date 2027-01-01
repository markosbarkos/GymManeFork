/* the keys beside the phone, sorted */
const JUMP = [49, 99, 812, 29]; let jn = 0;
const slept = (m) => () => { const was = here === 2 && !sub; if (sheet) sheet?.close(); tab('health'); after(() => sleepDay(m), was ? 0 : 420); };
const ate = (n) => () => { const was = here === 3 && !sub; if (sheet) sheet?.close(); tab('food'); after(() => { kc.go(n); wake(kcB); foodDay(); buzz('Set done'); }, was ? 0 : 420); };
const hear = (k) => () => { wakeEars(); sound(k); };
const undoOne = () => say({ i: 'cal', c: '#6FB6FF', t: 'Moved', l: 'To Saturday', f: 'Landing', act: 'Undo', do: () => buzz('Tick') });
const winTest = (key) => () => { const a = ALL.find((x) => x.key === key), k = 'feat:' + key; K[k] = { i: a.i, c: a.c, t: a.time ? `${a.t} with GymMane` : a.t, l: 'New achievement', feat: 1, a, f: 'Landing', bell: 1, sw: 'course' }; say(k); };
const TESTS = {
  Course: [
    ['lift', '#3DDC84', 'Workout done', () => { wakeEars(); openSub('course', oneDone); }],
    ['star', '#FFB04D', 'Go to level 49', (b) => openSub('course', () => { const to = JUMP[jn]; jn = (jn + 1) % 4; b.lastChild.textContent = `Go to level ${JUMP[jn]}`; jump(to, 3); })],
    ['done', '#FFFFFF', 'How was it?', () => review()],
    ['cal', '#6FB6FF', 'Change the day', () => day()],
  ],
  'Pop-ups': [
    ['up', '#3DDC84', 'New level', () => { K.level = { i: 'up', c: '#3DDC84', t: `Level ${big(level)}`, l: '', f: 'Landing', bell: 1, sw: 'course', lv: level }; say('level'); }],
    ['swap', '#3DDC84', 'New exercise', () => say('course')],
    ['cal', '#6FB6FF', 'With Undo', undoOne],
    ['lift', '#3DDC84', 'Workout saved', () => say('saved')],
    ['cloud', '#6FB6FF', 'Backup saved', () => say('backup')],
    ['camera', '#FFB04D', 'Progress photo', () => say('photo')],
    ['bad', '#FF7B7B', 'Problem', () => say('bad')],
    ['bad', '#FF7B7B', 'No internet', () => say({ i: 'bad', c: '#FF7B7B', t: 'No internet', l: 'Try again later', f: 'Problem', sign: 'wifi' })],
    ...NIGHT.slice(0, 2).map((n, i) => ['moon', n.c, n.t, () => { const was = here === 0 && !sub && !sheet; if (sheet) sheet?.close(); if (here !== 0 || sub) tab('home'); setTimeout(() => nightly(i), was ? 0 : 600); }]),
    ['swap', '#FFFFFF', 'Two in a row', () => { say('course'); after(undoOne, 900); }],
    ['phone', '#6FB6FF', 'Lock screen', () => lockUp()],
  ],
  Awards: ALL.map((a) => [a.i, a.c, a.t, winTest(a.key)]),
  Days: [
    ['cal', '#6FB6FF', 'Next day', (b) => { nextDay(); b.lastChild.textContent = `Now ${dateOf(D).toLocaleDateString('en-US', { weekday: 'long' })}`; }],
    ['moon', '#B79CFF', 'Slept 7 h 57', slept(477)],
    ['moon', '#B79CFF', 'Slept 9 h 30', slept(570)],
    ['moon', '#A3A8A5', 'Slept 5 h', slept(300)],
    ['food', '#FF9E6B', 'Ate 2,310 kcal', ate(2310)],
    ['food', '#A3A8A5', 'Ate 3,200 kcal', ate(3200)],
  ],
  /* every message of the real app, in the form it has here */
  All: [
    ...[
      ['cal', '#6FB6FF', 'Workout moved', 'Legs, to tomorrow', 1], ['lift', '#3DDC84', 'Removed', 'Barbell Curl', 1], ['swap', '#3DDC84', 'Put in order', 'Big exercises first', 1], ['lift', '#3DDC84', 'Workout archived', 'Push day', 1],
      ['minus', '#3DDC84', 'Set deleted', 'Bench press, set 3', 1], ['plus', '#3DDC84', 'Set added', 'Bench press, set 4', 1], ['minus', '#3DDC84', 'One set less each', 'That was hard', 1], ['star', '#3DDC84', 'Unpinned', 'Deadlift', 1],
      ['food', '#FF9E6B', 'Removed', 'Banana', 1], ['food', '#FF9E6B', 'Added to lunch', 'Chicken and rice', 1], ['food', '#FF9E6B', 'Moved', 'To dinner', 1], ['food', '#FF9E6B', '4 foods copied', 'To today', 1], ['food', '#FF9E6B', 'Meal cleared', 'Breakfast', 1], ['food', '#FF9E6B', 'Food archived', 'Oat bars', 1], ['food', '#FF9E6B', 'Plan archived', 'High protein', 1],
      ['phone', '#FFFFFF', 'Pass deleted', 'City gym', 1],
      ['lift', '#3DDC84', 'Workout updated', 'Push day'], ['lift', '#3DDC84', 'Workouts added', '3 new'], ['lift', '#3DDC84', 'Superset', 'No rest between them'], ['timer', '#6FB6FF', 'Finish it later', 'It waits on Home'], ['lift', '#3DDC84', 'Saved', 'In Custom workouts'], ['cal', '#6FB6FF', 'Free times are in', 'Mon, Wed, Fri'],
      ['food', '#FF9E6B', 'Meal saved', 'Overnight oats'], ['food', '#FF9E6B', 'Saved to My foods', 'Oat bars'], ['food', '#FF9E6B', '5 foods logged', 'From your plan'], ['food', '#FF9E6B', 'Plan set', 'For Monday'], ['timer', '#FFB04D', 'Fast saved', '16 hours'], ['food', '#FF9E6B', 'The shaker is full', ''],
      ['spark', '#B79CFF', 'Request copied', 'Paste it into your AI'], ['spark', '#B79CFF', '4 foods added', 'With AI'], ['done', '#FFFFFF', 'Copied', ''],
      ['cloud', '#6FB6FF', 'Backup saved', 'Just now'], ['cloud', '#6FB6FF', 'Changes are in', 'From your other device'], ['heart', '#FF7B7B', 'Signed in', 'Xiaomi'], ['heart', '#FF7B7B', 'Xiaomi data is in', 'Sleep, heart rate, steps'],
    ].map(([i, c, t, l, u]) => [i, c, l && ['Removed', 'Saved', 'Moved'].includes(t) ? `${t}: ${l}` : t, () => say({ i, c, t, l, f: u ? 'Landing' : 'Set done', ...(u ? { act: 'Undo', do: () => buzz('Tick') } : {}) })]),
    ...[['Could not save', 'Your phone is full'], ['Could not read it', 'A copy is kept'],  ['Sign in failed', 'Try again'], ['No code found', 'Try a sharper picture'], ['Backup failed', 'Pick the folder again'], ['No permission', 'Health Connect']].map(([t, l]) => ['bad', '#FF7B7B', t, () => say({ i: 'bad', c: '#FF7B7B', t, l, f: 'Problem' })]),
  ],
  Sounds: [['Set done', 'set_done', '#B79CFF'], ['Break starts', 'break_start', '#6FB6FF'], ['Break over', 'break_over', '#6FB6FF'], ['3, 2, 1', 'count', '#6FB6FF'], ['Level up', 'level_up', '#3DDC84'], ['Achievement', 'achievement', '#FFB04D'], ['Pop-up', 'popup', '#FFFFFF'], ['Problem', 'problem', '#FF7B7B']].map(([t, k, c]) => ['speaker', c, t, hear(k)]),
};
const groups = Object.entries(TESTS).map(([name, list], i) => { const g = make(`<div class="chips" data-g="${name}"></div>`); g.hidden = i > 0; g.append(...list.map(([ic0, c, t, f]) => { const b = make(`<button data-s=".96">${dot({ i: ic0, c }, 19)}<span>${t}</span></button>`); b.onclick = () => { if (!lock.hidden) { unlock(); if (t === 'Lock screen') return; } f(b); }; return b; })); $('#chips').append(g); return g; });
const cats = seg($('#cats'), Object.keys(TESTS), 0, (i) => { groups.forEach((g, j) => { g.hidden = j !== i; }); groups[i].scrollLeft = 0; arrive([...groups[i].children], { from: 14, gap: 16 }); });

