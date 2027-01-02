/* the sheet from the bottom */
let sheet = null; const dim = $('#dim');
class Sheet {
  constructor(html, ready) {
    this.el = make('<div class="sheet" role="dialog" aria-modal="true" tabindex="-1"></div>'); $('#sheets').append(this.el);
    this.born = performance.now(); this.from = document.activeElement; this.el.addEventListener('click', (e) => { if (this.gone || (performance.now() - this.born < 320 && !this.again1)) { e.stopPropagation(); e.preventDefault(); } }, true);
    this.trail = []; this.fill(html, ready); this.H = this.el.offsetHeight + 14;
    this.y = new Spring(this.H, .48, .68); this.b = body([this.y], () => this.draw()); this.draw(); this.y.go(0); wake(this.b); buzz('Tap');
    arrive($$('[data-in]', this.el).slice(0, 10), { wait: 90 }); this.el.focus({ preventScroll: true });
    let at; this.el.canMove = (dx, dy, on) => { const s = $('.body', this.el); return !(s && s.contains(on) && s.scrollHeight > s.clientHeight + 2 && (dy < 0 || s.scrollTop > 0)); };
    finger(this.el, {
      axis: 'y', can: (e) => !e.target.closest('.sw') || true, start: () => { at = this.y.x; },
      move: (dx, dy) => { const y = at + dy; this.y.set(y < 0 ? pull(y, 90) : y); wake(this.b); this.draw(); },
      end: (v) => { if (!v || this.gone) return; if (this.y.x + v.vy * .2 > this.H * .42) this.close(v.vy); else { this.y.go(0, v.vy); wake(this.b); } },
    });
  }
  fill(html, ready) {
    this.html = html; this.el.innerHTML = `<div class="gr"></div>${html}`; const s = $('.body', this.el);
    if (s) { s.style.maxHeight = phone.clientHeight - 190 + 'px'; const long = () => { const a = s.firstElementChild, z = [...s.children].reverse().find((n) => n.offsetHeight); return a && z ? z.offsetTop + z.offsetHeight - a.offsetTop - s.clientHeight : 0; }, fade = () => { const more = long(), a = clamp(s.scrollTop, 0, 54), b = clamp(more - s.scrollTop, 0, 54); s.style.maskImage = s.style.webkitMaskImage = more > 4 ? `linear-gradient(transparent,#000 ${a}px,#000 calc(100% - ${b}px),transparent)` : ''; }; s.onscroll = fade; requestAnimationFrame(() => { s.style.touchAction = long() > 2 ? 'pan-y' : 'none'; fade(); }); setTimeout(() => { fade(); s.style.touchAction = long() > 2 ? 'pan-y' : 'none'; }, 900); }
    this.ready = ready; ready && ready(this.el, this);
    /* what stands over and under the list keeps its room, also on a low phone */
    if (s) s.style.maxHeight = Math.max(160, Math.min(phone.clientHeight - 190, phone.clientHeight - 44 - (this.el.offsetHeight - s.offsetHeight))) + 'px';
  }
  /* it becomes the next sheet. What it was before stays in trail, for the Back key of the phone: the same sheet again, or the one before, adds nothing */
  turn(html, ready, back) { const t = this.trail; if (!back) { if (t.length && html === t.at(-1)[0]) t.pop(); else if (html !== this.html) t.push([this.html, this.ready]); } this.born = performance.now(); const was = this.el.offsetHeight; this.fill(html, ready); const now = this.el.offsetHeight; this.H = now + 14; this.y.x += now - was; this.y.go(0); wake(this.b); buzz('Tick'); arrive($$('[data-in]', this.el).slice(0, 10)); }
  stepBack() { if (this.busy || !this.trail.length) return false; this.turn(...this.trail.pop(), true); return true; }
  size(was) { const now = this.el.offsetHeight; this.H = now + 14; this.y.x += now - was; this.y.go(0); wake(this.b); }
  close(v, then) {
    if (this.gone) return; this.gone = true; sheet = null; clearInterval(this.clock); if (this.from && this.from.isConnected && this.from !== document.body) this.from.focus({ preventScroll: true });
    this.y.feel(.36, .9).go(this.H + 30, v || 300); this.b.end = () => { live.delete(this.b); this.el.remove(); }; wake(this.b); this.left && this.left(); then && after(then, 240);
  }
  draw() {
    const y = this.y.x, t = clamp(1 - y / this.H, 0, 1.06); this.el.style.transform = `translate3d(0,${y}px,0)`;
    if (this.gone && y >= this.H && !this.off) { this.off = true; setTimeout(this.b.end, 0); }
    if (sheet && sheet !== this) return;
    app.style.transform = t < .002 ? '' : `translateY(${t * 16}px) scale(${1 - t * .07})`; app.style.borderRadius = t * 40 + 'px'; dim.style.opacity = Math.min(.55, t * .55); dim.style.pointerEvents = this.gone ? 'none' : 'auto';
  }
}
const open = (html, ready) => { if (sheet) sheet?.close(); return sheet = new Sheet(html, ready); };
dim.addEventListener('click', () => sheet && performance.now() - sheet.born > 380 && sheet?.close());
document.addEventListener('keydown', (e) => { if (e.key === 'Escape' && sheet) { e.preventDefault(); sheet?.close(); } });
const head = (t, right = '') => `<div class="sh"><h2>${t}</h2>${right}</div>`;

