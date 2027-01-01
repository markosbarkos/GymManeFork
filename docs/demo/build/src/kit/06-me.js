/* ---- kit: the person of the demo, the same on every page. Change it through the pages, read it everywhere */
const me = { name: 'Alex', at: 'alex', age: 28, feet: '5′10″', w: 176, goalW: 170, unit: 'lb', level: 29, workouts: 115, streak: 6, days: ['Mon', 'Wed', 'Fri'], place: 'Home', bySets: true, voice: false, kcal: 2400, sleep: 468, rhr: 58, hrv: 52, steps: 6240, stress: 'Low' };
/* a weight that follows "kg or lb": lbs(135) gives "135 lb" or "61 kg" */
const lbs = (v, d = 0) => (me.unit === 'lb' ? `${+v.toFixed(d)} lb` : `${+(v / 2.2046).toFixed(1)} kg`);
/* things other parts want to hear about: hear1('unit', f) and news1('unit') */
const ears1 = {}, hear1 = (k, f) => { (ears1[k] = ears1[k] || []).push(f); }, news1 = (k, v) => (ears1[k] || []).forEach((f) => f(v));
