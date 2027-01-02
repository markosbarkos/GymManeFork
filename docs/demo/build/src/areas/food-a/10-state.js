/* ---- food: what is eaten, the goals, and the numbers made from them. me.food is open to the other parts:
   log(items, {meal, d, t, l, each: every entry keeps its own meal, land}) adds: the picture flies into the meal (15-fly.js), Undo in History · items: [foodId, raw grams] or whole entries · drink(ml) a glass of water · paint() after a change of any value here
   day(d) the entries of a day (d counts like D of the base, 0 = the real today) · sum(entries) · left(d) · dishSum(dish) · dish: {id, n, items, steps, min, why, own} */
const VIT = [['A', 900, 'µg', 'carrot'], ['C', 90, 'mg', 'orange'], ['D', 15, 'µg', 'salmon'], ['E', 15, 'mg', 'almonds'], ['K', 120, 'µg', 'broccoli'], ['B1', 1.2, 'mg', 'oats'], ['B2', 1.3, 'mg', 'egg'], ['B3', 16, 'mg', 'chicken-breast'], ['B6', 1.3, 'mg', 'potato'], ['Folate', 400, 'µg', 'lentils'], ['B12', 2.4, 'µg', 'beef-steak'], ['Calcium', 1000, 'mg', '2-milk'], ['Iron', 8, 'mg', 'spinach'], ['Magnesium', 400, 'mg', 'cashew'], ['Phosphorus', 700, 'mg', 'cheddar-cheese'], ['Potassium', 3400, 'mg', 'banana'], ['Zinc', 11, 'mg', 'ground-beef'], ['Selenium', 55, 'µg', 'canned-tuna-water']].map(([n, need, u, img], i) => ({ n: i < 11 && n !== 'Folate' ? 'Vitamin ' + n : n, need, u, img: 'f-' + img, i, mineral: i > 10 }));
const AMINO = [['His', 15, 'histidine'], ['Ile', 30, 'isoleucine'], ['Leu', 59, 'leucine'], ['Lys', 45, 'lysine'], ['Met', 22, 'methionine'], ['Phe', 38, 'phenylalanine'], ['Thr', 23, 'threonine'], ['Trp', 6, 'tryptophan'], ['Val', 39, 'valine']];
const CATS = [['fruit', 'Fruit', 'apple'], ['veg', 'Veggies', 'broccoli'], ['meat', 'Meat', 'beef-steak'], ['fish', 'Fish', 'salmon'], ['egg', 'Eggs', 'egg'], ['dairy', 'Dairy', '2-milk'], ['grain', 'Grains', 'rice'], ['bakery', 'Bakery', 'croissant'], ['legume', 'Legumes', 'chickpeas'], ['nut', 'Nuts', 'almonds'], ['oil', 'Oils', 'olive-oil'], ['pantry', 'Pantry', 'honey'], ['drink', 'Drinks', 'orange-juice'], ['sauce', 'Sauces', 'ketchup'], ['spice', 'Spices', 'cinnamon']].map(([k, t, f]) => ({ k, t, img: 'f-' + f }));
const KEYS = ['k', 'p', 'c', 'f', 'fi', 'su', 'na', 'sa', 'mu', 'po', 'an', 'tr', 'ch', 'ir', 'ka'];
const esc = (s) => String(s).replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]), low = (n) => n[0] + n.slice(1).toLowerCase(), nf = (v) => big(Math.round(v)), d1 = (v) => +(+v).toFixed(v < 10 ? 1 : 0);

/* foods: the table of the app, then the person's own */
const ALLF = new Map(FOODS.map((f) => { const [kind, g, cn, ml, cy, [fi, su, na, sa, mu, po, an], aa, vt, aka] = NUT[f.id]; return [f.id, { ...f, n: low(f.n), kind, g, cn: cn && cn.split('|'), ml, cy, fi, su, na, sa, mu, po, an, tr: 0, ch: 0, ir: vt[12], ka: vt[15], aa, vt, aka }]; }));
const food1 = (id) => ALLF.get(id) || [...ALLF.values()].find((f) => f.n.toLowerCase() === String(id).toLowerCase());
const own1 = (o) => { const f = { kind: 'serving', g: 100, cn: ['serving', 'servings'], ml: 0, cy: 0, fi: 0, su: 0, na: 0, sa: 0, mu: 0, po: 0, an: 0, tr: 0, ch: 0, ir: 0, ka: 0, aa: 0, vt: 0, aka: '', own: true, ...o }; ALLF.set(f.id, f); return f; };
own1({ id: 'own-granola', n: 'Homemade granola', k: 452, p: 11, c: 54, f: 21, fi: 8, su: 16, na: 12, cat: 'grain', g: 45, img: 'f-granola' });
own1({ id: 'own-burrito', n: 'Bean burrito', k: 176, p: 7.4, c: 24, f: 5.2, fi: 4, su: 1.6, na: 380, cat: 'mine-1', g: 280, img: 'f-tortilla' });
own1({ id: 'own-pizza', n: 'Frozen pizza', k: 243, p: 10.4, c: 29, f: 9, fi: 2, su: 3, na: 540, cat: 'mine-1', g: 340, img: 'f-pizza-dough' });
own1({ id: 'own-muffin', n: 'Oat muffin', k: 310, p: 7, c: 44, f: 12, fi: 3, su: 18, na: 210, cat: 'bakery', g: 70, img: 'f-muffin', arch: true });

/* everyday food, kind "out": what one gets outside or makes without a recipe, one usual portion of it. [the portion, its kind and other words for the search].
   The numbers are the sum of its foods. They were laid next to USDA values for the same food (burrito, kebab, lasagna ...) and must be checked once more before they go into the real app */
const OUT = {
  burger: ['', 'burger'], pizza: ['', 'pizza'], 'chicken-wrap': ['', 'wrap mexican'],
  burrito: ['1 wrap', 'burrito wrap mexican'], 'beef-tacos': ['3 tacos', 'tacos mexican'], quesadilla: ['1 piece', 'quesadilla mexican'], 'burrito-bowl': ['1 bowl', 'burrito bowl mexican'], kebab: ['1 kebab', 'kebab doner gyro shawarma'], 'falafel-wrap': ['1 wrap', 'falafel kebab wrap'],
  hamburger: ['1 burger', 'burger'], 'double-burger': ['1 burger', 'burger'], 'hot-dog-bun': ['1 piece', 'hot dog hotdog'], fries: ['1 portion', 'fries chips'], 'fried-chicken': ['1 plate', 'nuggets kfc'], 'salami-pizza': ['1 pizza', 'pizza pepperoni'],
  lasagna: ['1 piece', 'lasagna pasta'], 'mac-cheese': ['1 bowl', 'macaroni pasta'], carbonara: ['1 plate', 'spaghetti pasta'], 'salmon-sushi': ['8 pieces', 'sushi nigiri roll'], 'poke-bowl': ['1 bowl', 'poke sushi bowl'], 'fried-rice': ['1 plate', 'asian chinese wok'], 'chicken-noodles': ['1 plate', 'noodles asian chinese wok'], ramen: ['1 bowl', 'ramen noodles soup'],
  'chicken-curry': ['1 plate', 'curry indian'], 'chicken-soup': ['1 bowl', 'soup'], 'tomato-soup': ['1 bowl', 'soup'], 'caesar-salad': ['1 plate', 'salad'], 'greek-salad': ['1 plate', 'salad'],
};
/* dishes: what is ready, then the person's own. "200c": weighed when cooked */
const DISH = new Map(DISHES.map((d) => [d.id, { ...d, por: (OUT[d.id] || [])[0], aka: (OUT[d.id] || [])[1], n: d.id === 'mixed-salad' ? 'Mixed salad with tuna' : d.n.replace(/ shake$/i, ''), cook: new Set(d.items.filter((x) => /c$/.test(x[1]) && ALLF.get(x[0]) && ALLF.get(x[0]).cy).map((x) => x[0])), items: d.items.map(([id, g]) => { const f = ALLF.get(id), c = /c$/.test(g); return [id, parseFloat(g) / (c && f && f.cy ? f.cy : 1)]; }).filter(([id]) => ALLF.has(id)) }]));
DISH.set('own-1', { id: 'own-1', n: 'Usual breakfast', own: true, kind: 'breakfast', items: [['egg', 100], ['bread', 80], ['avocado', 70], ['orange-juice', 200]], steps: [] });
DISH.set('own-2', { id: 'own-2', n: 'Mom’s lentils', own: true, kind: 'main', min: 35, items: [['lentils', 80], ['potato', 150], ['carrot', 80], ['chorizo', 30], ['olive-oil', 10]], steps: ['Fry the chorizo. Two minutes in the oil, until it browns.', 'Add the rest. Cover it with water, one finger above.', 'Simmer. 30 minutes, until the lentils are soft.'] });
DISH.set('own-3', { id: 'own-3', n: 'Rice and eggs', own: true, arch: true, kind: 'main', items: [['rice', 80], ['egg', 100]], steps: [] });
const KIND = [['breakfast', 'Breakfast'], ['main', 'Lunch and dinner'], ['snack', 'Snacks'], ['shake', 'Shakes and drinks'], ['out', 'Everyday food']];

/* numbers of an amount, of an entry, of a list */
const ofFood = (f, g, x) => { const q = g / 100, o = {}; for (const k of KEYS) o[k] = (x && x[k] != null ? x[k] : f[k] || 0) * q; o.g = g; o.vt = f.vt ? f.vt.map((v) => v * q) : null; o.aa = f.aa ? f.aa.map((v) => v * q) : null; return o; };
const QUICK = { n: 'Quick add', quick: true, kind: 'serving', g: 100, cn: ['serving', 'servings'], cat: '' };
const foodOfE = (e) => (e.f && ALLF.get(e.f)) || { ...QUICK, n: e.n || 'Quick add' };
const ofE = (e) => ofFood(foodOfE(e), e.g, e.x);
const addUp = (list) => { const t = { vt: VIT.map(() => 0), aa: AMINO.map(() => 0), known: 0, aap: 0, n: list.length, about: list.some((e) => e.about) }; for (const k of KEYS) t[k] = 0; list.forEach((e) => { const o = ofE(e); for (const k of KEYS) t[k] += o[k]; if (o.vt) { t.known++; o.vt.forEach((v, i) => { t.vt[i] += v; }); } if (o.aa) { t.aap += o.p; o.aa.forEach((v, i) => { t.aa[i] += v; }); } }); return t; };
const dishSum = (d) => addUp(d.items.map(([f, g, x]) => ({ f, g, x })));

/* amounts in words: 1½ bananas, 5.3 oz, 8 fl oz, 150 g */
const half = (v) => { const n = Math.floor(v + .001), r = v - n; return r > .2 && r < .8 ? (n || '') + '½' : String(Math.round(v)); };
const counted = (f) => f.g && !f.cy && (f.cn || /^t/.test(f.kind)) && !F.exact.has(f.id);
const unitOf = (f) => (counted(f) ? (f.cn ? f.cn : [f.kind, f.kind]) : f.ml ? (me.unit === 'lb' ? ['fl oz', 'fl oz'] : ['ml', 'ml']) : me.unit === 'lb' && !F.exact.has(f.id) ? ['oz', 'oz'] : ['g', 'g']);
const perUnit = (f) => (counted(f) ? f.g : unitOf(f)[0] === 'fl oz' ? 29.57 : unitOf(f)[0] === 'oz' ? 28.35 : 1);
const weight = (g, ml) => (me.unit === 'lb' && g > 0 && g < 2.5 ? `${Math.max(1, Math.round(g))} ${ml ? 'ml' : 'g'}` : me.unit === 'lb' ? `${+(g / (ml ? 29.57 : 28.35)).toFixed(1)} ${ml ? 'fl oz' : 'oz'}` : `${Math.round(g)} ${ml ? 'ml' : 'g'}`);
const amt = (f, g, ck) => { if (f.quick && g === 100) return ''; if (counted(f)) { const n = g / f.g, h = Math.round(n * 2) / 2; if (h && Math.abs(n - h) < .09) return `${half(h)} ${(f.cn || [f.kind, f.kind])[h > 1 ? 1 : 0]}`; } if (F.exact.has(f.id)) return `${Math.round(g * (ck ? f.cy : 1))} ${f.ml ? 'ml' : 'g'}${ck ? ' cooked' : ''}`; return weight(g * (ck ? f.cy : 1), f.ml) + (ck ? ' cooked' : ''); };
const portionOf = (f) => F.last[f.id] || (f.cy ? 100 : f.g || (f.cat === 'grain' || f.cat === 'nut' ? 30 : 100)), easy = (f) => !f.cy && (f.g || f.own);
const per100 = (f) => (me.unit === 'lb' ? 'per 3.5 oz' : 'per 100 g') + (f && f.cy ? ' raw' : '');
/* one portion in a word, for the small place behind a number: egg, slice, 4.4 oz */
const tagOf = (f) => { const g = portionOf(f), w = f.g && f.g === g && counted(f) ? (f.cn ? f.cn[0] : f.kind) : ''; return w && w.length < 8 && !/^(unit|piece)$/.test(w) ? w : weight(g, f.ml); };
/* energy follows the switch kcal or kJ */
const en = (v) => nf(v * (F.kj ? 4.184 : 1)), eu = () => (F.kj ? 'kJ' : 'kcal'), kcals = (v, about) => `${about ? '≈ ' : ''}${en(v)} ${eu()}`;

let uid = 1; const mk = (f, g, o = {}) => ({ u: uid++, f, g, meal: 'breakfast', ...o });
const ON = { k: true, p: true, c: true, f: true, animal: true, quality: true, fats: true, fibre: true, salt: true, water: true, shake: true, fits: true, kitchen: true, vitamins: true, fast: false, weight: true, week: true, prep: true, plans: true, moving: true, connect: false };
const F = me.food = {
  days: new Map(), at: 0, kj: false, show: ON, exact: new Set(), star: new Set(['oats', 'banana', 'greek-yogurt', 'chicken-breast', 'peanut-butter']), last: {}, glass: 237, own: [{ k: 'mine-1', t: 'Ready meals' }],
  meals: [{ k: 'breakfast', t: 'Breakfast', from: 0 }, { k: 'lunch', t: 'Lunch', from: 11 }, { k: 'dinner', t: 'Dinner', from: 17 }, { k: 'snacks', t: 'Snacks', from: 15 }],
  goal: { p: 144, c: 312, f: 64, water: 2750, fi: 34, su: 50, na: 2300 }, rest: null, burn: false, auto: true, hand: false, water: new Map(), shake: { id: 'berry-shake', n: 'Berry skyr', c: '#C9698F' }, fast: null,
  plans: [{ id: 1, n: 'Plan 1', days: ['Mon', 'Wed', 'Fri'], meals: { breakfast: [['rolled-oats', 50], ['2-milk', 200], ['banana', 120]], lunch: [['chicken-breast', 150], ['rice', 80], ['broccoli', 100]], dinner: [['salmon', 150], ['potato', 250], ['spinach', 80]], snacks: [['greek-yogurt', 150], ['almonds', 25]] } }],
  cupPic: '<img src="img/vessel-shake.webp" alt="" style="height:64px">', sum: addUp, dishSum, DISH, ALLF, VIT, KEYS,
};
/* the days before today: real dishes, weighed so that they give the numbers the base already shows */
const SEED = [['oatmeal', 'chicken-rice-broccoli', 'salmon-potatoes', ['greek-yogurt', 125], ['apple', 180]], ['egg-bagel', 'bolognese', 'chicken-salad', ['almonds', 30], ['banana', 120]], ['yogurt-granola', 'turkey-bowl', 'tray-chicken', ['cottage-cheese', 120], ['orange', 180]], ['scrambled-eggs', 'lentil-stew', 'beef-stir-fry', ['rice-cakes', 20], ['peanut-butter', 30]], ['overnight-oats', 'chicken-wrap', 'shrimp-spaghetti', ['skyr', 150], ['dark-chocolate', 25]]];
const seedDay = (d) => {
  if (d < -6 && (d * 7 + 300) % 11 === 0) return []; const s = SEED[((d % 5) + 5) % 5], goal = (meals.get(d) || {}).v || 1950 + ((d * 7919) % 760 + 760) % 760, out = []; ['breakfast', 'lunch', 'dinner'].forEach((m, i) => { const q = DISH.get(s[i]); if (q) q.items.forEach(([f, g]) => out.push(mk(f, g, { meal: m, dish: q.id, ck: q.cook.has(f) }))); }); s.slice(3).forEach(([f, g]) => out.push(mk(f, g, { meal: 'snacks' })));
  const fix = out.filter((e) => !ALLF.get(e.f).cn), a = addUp(out.filter((e) => ALLF.get(e.f).cn)).k, b = addUp(fix).k; fix.forEach((e) => { e.g *= (goal - a) / b; }); return out;
};
const day = F.day = (d) => { if (!F.days.has(d)) F.days.set(d, d < 0 ? seedDay(d) : []); return F.days.get(d); };
const dayOf = (d, m) => day(d).filter((e) => e.meal === m);
F.days.set(0, [...DISH.get('oatmeal').items.map(([f, g]) => mk(f, g, { meal: 'breakfast', dish: 'oatmeal' })), ...[['chicken-breast', 150, 1], ['rice', 41.8, 1], ['broccoli', 100]].map(([f, g, ck]) => mk(f, g, { meal: 'lunch', dish: 'chicken-rice-broccoli', ck: !!ck }))]);
{ const q = F.days.get(0), e = q.find((x) => x.f === 'rice'); e.g += (820 - addUp(q).k) / 3.65; }
for (let d = -6; d > -14; d--) if (!meals.has(d)) { const k = Math.round(addUp(day(d)).k); if (k) meals.set(d, { v: k, g: me.kcal }); }
const wall = (m) => { const h = Math.floor(m / 60) % 24; return `${h % 12 || 12}:${String(m % 60).padStart(2, '0')} ${h < 12 ? 'AM' : 'PM'}`; }, minute = () => { const t = new Date(); return t.getHours() * 60 + t.getMinutes(); };
F.water.set(0, [[237, 490], [237, 645], [237, 810]].map(([ml, t]) => ({ ml, t })));
const waterOf = (d) => { if (!F.water.has(d)) F.water.set(d, d < 0 ? Array.from({ length: 7 + ((d * 13) % 5 + 5) % 5 }, (_, i) => ({ ml: 237, t: 480 + i * 80 })) : []); return F.water.get(d); };
/* drinks of the log count too, when the person wants that (own foods only) */
const wetOf = (d) => waterOf(d).reduce((a, x) => a + x.ml, 0) + day(d).reduce((a, e) => a + (ALLF.get(e.f) && ALLF.get(e.f).wet ? ALLF.get(e.f).wet * e.g / ALLF.get(e.f).g : 0), 0);

const wd3 = (d) => dateOf(d).toLocaleDateString('en-US', { weekday: 'short' }), trains = (d) => me.days.includes(wd3(d)), /* the active calories of Health, the same number everywhere */ burned = (d) => (d > D || !me.health ? 0 : me.health.get('cal', d, 1) || 0);
/* a day that is over keeps the goals it had */
const had = new Map(), OLD = { k: me.kcal, ...F.goal }, goalOf = (d, k) => { if (d < D) return (had.get(d) || OLD)[k]; const r = F.rest && !trains(d) ? F.rest : null; return k === 'k' ? (r ? r.k : me.kcal) + (F.burn ? burned(d) : 0) : r && r[k] != null ? r[k] : F.goal[k]; };
const leftOf = F.left = (d, k = 'k') => goalOf(d, k) - addUp(day(d))[k];
const dayWord = (d) => (d === D ? 'Today' : d === D - 1 ? 'Yesterday' : d === D + 1 ? 'Tomorrow' : dateOf(d).toLocaleDateString('en-US', { weekday: 'long', month: 'short', day: 'numeric' }));
const dayS = (d) => dayWord(d).replace(/^(\w{3})\w*, /, '$1, ');
const mealT = (k) => (F.meals.find((m) => m.k === k) || F.meals[0]).t; let lastMeal = null;
/* the meal one means now: the one touched a moment ago, or the one of the time of day */
const openMeal = F.openMeal = () => { if (lastMeal && Date.now() - lastMeal.at < 54e5 && F.meals.some((m) => m.k === lastMeal.k)) return lastMeal.k; const h = new Date().getHours(); return F.meals.filter((m) => m.from != null && m.from <= h).sort((a, b) => b.from - a.from)[0]?.k || F.meals[0].k; };
const planOf = (d) => F.show.plans && F.plans.find((p) => p.days.includes(wd3(d)) && Object.values(p.meals).some((x) => x.length) && !p.arch);

/* the meals of a ready plan are dishes: F.pd holds their name, minutes and steps, plan.dish says which meal is which one. A meal without one is a simple list */
F.pd = new Map(); const dishBy = (id) => DISH.get(id) || F.pd.get(id), planDish = F.planDish = (p, k) => (p.dish && (p.meals[k] || []).length && dishBy(p.dish[k])) || null;
const planEs = F.planEs = (p, ms) => ms.flatMap((m) => { const q = planDish(p, m); return (p.meals[m] || []).map(([f, g]) => mk(f, g, { meal: m, ...(q && { dish: q.id, dn: q.n, dp: 1 }) })); });
/* a meal went as planned when every food of the plan is in it */
const asPlan = (p, m, d) => { const es = dayOf(d, m); return p.meals[m].every(([f]) => es.some((e) => e.f === f)); };

/* every change goes through here: it shows at once, and answers with Undo */
const PAINT = []; let mine = false;
const paint = F.paint = (soft) => { const t = addUp(day(D)).k; if (Math.abs(kc.to - t) > .5) { kc.go(t); wake(kcB); } mine = true; meals.set(D, { v: Math.round(t), g: goalOf(D, 'k') }); mine = false; had.set(D, Object.fromEntries(['k', 'p', 'c', 'f'].map((k) => [k, goalOf(D, k)]))); paintLines(); PAINT.forEach((f) => f(soft)); news1('food'); };
const put1 = (d, es) => { const q = day(d); es.forEach((e) => q.splice(e.at ?? q.length, 0, e)); paint(); }, take1 = (d, es) => { const q = day(d); [...es].reverse().forEach((e) => { const i = q.indexOf(e); if (i >= 0) { e.at = i; q.splice(i, 1); } }); paint(); };
const act = (i, t, l, run, undo) => { run(); tell(i, O1, t, l, undo, run); };
/* an item of a dish is [food, raw grams, own values, weighed cooked] */
const ckOf = (x, cook) => !!(x[3] ?? (cook && cook.has(x[0]))), items4 = (q) => q.items.map((x) => [x[0], x[1], x[2], ckOf(x, q.cook)]);
const cooked = (id, f) => !!(DISH.get(id) && DISH.get(id).cook && DISH.get(id).cook.has(f)), entries = (items, o) => items.map((x) => (Array.isArray(x) ? mk(x[0], x[1], { meal: o.meal, dish: o.dish, ...(o.dish && { dn: (DISH.get(o.dish) || {}).n, dp: o.n || 1 }), ck: x[3] ?? (o.ck || cooked(o.dish, x[0])), x: x[2] }) : { ...x, u: uid++, meal: o.meal ?? x.meal, at: undefined }));
const logFood = F.log = (items, o = {}) => { const d = o.d ?? F.at, meal = o.meal || openMeal(), es = entries(items, o.each ? { ...o, meal: undefined } : { ...o, meal }); return send(es, d, o); };
const logDish = (q, o = {}) => logFood(q.items.map(([f, g, x, ck]) => [f, g * (o.n || 1), x, ck]), { ...o, dish: q.id, l: esc(q.n) });
F.drink = (ml = F.glass, d = F.at) => { waterOf(d).push({ ml, t: minute() }); paint(); };
/* the keys beside the phone write the calories of the day by themselves: the food follows */
meals.set = (d, x) => { if (!mine && d === D) { const q = day(D), more = x.v - addUp(q).k; if (Math.abs(more) > 1) { mine = true; if (more < 0) q.length = 0; q.push(mk(null, 100, { meal: openMeal(), n: 'Quick add', x: { k: x.v - addUp(q).k } })); mine = false; after(() => paint(), 0); } return Map.prototype.set.call(meals, d, { v: x.v, g: goalOf(d, 'k') }); } return Map.prototype.set.call(meals, d, x); };
/* the same food logged several times stands as one: [[entry, entry], [entry]] */
const joinE = (es) => { const m = new Map(); es.forEach((e) => { const k = e.f ? JSON.stringify([e.f, !!e.ck, !!e.about, e.x, e.n]) : e.u; m.has(k) ? m.get(k).push(e) : m.set(k, [e]); }); return [...m.values()]; }, gramsOf = (es) => es.reduce((a, e) => a + e.g, 0);
/* what was logged as a dish stays one line with the name of the dish: { n, es, p: how many portions }. The rest stands food by food: { es } */
const dishName = (e) => e.dn || (DISH.get(e.dish) || {}).n, linesE = (es) => { const m = new Map(), out = []; es.forEach((e) => { const n = dishName(e); if (!n) return; if (!m.has(n)) m.set(n, { n, es: [] }); m.get(n).es.push(e); }); const one = joinE(es.filter((e) => !dishName(e))); es.forEach((e) => { const n = dishName(e), l = n ? m.get(n) : one.find((xs) => xs[0] === e); if (!l || out.includes(l) || out.some((q) => q.es === l)) return; out.push(n ? l : { es: l }); }); m.forEach((l) => { l.p = Math.max(...joinE(l.es).map((xs) => xs.reduce((a, e) => a + (e.dp || 1), 0))); }); return out; };
const many = (f, g) => { const n = g / f.g; return counted(f) && f.cn && n > 1.2 && Math.abs(n - Math.round(n * 2) / 2) < .09 && f.n.toLowerCase().includes(f.cn[0]) ? amt(f, g) : f.n; };
/* plain words for a dish: what it is good for */
const whyD = (d) => d.why || (() => { const s = dishSum(d), t = d.items.map(([f, g]) => [ALLF.get(f), g]).sort((a, b) => b[0].p * b[1] - a[0].p * a[1])[0]; return `${s.p > 14 && t ? `Protein from the ${t[0].n.toLowerCase()} builds and repairs muscle.` : 'Energy for your day.'}${s.fi > 6 ? ' Its fibre keeps you full longer.' : ''}`; })();
