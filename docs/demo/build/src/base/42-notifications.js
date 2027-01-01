/* behind the bell */
const empty = `<div class="row" data-in style="justify-content:center;min-height:110px;flex-direction:column;gap:6px"><span style="color:#3DDC84;flex:none">${ic('done', 30)}</span><b>All read</b></div>`;
const newsHtml = () => head('Notifications', pair('Clear all', 'clear', false, news.length > 0)) + `<div class="body">${news.length ? ['Today', 'Yesterday'].filter((d) => news.some((n) => n.day === d)).map((d) => `<div class="lab" data-in>${d}</div><div class="stack">` + news.filter((n) => n.day === d).map((n) => { const k = K[n.k]; return `<div class="sw" data-k="${n.k}" data-in><em><span>Clear</span><span>Clear</span></em><button class="row" data-s=".97">${dot(k)}<span><b>${k.t}</b><span>${k.l}</span></span>${n.fresh ? `<i class="fresh" style="background:${k.c}"></i>` : ''}</button></div>`; }).join('') + '</div>').join('') : empty}</div>`;
const openNews = (k) => {
  const show = () => {
    if (k === 'course') return turnOr(change);
    if (k === 'level') return openSub('course');
    if (k.startsWith('feat:')) return seeFeat(k.slice(5));
    if (k === 'sleep') { tab('health'); return sheet ? sheet?.close(0, overall) : overall(); }
    news = news.filter((n) => n.k !== k); showDot(); if (k.startsWith('p:')) return sheet && sheet?.close();
    const done = () => k === 'bad' ? say('backup') : say({ i: 'camera', c: '#FFB04D', t: 'Reminder moved', l: 'It comes back tomorrow', f: 'Landing' });
    return sheet ? sheet?.close(0, done) : done();
  };
  const n = news.find((x) => x.k === k); if (n) n.fresh = false; show(); showDot();
};
const turnOr = (f) => { const [h, r] = f(); sheet ? sheet.turn(h, r) : open(h, r); };
const change = () => [head('What changed') + `<div class="stack"><div class="row" data-in><img src="img/9E25EOx.webp" alt=""><span><span>Before</span><b>Split squat</b></span></div><div class="row" data-in style="background:#26392F"><img src="img/bulgarian-split-squat.webp" alt=""><span><span>Now</span><b>Bulgarian split squat</b></span></div></div><div class="btns join" style="margin-top:4px" data-in><button class="big alt">Undo</button><button class="big">Keep it</button></div>`, (el) => {
  const end = (t, c) => { news = news.filter((n) => n.k !== 'course'); showDot(); sheet?.close(0, () => say({ i: 'swap', c: '#3DDC84', t, l: c, f: 'Set done' })); };
  $('.alt', el).onclick = () => { const h = past.find((x) => x.t === 'New exercise'); if (h && !h.off) flip(h); end('Undone', 'Split squat stays'); }; $('.big:not(.alt)', el).onclick = () => end('Got it', 'Bulgarian split squat is in');
}];
const noteCleared = (xs) => { const back = [...xs], what = xs.length > 1 ? `${xs.length} notifications` : K[xs[0].k].t; note('bellF', '#FFFFFF', 'Cleared', what, () => { news = [...back.map((n) => ({ ...n, fresh: false })), ...news]; }, () => { news = news.filter((n) => !back.some((b) => b.k === n.k)); }); };
const clearRow = (sw, way = 1, v = 900, many = false) => {
  if (sw.gone) return; sw.gone = true; const row = $('.row', sw), W = sw.offsetWidth, x = new Spring(sw.sx ? sw.sx.x : 0, .4, 1).go(way * W * 1.25, v), h = new Spring(sw.offsetHeight, .42, .9), H0 = sw.offsetHeight;
  live.delete(sw.bd); buzz('Tick'); const a = body([x], () => { row.style.transform = `translateX(${x.x}px) rotate(${x.x / W * 4}deg)`; $('em', sw).style.opacity = clamp(1 - Math.abs(x.x) / W, 0, 1); });
  const gone = news.find((n) => n.k === sw.dataset.k); wake(a); news = news.filter((n) => n !== gone);
  if (gone && !many) noteCleared([gone]);
  const s = sheet; after(() => {
    h.go(0); let was = s ? s.el.offsetHeight : 0; sw.style.overflow = 'hidden';
    wake(body([h], () => { sw.style.height = Math.max(0, h.x) + 'px'; sw.style.marginTop = -4 * (1 - clamp(h.x / H0, 0, 1)) + 'px'; }, () => { const g = sw.parentElement; sw.remove(); if (g && !g.children.length) { if (g.previousElementSibling) g.previousElementSibling.remove(); g.remove(); } if (!news.length && s && !s.gone) { was = s.el.offsetHeight; $('.body', s.el).innerHTML = empty; const c = $('#clear', s.el); if (c) c.disabled = true; s.size(was); arrive($$('[data-in]', s.el)); buzz('Finish'); } }));
  }, 120);
  showDot();
};
const inbox = () => [newsHtml(), (el, s) => {
  $$('.sw', el).forEach((sw) => {
    const row = $('.row', sw), x = sw.sx = new Spring(0, .4, .6); sw.bd = body([x], () => { row.style.transform = `translateX(${x.x}px)`; $('em', sw).style.opacity = clamp(Math.abs(x.x) / 90, 0, 1); });
    let over = false;
    finger(sw, { axis: 'x', move: (dx) => { x.set(dx); const p = Math.abs(dx) > 120; if (p !== over) { over = p; buzz('Tick'); } wake(sw.bd); }, end: (v) => { if (!v || sw.gone) return; if (Math.abs(x.x + v.vx * .16) > 130) clearRow(sw, Math.sign(x.x + v.vx * .16), v.vx); else { x.go(0, v.vx); wake(sw.bd); } } });
    row.onclick = () => openNews(sw.dataset.k);
  });
  $('#clear', el).onclick = () => { if (!news.length) return; noteCleared(news); $$('.sw', el).forEach((sw, i) => after(() => clearRow(sw, 1, 1400, true), i * 90)); };
  $('#hist', el).onclick = () => s.turn(...history());
}];
const openBell = () => { ring(.7); open(...inbox()).left = () => { news.forEach((n) => { n.fresh = false; }); showDot(); }; };

