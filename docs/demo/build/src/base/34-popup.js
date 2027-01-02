/* so long after a tap on Undo the message leaves: the icon is back and the check is drawn */
const UNDONE = 510;
class Pop {
  constructor(k) {
    this.k = k; const W = this.W = phone.clientWidth - 44;
    this.el = make(`<div class="pop" role="status"><i></i><div>${dot(k, 24)}<div class="tx"><b>${k.t}</b>${k.l ? `<span>${k.l}</span>` : ''}</div>${k.also ? `<button class="sm pop2">${k.also.t}</button>` : ''}${k.act ? `<button class="sm">${k.act}</button>` : ''}<div class="btns join"><button class="big">${k.act || 'Open'}</button>${k.also ? `<button class="big alt pop2">${k.also.t}</button>` : ''}<button class="big alt">Close</button></div></div></div>`);
    this.glass = $(':scope>div', this.el); this.shade = $(':scope>i', this.el); this.el.style.width = W + 60 + 'px';
    $('#pops').append(this.el);
    this.y = new Spring(-112, .46, .5); this.j = new Spring(0, .6, .26); this.x = new Spring(0, .42, .6); this.w = new Spring(100, .46, .68); this.h = new Spring(48, .44, .66);
    this.o = new Spring(0, .22, 1); this.p = new Spring(1, .34, .6); this.a = new Spring(1, .3, 1); this.ds = new Spring(.35, .44, .42); this.q = new Spring(0, .62, .735); this.lead = new Spring(0, .26, 1); this.k2 = new Spring(1, .3, .9); this.ink = new Spring(0, .62, 1); this.veil = new Spring(1, .09, 1); this.sink = new Spring(1, .3, 1); this.end = new Spring(1, .3, 1); this.fade = new Spring(1, .3, 1); this.m = new Spring(0, .2, 1); this.wob = new Spring(0, .4, .24);
    this.b = body([this.y, this.x, this.w, this.h, this.o, this.p, this.a, this.ds, this.j, this.lead, this.q, this.k2, this.ink, this.sink, this.veil, this.fade, this.end, this.m, this.wob], () => this.draw());
    this.dot = $('.dot', this.el); this.tx = $('.tx', this.el); this.sm = $('.sm:not(.pop2)', this.el); this.sm2 = $('.sm.pop2', this.el); this.more = $('.btns', this.el); this.alone = new Spring(0, .26, 1); this.b.s.push(this.alone);
    /* a second key stands left of Undo. Where the title would not fit beside both, it waits until the message is pulled open */
    if (this.sm2) { const b = this.sm2, w = b.offsetWidth + 5; if ($('.tx b', this.el).offsetWidth > W - 98 - this.sm.offsetWidth - w) { b.hidden = true; this.sm2 = null; } else { b.style.right = 17 + this.sm.offsetWidth + 'px'; this.two = w; } }
    const room = W - 70 - (this.sm ? this.sm.offsetWidth + 28 + (this.two || 0) : 28); $$('.tx b,.tx span', this.el).forEach((n) => { /* on a narrow phone the title gets a little smaller before a word is cut */ for (let f = 15.5; n.matches('b') && !k.feat && n.offsetWidth > room && f > 13.5; f -= .5) n.style.fontSize = f + 'px'; const all = n.textContent; for (let i = all.length - 1; n.offsetWidth > room && i > 4; i--) n.textContent = all.slice(0, i).trim() + '…'; });
    /* only as wide as what stands in it, in the middle. Pulled open it gets room for two keys */
    const F = this.fit = k.feat ? W : clamp(Math.ceil(70 + this.tx.offsetWidth + (this.sm ? 16 + this.sm.offsetWidth + 12 + (this.two || 0) : 28)), 150, W), O = this.room2 = clamp(F, Math.min(W, k.also ? 330 : 276), W); this.more.style.width = O - 24 + 'px'; this.more.style.left = (W + 60 - O) / 2 + 12 + 'px';
    let at;
    finger(this.glass, {
      start: () => { at = { y: this.y.x, h: this.h.to }; this.hold(); this.p.go(.97); wake(this.b); },
      move: (dx, dy) => {
        const y = at.y + dy; this.y.set(Math.min(0, y)); this.x.set(pull(dx, 70)); { const room = 143 - at.h; this.h.set(at.h + (y > 0 ? room * (1 - Math.exp(-.62 * y / room)) : 0)); this.w.go(this.fit + (this.room2 - this.fit) * clamp((this.h.x - 68) / 34, 0, 1)); }
        const open = this.h.x > 98; if (open !== this.open) { this.open = open; if (open) buzz('Tick'); } wake(this.b);
      },
      end: (v) => {
        this.p.go(1); if (this.gone) return;
        if (!v) { wake(this.b); this.time(1500); return; }
        this.x.go(0, v.vx * .3);
        if (this.y.x + v.vy * .12 < -32) { this.seen = true; this.leave(v.vy); return; }
        this.y.go(0, this.y.x < 0 ? v.vy : 0); this.j.v = clamp(v.vy / 1800, -.5, .5) || .3; this.wide = this.h.x > 98; this.h.go(this.wide ? 130 : 68); this.w.go(this.wide ? this.room2 : this.fit); wake(this.b); this.time(this.wide ? 4500 : 1500);
      },
    });
    if (this.sm) this.sm.onclick = () => this.act(); $$('.pop2', this.el).forEach((b) => { b.onclick = () => this.act2(); });
    $('.big', this.el).onclick = () => this.act(); $('.alt:not(.pop2)', this.el).onclick = () => { this.seen = true; this.leave(); };
    this.glass.addEventListener('click', (e) => { if (e.target.closest('button') || this.wide) return; const u = !sheet && document.elementsFromPoint(e.clientX, e.clientY).map((x) => x.closest('.back,.mefc,.fly>.mug,#bell')).find(Boolean); if (u && (sub || !u.matches('#bell'))) { press(u, true); after(() => press(u, false), 90); u.click(); return; } this.act(true); });
    if (k.feat) { this.melt = new Melt(this); fieldOf(k.i); }
    if (k.sign) this.light = new Sign(this);
    if (k.feat) { this.light = new Light(this); if (!still.matches) this.dawn = new Dawn(k.c); }
    this.draw(); this.y.go(0, 520); this.ds.go(1); wake(this.b);
    after(() => { if (this.gone) return; this.w.go(this.fit); this.h.go(68); wake(this.b); }, 75); after(() => { if (!this.gone) { this.o.go(1); wake(this.b); } }, 140);
    this.time(this.k.also ? 4200 : this.k.act ? 3400 : 2400);
  }
  /* Undo: the movement of the icon runs back once while the check of the key draws itself. Both end together, and in that moment the message flows into the bell. Every other key: what it does comes first. If that says something new, it lands on this message, and this one goes under it */
  /* the key that was tapped closes to a round green one and a check draws itself in it: it worked */
  tickOff() {
    const k = this.wide ? $('.big', this.el) : this.sm; if (!k) return; this.alone.go(1); $$('.pop2', this.el).forEach((n) => { n.style.pointerEvents = 'none'; }); if (this.two && !this.wide) this.w.go(this.fit -= this.two); wake(this.b); k.setAttribute('aria-label', 'Undone'); const W0 = k.offsetWidth, H = k.offsetHeight, word = k.textContent, small = k === this.sm, was = small ? [89, 98, 94] : [255, 255, 255];
    k.innerHTML = `<span style="display:block">${word}</span><svg viewBox="0 0 24 24" width="24" height="24" fill="none" stroke="#0A0A0A" stroke-width="3.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" style="position:absolute;left:calc(50% - 12px);top:calc(50% - 12px)"><path d="M5 12.6 10 17.4 19 7.4" pathLength="1" stroke-dasharray="1 1.2"/></svg>`;
    if (small) { k.style.padding = '0'; k.style.width = W0 + 'px'; k.style.overflow = 'hidden'; k.style.textAlign = 'center'; k.style.whiteSpace = 'nowrap'; } else k.style.position = 'relative';
    const t = $('span', k), c = $('path', k), g = new Spring(0, .3, .78), q = new Spring(0, .8, 1), b = body([g, q], () => { const x = clamp(g.x, 0, 1); if (small) k.style.width = W0 + (H - W0) * g.x + 'px'; k.style.background = mix(was, [61, 220, 132], x); t.style.opacity = clamp(1 - x * 2.2, 0, 1); c.style.strokeDashoffset = 1 - clamp(q.x, 0, 1); c.style.opacity = q.x > .02 ? 1 : 0; });
    /* and the words say it: the old ones go up, the new one comes from below */
    const B = $('b', this.tx), L = $('span', this.tx), h0 = B.offsetHeight, v = new Spring(0, .36, .86), vb = body([v], () => { const x = v.x; if (x > .5 && B.textContent !== 'Undone') { B.textContent = 'Undone'; if (L) { L.textContent = ''; L.style.height = '0px'; } } const late = x > .5, o = late ? clamp((x - .5) * 2.4, 0, 1) : clamp(1 - x * 2.4, 0, 1), y = late ? (1 - x) * h0 * .9 : -x * h0 * .9; B.style.opacity = o; B.style.translate = `0 ${y}px`; if (L && !late) { L.style.opacity = o; L.style.translate = `0 ${y}px`; } }); v.go(1); wake(vb);
    b.draw(); g.go(1); wake(b); after(() => { q.go(1); wake(b); buzz('Set done'); }, still.matches ? 0 : 130);
  }
  /* the second key: what was changed stays, and it goes on from there */
  act2() { if (this.gone || this.undone) return; this.seen = true; this.k.also.do(); this.leave(); }
  act(tap) {
    if (tap && this.k.act || this.gone || this.undone) return; const f = this.k.do;
    if (this.k.act === 'Undo') { if (this.undone) return; this.undone = true; this.hold(); if (f) f(); if (this.gone) return; if (this.light && this.light.rewind) this.light.rewind(); this.tickOff(); after(() => this.leave(), UNDONE); return; }
    this.seen = true; const n = news.find((n) => n.k === this.k.key); if (n) n.fresh = false; if (f) f(); this.leave();
  }
  /* the shadow has the real shape in every frame, half a point inside the edge. Never scaled: that squeezes its corners, and they look out under the card */
  cast(x, y, w, h) { const s = this.shade.style, W = Math.max(8, w - 1), H = Math.max(8, h - 1), size = W.toFixed(1) + ' ' + H.toFixed(1); if (size !== this.size) { this.size = size; s.width = W + 'px'; s.height = H + 'px'; s.borderRadius = Math.min(34, h / 2) + 'px'; } s.transform = `translate3d(${x + .5}px,${y + .5}px,0)`; }
  hold() { clearTimeout(this.t); }
  time(ms) { this.hold(); if (this.undone) ms = 120; if (this.light) ms = Math.max(ms, this.light.left); this.t = setTimeout(() => this.leave(), ms); }
  /* a new one lands on it. If that is narrower, this one folds in under it first, so that nothing of it stands out at the sides when it fades */
  back(top) { this.hold(); this.gone = this.behind = true; if (this.light) { this.light.quiet(); if (this.dawn) this.dawn.go(); } this.el.classList.add('old'); this.h.go(68); if (top < this.fit) { this.folds = true; this.o.feel(.13, 1).go(0); after(() => { this.w.feel(.25, 1).go(top); wake(this.b); }, 45); } else this.w.go(this.fit); this.x.go(0); this.y.feel(.5, 1).go(5); this.p.feel(.42, 1).go(.92); wake(this.b); after(() => { this.fade.go(0); this.b.end = () => this.kill(); wake(this.b); }, this.folds ? 235 : this.light ? 440 : 205); }
  leave(v) {
    if (this.gone) return; this.gone = true; this.hold(); if (this.dawn) this.dawn.go();
    const home = !sheet && $('#lock').hidden;
    if (!this.seen && home && !still.matches) {
      const a = phone.getBoundingClientRect(), r = bell.getBoundingClientRect();
      const d = dotEl.getBoundingClientRect();
      this.fly = { x: this.x.x, y: 12 + this.y.x + Math.min(68, this.h.x) / 2, tall: Math.max(0, this.h.x - 68), X: d.left + d.width / 2 - a.left - a.width / 2, Y: d.top + d.height / 2 - a.top, mid: phone.clientWidth / 2 };
      if (owner) owner.kill(); owner = this;
      /* small: nothing waits behind the bell. Then the dot keeps its colour, and the drop takes that colour as it goes in */
      Object.assign(this.fly, { small: !this.k.bell, had: dotS.x > .5, w: this.w.x, h: Math.min(68, this.h.x), old: rgb(dotColor), to: rgb(this.k.c) });
      if (this.light) this.light.away(); this.face = this.photo(); if (this.light) this.el.style.scale = this.light.grow.x; this.veil.go(0); this.shade.style.cssText = `position:absolute;left:0;top:0;box-shadow:0 18px 46px #0009;will-change:transform;pointer-events:none`; this.size = ''; sky.before(this.shade); const fast = this.hurry; if (this.melt && !fast) this.q.feel(.78, .8); if (fast) { this.q.feel(.44, .74); this.k2.feel(.2, .9); this.veil.feel(.05, 1); }
      after(() => { if (owner !== this) return; if (!fast) this.lead.go(-.045); wake(this.b); }, 70); after(() => { if (owner !== this) return; this.lead.feel(fast ? .28 : .42, 1).go(1); wake(this.b); }, fast ? 35 : 190);
      this.b.end = () => this.kill();
    } else { if (this.light) this.light.quiet(); this.y.feel(this.hurry ? .36 : .62, 1).go(-142, Math.min(-90, v || -90)); this.p.feel(.5, 1).go(.95); if (this.h.x > 98 || this.light && this.light.more > 12) this.a.feel(.26, 1).go(0); this.b.end = () => this.kill(); arrived(this.k.key); if (this.seen) { const n = news.find((n) => K[n.k] && K[n.k].t === this.k.t); if (n) n.fresh = false; showDot(); } else showDot(true); }
    wake(this.b);
  }
  kill() { this.hold(); this.gone = true; if (!this.behind) arrived(this.k.key); if (this.fly && owner === this) { owner = null; this.shade.remove(); pen.clearRect(0, 0, 2000, 400); const any = news.some((n) => n.fresh && !n.air); if (!this.k.bell) { dotEl.style.transition = 'background .35s'; after(() => { dotEl.style.transition = ''; }, 400); dotS.set(this.fly.had ? 1 : 0); } else dotS.set(any ? 1 : 0); bellBody.draw(); showDot(); } live.delete(this.b); this.el.remove(); const i = pops.indexOf(this); if (i >= 0) pops.splice(i, 1); }
  photo() {
    const o = phone.getBoundingClientRect(), dpr = Math.min(3, devicePixelRatio || 1), snap = (v) => Math.round(v * dpr) / dpr, a = this.glass.getBoundingClientRect(), box = this.w.x, off = (this.W + 60 - box) / 2, z = a.width / (this.W + 60);
    const open = clamp((this.h.x - 84) / 36, 0, 1); if (open > .01) { const all = $$('.btns button', this.el).filter((b) => !this.undone || !b.matches('.pop2')), g = all.map((b) => b.getBoundingClientRect()), full = g.at(-1).right - g[0].left; this.keys = { seen: open, top: (g[0].top - a.top) / z - 34, low: this.h.x - (g[0].bottom - a.top) / z, side: (g[0].left - a.left) / z - off, gap: all.length > 1 ? (g[1].left - g[0].right) / full : 0, all: all.map((b, i) => { const c = getComputedStyle(b); return { s: this.undone && !i ? '' : b.textContent, done: this.undone && !i, part: g[i].width / full, h: g[i].height / z, back: c.backgroundColor, ink: c.color, font: `${c.fontWeight} ${c.fontSize} ${c.fontFamily}`, round: [c.borderTopLeftRadius, c.borderTopRightRadius, c.borderBottomRightRadius, c.borderBottomLeftRadius].map(parseFloat) }; }) }; }
    this.small = [this.sm, !this.undone && this.sm2].filter(Boolean).map((sm) => { const b = sm.getBoundingClientRect(), c = getComputedStyle(sm); return { s: this.undone ? '' : sm.textContent, done: this.undone, font: `${c.fontWeight} ${c.fontSize} ${c.fontFamily}`, w: b.width / z, h: b.height / z, right: (a.right - b.right) / z - off, seen: 1 - open }; });
    return $$('.tx b,.tx span', this.el).map((n) => {
      const c = getComputedStyle(n), g = document.createRange(); g.selectNodeContents(n); const b = g.getBoundingClientRect(); pen.font = `${c.fontWeight} ${c.fontSize} ${c.fontFamily}`; const m = pen.measureText(n.textContent);
      return { s: n.textContent, font: pen.font, color: c.color, x: snap(b.left - o.left) - (a.left - o.left) - off, y: snap(b.top - o.top + (b.height + m.fontBoundingBoxAscent - m.fontBoundingBoxDescent) / 2) - (a.top - o.top) - Math.min(68, this.h.x) / 2 - (this.light ? this.light.more / 2 : 0) };
    });
  }
  glide() {
    const f = this.fly; if (this.light) this.light.fold(f); if (f.tx) { f.X = f.X0 + f.tx.x; f.Y = f.Y0 + f.ty.x; } if (bell.closest('.page').hidden && !f.cut) { f.cut = true; this.ink.feel(.2, 1); this.end.feel(.3, 1).go(0); if (!f.small || !f.had) paintDot(this.k.c); dotS.set(1); bellBody.draw(); }
    if (app.style.transform && !f.cut) { const a = phone.getBoundingClientRect(), d = dotEl.getBoundingClientRect(); f.X = d.left + d.width / 2 - a.left - a.width / 2; f.Y = d.top + d.height / 2 - a.top; } this.q.to = this.lead.x; const q = this.q.x, S = (a, b) => { const c = clamp((q - a) / (b - a), 0, 1); return c * c * c * (c * (6 * c - 15) + 10); };
    this.k2.to = 1 + ((this.melt ? 24 : 8) / 44 - 1) * S(.1, 1); const fold = S(0, 1), back = Math.min(0, q) ** 2, k = this.k2.x * (this.light ? this.light.grow.x : 1), card = this.light ? this.light.tint(CARD, f.to) : CARD;
    const w0 = f.w + (44 - f.w) * fold + back * 3000, h0 = f.h + (44 - f.h) * fold - back * 1700 + 30 * fold * (1 - fold);
    const cx0 = f.x + (f.X - f.x) * .34, cy0 = Math.max(f.y, f.Y) + 14, n = 1 - q, way = (a, b, c) => n * n * a + 2 * n * q * b + q * q * c, run = (a, b, c) => 2 * (n * (b - a) + q * (c - b)) * this.q.v;
    const tall = f.tall * (1 - S(0, .56)) * k, cx = way(f.x, cx0, f.X), cy = way(f.y, cy0, f.Y) + tall / 2, vx = run(f.x, cx0, f.X), vy = run(f.y, cy0, f.Y), fast = Math.hypot(vx, vy), big = f.had ? 18 : 12;
    if (q > .8 && !f.near) { f.near = true; dotS.set(0); bellBody.draw(); }
    if (q > .985 && !f.in) { f.in = true; arrived(this.k.key); f.turn = Math.atan2(vy, vx); this.m.feel(.56, .4).set(big); this.m.go(0); this.ink.go(1); this.sink.go(0); this.wob.v -= 3.1; pushTo = [vx / fast, vy / fast]; push.v += fast * .08; swing.v -= fast * .2; if (!f.small || !f.had) paintDot(this.k.c); wake(bellBody); buzz('Landing'); after(() => { if (owner !== this) return; if (f.small && !f.had) this.end.feel(.34, 1); else dotS.set(1); bellBody.draw(); this.end.go(0); wake(this.b); }, this.melt ? 2100 : f.small && !f.had ? 260 : 1250); }
    const st = Math.min(.12, fast * .00016) * S(.45, .85), ink = clamp(this.ink.x, 0, 1);
    /* with nothing behind the bell the drop of a small message goes in and grows away to nothing: no dot for a moment */
    const less = f.in && f.small && !f.had && !f.cut ? clamp(this.end.x, 0, 1) : 1;
    const s = this.shape = { x: f.mid + cx, y: cy, w: w0 * k * less, h: (h0 * k + tall) * less, tall, keys: this.keys, keyed: 1 - S(0, .4), k, g: S(.0, .6), r: f.had && f.near ? 4 * clamp(this.sink.x, 0, 1) : 0, m: f.in ? Math.max(-6, this.m.x) : big * S(.8, .985), e: st + this.wob.x, ring: S(.85, 1), o: f.in && f.small && !f.had && !f.cut ? 1 : clamp(this.end.x, 0, 1), turn: f.in ? f.turn : Math.atan2(vy, vx), q, vx, vy, card: typeof card === "undefined" ? CARD : card,
      body: mix(card, f.to, S(0, .5)), rim: mix(card, f.to, S(.08, .68)), even: q > .68, to: mix(f.to, f.had && f.small ? f.old : f.to, ink), dot: f.small ? mix(f.old, f.old, 1) : mix(f.old, f.to, ink), mixed: f.had && ink < .995 && f.old.join() !== f.to.join(), text: 1 - S(0, .46), slide: (this.melt ? 6 : 34) * S(0, .6), icon: 1 - S(.12, .66), face: this.face, small: this.small, kind: this.k, light: this.light };
    this.cast(s.x - s.w / 2, s.y - s.h / 2, s.w, s.h); this.shade.style.opacity = 1 - S(0, .5);
    this.el.style.opacity = clamp(this.veil.x, 0, 1); if (this.veil.x < .01) this.el.style.visibility = 'hidden';
    if (this.melt && this.melt.pull) this.melt.draw(pen, s, f); else blob(pen, s, f.mid + f.X, f.Y); gap(2 * clamp((f.w - 8 - s.w) / 36, 0, 1)); sky.style.opacity = s.o; if (f.cut) { this.shade.style.opacity = 0; if (s.o < .01) { this.kill(); return; } }
  }
  draw() {
    if (this.fly) return this.glide();
    if (this.gone && !this.behind && this.y.x < -125) { this.kill(); return; }
    const e = this.el, y = this.y.x, s = this.fly ? 0 : clamp(this.y.v / 16000, -.06, .06), sx = this.fly ? 1 + this.st : 1, sy = this.fly ? 1 - this.st * .6 : 1, w = Math.max(40, this.w.x), h = clamp(this.h.x + (this.light ? this.light.more : 0), 40, 149);
    if (!this.hit && y >= 0) { this.hit = true; this.j.v = .62; buzz(this.k.f); }
    const W = this.W, in2 = Math.max(0, (W + 60 - w) / 2), round = Math.min(34, h / 2);
    this.glass.style.clipPath = `inset(0 ${in2}px ${150 - h}px ${in2}px round ${round}px)`;
    this.cast(in2, 0, w, h);
    e.style.transformOrigin = `50% ${h / 2}px`;
    e.style.transform = `translate3d(${this.x.x}px,${y}px,0) scale(${sx * this.p.x * (1 - Math.abs(s) * .5) * (1 + this.j.x * .55)},${sy * this.p.x * (1 + Math.abs(s)) * (1 - this.j.x * 1.3)})`;
    this.glass.style.opacity = clamp(this.a.x, 0, 1) * clamp((y + 112) / 60, 0, 1); this.shade.style.opacity = this.glass.style.opacity * (this.fly ? this.dark : 1);
    if (this.behind) { const a = clamp(this.fade.x, 0, 1); e.style.opacity = a * a * (3 - 2 * a); if (a < .03) { this.kill(); return; } }
    const o = clamp(this.o.x, 0, 1), m = clamp((this.h.x - 84) / 36, 0, 1), left = this.fly ? 10 - (1 - clamp((h - 44) / 24, 0, 1)) * 12 : 10;
    this.dot.style.transform = `translate3d(${in2 + left - 10}px,${left - 10}px,0) scale(${this.ds.x})`;
    if (this.folds) this.dot.style.opacity = o; this.tx.style.opacity = o; this.tx.style.transform = `translate3d(${in2 + (1 - o) * 16}px,0,0)`;
    if (this.sm) { this.sm.style.opacity = o * (1 - m); this.sm.style.transform = `translate3d(${-in2}px,0,0) scale(${.7 + o * .3})`; this.sm.style.pointerEvents = m > .5 ? 'none' : ''; }
    if (this.k.also) { const q = 1 - clamp(this.alone.x, 0, 1), n = $('.big.pop2', this.more); if (this.undone) { n.style.opacity = q; n.style.flex = `${q} 1 0`; n.style.padding = 0; n.style.marginLeft = -4 * (1 - q) + 'px'; n.style.overflow = 'hidden'; } if (this.sm2) { this.sm2.style.opacity = o * (1 - m) * q; this.sm2.style.transform = `translate3d(${-in2}px,0,0) scale(${(.7 + o * .3) * (.8 + .2 * q)})`; this.sm2.style.pointerEvents = m > .5 || this.undone ? 'none' : ''; } }
    if (this.light) this.light.draw(w, h, in2, o);
    this.more.style.opacity = m; this.more.style.transform = `scale(${.88 + m * .12})`; this.more.style.pointerEvents = m > .5 ? '' : 'none';
  }
}
