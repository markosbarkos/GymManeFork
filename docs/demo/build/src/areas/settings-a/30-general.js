/* General: how the app looks comes first and is chosen by its pictures */
/* the background, small, as it is now */
const backSee = (k = me.bg) => { const [i, s, p] = backOf(k, 0, true); return k === 'Photo' ? `background:url('${me.photo}') center/cover` : `background-color:var(--bg);background-image:${i};background-size:${s};background-position:${p}`; };
const mini = () => `<span class="sa-mini" style="${backSee()}"><u><span class="a"></span><span class="b"><i></i></span><span class="d"></span></u></span>`;
const SIZES = ['Small', 'Normal', 'Large'], HOURS = ['Midnight', '1 AM', '2 AM', '3 AM', '4 AM', '5 AM', '6 AM'];
const yes1 = (k) => (v) => put1(k, v), DAYL = 'A workout or snack before this time still counts for the day before.', DAYS1 = [{ k: 'auto', t: 'Auto' }, ...HOURS.map((t, k) => ({ t, k }))], at12 = (m) => `${Math.floor(m / 60) % 12 || 12}:${String(m % 60).padStart(2, '0')} ${m < 720 ? 'AM' : 'PM'}`;
/* what the choice means right now, in one line */
const dayLine = (k) => { const w = wakeUsual(); return k !== 'auto' ? 'Late nights before this time count for the day before' : w === null ? `Not enough nights from your watch yet, ${HOURS[me.dayFix || 0]} counts` : `At ${at12(w)}, when you usually wake up`; };
/* the activity calendar, small, with the real workouts. Going from 12 weeks to 12 months it draws together, and the labels come and go */
const activity = () => {
  const e = make('<div class="row sa-act"><b>Activity calendar</b><span>The squares on Home and Progress</span><div class="sa-sq"><canvas></canvas></div></div>'), box1 = $('.sa-sq', e), cv = $('canvas', e), k = cv.getContext('2d'), far = new Spring(me.calendar ? 1 : 0, .55, .9), lab1 = new Spring(me.mapLabels ? 1 : 0, .4, 1), rowOf1 = (d) => weekOf().indexOf(DAYS[(dateOf(d).getDay() + 6) % 7]), did1 = new Map(), ALL1 = 53; let W = 0;
  (me.log ? me.log.all() : []).forEach((w) => did1.set(w.d, (did1.get(w.d) || 0) + (w.min || 1)));
  const draw = () => {
    if (!W) return; const m = clamp(far.x, 0, 1.05), a = clamp(lab1.x, 0, 1), left = 18, top = 18, s = 15 + ((W - left - 52 * 1.3) / ALL1 - 15) * m, g = 4 - 2.7 * m, H = top + 7 * s + 6 * g + 1, R = (W + 12 * 19 + left) / 2 * (1 - m) + W * m, dpr = Math.min(3, devicePixelRatio || 1) * 1.1; if (cv.width !== Math.round(W * dpr)) { cv.width = Math.round(W * dpr); cv.height = Math.round(170 * dpr); cv.style.width = W + 'px'; cv.style.height = '170px'; } box1.style.height = H + 'px'; k.setTransform(dpr, 0, 0, dpr, 0, 0); k.clearRect(0, 0, W, 170);
    const X = (c) => R - (c + 1) * (s + g) + g, d0 = D - rowOf1(D), mon = (c) => dateOf(d0 - c * 7).getMonth(); k.font = '800 11px Nunito'; k.fillStyle = '#fff'; let seen = 99;
    for (let c = ALL1 - 1; c >= 0; c--) { const see = c < 12 ? 1 : clamp(m * 1.3 - .2, 0, 1); if (see < .02 || X(c) < -s) continue; for (let r = 0; r < 7; r++) { const d = d0 - c * 7 + r; if (d > D) continue; const t = did1.get(d); k.globalAlpha = see; k.fillStyle = t ? EMBER[t > 35 ? 3 : t > 15 ? 2 : 1] : '#414A46'; k.beginPath(); k.roundRect(X(c), top + r * (s + g), s, s, s * .3); k.fill(); } if (mon(c) !== mon(c + 1) && (seen - c > 2)) { seen = c; k.globalAlpha = .7 * a * see; k.fillStyle = '#fff'; k.fillText(dateOf(d0 - c * 7).toLocaleDateString('en-US', { month: 'short' }), Math.min(X(c), W - 22), 11); } }
    k.globalAlpha = .7 * a; k.fillStyle = '#fff'; k.font = `800 ${11 - 2.5 * m}px Nunito`; const lx = X(11) * (1 - m) + X(ALL1 - 1) * m - 15 + 2 * m; [0, 2, 4].forEach((r) => k.fillText(DAYS.includes(weekOf()[r]) ? weekOf()[r][0] : '', lx, top + r * (s + g) + s / 2 + 4 - .8 * m)); k.globalAlpha = 1;
  }, b = body([far, lab1], draw), two = choice(['12 weeks', '12 months'], me.calendar, (i) => put1('calendar', i)); two.classList.add('sa-two1'); e.append(two);
  new ResizeObserver(() => { const w = box1.clientWidth; if (w && w !== W) { W = w; draw(); } }).observe(box1);
  e.on1 = (c) => { far.go(c ? 1 : 0); wake(b); }; e.on2 = (v) => { lab1.go(v ? 1 : 0); wake(b); }; e.again = draw; seeAct = e; return e;
}; let seeAct = null; hear1('calendar', (v) => seeAct && seeAct.isConnected && seeAct.on1(v)); hear1('mapLabels', (v) => seeAct && seeAct.isConnected && seeAct.on2(v)); hear1('weekStart', () => seeAct && seeAct.isConnected && seeAct.again());
page('general', {
  t: 'General', seen: (p) => p.again(),
  make: (p) => {
    const same = make(`<div class="sa-pick top1"><button data-s=".95" aria-label="Background">${mini()}Background</button><button data-s=".95" aria-label="App icon"><span class="see no"><img src="${APPICON[me.icon]}" alt=""></span>App icon</button><button data-s=".95" aria-label="Text size"><span class="see no" style="font-size:${[27, 34, 42][me.text]}px;font-weight:900">Aa</span>Text size</button></div>`);
    $$('button', same).forEach((b, i) => { b.onclick = [() => go('background', p), () => go('app-icon', p), () => go('text-size', p)][i]; });
    const black = flick({ i: 'moonF', c: V1, t: 'Pure black', at: me.look === 'Black', f: blacker });
    return [same, pile([black]),
      group('Units', [line1({ i: 'scales', t: 'Weight', names: ['lb', 'kg'], at: me.unit === 'lb' ? 0 : 1, f: (i) => put1('unit', i ? 'kg' : 'lb') }), line1({ i: 'rulerF', t: 'Height', names: ['in', 'cm'], at: me.tall === 'in' ? 0 : 1, f: (i) => put1('tall', i ? 'cm' : 'in') }), line1({ i: 'calF', t: 'Week starts', names: ['Mon', 'Sat', 'Sun'], at: me.weekStart, w: 168, f: (i) => put1('weekStart', i) })]),
      fold({ i: 'dots', t: 'More options' }, [pile([
        choiceRow({ i: 'stars', c: V1, t: 'Day starts', list: DAYS1.map((o) => (o.k === 'auto' ? { ...o, l: wakeUsual() === null ? 'Not enough nights from your watch yet' : `Your usual wake-up time, ${at12(wakeUsual())}` } : o)), at: me.dayStart, sub: dayLine, more: DAYL, f: (k) => put1('dayStart', k) }),
        activity(),
        flick({ i: 'tag', c: G1, t: 'Activity calendar labels', l: 'Days and months beside the squares', at: me.mapLabels, f: yes1('mapLabels') }),
        flick({ i: 'sparkF', c: V1, t: 'Features with AI', at: me.ai, f: yes1('ai') }),
      ])], p.more), ];
  },
  ready: (p) => { p.flow.addEventListener('click', () => after(() => { const f = $('.fo button', p.flow); if (f) p.more = f.getAttribute('aria-expanded') === 'true'; }, 0)); },
});
const fresh = (p) => () => { const t = p && p.again ? p : path.at(-1); if (t && t.id === 'general') t.again(); };
/* background: a tap changes the app behind the sheet */
door('background', (p) => drawer({ t: 'Background', left: fresh(p), make: (s) => {
  const names = ['None', 'Dots', 'Grid', 'Photo'], d = make(`<div class="sa-looks sa-bgs">${names.map((n) => `<button data-s=".95" aria-label="${n}"><span class="see"></span>${n}</button>`).join('')}</div>`), see = () => $$('.see', d).forEach((e, i) => { const add = names[i] === 'Photo' && !me.photo; e.style.cssText = add ? '' : backSee(names[i]); e.innerHTML = add ? ic('plus', 26) : ''; });
  const dark = choice(['Clear', 'Dimmed', 'Faint'], me.dark, darker), more = make('<div class="sa-open"><div></div></div>'), inn = more.firstChild; inn.append(lab('Opacity'), make('<p class="sub sa-under">How strongly the photo shows behind the app</p>'), dark, keys([{ t: 'Change photo', i: 'image', tap: () => album(p) }], 56)); inn.lastChild.style.marginTop = '10px';
  const h = new Spring(me.bg === 'Photo' ? 1 : 0, .42, .84), b = body([h], () => { const was = s.el.offsetHeight; more.style.height = clamp(h.x, 0, 1.2) * inn.offsetHeight + 'px'; more.style.opacity = clamp(h.x, 0, 1); more.style.visibility = h.x < .01 ? 'hidden' : ''; s.H += s.el.offsetHeight - was; });
  const set = (k) => { me.bg = k; news1('bg', k); looks(d.children[names.indexOf(k)]); d.put(names.indexOf(k)); see(); h.go(k === 'Photo' ? 1 : 0); wake(b); buzz('Tap'); };
  framed(d, names.indexOf(me.bg)); see(); $$('button', d).forEach((e, i) => { e.onclick = () => (i === 3 && !me.photo ? album(p) : set(names[i])); }); after(() => { b.draw(); dark.put(me.dark); }, 30); return [d, more];
}, foot: () => keys([{ t: 'Done', main: 1, tap: () => sheet?.close() }]) }));
/* the photos of the phone */
const album = (p) => drawer({ t: 'Photos', right: make('<span class="sub sa-os">Your phone</span>'), make: () => {
  const d = make(`<div class="sa-shots">${['pose-back', 'pose-guard', 'pose-walk', 'pose-seated', 'pose-lean', 'pose-chin'].map((n) => `<button data-s=".95" data-n="img/${n}.webp"><img src="img/${n}-s.webp" alt=""></button>`).join('')}</div>`), use = (u) => { me.photo = u; me.bg = 'Photo'; news1('bg', 'Photo'); looks(); buzz('Set done'); go('background', p); }; $$('button', d).forEach((b) => { b.onclick = () => use(b.dataset.n); });
  const own = make('<label class="join"><span class="big alt" style="display:grid;place-items:center;cursor:pointer">From this device</span><input type="file" accept="image/*" hidden></label>'); own.style.marginTop = '10px'; $('input', own).onchange = (e) => { const f = e.target.files[0]; if (f) use(URL.createObjectURL(f)); }; return [d, own];
} });
/* the icon, as it stands on the phone */
const ICONS = [['Colors', [['default', 'Original'], ['light', 'Light'], ['sand', 'Sand'], ['graphite', 'Graphite'], ['sage', 'Sage'], ['night', 'Night']]], ['Designs', [['material', 'Material'], ['medal', 'Medal'], ['glass', 'Glass'], ['stopwatch', 'Stopwatch'], ['marble', 'Marble']]]];
door('app-icon', (p) => drawer({ t: 'App icon', left: fresh(p), make: () => {
  const top = make(`<div class="sa-home"><img src="${APPICON[me.icon]}" alt="">GymMane</div>`), all = [], sets = ICONS.flatMap(([g, xs]) => { const d = make(`<div class="sa-icons">${xs.map(([k, t]) => `<button data-s=".92" data-k="${k}" aria-label="${t}"><span class="im"><img src="${APPICON[k]}" alt=""><i>${ic('done', 17)}</i></span>${t}</button>`).join('')}</div>`); all.push(...$$('button', d)); return [lab(g), d]; });
  all.forEach((b) => { const s = new Spring(b.dataset.k === me.icon ? 1 : 0, .36, .46), c = body([s], () => { $('i', b).style.transform = `scale(${Math.max(0, s.x)})`; }); c.draw(); b.put = () => { const at = b.dataset.k === me.icon; b.setAttribute('aria-pressed', at); s.go(at ? 1 : 0); wake(c); }; b.setAttribute('aria-pressed', b.dataset.k === me.icon); b.onclick = () => { if (me.icon === b.dataset.k) return; put1('icon', b.dataset.k); all.forEach((x) => x.put()); const im = $('img', top), q = new Spring(1, .16, 1).go(.8); wake(body([q], () => { im.style.scale = q.x; }, () => { im.src = APPICON[me.icon]; bump(im, .8, .42); })); buzz('Tap'); }; });
  return [top, sets];
}, foot: () => keys([{ t: 'Done', main: 1, tap: () => sheet?.close() }]) }));
door('text-size', (p) => drawer({ t: 'Text size', left: fresh(p), make: () => { const d = make(`<div class="sa-pick">${SIZES.map((t, i) => `<button data-s=".95" aria-label="${t}"><span class="see no" style="font-weight:900;font-size:${[27, 34, 42][i]}px">Aa</span>${t}</button>`).join('')}</div>`); framed(d, me.text); $$('button', d).forEach((b, i) => { b.onclick = () => { if (me.text === i) return; d.put(i); put1('text', i); looks(); buzz('Tap'); }; }); return d; }, foot: () => keys([{ t: 'Done', main: 1, tap: () => sheet?.close() }]) }));
