/* Settings: the course and the band, the rooms, and what the app may say */
/* the usual time one wakes up, in minutes: the average of the last 30 nights of the watch. From 7 nights on, like every "usual" in Health. Without them there is none */
const wakeUsual = me.wakes = () => { const H = me.health, xs = []; if (!H || !H.night || H.empty) return null; for (let d = D; d > D - 30; d--) { const n = H.night(d); if (n) xs.push(n.to); } return xs.length < 7 ? null : Math.round(xs.reduce((a, b) => a + b, 0) / xs.length); };
/* when the day begins: by itself, or at the hour one has picked. Without enough nights the fixed time counts that was there before */
const dayAt = () => (me.dayStart === 'auto' ? wakeUsual() ?? (me.dayFix || 0) * 60 : me.dayStart * 60), setBegin = () => { if (me.dayStart !== 'auto') me.dayFix = me.dayStart; beginAt(dayAt()); };
hear1('dayStart', setBegin); for (const k of ['band', 'health']) hear1(k, () => { if (me.dayStart === 'auto' && dayAt() !== dayFrom) setBegin(); });
const DAYS = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'], weekOf = () => [[0, 1, 2, 3, 4, 5, 6], [5, 6, 0, 1, 2, 3, 4], [6, 0, 1, 2, 3, 4, 5]][me.weekStart].map((i) => DAYS[i]);
const ROOMS = [['general', 'sliders', W1, 'General'], ['training', 'barbell', G1, 'Workouts'], ['alerts', 'ringing', B1, 'Reminders & alarm'], ['home-settings', 'house', W1, 'Home'], ['data', 'cloud', B1, 'Data & backup'], ['about', 'info', W1, 'About']];
const twoUp = () => {
  const d = make(`<div class="sa-two"><button data-s=".96"><b>Your training</b><span class="sa-wk">${weekOf().map((n) => `<span class="${me.days.includes(n) ? 'on' : ''}"><i></i>${n[0]}</span>`).join('')}</span></button><button data-s=".96"><b>Your<br>band</b><span class="sub">${me.xiaomi && me.xiaomi.word ? me.xiaomi.word() : ''}</span>${bandArt(112)}</button></div>`), [a, b] = d.children;
  a.setAttribute('aria-label', `Your training, ${me.days.join(', ')}`); a.onclick = () => go('your-training', { from: 'settings' }); b.onclick = () => go('band'); return d;
};
const rooms = () => { const d = make(`<div class="sa-rooms${PAGES.alerts ? ' tall' : ''}">${ROOMS.map(([id, i, c, t]) => `<button data-s=".96" data-id="${id}">${dot({ i, c })}<span>${t}</span></button>`).join('')}</div>`); $$('button', d).forEach((b) => { b.onclick = () => go(b.dataset.id); }); return d; };
/* the nine switches of the demo, in their three groups. Their place is "Reminders & alarm": that page takes them with go('alert-tiles'). As long as it does not exist they stand here, never on both */
const shortOf = (t) => (t === 'Changes in your course' ? 'Course changes' : t), talk = () => SET.flatMap(([g, xs]) => [lab(g), togs(xs.map(([k, i, c, t]) => ({ i, c, t: shortOf(t), at: on[k], f: (v) => { on[k] = v; news1('on.' + k, v); if (v && k === 'snd') { wakeEars(); sound('set_done', .5); } } })))]);
door('alert-tiles', () => talk());
page('settings', {
  t: 'Settings',
  keys: (a, p) => (p.find1 ? null : topKey('find', 'Search settings', () => lookFor(p))),
  make: (p) => (p.find1 ? [] : [twoUp(), rooms(), PAGES.alerts ? null : talk()]),
  stay: (p) => { if (!p.find1) return false; noLook(p); return true; },
  seen: (p) => { if (!p.find1) p.again(); },
});
door('settings-search', () => { go('settings'); after(() => { const p = path.at(-1); if (p && p.id === 'settings' && !p.find1) lookFor(p); }, 460); });
