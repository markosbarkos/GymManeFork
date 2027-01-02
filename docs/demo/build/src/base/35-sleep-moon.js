/* a poor or an okay night: no pop-up. The dot of the bell is pulled out on a rubber band and opens into a moon, the moon quivers on the stretched band, then the band lets go: it snaps back and is the dot again.
   o is the way along the band (0 the dot, 1 stretched). Place, size and the shadow of the moon hang on it alone, so nothing waits for anything */
class Moon {
  constructor(n, was) {
    const own = news.find((x) => x.k === 'sleep'); if (own) news = [own, ...news.filter((x) => x !== own)]; this.to = rgb(n.c); this.n = n; this.old = was ? was.ink : dotS.x > .5 ? rgb(dotColor) : null; owner = this; dotS.set(0); bellBody.draw(); sky.style.opacity = 1;
    this.clock = clockOf(3.1); this.s = new Spring(this.old ? 1 : 0, .26, .7); this.o = new Spring(0, .62, .5); this.w = new Spring(0, .3, .12); this.j = new Spring(0, .3, .26); this.r = new Spring(0, .3, .3); this.c = new Spring(0, .34, 1); if (was) { for (const k of ['s', 'o', 'w', 'j', 'r']) this[k] = was[k]; this.o.feel(.62, .5).go(1); }
    this.b = body([this.clock, this.s, this.o, this.w, this.j, this.r, this.c], () => this.draw(), () => this.kill()); this.s.go(1); wake(this.b);
  }
  draw() {
    if (this.gone) return; if (sheet && this.o.x <= 0 || bell.closest('.page').hidden || !$('#lock').hidden) { this.kill(); return; } if (sheet && !this.quick) { this.quick = this.open = this.shake = this.shut = true; this.o.feel(.3, .6).go(0); }
    const T = this.clock.x, at = (t, k, f) => { if (T >= t && !this[k]) { this[k] = true; f(); } };
    at(.1, 'open', () => { this.o.go(1, this.o.x > .3 ? undefined : 2.4); this.c.go(1); push.v += 26; pushTo = [.7, -.7]; wake(bellBody); }); at(.78, 'shake', () => { this.w.v = 4.2; swing.v += 80; wake(bellBody); }); at(1.85, 'shut', () => { this.o.feel(.56, .42).go(0); });
    const a = phone.getBoundingClientRect(), d = bell.getBoundingClientRect(), half = dotEl.offsetWidth / 2, X = d.left - a.left + dotEl.offsetLeft + half, Y = d.top - a.top + dotEl.offsetTop + half, o = this.o.x, out = Math.max(0, o), s = Math.max(0, this.s.x);
    if (this.shut && o <= 0 && !this.ripe) { this.ripe = true; this.j.x = clamp(-this.o.v * .014, 0, .16); this.j.v = this.o.v * .12; this.r.v = this.o.v * .45; push.v += this.o.v * 3; wake(bellBody); }
    const v = this.ripe ? 1 : 1 - clamp(o, 0, 1), R = 15 / 2 * LOOKS.moon * (1 + Math.max(0, o - 1) * .8), ball = R * BAND.moon.ball, k = clamp(this.c.x, 0, 1); if (s < .05) { pen.clearRect(0, 0, 2000, 400); return; }
    melt(pen, { icon: 'moon', x: X + o * 2.4, y: Y - o * 2.4, w: 24, h: 24, u: 1, v, R: R * s, end: Math.max(2, (ball + (4 - ball) * v) * (1 + this.r.x) * s), turn: (this.w.x - .5 * (1 - out)) * (v < 1 ? 1 : 0), long: clamp(Math.abs(this.o.v) * .014, 0, .16) * (this.ripe ? 0 : 1) + this.j.x, way: -Math.PI / 4, ring: 1, dot: null, to: this.ink = this.old ? this.old.map((c, i) => c + (this.to[i] - c) * k) : this.to });
  }
  kill() { if (this.gone) return; this.gone = true; if (owner === this) { owner = null; pen.clearRect(0, 0, 2000, 400); arrived('sleep'); paintDot(this.n.c); dotS.set(news.some((n) => n.fresh && !n.air) ? 1 : 0); bellBody.draw(); showDot(); } live.delete(this.b); }
}
/* as the app opens and the night has come in. A good night says nothing here */
let nightTold = '';
const nightly = (i) => {
  if (i !== undefined) { nights.set(D, { v: NIGHT[i].m, g: sleepGoal }); sleptText(NIGHT[i].m); paintLines(); }
  const n = nightNow(); nightTold = n ? n.key : ''; if (n) K.sleep = n; news = news.filter((x) => x.k !== 'sleep'); if (!n || n.t === 'Good sleep' || !on.sleep) { if (n && !on.sleep) $('#felt').textContent = 'Switched off in Settings'; showDot(); return; }
  news.unshift({ k: 'sleep', fresh: true, day: 'Today', air: true }); const plain = () => { arrived('sleep'); showDot(true); }; if (still.matches || sheet || bell.closest('.page').hidden) { plain(); return; }
  const go = (n0) => { if (sheet || K.sleep !== n || bell.closest('.page').hidden) { plain(); return; } if (owner && !(owner instanceof Moon) || pops.some((p) => !p.gone)) { if (n0 < 40) setTimeout(() => go(n0 + 1), 250); return; } const was = owner && owner.ink ? owner : null; if (owner) owner.kill(); new Moon(n, was); }; go(0);
};
/* another night came in, or this one was corrected */
setTimeout(() => { nightly(); hear1('health', () => { const n = nightNow(); if ((n ? n.key : '') !== nightTold) nightly(); }); }, 1900);
const say = (k, extra) => {
  /* something that did not work stays behind the bell until it was seen. With bell: 0 it is only said once */
  if (typeof k === 'object' && k.f === 'Problem' && k.bell !== 0) { const id = 'p:' + k.t; K[id] = { ...k, bell: 1, sw: 'bad' }; k = id; }
  if (k === 'sleep') { nightly(); return; }
  const n = { ...(typeof k === 'string' ? K[k] : k), ...extra };
  if (n.sw && !on[n.sw]) { $('#felt').textContent = 'Switched off in Settings'; return; }
  if (k === 'level') { climb(n); return; }
  const was = typeof k === 'string' && news.find((x) => x.fresh && !x.air);
  if (typeof k === 'string' && n.bell) { news = news.filter((x) => x.k !== k); news.unshift({ k, fresh: true, day: 'Today', air: !(sheet && sheet.busy || was && was.k === k && !owner) }); n.key = k; n.do = () => openNews(k); }
  if (sheet && sheet.busy) { if (n.bell) { sheet.missed = true; $('#felt').textContent = 'Quiet: it waits behind the bell'; } return; }
  const old = pops.filter((p) => !p.gone);
  const top = new Pop(n); pops.push(top); old.forEach((p) => p.back(top.fit)); sound(n.feat ? 'achievement' : n.f === 'Problem' ? 'problem' : 'popup');
};

