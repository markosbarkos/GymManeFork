/* General: how the app looks comes first and is chosen by its pictures */
/* the background, small, as it is now */
const backSee = (k = me.bg) => { const [i, s, p] = backOf(k, 0, true); return k === 'Photo' ? `background:url('${me.photo}') center/cover` : `background-color:${pageC()};background-image:${i};background-size:${s};background-position:${p}`; };
const mini = () => `<span class="sa-mini" style="${backSee()}"><u><span class="a"></span><span class="b"><i></i></span><span class="d"></span></u></span>`;
const SIZES = ['Small', 'Normal', 'Large'], HOURS = ['Midnight', '1 AM', '2 AM', '3 AM', '4 AM', '5 AM', '6 AM'], MODES = ['Saver', 'Balanced', 'Maximum'];
const yes1 = (k) => (v) => put1(k, v);
page('general', {
  t: 'General', seen: (p) => p.again(),
  make: (p) => {
    const same = make(`<div class="sa-pick top1"><button data-s=".95" aria-label="Background">${mini()}Background</button><button data-s=".95" aria-label="App icon"><span class="see no"><img src="${APPICON[me.icon]}" alt=""></span>App icon</button><button data-s=".95" aria-label="Text size"><span class="see no" style="font-size:${[27, 34, 42][me.text]}px;font-weight:900">Aa</span>Text size</button></div>`);
    $$('button', same).forEach((b, i) => { b.onclick = [() => go('background', p), () => go('app-icon', p), () => go('text-size', p)][i]; });
    const black = flick({ i: 'moonF', c: V1, t: 'Pure black', at: me.look === 'Black', f: (v) => { put1('look', v ? 'Black' : 'Dark'); looks($('.tg', black)); $('.sa-mini', same).style.cssText = backSee(); } });
    return [same, pile([black]),
      group('Units', [line1({ i: 'scales', t: 'Weight', names: ['lb', 'kg'], at: me.unit === 'lb' ? 0 : 1, f: (i) => put1('unit', i ? 'kg' : 'lb') }), line1({ i: 'rulerF', t: 'Height', names: ['in', 'cm'], at: me.tall === 'in' ? 0 : 1, f: (i) => put1('tall', i ? 'cm' : 'in') }), line1({ i: 'calF', t: 'Week starts', names: ['Mon', 'Sat', 'Sun'], at: me.weekStart, w: 168, f: (i) => put1('weekStart', i) })]),
      fold({ i: 'dots', t: 'More options' }, [pile([
        choiceRow({ i: 'stars', c: V1, t: 'Day starts', list: HOURS.map((t, k) => ({ t, k })), at: me.dayStart, help: 'Anything logged before this hour counts for the day before.', f: (k) => put1('dayStart', k) }),
        flick({ i: 'flame', c: O1, t: 'Streak by weekly goal', at: me.weekGoalStreak, f: yes1('weekGoalStreak') }),
        choiceRow({ i: 'nine', c: G1, t: 'Activity calendar', list: [{ k: 0, t: '12 weeks' }, { k: 1, t: '12 months' }], at: me.calendar, f: (k) => put1('calendar', k) }),
        flick({ i: 'tag', c: G1, t: 'Activity map labels', at: me.mapLabels, f: yes1('mapLabels') }),
        row({ i: 'bolt', t: 'Performance', v: me.mode < 0 ? 'Custom' : MODES[me.mode], tap: () => go('performance', p) }),
        flick({ i: 'sparkF', c: V1, t: 'Features with AI', at: me.ai, f: yes1('ai') }),
      ])], p.more), ];
  },
  ready: (p) => { p.flow.addEventListener('click', () => after(() => { const f = $('.fo button', p.flow); if (f) p.more = f.getAttribute('aria-expanded') === 'true'; }, 0)); },
});
const fresh = (p) => () => { const t = p && p.again ? p : path.at(-1); if (t && t.id === 'general') t.again(); };
/* background: a tap changes the app behind the sheet */
door('background', (p) => drawer({ t: 'Background', left: fresh(p), make: (s) => {
  const names = ['None', 'Dots', 'Grid', 'Photo'], d = make(`<div class="sa-looks sa-bgs">${names.map((n) => `<button data-s=".95" aria-label="${n}"><span class="see"></span>${n}</button>`).join('')}</div>`), see = () => $$('.see', d).forEach((e, i) => { const add = names[i] === 'Photo' && !me.photo; e.style.cssText = add ? '' : backSee(names[i]); e.innerHTML = add ? ic('plus', 26) : ''; });
  const dark = choice(['Soft', 'Medium', 'Strong'], me.dark, darker), more = make('<div class="sa-open"><div></div></div>'), inn = more.firstChild; inn.append(lab('How dark'), dark, keys([{ t: 'Change photo', i: 'image', tap: () => album(p) }, { i: 'bin', label: 'Remove photo', tap: () => { const was = me.photo; set('Dots'); me.photo = ''; see(); tell('image', A1, 'Photo removed', '', () => { me.photo = was; set('Photo'); fresh(p)(); }); } }], 56)); inn.lastChild.style.marginTop = '10px';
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
  after(() => { const b = all.find((x) => x.dataset.k === me.icon), h = b.parentElement; h.scrollLeft = b.offsetLeft - h.clientWidth / 2 + b.offsetWidth / 2; }, 30); return [top, sets];
}, foot: () => keys([{ t: 'Done', main: 1, tap: () => sheet?.close() }]) }));
door('text-size', (p) => drawer({ t: 'Text size', left: fresh(p), make: () => { const d = make(`<div class="sa-pick">${SIZES.map((t, i) => `<button data-s=".95" aria-label="${t}"><span class="see no" style="font-weight:900;font-size:${[27, 34, 42][i]}px">Aa</span>${t}</button>`).join('')}</div>`); framed(d, me.text); $$('button', d).forEach((b, i) => { b.onclick = () => { if (me.text === i) return; d.put(i); put1('text', i); looks(); buzz('Tap'); }; }); return d; }, foot: () => keys([{ t: 'Done', main: 1, tap: () => sheet?.close() }]) }));
/* performance: a small scene plays what a mode changes */
const KINDS = [{ blur: false, fine: false, hz: false, calm: true }, { blur: true, fine: false, hz: true, calm: false }, { blur: true, fine: true, hz: true, calm: false }], modeOf = () => KINDS.findIndex((k) => Object.keys(k).every((x) => (x === 'fine' && !me.perf.blur ? false : me.perf[x]) === k[x]));
door('performance', (p) => drawer({ t: 'Performance', left: fresh(p), make: () => {
  const scene = make(`<button class="sa-scene" data-s=".98" aria-label="Play it again"><img src="img/push.webp" alt=""><span class="gl"><i></i><i></i><i></i></span></button>`), g = $('.gl', scene), y = new Spring(0, .55, .68), b = body([y], () => { g.style.transform = `translateY(${y.x}px)`; }), plan1 = { t: 0 };
  const play1 = () => { const q = me.perf; g.style.backdropFilter = q.blur ? `blur(${q.fine ? 14 : 5}px)` : ''; g.style.background = q.blur ? (q.fine ? '#56605b66' : '#48514d99') : '#2F3533'; clearTimeout(plan1.t); if (q.calm) { live.delete(b); y.set(0); g.style.visibility = 'hidden'; b.draw(); plan1.t = setTimeout(() => { g.style.visibility = ''; }, 260); } else { g.style.visibility = ''; y.set(130); b.draw(); plan1.t = setTimeout(() => { y.go(0); wake(b); }, 220); } }; scene.onclick = play1;
  const three = make(`<div class="sa-pick">${[['battery', 'Saver'], ['gauge', 'Balanced'], ['bolt', 'Maximum']].map(([i, t]) => `<button data-s=".95" aria-label="${t}" style="height:92px">${ic(i, 28)}${t}</button>`).join('')}</div>`); framed(three, modeOf());
  const sync = (k) => { me.mode = modeOf(); three.put(me.mode); news1('perf', me.perf); if (k !== 'hz') play1(); }, sw = {}, one = (k, i, t) => (sw[k] = flick({ i, t, at: me.perf[k], f: (v) => { me.perf[k] = v; if (k === 'blur') dimmed(); sync(k); } })), dimmed = () => { sw.fine.style.opacity = me.perf.blur ? '' : .4; sw.fine.style.pointerEvents = me.perf.blur ? '' : 'none'; sw.fine.setAttribute('aria-disabled', !me.perf.blur); if (!me.perf.blur && me.perf.fine) { me.perf.fine = false; sw.fine.put(false); } };
  const rows = pile([one('blur', 'drop', 'Blur effects'), one('fine', 'sparkF', 'Fine blur'), one('hz', 'mobile', 'Screen at 120 Hz'), one('calm', 'feather', 'Reduce motion'), flick({ i: 'corners', t: 'Compatible graphics', at: me.perf.plain, f: () => go('restart-graphics', p) })]); rows.classList.add('sa-tight'); dimmed();
  $$('button', three).forEach((e, i) => { e.onclick = () => { buzz('Tap'); Object.assign(me.perf, KINDS[i]); dimmed(); for (const k in KINDS[i]) sw[k].put(me.perf[k]); sync(); }; }); after(play1, 300);
  three.style.marginTop = rows.style.marginTop = '10px'; return [scene, three, rows];
} }));
/* it closes and opens again: the icon, then Home */
const restart = () => { const e = make(`<div class="sa-boot"><img src="${APPICON[me.icon]}" alt=""></div>`), o = new Spring(0, .3, 1).go(1), z = new Spring(.7, .5, .6), b = body([o, z], () => { e.style.opacity = clamp(o.x, 0, 1); $('img', e).style.scale = Math.max(0, z.x); }); b.draw(); phone.append(e); z.go(1); wake(b); buzz('Landing'); after(() => { dropPath(); }, 500); setTimeout(() => { b.end = () => e.remove(); o.feel(.4, 1).go(0); z.feel(.4, 1).go(1.25); wake(b); arrive($$('#p-home > :not(.top)'), { from: 22, gap: 40 }); }, 1500); };
door('restart-graphics', (p) => drawer({ t: 'Restart GymMane?', make: () => make('<p class="say">It closes and opens again to change how it draws the screen. Nothing you saved is lost.</p>'), foot: () => keys([{ t: 'Cancel', tap: () => go('performance', p) }, { t: 'Restart', main: 1, tap: () => sheet?.close(0, () => { me.perf.plain = !me.perf.plain; restart(); }) }]) }));
