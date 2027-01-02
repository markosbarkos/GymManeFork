/* Pure black, background and text size change the whole app at once. dark: how much of the page lies over the photo */
const DIM = [.5, .68, .84], pageC = () => (me.look === 'Black' ? '#000000' : '#0A0A0A');
/* the background: picture, size, place. big: as it is drawn in the small tiles of Settings */
const backOf = (k, dark = DIM[me.dark], big1) => {
  const c = big1 ? (k === 'Dots' ? '#6a6a6a' : '#333333') : '#1b1b1b', s = big1 ? (k === 'Dots' ? 15 : 16) : 26, g = big1 ? 1.5 : 1, veil1 = `rgba(${rgb(pageC())},${dark})`;
  return { None: ['none', 'auto', '0 0'], Dots: [`radial-gradient(${c} ${big1 ? 1.6 : 1.2}px,transparent ${big1 ? 1.9 : 1.4}px)`, `${s}px ${s}px`, '0 0'], Grid: [`linear-gradient(${c} ${g}px,transparent ${g}px),linear-gradient(90deg,${c} ${g}px,transparent ${g}px)`, `${s}px ${s}px`, '0 0'], Photo: [`linear-gradient(${veil1},${veil1}),url("${me.photo}")`, 'auto,cover', '0 0,center'] }[k];
};
const setBack = (dark) => ['i', 's', 'p'].forEach((n, i) => phone.style.setProperty('--back-' + n, backOf(me.bg, dark)[i]));
const darkS = new Spring(DIM[me.dark], .4, 1), darkB = body([darkS], () => setBack(darkS.x)); let lookWas = '';
/* Pure black comes and goes as one even flow of the colour, both ways the same */
const blackS = new Spring(me.look === 'Black' ? 0 : 10, .5, 1), blackB = body([blackS], () => { const v = clamp(blackS.x, 0, 10).toFixed(1); phone.style.setProperty('--bg', `rgb(${v},${v},${v})`); }), blacker = (v) => { put1('look', v ? 'Black' : 'Dark'); lookWas = [me.look, me.bg, me.photo].join(); blackS.go(v ? 0 : 10); wake(blackB); };
const putLook = () => { lookWas = [me.look, me.bg, me.photo].join(); const s = phone.style; darkS.set(DIM[me.dark]); setBack(); s.setProperty('--z', [.93, 1, 1.09][me.text]); phone.dataset.text = me.text; };
/* a new background grows as a circle out of the tile that was tapped. The browser keeps a picture of the old one below it, one spring draws the edge. Tapping the old one again lets it shrink back */
let ring1 = null;
const looks = (from) => {
  const to = [me.look, me.bg, me.photo].join(); if (to === lookWas && !ring1) return putLook();
  if (ring1) { if (to === ring1.to || to === ring1.was) { ring1.s.go(to === ring1.to ? 1 : 0); return wake(ring1.b); } ring1.stop(); }
  if (!from || still.matches || !document.startViewTransition) return putLook();
  const q = from.getBoundingClientRect(), h = phone.getBoundingClientRect(), x = q.left + q.width / 2, y = q.top + q.height / 2, R = Math.hypot(Math.max(x - h.left, h.right - x), Math.max(y - h.top, h.bottom - y)) + 8, s = new Spring(0, .62, 1).go(1), t = document.startViewTransition(putLook); let a;
  const me1 = ring1 = { s, to, was: lookWas, b: body([s], () => { if (a) a.currentTime = clamp(s.x, 0, 1) * 1000; }, () => { if (s.to < .5) putLook(); me1.stop(); }), stop: () => { live.delete(me1.b); if (ring1 === me1) ring1 = null; t.skipTransition(); if (a) a.cancel(); } };
  t.ready.then(() => { a = document.documentElement.animate({ clipPath: [`circle(0px at ${x}px ${y}px)`, `circle(${R}px at ${x}px ${y}px)`] }, { duration: 1000, fill: 'both', pseudoElement: '::view-transition-new(root)' }); a.pause(); ring1 === me1 ? wake(me1.b) : a.cancel(); }, () => { if (ring1 === me1) ring1 = null; }); t.finished.catch(() => {});
};
/* while the circle grows the browser gives every touch to the page as a whole: find the button ourselves, so that no tap is lost */
document.addEventListener('click', (e) => { if (!ring1 || e.target !== document.documentElement) return; const b = [$('#pops'), sheet ? sheet.el : path.length ? path.at(-1).el : app, $('.try')].flatMap((h) => (h ? $$('button', h) : [])).find((n) => { const r = n.getBoundingClientRect(); return n.offsetParent && e.clientX > r.left && e.clientX < r.right && e.clientY > r.top && e.clientY < r.bottom; }); if (b) b.click(); });
/* how dark the photo is flows */
const darker = (i) => { me.dark = i; news1('dark', i); darkS.go(DIM[i]); wake(darkB); };
/* fewer movements: the base asks "still" before it moves anything */
const calmOfPhone = still.matches; Object.defineProperty(still, 'matches', { configurable: true, get: () => calmOfPhone || me.perf.calm });
blackB.draw(); putLook();
