/* Settings: who it is, the course and the band, the rooms, and what the app may say */
const DAYS = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'], weekOf = () => [[0, 1, 2, 3, 4, 5, 6], [5, 6, 0, 1, 2, 3, 4], [6, 0, 1, 2, 3, 4, 5]][me.weekStart].map((i) => DAYS[i]);
const ROOMS = [['general', 'sliders', W1, 'General'], ['training', 'barbell', G1, 'Workouts'], ['alerts', 'ringing', B1, 'Reminders & alarm'], ['home-settings', 'house', W1, 'Home'], ['data', 'cloud', B1, 'Data & backup'], ['about', 'info', W1, 'About']];
/* the picture in its ring: the four workouts of this level */
const mine = () => {
  const r = 44, all = 2 * Math.PI * r, gap = 17, len = all / 4 - gap, arc = (i, c) => `<circle cx="48" cy="48" r="${r}" fill="none" stroke="${c}" stroke-width="6" stroke-linecap="round" stroke-dasharray="${len} ${all}" transform="rotate(${-90 + i * 90 + gap / 2 / all * 360} 48 48)"/>`;
  const e = make(`<button class="sa-me" data-s=".97" aria-label="Your profile"><span class="pic"><svg viewBox="0 0 96 96" aria-hidden="true">${[0, 1, 2, 3].map((i) => arc(i, '#303835')).join('')}${[0, 1, 2, 3].filter((i) => i < did).map((i) => arc(i, G1)).join('')}</svg><span class="face"><img src="${photo || `img/pose-${pose}-s.webp`}" class="${photo ? 'ph' : ''}" alt=""></span></span><span><h2>${esc(me.name)}</h2><p><b>Level ${big(level)}</b></p><p>${big(workouts())} workouts</p></span></button>`);
  e.onclick = () => openSub('profile'); return e;
};
const twoUp = () => {
  const d = make(`<div class="sa-two"><button data-s=".96"><b>Your training</b><span class="sa-wk">${weekOf().map((n) => `<span class="${me.days.includes(n) ? 'on' : ''}"><i></i>${n[0]}</span>`).join('')}</span></button><button data-s=".96"><b>Your<br>band</b><span class="sub">12 min ago</span><img src="img/health-band.webp" alt=""></button></div>`), [a, b] = d.children;
  a.setAttribute('aria-label', `Your training, ${me.days.join(', ')}`); a.onclick = () => go('your-training', { from: 'settings' }); b.onclick = () => go('band'); return d;
};
const rooms = () => { const d = make(`<div class="sa-rooms${PAGES.alerts ? ' tall' : ''}">${ROOMS.map(([id, i, c, t]) => `<button data-s=".96" data-id="${id}">${dot({ i, c })}<span>${t}</span></button>`).join('')}</div>`); $$('button', d).forEach((b) => { b.onclick = () => go(b.dataset.id); }); return d; };
/* the nine switches of the demo, in their three groups. Their place is "Reminders & alarm": that page takes them with go('alert-tiles'). As long as it does not exist they stand here, never on both */
const shortOf = (t) => (t === 'Changes in your course' ? 'Course changes' : t), talk = () => SET.flatMap(([g, xs]) => [lab(g), togs(xs.map(([k, i, c, t]) => ({ i, c, t: shortOf(t), at: on[k], f: (v) => { on[k] = v; news1('on.' + k, v); if (v && k === 'snd') { wakeEars(); sound('set_done', .5); } } })))]);
door('alert-tiles', () => talk());
page('settings', {
  t: 'Settings',
  keys: (a, p) => (p.find1 ? null : topKey('find', 'Search settings', () => lookFor(p))),
  make: (p) => (p.find1 ? [] : [mine(), twoUp(), rooms(), PAGES.alerts ? null : talk()]),
  stay: (p) => { if (!p.find1) return false; noLook(p); return true; },
  seen: (p) => { if (!p.find1) p.again(); },
});
door('settings-search', () => { go('settings'); after(() => { const p = path.at(-1); if (p && p.id === 'settings' && !p.find1) lookFor(p); }, 460); });
