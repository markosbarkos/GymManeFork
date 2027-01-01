/* the search: the same page, its title turns into a field. Settings first, then the questions */
/* [name, where, icon, page or door, words it is also found by, name on that page] */
const T = 'Your training', GE = 'General', WO = 'Workouts', RE = 'Reminders & alarm', HO = 'Home', DA = 'Data & backup', gearAll = 'equipment dumbbells weights bar barbell plates';
const FINDS = [
  ['Your course', T, 'lift', 'course', 'level'], ['Free times', T, 'calF', 'setup-one', 'days week when', 0, { k: 'times' }], ['Where', T, 'mapPin', 'setup-one', 'place home gym', 0, { k: 'where' }], ['Items', T, 'barbell', 'setup-one', gearAll + ' mat treadmill bench rings band kettlebell', 0, { k: 'items' }], ['How hard', T, 'flame', 'setup-one', 'easy medium hard', 0, { k: 'hard' }],
  ['Daily goals', 'Food', 'target', 'goals', 'food calories kcal diet protein carbs fat fiber macros goal weight'], ['Water', 'Food', 'drop', 'water', 'food drink glass'], ['Shake builder', 'Food', 'bowl', 'shake', 'food meal smoothie recipe protein'], ['Meal plans', 'Food', 'calF', 'plans', 'food diet recipe'], ['Meal prep', 'Food', 'pot', 'prep', 'food recipe cook batch'],
  ['Pure black', GE, 'moonF', 'general', 'amoled black theme look dark oled'], ['Background', GE, 'image', 'general', 'dots grid photo'], ['App icon', GE, 'squares', 'general', 'logo'], ['Text size', GE, 'aa', 'general', 'font big small large letters'], ['Weight', GE, 'scales', 'general', 'units kg lb'], ['Height', GE, 'rulerF', 'general', 'units cm in inches'], ['Week starts', GE, 'calF', 'general', 'monday saturday sunday'],
  ['Day starts', GE, 'stars', 'general', 'midnight night'], ['Streak by weekly goal', GE, 'flame', 'general', 'week'], ['Activity calendar', GE, 'nine', 'general', '12 weeks months'], ['Activity map labels', GE, 'tag', 'general', 'calendar'], ['Performance', GE, 'bolt', 'general', 'slow saver blur motion 120 hz battery graphics'], ['Features with AI', GE, 'sparkF', 'general', 'artificial'],
  ['Rest timer', WO, 'timer', 'training', 'break pause', 'Sets'], ['Rest between exercises', WO, 'timer', 'training', 'break pause', 'Exercises'], ['Rest between sides', WO, 'timer', 'training', 'break pause left right', 'Sides'], ['Rest-pause and cluster rest', WO, 'timer', 'training', 'break', 'In a set'],
  ['Workouts go by', WO, 'repeat', 'training', 'sets time reps'], ['Weight step', WO, 'plusminus', 'training', 'plus minus'], ['Auto progression', WO, 'trend', 'training', 'heavier add reps'], ['Light week', WO, 'feather', 'training', 'deload easy'], ['Heart rate monitor', WO, 'beat', 'training', 'bluetooth strap band pulse'], ['Workout voice', WO, 'wave', 'training', 'speak sound'], ['Keep the screen on', WO, 'sun', 'training', 'awake display', 'Screen stays on'], ['AirPods heart rate', WO, 'headphones', 'training', 'librepods pulse'],
  ['Tune sets per muscle', WO, 'thumb', 'training', 'rate'], ['Log effort per set', WO, 'gauge', 'training', 'rpe rir'], ['NFC sticker', WO, 'nfc', 'training', 'tag tap'], ['Quick Settings tiles', WO, 'squares', 'training', 'panel'], ['Small body map on workouts', WO, 'person', 'training', 'muscles', 'Small body map'], ['Several workouts a day', WO, 'stack', 'training', 'two', 'Several a day'], ['Suggest harder versions', WO, 'harder', 'training', 'progress', 'Harder versions'], ['My places', WO, 'mapPin', 'training', gearAll + ' gym home'],
  ['Training reminder', RE, 'ringing', 'alerts', 'time notification'], ['Notification sounds', RE, 'speaker', 'alerts', 'chime silent'], ['Rest alarm sound', RE, 'timer', 'alerts', 'bell'], ['When rest ends', RE, 'phone', 'alerts', 'silent vibrate ring'], ['Screen glow when rest ends', RE, 'sun', 'alerts', 'flash'],
  ['Order of sections', HO, 'nine', 'home-settings', 'blocks cards'], ['Suggest a workout', HO, 'lift', 'home-settings', 'cards'], ['Health data', HO, 'beat', 'home-settings', 'steps heart sleep band sync'], ['Nutrition', HO, 'food', 'home-settings', 'food'], ['Recovery', HO, 'heart', 'home-settings', 'sauna cold breathing'], ['Gym pass', HO, 'qr', 'home-settings', 'card qr barcode member'],
  ['Import from another app', DA, 'cloud', 'data', 'hevy strong fitnotes csv', 'Bring your workouts here'], ['Export workouts (CSV)', DA, 'cloud', 'data', 'share'], ['Report', DA, 'chartF', 'data', 'pdf csv'], ['Export backup', DA, 'cloud', 'data', 'zip save'], ['Import backup', DA, 'cloud', 'data', 'zip restore'], ['Auto backup', DA, 'cloud', 'data', 'sync folder'], ['Wear OS watch', DA, 'watchF', 'data', 'clock'], ['Export to Strava', DA, 'out', 'data', 'fit'], ['Delete history only', DA, 'bin', 'data', 'remove workouts'], ['Delete all my data', DA, 'bin', 'data', 'remove reset'],
  ['About GymMane', 'About', 'info', 'about', 'version source code privacy'],
  ['Your profile', 'Settings', 'person', 'profile', 'name picture photo achievements poses'], ['Your band', 'Settings', 'watchF', 'band', 'xiaomi mi fitness steps sleep heart sync'],
  ...SET.flatMap(([g, xs]) => xs.map(([k, i, , t]) => [t, g, i, 'talk', { train: 'reminder', rest: 'break timer pause', photo: 'camera picture', course: 'plan new exercise', sleep: 'night', bad: 'errors warnings', small: 'pop-ups', snd: 'mute volume silent', vib: 'haptic' }[k] + ' notification', shortOf(t)])),
].map(([t, s, i, id, more, as, args]) => ({ t, s, i, id, as: as || t, args, all: `${t} ${s} ${more}`.toLowerCase() }));
/* [question, answer, where "Show me" leads, name on that page] */
const ASK = [
  ['What do Easy, Medium and Hard change?', 'How many sets you do and how long each one lasts. Pick one before you start.', 'focus'],
  ['How are my reps counted?', 'By sets, you do the reps you see and tap Continue. By time, the drawing sets the pace: about one rep every 4 seconds with weights and every 3 without.', 'training', 'Workouts go by'],
  ['How do I make a superset?', 'While you change a workout, tap the link between two exercises to chain them. Tap it again to turn the pair into a jump set, which rests between the two.', 'custom'],
  ['How do I mark a rest, sick or travel day?', 'In Progress, open Past workouts, then the day. Your streak and the reminder leave it alone.', 'history'],
  ['Can I use lb for just one exercise?', 'Yes: open the exercise, then its settings, “Use lb for this exercise”.', 'exercises'],
  ['Can each exercise have its own rest?', 'Yes: open the exercise, then Rest. Your usual rest is in Workouts.', 'training', 'Sets'],
  ['Can I bring my workouts from Hevy, Strong or another app?', 'Yes, in Data & backup. It also reads FitNotes, Fitbod, JEFIT, StrongLifts, Liftosaur and Lyfta.', 'data', 'Bring your workouts here'],
  ['How do I move my data to a new phone?', 'Export a backup in Data & backup and open it on the new phone with “Import backup”.', 'data', 'Export backup'],
  ['Can I change the order of Home?', 'Yes: Home, “Order of sections”. Hold and drag, or turn off the ones you don’t use.', 'home-settings', 'Order of sections'],
  ['Can I create my own exercise?', 'Yes: in Exercises, tap “New exercise”. You pick its name, muscles and equipment, and it works like any other.', 'exercises'],
  ['Why don’t I see my steps?', 'Sign in with Xiaomi in your band, or turn on Steps in “Health data”.', 'health-picker'],
  ['The app feels slow on my phone', 'Performance, then Saver. It turns off blur, the heaviest part.', 'performance'],
  ['How do I set a rep range like 8-12?', 'While you change a workout, hold the reps.', 'custom'],
  ['Why did my streak break?', 'A planned day without a workout breaks it, a rest day of your course doesn’t. Mark a day off under Past workouts, or turn on “Streak by weekly goal” so only your weekly goal counts.', 'general', 'Streak by weekly goal'],
  ['How do I log left and right separately?', 'Open the exercise, then its settings, “Each side”.', 'exercises'],
  ['Dumbbells: do I log one or both?', 'One. Turn on “Pair of dumbbells” in the exercise’s settings and the volume counts both.', 'exercises'],
  ['Can a timed set keep going past the time?', 'Yes: turn on “Keep counting” in the exercise’s settings. It beeps at your time and keeps counting until you go on.', 'exercises'],
  ['How many plates go on the bar?', 'During a workout, tap the weight to see what goes on each side. Your gym’s plates and bar are set in “My places”.', 'places'],
  ['Can I pick several exercises at once?', 'Yes: in Exercises, hold one, then tap the others. Play starts them, Save keeps them as a workout.', 'exercises'],
  ['Can the app add warm-up sets for me?', 'Yes: open the exercise, then its settings, “Start with warm-up sets”.', 'exercises'],
  ['Is sauna, cold and breath holding safe for me?', 'Drink water, get out if you feel dizzy and never do intense cold alone. Hold your breath only sitting or lying down, never in water or while driving. If you have a heart or blood pressure condition, ask your doctor first.', 'recovery'],
  ['Can I keep my gym membership card in the app?', 'Yes, as a gym pass in your profile. It shows the barcode or QR code to scan at the door.', 'passes'],
  ['Can I start my workout by tapping my phone?', 'Yes, with an NFC sticker. Stick it at the gym and tapping it opens today’s workout.', 'nfc'],
  ['How do I log food?', 'In Food, open a meal and search. Tap a food to add one portion, or hold it to change the amount.', 'food'],
  ['Where do my calories for the day come from?', 'From your weight, height, age and activity, and from your goal weight if you set one.', 'goals'],
  ['How do I add my own food or recipe?', 'Search in Food and tap “New food”. Meals you save are under “Saved meals”.', 'food'],
  ['Can I scan a barcode?', 'Yes, with the app “GymMane Scanner”. Tap the barcode next to the food search.', 'food'],
  ['How do I make the Food page cleaner?', 'In Food, tap the three dots, then “Page settings”. Turn off what you don’t track.', 'page-settings'],
  ['I forgot to end my fast', 'End it and tap “Adjust” on the message, or tap the fast to change its times.', 'fast'],
];
const plain = (t) => t.toLowerCase().normalize('NFD').replace(/[̀-ͯ’']/g, '');
/* a place of the bar, the course and the profile close this page, so the search ends first */
const away = (p, id, as, args) => { if (TABS.some((x) => x[0] === id) || id === 'course' || id === 'profile') { noLook(p, true); return go(id, args); } if (id === 'talk') { if (PAGES.alerts) return seek('alerts', as); noLook(p, true); return after(() => { const e = $$('.sa-tog', p.flow).find((n) => n.getAttribute('aria-label') === as); if (e) point(e, p); }, 40); } if (PAGES[id]) return seek(id, as, args); go(id, args); };
const lookFor = (p) => {
  if (p.find1) return; buzz('Tap'); const made = new Map(), box1 = make('<div class="flow"></div>'), f = p.find1 = search('Search or ask', (q) => show1(q)); f.classList.add('sa-find');
  const x = $('button', f); x.hidden = false; x.setAttribute('aria-label', 'Close search'); x.onclick = (e) => { e.preventDefault(); if (!f.input.value) return noLook(p); f.input.value = ''; show1(''); f.input.focus(); };
  const once = (k, mk) => { if (!made.has(k)) made.set(k, mk()); return made.get(k); };
  const hit = (o) => once(o, () => row({ i: o.i, t: o.t, v: o.s, tap: () => { f.input.blur(); away(p, o.id, o.as, o.args); } }));
  const quest = (a) => once(a, () => { const e = fold({ i: 'help', t: a[0] }, [make(`<div class="sa-ans"><p>${a[1]}</p></div>`), keys([{ t: 'Show me', i: 'out', tap: () => away(p, a[2], a[3]) }], 50)]); $('button', e).addEventListener('click', () => made.forEach((n) => { if (n !== e && n.put && $('button', n).getAttribute('aria-expanded') === 'true') n.put(false); })); return e; });
  const hits = pile([]), asks = pile([]), l1 = lab('Questions'), none = once('none', () => empty1('find', 'Nothing found'));
  const show1 = (q) => {
    x.hidden = false; q = plain(q); const words1 = q.split(/\s+/).filter((w) => w.length > 1 || q.length === 1), A = q ? FINDS.filter((o) => plain(o.all).includes(q) || (words1.length > 1 && words1.every((w) => plain(o.all).includes(w)))) : [], Q = q ? (words1.length && q.length > 1 ? ASK.filter((a) => words1.every((w) => plain(a[0] + ' ' + a[1]).includes(w))) : []) : ASK.slice(0, 12);
    const near = (o) => (plain(o.t).startsWith(q) ? 2 : plain(o.t).includes(q) ? 1 : 0); A.sort((a, b) => near(b) - near(a)); box1.replaceChildren(...(A.length ? [hits] : []), ...(Q.length ? [l1, asks] : []), ...(!A.length && !Q.length ? [none] : [])); flow2(hits, A.map(hit)); flow2(asks, Q.map(quest)); p.fade();
  };
  p.fill(); p.h1.hidden = true; p.top.insertBefore(f, p.h1); p.flow.append(box1); p.roll.scrollTop = 0; show1('');
  const s = new Spring(1, .4, .86).go(0); wake(body([s], () => { f.style.clipPath = `inset(0 0 0 ${clamp(s.x, 0, 1) * 88}% round 23px)`; }, () => { f.style.clipPath = ''; })); f.input.focus({ preventScroll: true });
};
const noLook = (p, quiet) => { const f = p.find1; if (!f) return; p.find1 = null; f.input.blur(); f.remove(); p.h1.hidden = false; p.fill(); p.roll.scrollTop = 0; if (quiet) return; buzz('Tap'); arrive([...p.flow.children].slice(0, 7), { from: 16, gap: 22 }); };
