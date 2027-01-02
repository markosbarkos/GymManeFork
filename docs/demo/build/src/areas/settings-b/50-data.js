/* ---- Data & backup */
const autoWord = () => { const a = me.auto; return a.bad ? 'Failed' : ['Off', 'After each workout', 'Once a day', 'Once a week', 'Devices in sync'][a.when]; };
/* a backup is for GymMane alone and can be brought back. What is exported is for reading somewhere else */
page('data', {
  t: 'Data & backup', seen: (p) => p.see(),
  make: (p) => {
    const two = make(`<div class="sb-two"><button data-s=".96">${ic('cloudUp', 34)}<b>Export backup</b></button><button data-s=".96">${ic('cloudDown', 34)}<b>Import backup</b></button></div>`); $$('button', two).forEach((b, i) => { b.onclick = () => (i ? go('import-backup') : exportZip()); });
    const auto = row({ i: 'turnR', c: G1, t: 'Auto backup', v: '', tap: () => go('auto-backup') }); p.see = () => { const c = me.auto.bad ? R1 : G1; $('.dot', auto).style.cssText = `background:${c}2E;color:${c}`; say2($('.v', auto), autoWord()); }; p.see();
    return [lab('Backup'), make('<p class="sub sb-under">Everything in GymMane, to bring back later</p>'), two, pile([auto]),
      lab('Your workouts as a file'), make('<p class="sub sb-under">To read or share, not to bring back</p>'), pile([row({ i: 'pdf', c: O1, t: 'Report', l: 'A summary on a page', tap: () => go('report') }), row({ i: 'csvF', c: G1, t: 'Export workouts (CSV)', l: 'Every set, for a spreadsheet', tap: () => { const n = logAll().length; if (!n) return tell('lift', W1, 'Nothing to export yet', ''); shareOut({ n: 'gymmane-workouts.csv', l: count1(n, 'workout'), i: 'csvF', c: G1, f: (to) => tell('csvF', G1, 'Workouts exported', `To ${to}`) }); } })]),
      make('<div class="sb-gap"></div>'), pile([row({ i: 'bin', c: R1, t: 'Delete data', cls: 'bad', end: `<span class="car">${ic('caret-right', 20)}</span>`, tap: () => go('delete-data') })])];
  },
});

/* ---- a backup holds how everything stands. Importing it brings that back */
const BACKS = []; after(() => { const r = snap(), L = logAll(); BACKS.push({ n: 'GymMane backup.zip', l: `${dayShort(-1)} · ${count1(L.length, 'workout')}`, i: 'zipF', c: B1, back: r }); }, 900);
const keepNow = () => { const f = { n: `GymMane ${dayShort(D)}.zip`, l: `${now12()} · ${count1(logAll().length, 'workout')}`, i: 'zipF', c: B1, back: snap() }; BACKS.unshift(f); return f; };
const exportZip = () => { const n = logAll().length, mb = (3.2 + n * .07).toFixed(1); shareOut({ n: `GymMane ${dayShort(D)}.zip`, l: `${mb} MB`, i: 'zipF', f: (to) => { keepNow(); tell('cloud', B1, 'Backup saved', `To ${to}`); } }); };
door('import-backup', () => ask1({ t: 'Import backup', l: 'Pick a GymMane backup (.zip or .json). It replaces everything you have now, photos included.', yes: 'Choose file', f: () => files({ list: [...BACKS.slice(0, 4), { n: 'Holiday.zip', l: '48 MB', i: 'zipF', c: '#A3A8A5' }], f: (x) => shut(() => { if (!x.back) return tell2('bad', R1, 'Could not read it', 'Not a GymMane backup'); x.back(); again('data'); tell('cloud', B1, 'Backup imported', count1(logAll().length, 'workout')); }) }) }));

/* ---- a copy of everything in a folder, by itself. a.n: copies in the folder, a.at: [day, time] of the last one */
const saved = () => { const a = me.auto; a.bad = false; a.at = [D, now12()]; a.n = (a.n || 0) + 1; keepNow(); news1('auto', a); again('data'); };
const failed = () => { const a = me.auto; a.bad = true; news1('auto', a); again('data'); K.bad = { ...K.bad, t: 'Backup failed', l: 'Choose the folder again' }; say('bad'); };
/* only a finished workout counts (it has its sets in ex), not a parked or a closed one. A moment later it stands in the log too */
hear1('workout', (w) => { const a = me.auto; if (w && (w.ex || w.x) && !w.parked && (a.when === 1 || a.when === 4) && a.folder) after(() => (a.folder === 'SD card' ? failed() : saved()), 900); });
/* the folder with its copies. hover(): a new one waits above it, land(true): it falls in, land(false): it goes away again */
const folder1 = () => {
  const a = me.auto, e = make(`<button class="sb-fo" data-s=".95" aria-label="Choose folder"><i class="bk"></i>${'<i class="pg"></i>'.repeat(5)}<i class="pg fly"></i><i class="fr"><b></b></i></button>`), pages = $$('.pg:not(.fly)', e).reverse(), fly = $('.fly', e), front = $('.fr', e), count1 = $('b', front), full = () => Math.min(5, a.n || 0, a.keep);
  const ys = pages.map((_, i) => new Spring(i < full() ? 1 : 0, .46, .7)), pb = body(ys, () => pages.forEach((n, i) => { n.style.transform = `translateY(${-ys[i].x * (15 + i * 8)}px) scaleX(${1 - i * .05})`; })), f = new Spring(-150, .5, .74), fb = body([f], () => { fly.style.transform = `translateY(${f.x}px)`; fly.style.opacity = clamp((f.x + 140) / 50, 0, 1); }, () => { if (!f.to) { f.set(-150); fb.draw(); } }); pb.draw(); fb.draw(); let up = false; runs(e, (t) => { if (up) { f.to = -44 + Math.sin(t * 5) * 5; wake(fb); } });
  e.put = () => { ys.forEach((s, i) => s.go(i < full() ? 1 : 0)); wake(pb); say2(count1, a.n ? String(Math.min(a.n, a.keep)) : ''); e.dataset.s1 = a.bad ? 'bad' : a.folder ? 'on' : ''; }; e.hover = () => { up = true; }; e.land = (ok) => { up = false; f.go(ok ? 0 : -150); wake(fb); after(() => { if (!ok) return shake(e); bump(front, .9, .4); e.put(); }, ok ? 240 : 60); }; return e;
};
const WHEN = [['x', 'Off', 'Off'], ['lift', 'Workout', 'After each workout'], ['sun', 'Day', 'As you leave the app'], ['cal', 'Week', 'As you leave the app'], ['repeat', 'Two phones', 'Keeps two phones the same']];
door('auto-backup', (o) => {
  const a = me.auto, N5 = [1, 3, 5, 10, 20], pic1 = folder1(), hero = make1('<section class="sb-bk1"><div><p><i></i><span></span></p><span class="sub"></span><b></b></div></section>', [pic1]), place = row({ i: 'folderF', c: Y1, t: 'Folder', v: a.folder || 'Choose', tap: () => fold1() }); let k, busy1 = false;
  const see = () => { $('p i', hero).style.background = a.bad ? R1 : a.when ? G1 : '#7C8890'; say2($('p span', hero), WHEN[a.when][2]); say2($('.sub', hero), busy1 ? 'To ' + a.folder : a.bad ? a.folder + ' is full' : a.at ? 'Last backup' : ''); say2($('div>b', hero), busy1 ? 'Saving' : a.bad ? `<span style="color:${R1}">Not saved</span>` : !a.at ? 'No backup' : a.at[0] === D ? a.at[1] : dayShort(a.at[0])); pic1.put(); };
  /* when: what was tapped before there was a folder. now: Sync now was tapped, it goes on by itself */
  const fold1 = ({ when, now } = {}) => ofPhone('Choose a folder', pile([['GymMane', 'Empty'], ['Documents', '12 files'], ['SD card', 'Full']].map(([n, l]) => row({ i: n === 'SD card' ? 'sdF' : 'folderF', c: n === 'SD card' ? '#A3A8A5' : Y1, t: n, l, tap: () => { if (a.folder !== n) Object.assign(a, { folder: n, bad: false, at: null, n: 0 }); if (when !== undefined) a.when = when; news1('auto', a); go('auto-backup', { now }); } }))), () => keys([{ t: 'Cancel', tap: () => go('auto-backup') }])); pic1.onclick = () => fold1();
  const five = make(`<div class="sb-five">${WHEN.map(([i, t, l], n) => `<button class="pick1" data-s=".95" aria-pressed="${a.when === n}" aria-label="${n > 1 && n < 4 ? 'Once a ' + t.toLowerCase() : n === 4 ? 'Keep devices in sync' : l}">${ic(i, 26)}<span>${t}</span></button>`).join('')}</div>`), bs = $$('button', five); bs.forEach((b, i) => { b.onclick = () => { if (i && !a.folder) return fold1({ when: i }); a.when = i; news1('auto', a); bs.forEach((n) => n.setAttribute('aria-pressed', n === b)); bump($('svg', b), .7); buzz('Tap'); see(); }; });
  const sync = () => {
    if (busy1) return; if (!a.folder) return fold1({ now: 1 }); busy1 = true; const b = k.firstChild, was = b.innerHTML; b.replaceChildren(spinner(22), make('<span>Saving</span>')); buzz('Tap'); pic1.hover(); see();
    after(() => { busy1 = false; if (b.isConnected) b.innerHTML = was; const ok = a.folder !== 'SD card'; if (ok) { saved(); tell('cloud', B1, a.when === 4 ? 'Changes are in' : 'Backup saved', a.when === 4 ? 'From your other devices' : ''); } else failed(); const put = pic1.put; pic1.put = () => {}; see(); pic1.put = put; if (!ok) put(); pic1.land(ok); }, 1500);
  }; see(); if (o && o.now) after(() => hero.isConnected && sync(), 420);
  return drawer({ t: 'Auto backup', left: () => again('data'), make: () => [hero, five, pile([place]), lab('Copies to keep'), choice(N5.map(String), N5.indexOf(a.keep), (i) => { a.keep = N5[i]; pic1.put(); })], foot: () => (k = keys([{ t: 'Sync now', i: 'turnR', tap: sync }, { t: 'Done', main: 1, tap: () => shut() }])) });
});

/* ---- gone for good */
const emptied = () => { extra -= workAll(); logAll().splice(0); me.streak = 0; paintAll(); news1('wipe'); flame(); news1('log'); };
/* both ways stand side by side with what goes and what stays. Each one asks once more */
door('delete-data', () => drawer({ t: 'Delete data', make: () => pile([row({ i: 'bin', c: R1, t: 'Delete history only', l: 'Only workouts and records go', cls: 'bad', tap: () => go('delete-history') }), row({ i: 'bin', c: R1, t: 'Delete my data', l: 'Everything goes, like a new start', cls: 'bad', tap: () => go('delete-all') })]), foot: () => keys([{ t: 'Cancel', tap: () => shut() }]) }));
const goes = (out, stays) => [['x', R1, 'Goes', out], ...(stays ? [['done2', G1, 'Stays', stays]] : [])].map(([i, c, t, l]) => `<span class="sb-what2"><i style="color:${c}">${ic(i, 22)}</i><span><b>${t}</b>${l}</span></span>`).join('') + `<span class="sb-what2"><i>${ic('bad', 22)}</i><span>You can’t undo this. Export a backup first if you might want it back.</span></span>`;
door('delete-history', () => { const n = logAll().length; if (!n) return tell('lift', W1, 'There are no workouts to delete', ''); return ask1({ t: `Delete ${count1(n, 'workout')}?`, l: goes('Your workout history and records', 'Custom workouts, exercises, photos, food, health data and settings'), yes: 'Delete history', bad: 1, f: () => { emptied(); again('data'); tell('bin', R1, 'Workouts deleted', ''); } }); });
door('delete-all', () => ask1({ t: 'Delete everything?', l: goes('Workouts, records, course, custom workouts, photos, food, health data, profile and settings'), yes: 'Delete all', bad: 1, f: () => { go('intro-0'); const t = path.at(-1); after(() => { emptied(); if (me.own) { me.own.list = []; me.own.week = me.own.week.map(() => []); me.own.groups = []; me.own.changed(); } me.passes = []; news1('passes'); ++turn2; X.got = new Set(); bandNow('out'); put1('monitor', ''); jump(1, 0); extra = 0; paintAll(); news1('wipe-all'); if (path.at(-1) === t) return onlyTop(); dropPath(); tell('bin', R1, 'All data deleted', ''); }, 640); } }));
/* the page on top stays, all below it go without being seen. The bell goes back to where it was before them (the first start has none, and shows no messages: it says by itself that all is gone) */
const onlyTop = () => { const t = path.at(-1), low = path.splice(0, path.length - 1); if (!low.length) return; t.under = low[0].under; t.home = low[0].home; t.bx = low[0].bx; if (low.some((p) => p.el.contains(bell))) moveBell(() => { bell.style.translate = ''; const [p, n] = t.home; p.insertBefore(bell, n && n.parentElement === p ? n : null); }); low.forEach((p) => { p.under = []; p.gone = true; p.veil.remove(); p.el.remove(); }); t.show(t.q.to < 1); };

/* ---- About */
page('about', {
  t: 'About',
  make: (p) => {
    const hero = make(`<button class="sb-ab" data-s=".985" aria-label="GymMane, version 1.2.0"><span><b>GymMane</b><span class="sub">Version 1.2.0</span></span><span class="sb-fig1"><img src="${RUNNER}" alt=""></span></button>`), host = $('.sb-fig1', hero); let st = null;
    /* the runner really runs when the drawings of the workouts are there. A tap makes him sprint */
    if (window.__stage && !still.matches) after(() => { if (!host.isConnected) return; st = p.st = window.__stage(host); st.show('outdoor-run', 1); st.play(); const im = $('img', host); if (im) im.remove(); }, 260);
    hero.onclick = () => { buzz('Tap'); bump(host, .94, .4); };
    const link = (i, c, t, l) => row({ i, c, t, l, end: `<span class="sb-out">${ic('out', 20)}</span>`, tap: () => say({ i, c, t, l, f: 'Tick' }) });
    return [hero, pile([row({ i: 'shieldF', c: G1, t: 'Everything stays on this phone', l: 'Online only for your Xiaomi data' })]), pile([link('github', W1, 'Source code', 'markosbarkos/GymManeFork'), link('fork', W1, 'Original app', 'GymMane by InlitX')]), (() => { const e = make(`<button class="sb-cat" data-s=".97" aria-label="Buy me a coffee"><span><b>Buy me a coffee</b><span class="sub">ko-fi.com/inlitx</span></span><img src="${CAT}" alt=""></button>`); e.onclick = () => { const im = $('img', e), s = new Spring(0, .5, .22); s.v = 160; s.e = .05; im.style.transformOrigin = '70% 90%'; wake(body([s], () => { im.style.transform = `rotate(${s.x * .5}deg)`; }, () => { im.style.transform = ''; })); say({ i: 'coffee-fill', c: O1, t: 'Buy me a coffee', l: 'ko-fi.com/inlitx', f: 'Tick' }); }; return e; })()];
  },
  left: (p) => { if (p.st && p.st.end) p.st.end(); },
});
/* a weak phone is asked once, as the app opens */
door('low-memory', () => drawer({ t: 'Low on memory', make: () => make('<p class="say sb-say">With less blur and movement GymMane runs smoother on this phone.</p>'), foot: () => keys([{ t: 'Keep it', tap: () => shut() }, { t: 'Turn on Saver', main: 1, grow: 1.4, tap: () => shut(() => { const was = { ...me.perf }, less = { blur: false, fine: false, hz: false, calm: true }, put = (q) => { Object.assign(me.perf, q); news1('perf', me.perf); }; put(less); tell('bolt', G1, 'Saver is on', '', () => put(was), () => put(less)); }) }]) }));
