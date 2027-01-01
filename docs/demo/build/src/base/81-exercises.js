/* hold an exercise to pick several */
const LIST = LAD.flatMap((l, s) => l.map((m) => ({ id: m[0], n: m[1], k: ['Chest', 'Back', 'Legs', 'Core'][s], d: m[4] === 's' ? '2 sets of 30 s' : '2 sets of 10 reps' }))), picked = new Set();
const exBox = $('#exl'); exBox.innerHTML = LIST.map((x) => `<button class="row" data-x="${x.id}" data-s=".97"><img src="img/${x.id}.webp" alt=""><span><b>${x.n}</b><span>${x.k}</span></span><span class="ck"><i>${ic('done', 24)}</i></span></button>`).join('');
const pk = $('#pick'), py = new Spring(0, .44, .74), pyB = body([py], () => { nav.style.transform = `translateY(${py.x * 130}px)`; pk.style.transform = `translateY(${(1 - py.x) * 130}px)`; pk.style.visibility = py.to || py.x > .02 ? 'visible' : 'hidden'; }); pyB.draw();
const ckOf = (r) => r.ckb || (r.ckb = (() => { const c = $('.ck', r), i = $('i', c), a = new Spring(0, .4, .55), z = new Spring(0, .4, .45), b = body([a, z], () => { c.style.scale = clamp(a.x, 0, 1.2); c.style.opacity = clamp(a.x, 0, 1); i.style.transform = `scale(${Math.max(0, z.x)})`; }); return { a, z, b }; })());
let picking = false;
const paintPick = () => { $$('.row', exBox).forEach((r) => { const c = ckOf(r), on = picked.has(r.dataset.x); c.a.go(picking ? 1 : 0); c.z.go(on ? 1 : 0); wake(c.b); r.setAttribute('aria-pressed', on); r.style.background = on ? '#26392F' : ''; }); py.go(picking ? 1 : 0); wake(pyB); if (picking) $('#pgo').textContent = picked.size ? `Start with ${picked.size}` : 'Pick exercises'; $('#pgo').setAttribute('aria-disabled', !picked.size); };
const endPick = () => { picking = false; picked.clear(); paintPick(); };
const toggle = (id) => { picked.has(id) ? picked.delete(id) : picked.add(id); if (!picked.size) picking = false; buzz('Tick'); paintPick(); };
let hold = null; const noHold = () => { if (hold) { clearTimeout(hold.t); hold = null; } };
exBox.addEventListener('pointerdown', (e) => { const r = e.target.closest('.row'); noHold(); if (!r || e.button) return; hold = { x: e.clientX, y: e.clientY, t: setTimeout(() => { exBox.dataset.held = 1; hold = null; picking = true; picked.add(r.dataset.x); buzz('Landing'); bump(r, .94, .5); paintPick(); }, 420) }; });
exBox.addEventListener('pointermove', (e) => { if (hold && Math.hypot(e.clientX - hold.x, e.clientY - hold.y) > 9) noHold(); }); for (const q of ['pointerup', 'pointercancel', 'pointerleave']) exBox.addEventListener(q, noHold); exBox.addEventListener('contextmenu', (e) => e.preventDefault());
exBox.addEventListener('click', (e) => {
  const r = e.target.closest('.row'); if (!r) return; if (exBox.dataset.held) { delete exBox.dataset.held; return; } if (picking) return toggle(r.dataset.x); const x = LIST.find((q) => q.id === r.dataset.x);
  open(head(x.n) + `<img data-in src="img/${x.id}.webp" alt="" style="width:100%;height:210px;object-fit:contain"><div class="btns join" data-in><button class="big">Start with this</button></div>`, (el) => { $('.big', el).onclick = () => sheet?.close(0, () => workout([[x.n, x.d, x.id]], x.n)); });
});
$('#pno').onclick = endPick; $('#pgo').onclick = () => { if (!picked.size) return; const l = LIST.filter((x) => picked.has(x.id)).map((x) => [x.n, x.d, x.id]); endPick(); workout(l, 'Your pick'); };

