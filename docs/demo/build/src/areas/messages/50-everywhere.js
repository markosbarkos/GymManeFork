/* every message of the app that says one of these things gets its living icon by itself, also those of the other parts. One can be named by hand: say({ ..., sign: 'saved' }), sign: '' keeps the still icon */
const BAD = [[/sign.?in failed|not sign(ed)? in/i, 'signin'], [/backup failed/i, 'backup'], [/not save|(phone|storage).* full/i, 'full'], [/not (be )?(read|opened)/i, 'unread'], [/no code/i, 'nocode'], [/permission/i, 'noaccess'], [/no internet/i, 'wifi']];
const GOOD = [[/\barchived\b/i, 'archived'], [/(removed|deleted|cleared|dropped|forgotten)\b/i, 'removed'], [/\bmoved\b/i, 'moved'], [/copied/i, 'copied'], [/\badded\b/i, 'added'], [/free times/i, 'times'], [/shaker is full/i, 'shaker'], [/fast (saved|done)/i, 'fast'], [/backup saved/i, 'cloud'], [/in order/i, 'order'], [/\bless\b/i, 'less'], [/superset/i, 'pair'], [/unpinned/i, 'unpinned'], [/\blater\b/i, 'later'], [/shared/i, 'shared'], [/(changes|data) (is|are) in/i, 'into'], [/\b(saved|logged|updated|changed|connected|signed in|imported|exported|ready|set|on)$|^saved\b/i, 'saved']];
const signFor = (k) => {
  if (k.f === 'Finish') return 'lifted'; const t = k.t.replace(/n[’']t\b/g, ' not'), by = (l) => (l.find(([w]) => w.test(t)) || [])[1]; if (k.f === 'Problem') return by(BAD) || 'alert';
  const s = /\b(not|nothing|no)\b/i.test(t) ? undefined : by(GOOD); return s === 'moved' && k.c === O1 ? 'over' : k.c === R1 && /saved|into/.test(s) ? 'beat' : s || (k.key ? undefined : k.i === 'bad' ? 'alert' : 'nod');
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
