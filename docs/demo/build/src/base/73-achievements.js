/* achievements: they live in the profile */
const START = 256, workAll = () => workouts() + extra, since = () => START + D;
const levelWith = (id) => { for (let n = 1; n < 400; n++) { const a = atLevel(n); if (a.now.id === id && a.now.fresh) return n; } return 0; };
const SKILL = [['I4hDWkc', 'push-up'], ['chest-dip', 'dip', 84], ['lBDjFxJ', 'pull-up'], ['pistol-squat', 'pistol squat'], ['l-sit-hold', 'L-sit'], ['freestanding-handstand', 'handstand'], ['bar-muscle-up', 'muscle-up'], ['full-front-lever', 'front lever'], ['human-flag-hold', 'human flag'], ['full-planche', 'planche']].map(([m, n, ago]) => ({ key: 'skill' + m, g: 'Skills', m, c: GRN, i: 'lift', t: `First ${n}`, at: levelWith(m), d: ago === undefined ? null : -ago }));

const SLEPT = [7, 30, 100, 365];
const ALL = [
  ...FAR.map((n) => ({ key: 'level' + n, g: 'Course', i: 'star', c: AMB, t: `${big(n)} levels`, of: n, have: () => level, from: FAR[FAR.indexOf(n) - 1] || 0 })),
  ...WORK.map((n) => ({ key: 'work' + n, g: 'Workouts', i: 'lift', c: GRN, t: `${big(n)} workouts`, of: n, have: workAll, from: WORK[WORK.indexOf(n) - 1] || 0 })),
  ...SKILL,
  ...SLEPT.map((n) => ({ key: 'night' + n, g: 'Sleep', i: 'moon', c: VIO, t: `${n} good nights`, of: n, have: () => run(LINES.sleep), from: SLEPT[SLEPT.indexOf(n) - 1] || 0 })),
  ...TIME.map((n, j) => ({ key: 'time' + n, g: 'With GymMane', i: 'cal', c: BLU, t: TNAME[j], of: n, have: since, from: TIME[j - 1] || 0, time: true })),
];
ALL.forEach((a) => { a.pic = 'award-' + a.key; if (a.of && a.have() >= a.of) a.d = a.time ? a.of - START : a.key.startsWith('work') ? -Math.round((115 - a.of) * 2.25) - 1 : -((base - a.of) * 9 + 4); });
const isDone = (a) => a.d !== null && a.d !== undefined, doneList = () => ALL.filter(isDone).sort((x, y) => y.d - x.d);
const shareOf = (a) => a.of ? clamp((a.have() - a.from) / (a.of - a.from), 0, 1) : a.at ? clamp((level - 1) / a.at, 0, 1) : 0;
const nextList = () => [...['Course', 'Workouts', 'Sleep', 'With GymMane'].map((g) => ALL.find((a) => a.g === g && !isDone(a))), ...SKILL.filter((a) => !isDone(a) && a.at).slice(0, 2)].filter(Boolean);
const ringOf = (q, c, i, s = 50, w = 5, z = 21) => { const r = s / 2 - w / 2, L = 2 * Math.PI * r, d = q >= 1 ? L : Math.max(.01, L * q - w); return `<span class="pr" style="width:${s}px;height:${s}px"><svg width="${s}" height="${s}" viewBox="0 0 ${s} ${s}" aria-hidden="true"><g fill="none" stroke-width="${w}" stroke-linecap="round" transform="rotate(-90 ${s / 2} ${s / 2})"><circle cx="${s / 2}" cy="${s / 2}" r="${r}" stroke="#343A38"/><circle cx="${s / 2}" cy="${s / 2}" r="${r}" stroke="${c}" stroke-dasharray="${d} ${L * 2}" stroke-dashoffset="${q >= 1 ? 0 : -w / 2}" style="opacity:${q > .02 ? 1 : 0}"/></g></svg><span style="color:${c};display:grid">${ic(i, z)}</span></span>`; };
const tile = (a) => `<button data-s=".95" data-w="${a.key}" class="${isDone(a) ? '' : 'lock'}"><img src="img/${a.pic}.webp" alt=""><span>${a.t}</span></button>`;
const leftText = (a) => a.of ? (a.time ? `${Math.max(1, Math.round((a.of - a.have()) / (a.of - a.have() > 60 ? 30.4 : 1)))} ${a.of - a.have() > 60 ? 'months' : 'days'} to go` : `${big(a.have())} of ${big(a.of)}`) : a.at ? (a.at > level ? `At level ${a.at}` : 'In this level') : 'Not yet';
let tab3 = 0; const feats = $('#feats');
const paintFeats = (move) => {
  const d = doneList(), fill = (g) => `<div class="won">${g.map(tile).join('')}</div>`;
  feats.innerHTML = tab3 === 0 ? fill(d) : tab3 === 1 ? `<div class="stack">${nextList().map((a) => `<button class="row" data-w="${a.key}" data-s=".98">${a.m ? `<img src="img/${a.pic}.webp" alt="" style="width:50px;height:50px;object-fit:contain">` : ringOf(shareOf(a), a.c, a.i)}<span><b>${a.t}</b><span>${leftText(a)}</span></span></button>`).join('')}</div>` : ['Course', 'Workouts', 'Skills', 'Sleep', 'With GymMane'].map((g) => `<div class="lab">${g}</div>${fill(ALL.filter((a) => a.g === g))}`).join('');
  $('#featn').textContent = `${d.length} of ${ALL.length}`; $('#pl').textContent = big(level); $('#pw').textContent = big(workAll()); const m = Math.floor(since() / 30.4); $('#pm').textContent = m < 12 ? m : Math.floor(m / 12); $('#pmw').textContent = m < 12 ? 'months' : Math.floor(m / 12) === 1 ? 'year' : 'years';
  if (move) arrive([...feats.children], { from: 22, gap: 26 });
};
feats.addEventListener('click', (e) => {
  const b = e.target.closest('button'); if (!b) return; const a = ALL.find((x) => x.key === b.dataset.w), ok = isDone(a), pic = `<img src="img/${a.pic}.webp" alt="" style="width:280px;max-width:100%;height:190px;object-fit:contain${ok ? '' : ';opacity:.42'}">`;
  open(head(a.t) + `<div class="bigp" data-in>${pic}${ok || a.m ? '' : ringOf(shareOf(a), a.c, a.i)}<b style="color:${ok ? a.c : '#fff'}">${ok ? `Done ${dayText(D - a.d)}` : leftText(a)}</b></div>`);
});
/* a message of its own, next to the one for the level */
let wins = 880; /* when the number has rolled */
const check = () => { const now = ALL.filter((a) => !isDone(a) && a.of && a.have() >= a.of); now.forEach((a, i) => { a.d = D; const k = 'feat:' + a.key; K[k] = { i: a.i, c: a.c, t: a.time ? `${a.t} with GymMane` : a.t, l: 'New achievement', feat: 1, a, f: 'Landing', bell: 1, sw: 'course' }; after(() => say(k), wins + i * 1500); }); if (now.length) paintFeats(); return now.length; };
/* a skill counts when its level is finished, not before */
const ownDays = {}, ownDone = (ids) => ids.forEach((id) => { (ownDays[id] = ownDays[id] || new Set()).add(D); });
const skills = (old) => SKILL.filter((a) => { if (!isDone(a) && (old && a.at === old && atLevel(old).all.some((m) => m.id === a.m) || ownDays[a.m] && ownDays[a.m].size > 1)) { a.d = D; const k = 'feat:' + a.key; K[k] = { i: a.i, c: a.c, t: a.t, l: 'New achievement', feat: 1, a, f: 'Landing', bell: 1, sw: 'course' }; after(() => say(k), wins); return true; } return false; }).length;
const paintAll = () => { paintLines(); paintFeats(); };

