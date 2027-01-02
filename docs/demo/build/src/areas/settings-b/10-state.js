/* what these pages keep. Everything lives in "me" so that other pages can read it, and news1(name) tells them. Nothing is overwritten that another part made before */
const START = {
  home: { on: { suggest: true, checks: false, glance: false, week: false, own: false, activity: false, suggested: false }, order: ['checks', 'glance', 'week', 'own', 'activity', 'suggested'] },
  nutrition: true, recovery: true, passOn: true,
  remind: { kind: 'free', mute: [] }, ring: 'system', alarm: null, tones: { Workouts: ['System', 'Chime'], Fasting: ['System', 'Chime'], Photos: ['System', 'Chime'] }, blocked: false,
  auto: { when: 0, folder: '', at: null, keep: 5, bad: false }, monitor: '',
};
for (const k in START) if (!(k in me)) me[k] = START[k];
on.fast ??= true;
const put1 = (k, v) => { me[k] = v; news1(k, v); };
const esc = (t) => String(t).replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c])), count1 = (n, a, b = a + 's') => `${big(n)} ${n === 1 ? a : b}`;
const WEEK7 = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'], weekOf = () => [[0, 1, 2, 3, 4, 5, 6], [5, 6, 0, 1, 2, 3, 4], [6, 0, 1, 2, 3, 4, 5]][me.weekStart || 0], wday = (d) => (dateOf(d).getDay() + 6) % 7;
const clock12 = (m) => { const h = Math.floor(m / 60) % 24, q = Math.round(m % 60); return `${h % 12 || 12}${q ? ':' + String(q).padStart(2, '0') : ''} ${h < 12 ? 'AM' : 'PM'}`; }, nowMin = () => { const t = new Date(); return t.getHours() * 60 + t.getMinutes(); }, dayShort = (d) => dateOf(d).toLocaleDateString('en-US', { month: 'short', day: 'numeric' }), now12 = () => clock12(nowMin());
/* a page shows what has changed: with see() only the changed words, so that nothing that runs on it starts again */
const again = (id) => { const p = path.findLast((x) => x.id === id); if (p) p.see ? p.see() : p.again(); };
const shut = (f) => { if (sheet) sheet?.close(0, f); };

/* ---- parts of these pages */
/* something that opens and closes in place. put(true) */
const opens = (xs, up = false) => {
  const e = make('<div class="sb-op"><div></div></div>'), inn = e.firstChild, s = new Spring(up ? 1 : 0, .42, .84); let on1 = up; inn.append(...els(xs));
  const b = body([s], () => { const open1 = on1 && s.x === 1 && !s.v; e.style.height = open1 ? 'auto' : Math.max(0, s.x) * inn.offsetHeight + 'px'; e.style.opacity = clamp(s.x * 1.5 - .4, 0, 1); e.style.visibility = s.x < .01 ? 'hidden' : ''; e.classList.toggle('shut', s.x < .01); const h = sheet && sheet.el.contains(e) && sheet; if (h) { h.H = h.el.offsetHeight + 14; const q = $('.body', h.el); q.style.touchAction = q.scrollHeight > q.clientHeight + 2 ? 'pan-y' : 'none'; q.dispatchEvent(new Event('scroll')); } }); b.draw();
  e.put = (v, xs2) => { if (xs2) inn.replaceChildren(...els(xs2)); if (v === on1 && !xs2) return; on1 = v; s.go(v ? 1 : 0); wake(b); }; e.in = inn; return e;
};
/* rolls the sheet until e can be seen whole */
const showIn = (e) => { const q = e.closest('.body'); if (!q) return; const a = q.getBoundingClientRect(), b = e.getBoundingClientRect(), k = a.height / (q.clientHeight || 1), d = (b.bottom - a.bottom) / k + 62; if (d > 0) (q.gl1 = q.gl1 || glider(q)).to(q.scrollTop + d); };
/* words that change in place: the old ones go, the new ones rise */
const say2 = (e, h) => { if (e.now1 === h) return; const first = e.now1 === undefined, put = () => (typeof e.now1 === 'string' ? (e.innerHTML = e.now1) : e.replaceChildren(e.now1)); e.now1 = h; if (first || still.matches) return put(); const s = new Spring(1, .15, 1).go(0), b = body([s], () => { e.style.opacity = clamp(s.x, 0, 1); }, () => { put(); const o = new Spring(0, .3, 1).go(1), y = new Spring(10, .36, .7).go(0); wake(body([o, y], () => { e.style.opacity = clamp(o.x, 0, 1); e.style.translate = `0 ${y.x}px`; }, () => { e.style.opacity = e.style.translate = ''; })); }); wake(b); };
/* the value at the right of a row */
const val2 = (r, h) => { const e = $('.v', r); if (e.now1 === undefined) e.now1 = e.innerHTML; say2(e, h); };
/* moves for as long as it stands on the page: f(seconds since the start, e) */
const runs = (e, f) => { let t0 = 0, seen = false; const g = (t) => { if (!e.isConnected && seen) return; if (e.isConnected) { seen = true; t0 = t0 || t; if (e.offsetParent !== null || e.getBoundingClientRect().width) f((t - t0) / 1000, e); } requestAnimationFrame(g); }; if (still.matches) f(.4, e); else requestAnimationFrame(g); return e; };
const spinner = (s = 22, c = 'currentColor') => runs(make(`<span class="sb-spin" style="width:${s}px;height:${s}px"><svg width="${s}" height="${s}" viewBox="0 0 24 24"><circle cx="12" cy="12" r="9" fill="none" stroke="${c}" stroke-opacity=".22" stroke-width="3.6"/><circle cx="12" cy="12" r="9" fill="none" stroke="${c}" stroke-width="3.6" stroke-linecap="round" stroke-dasharray="16 60"/></svg></span>`), (t, e) => { e.style.rotate = t * 400 % 360 + 'deg'; });
/* "?" and what it explains */
const asked = (t) => { const p = opens([make(`<p class="say">${t}</p>`)]), k = make(`<button class="ik sb-q" data-s=".88" aria-label="What is that?" aria-expanded="false">${ic('help', 21)}</button>`); let up = false; k.onclick = () => { up = !up; k.setAttribute('aria-expanded', up); p.put(up); buzz('Tick'); }; return [k, p]; };
/* tiles side by side, one of them picked. list: [{k, i, t, c}] */
const three = (list, at, f) => { const d = make(`<div class="sb-three" style="--n:${list.length}">${list.map((o) => `<button class="pick1" data-s=".95" aria-pressed="${o.k === at}" aria-label="${o.t}">${ic(o.i, 27)}<span>${o.s || o.t}</span></button>`).join('')}</div>`); $$('button', d).forEach((b, i) => { b.onclick = () => { const o = list[i]; if (o.k !== at) { at = o.k; $$('button', d).forEach((n) => n.setAttribute('aria-pressed', n === b)); buzz('Tap'); } f(o.k, b); }; }); d.put = (k) => { at = k; $$('button', d).forEach((n, i) => n.setAttribute('aria-pressed', list[i].k === k)); }; return d; };
/* a window of the phone itself: says which one it is, and gives what it would give */
const ofPhone = (t, xs, foot, more) => drawer({ t, right: make('<span class="sub sb-os">Your phone</span>'), make: () => xs, foot, left: null, ...more });
/* the files of the phone. list: [{n, l, i, c, ...}]; many: several at once. f(file or files) */
const files = ({ t = 'Files', list, many, f, off, on: on0 = [] }) => {
  const got = new Set(on0); let k; const open1 = () => keys([{ t: 'Cancel', tap: () => (off ? off() : shut()) }, many && { t: 'Open', main: 1, off: !got.size, tap: () => (got.size ? f(list.filter((x) => got.has(x))) : needs('Pick a file first')) }]);
  const o = (x) => ({ i: x.i || 'fileF', c: x.c || W1, t: esc(x.n), l: x.l || '' });
  return ofPhone(t, pile(list.map((x) => (many ? tick2({ ...o(x), at: got.has(x), f: (v) => { v ? got.add(x) : got.delete(x); const m = k.lastChild; m.setAttribute('aria-disabled', !got.size); } }) : row({ ...o(x), tap: () => f(x) })))), () => (k = open1()));
};
/* the share window: where the file goes. f(place) */
const shareOut = ({ n, l, i = 'fileF', c = B1, f, note: words1 }) => ofPhone('Share', [make(`<div class="sb-file">${dot({ i, c }, 27)}<span><b>${esc(n)}</b><span class="sub">${l}</span></span></div>`), words1 ? make(`<p class="say sb-pt">${words1}</p>`) : null, make('<div class="sb-gap"></div>'), tiles([{ i: 'folderF', c: Y1, t: 'Files', tap: () => shut(() => f('Files')) }, { i: 'driveF', c: G1, t: 'Drive', tap: () => shut(() => f('Drive')) }, { i: 'mailF', c: B1, t: 'Mail', tap: () => shut(() => f('Mail')) }, { i: 'sdF', c: '#A3A8A5', t: 'SD, full', tap: () => shut(() => tell2('bad', R1, 'Could not save', 'Your phone is full')) }])]);
/* the question of the kit. Its words must not be cut by the round corner of the list */
const ask1 = (o) => { rested(ask(o)); $('.say', sheet.el).classList.add('sb-say'); };
/* a sheet that took the place of another one: the second tap of a double tap does not fall through to it */
const rested = (s) => { s.born = performance.now(); return s; };
/* a problem: it says so, and sounds like one. more: {act, do} gives it a key */
const tell2 = (i, c, t, l, more) => say({ i, c, t, l, f: 'Problem', ...more });

/* ---- the workouts of the whole app (me.log is made by Progress). Without it only the numbers move */
const LD = Array.from({ length: 420 }, (_, i) => -i - 1).filter((d) => [0, 2, 4].includes(wday(d)));
const logAll = () => (me.log ? me.log.all() : LOG0), LOG0 = Array.from({ length: 115 }, (_, i) => ({ id: 'z' + i, d: LD[i], at: 1085, min: 30 + i % 14, n: ['Push day', 'Lower body', 'Upper body'][i % 3], x: [{ m: moveOf('EIeI8Vf'), sets: [{ k: 'Working', r: 8, w: 135 }, { k: 'Working', r: 8, w: 135 }, { k: 'Working', r: 6, w: 145 }] }, { m: moveOf('SpYC0Kp'), sets: [{ k: 'Working', r: 10, w: 50 }, { k: 'Working', r: 10, w: 50 }] }] }));
/* planned days in a row, counted like Progress counts them, and the flame on Home that shows them */
const flame = () => {
  if (me.log) { const k = $('#p-home [data-do=progress]'); if (k && k.lastChild.nodeType === 3) k.lastChild.textContent = me.streak; if (k) k.setAttribute('aria-label', `Progress, ${me.streak} day streak`); return; }
  const has = new Set(logAll().map((w) => w.d)), off = me.log ? me.log.off : new Map(), z = Math.min(D, ...has); let n = 0; for (let d = D; d >= z; d--) { if (has.has(d) || off.get(d) === 'trained') n++; else if (d !== D && [0, 2, 4].includes(wday(d)) && !off.has(d)) break; }
  me.streak = n; const k = $('#p-home [data-do=progress]'); if (!k) return; if (k.lastChild.nodeType === 3) k.lastChild.textContent = n; k.setAttribute('aria-label', `Progress, ${n} day streak`);
};
/* how everything stands now, to go back to it: what a backup is */
const snap = () => { const L = [...logAll()], R = me.log ? [...me.log.records()] : [], off = me.log ? [...me.log.off] : [], s = [level, did, extra, 0, me.name, me.own ? [...me.own.list] : null, me.own ? me.own.week.map((d) => [...d]) : null, [...me.passes]]; return () => {
  const now = logAll(); now.splice(0, now.length, ...L); if (me.log) { const r = me.log.records(); r.clear(); R.forEach(([k, v]) => r.set(k, v)); me.log.off.clear(); off.forEach(([k, v]) => me.log.off.set(k, v)); } if (level !== s[0] || did !== s[1]) jump(s[0], s[1]); extra = s[2]; me.name = s[4]; if (me.own) { me.own.list = [...s[5]]; me.own.week = s[6].map((d) => [...d]); me.own.changed(); } me.passes = [...s[7]]; me.fresh = false; flame(); paintAll(); news1('passes'); news1('log'); news1('unit'); };
};
