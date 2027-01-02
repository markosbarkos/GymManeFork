/* every message of the app that says one of these things gets its living icon by itself, also those of the other parts. One can be named by hand: say({ ..., sign: 'saved' }), sign: '' keeps the still icon */
const BAD = [[/sign.?in failed|not sign(ed)? in/i, 'signin'], [/backup failed/i, 'backup'], [/not save|(phone|storage).* full/i, 'full'], [/not (be )?(read|opened)/i, 'unread'], [/no code/i, 'nocode'], [/permission/i, 'noaccess'], [/no internet/i, 'wifi']];
const NEWS1 = [[/progress photo/i, 'snap'], [/new exercise/i, 'swapped'], [/shaker is full/i, 'shaker']];
const GOOD = [[/\barchived\b/i, 'archived'], [/(removed|deleted|cleared|dropped|forgotten)\b/i, 'removed'], [/\bmoved\b/i, 'moved'], [/copied/i, 'copied'], [/free times/i, 'times'], [/fast (saved|done)/i, 'fast'], [/backup (saved|imported)/i, 'cloud'], [/in order/i, 'order'], [/\bless\b/i, 'less'], [/superset/i, 'pair'], [/unpinned/i, 'unpinned'], [/\blater\b/i, 'later'], [/shared/i, 'shared'], [/changes are in/i, 'into']];
/* did something work? Whoever says it can tell with ok: true or false. News of the course, a refusal and a door to another app did not */
const TOLD = new Set(['course', 'sleep', 'photo', 'rest', 'train', 'level', 'bad']);
const didWork = (k) => (k.ok !== undefined ? k.ok : k.f === 'Problem' || k.f === 'Tick' || k.i === 'bad' || TOLD.has(k.key) || /\bstarted\b|\b(break over|time to train|new exercise|progress photo)\b/i.test(k.t) ? false : k.act === 'Undo' || !/\b(nothing|not|no|already|full)\b/i.test(k.t));
/* a check or a bookmark says nothing about the thing: then the words name it */
const THING = [[/food|meal|plan|dish|recipe|diet|shake/i, 'food'], [/workout|train|set\b|circuit|session|superset/i, 'lift'], [/shared/i, 'share'], [/save/i, 'floppy-disk']];
const signFor = (k) => {
  const t = k.t.replace(/n[’']t\b/g, ' not'), by = (l) => (l.find(([w]) => w.test(t)) || [])[1]; if (k.f === 'Problem') return by(BAD) || 'alert';
  if (!didWork(k)) return by(NEWS1) || (k.i === 'bad' ? 'alert' : 'nod'); if (/^(done|check|bookmark)/.test(k.i)) k.i = (THING.find(([w]) => w.test(`${t} ${k.l || ''}`)) || [0, k.i])[1];
  const s = by(GOOD); return s === 'moved' && k.c === O1 ? 'over' : s || (/^plus/.test(k.i) && /\badded\b/i.test(t) ? 'added' : k.i === 'heart' ? 'beat' : 'kept');
};
/* behind the bell a problem keeps its own icon, and its line there does the same as its key in the pop-up */
const STILL = { signin: 'keyF', backup: 'cloudX', full: 'mobileF', unread: 'fileX', nocode: 'barcode-fill', noaccess: 'lock', wifi: 'wifiNo', alert: 'bad' };
const repair = (id) => { const f = K[id].do; news = news.filter((n) => n.k !== id); showDot(); if (sheet) sheet?.close(0, f); else if (f) f(); };
document.addEventListener('click', (e) => { const r = e.target.closest('.sheet .sw[data-k^="p:"] .row'), w = r && r.closest('.sw'); if (!w || w.dataset.drag || w.gone || !K[w.dataset.k].do) return; e.stopPropagation(); repair(w.dataset.k); }, true);
const Pop0 = Pop; Pop = class extends Pop0 {
  constructor(k) {
    if (!k.feat && k.sign === undefined) k.sign = signFor(k); let does = k.do;
    if (k.f === 'Problem' && K[k.key]) {
      const n = K[k.key], id = k.key; n.i = STILL[k.sign] || n.i;
      if (id.startsWith('p:')) { does = n.do; k.do = () => repair(id); }
      /* over at once, the person repairs it right there: it does not wait behind the bell */
      if (/no code|\bname\b|too long|at least one/i.test(k.t)) { news = news.filter((x) => x.k !== id); k.bell = 0; k.key = undefined; k.do = does; }
    }
    /* no key that does nothing */
    super(k); if (!does && !k.feat) $('.big:not(.alt)', this.more).remove();
  }
};
/* behind the bell stands only what is true on the day the phone shows: a line moves on to Yesterday and is gone after that, and comes back when the days go back. The photo waits there from the day it is due until one was taken */
{ let day1 = D, photoTold = null; const older = [];
  const days2 = () => { if (D === day1) return; news.forEach((n) => { n.at = n.day === 'Today' ? day1 : day1 - 1; }); const all1 = [...news, ...older.splice(0)]; day1 = D; news = all1.filter((n) => n.at === D || n.at === D - 1); older.push(...all1.filter((n) => !news.includes(n))); news.forEach((n) => { n.day = n.at === D ? 'Today' : 'Yesterday'; }); showDot(); };
  const photo2 = () => { const n = photoAge(), due = n !== null && me.every ? D - n + me.every : null; if (due === null || due > D) { news = news.filter((x) => x.k !== 'photo'); photoTold = null; } else if (due !== photoTold && on.photo) { photoTold = due; news = news.filter((x) => x.k !== 'photo'); const now = { k: 'photo', fresh: due === D, day: due === D ? 'Today' : 'Yesterday' }; due === D ? news.unshift(now) : news.push(now); } showDot(); };
  after(() => { photo2(); for (const k of ['photo', 'photos', 'every']) hear1(k, photo2); }, 0); document.addEventListener('click', () => { if (D === day1) return; days2(); photo2(); }); }
/* what opens below the edge comes into view, on every page and in every sheet */
document.addEventListener('click', (e) => { const r = e.target.closest('.fo>.row[aria-expanded],.ca-fhead>[aria-expanded]'); if (!r) return; after(() => { const d = r.parentElement, s = d.closest('.sheet .body, .deep .roll, .page'); if (!s || r.getAttribute('aria-expanded') !== 'true' || !r.isConnected) return; const a = { top: d.getBoundingClientRect().top, bottom: (d.matches('.fo') ? d : d.nextElementSibling || d).getBoundingClientRect().bottom }, v = s.getBoundingClientRect(), p = path.at(-1), f = !d.closest('.sheet') && p && p.foot && !p.foot.hidden ? p.foot.getBoundingClientRect().top : v.bottom, low = a.bottom - Math.min(v.bottom, f) + 20; if (low > 0) glider(s).to(s.scrollTop + Math.min(low, a.top - v.top - 8)); }, 440); });
