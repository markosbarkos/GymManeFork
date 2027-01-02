/* the day: easier, later, or paused. Each shows at once on the page, and History can take it back */
const PLAN = { easy: ['feather', '#3DDC84', 'Easy today'], moved: ['cal', '#6FB6FF', 'Moved'], sick: ['heart', '#FF7B7B', 'Paused'] };
let plan = null, extra = 0, D = 0;
/* a day begins at dayFrom (minutes) and not at midnight: what comes before still belongs to the day before. That is decided as the app opens, and every day keeps its date from then on: a later change never moves what is there.
   At first it is what Auto had found when the app was last open (settings-a keeps it) */
let dayFrom = 402; const early = () => { const t = new Date(); return t.getHours() * 60 + t.getMinutes() < dayFrom ? 1 : 0; }, day0 = new Date(); day0.setDate(day0.getDate() - early());
const beginAt = (m) => { const was = early(); dayFrom = m; const by = was - early(); if (by > 0) nextDay(); if (by < 0) { D--; clearPlan(); paintAll(); news1('log'); } };
const dateOf = (d) => { const x = new Date(day0); x.setDate(x.getDate() + d); return x; }, dayName = (d) => d === D ? 'Today' : d === D + 1 ? 'Tomorrow' : dateOf(d).toLocaleDateString('en-US', { weekday: 'long' });
const showPlan = () => {
  const easy = !!plan && plan.kind === 'easy'; $$('.ez').forEach((e) => { if (e.hidden === easy) { e.hidden = !easy; if (easy && !still.matches) bump(e, .5, .5); } }); $$('[data-do=day]').forEach((b) => b.classList.toggle('lit', easy));
  mood = !plan ? '' : plan.kind === 'easy' ? '' : plan.kind === 'moved' ? dayName(plan.to) : 'Paused';
  if (!plan) title('Full body', '4 exercises · 12 min'); if (plan && plan.kind === 'easy') title('Full body', '4 exercises · 8 min'); if (plan && plan.kind === 'moved') title(dayName(plan.to), 'Full body · 12 min'); if (plan && plan.kind === 'sick') title('Get well', 'Your course waits for you');
  $$('.keys').forEach((k) => { const ill = !!plan && plan.kind === 'sick', w = k.nextElementSibling; if (k.hidden !== ill) { k.hidden = ill; w.hidden = !ill; if (!still.matches) bump(ill ? w : k, .92, .5); } }); today(); words2();
};
const clearPlan = () => { if (plan) { plan = null; showPlan(); } };
const setPlan = (p, t, l) => { const was = plan; plan = p; showPlan(); const q = PLAN[p ? p.kind : 'easy'], h = note(q[0], q[1], t, l, () => { plan = was; showPlan(); }, () => { plan = p; showPlan(); }); return () => { if (!h.off) flip(h); buzz('Tick'); }; };
const told = (kind, t, l, undo) => say({ i: PLAN[kind][0], c: PLAN[kind][1], t, l, f: 'Landing', act: 'Undo', do: undo });
const TRAIN = [0, 2, 4, 7, 9, 11];
const day = () => {
  const now = plan && plan.kind; open(head('Today') + '<div class="stack">' + [['easy', 'Go easy'], ['moved', 'Not today'], ['sick', 'I’m sick']].map(([k, t]) => `<button class="row pick1" data-in data-k="${k}" aria-pressed="${now === k}">${dot({ i: PLAN[k][0], c: PLAN[k][1] })}<span><b>${t}</b></span></button>`).join('') + '</div>', (el) => $$('.row', el).forEach((r) => { r.onclick = () => {
    const k = r.dataset.k; if (k === 'moved' && now !== k) return later(); const on = now !== k; $$('.row', el).forEach((x) => x.setAttribute('aria-pressed', on && x === r)); bump($('.dot', r), .6); buzz('Tap');
    after(() => { if (sheet) sheet?.close(0, () => { if (!on) { setPlan(null, 'Back to normal', 'Full body'); return; } k === 'easy' ? told('easy', 'Easy today', '', setPlan({ kind: 'easy' }, 'Easy today', 'Full body')) : told('sick', 'Course paused', '', setPlan({ kind: 'sick' }, 'Course paused', 'Full body')); }); }, 360);
  }; }));
};
/* another day: the workouts that are already planned stay where they are */
const later = () => {
  let to = [1, 2, 3, 4, 5, 6].find((d) => !TRAIN.includes(d)); const undo = { f: null }, days = [0, 1, 2, 3, 4, 5, 6];
  sheet?.turn(head('Move it to') + `<div class="wkd" data-in><i>${ic('lift', 22)}</i>${days.map((d) => `<button data-s=".92" data-d="${d}" aria-label="${dayName(D + d)}${TRAIN.includes(d) && d ? ', already a workout' : ''}"><span>${dateOf(D + d).toLocaleDateString('en-US', { weekday: 'short' }).slice(0, 2)}</span><em>${TRAIN.includes(d) && d ? ic('lift', 20) : ''}</em></button>`).join('')}</div><div class="btns join" data-in><button class="big">Move it</button></div>`, (el) => {
    const w = $('.wkd', el), ball = $('i', w), cell = (d) => { const c = $(`[data-d="${d}"] em`, w); return c.getBoundingClientRect().left - w.getBoundingClientRect().left; }, x = new Spring(cell(0), .5, .62), b = body([x], () => { ball.style.transform = `translateX(${x.x}px)`; }); b.draw();
    const go = (d) => { to = d; x.go(cell(d)); wake(b); $('.big', el).textContent = `Move to ${dayName(D + d).replace('Tomorrow', 'tomorrow')}`; }; after(() => go(to), 380);
    $$('button[data-d]', w).forEach((c) => { const d = +c.dataset.d; if (TRAIN.includes(d)) { c.setAttribute('aria-disabled', true); return; } c.onclick = () => { buzz('Tick'); go(d); }; });
    $('.big', el).onclick = () => sheet?.close(0, () => { undo.f = setPlan({ kind: 'moved', to: D + to }, 'Workout moved', `To ${dayName(D + to)}`); told('moved', `Moved to ${dayName(D + to).replace('Tomorrow', 'tomorrow')}`, '', undo.f); });
  });
};
const better = () => { buzz('Set done'); const u = setPlan({ kind: 'easy', back: true }, 'Well again', 'Full body'); told('easy', 'Good to have you back', '', u); };
