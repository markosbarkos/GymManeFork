/* lock screen */
const lock = $('#lock'), ly = new Spring(0, .5, .9), lockB = body([ly], () => { lock.style.transform = `translate3d(0,${ly.x}px,0)`; lock.style.borderRadius = Math.min(46, -ly.x / 4) + 'px'; });
const unlock = (v, then) => { ly.go(-phone.clientHeight - 20, v || -500); lockB.end = () => { lock.hidden = true; lockB.end = null; }; wake(lockB); buzz('Tap'); then && after(then, 330); };
finger(lock, { can: (e) => !e.target.closest('button'), axis: 'y', move: (dx, dy) => { ly.set(dy > 0 ? pull(dy, 40) : dy); wake(lockB); }, end: (v) => { if (!v) return; if (ly.x + v.vy * .2 < -170) unlock(v.vy); else { ly.feel(.45, .6).go(0, v.vy); wake(lockB); } } });
const lockUp = () => {
  if (sheet) sheet?.close(); pops.slice().forEach((p) => p.kill()); const now = new Date();
  $('#ltime').textContent = now.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit', hour12: false }); $('#ldate').textContent = now.toLocaleDateString('en-US', { weekday: 'long', month: 'long', day: 'numeric' });
  const box = $('#lnotes'); box.innerHTML = ''; lock.hidden = false; lockB.end = null; ly.set(0); lockB.draw();
  const list = ['train', 'rest', 'photo'].filter((k) => on[k]);
  list.forEach((k, i) => after(() => {
    if (lock.hidden) return; const n = K[k], old = $$('.ln', box), tops = old.map((o) => o.getBoundingClientRect().top);
    const el = make(`<div class="ln"><div class="row">${dot(n)}<span><b>${n.t}</b><span>${n.l}</span></span></div>${k === 'train' ? '<div class="btns join"><button class="big">Start</button><button class="big alt">Not today</button></div>' : ''}</div>`); box.prepend(el); arrive([el], { from: -70 }); buzz('Landing'); sound(k === 'rest' ? 'break_over' : 'popup');
    old.forEach((o, j) => { const s = new Spring(tops[j] - o.getBoundingClientRect().top, .5, .66).go(0); wake(body([s], () => { o.style.translate = `0 ${s.x}px`; }, () => { o.style.translate = ''; })); });
    if (k === 'train') { $('.big', el).onclick = () => unlock(0, () => { tab('home'); workout(); }); $('.alt', el).onclick = () => { setPlan({ kind: 'moved', to: D + 1 }, 'Workout moved', 'To Tomorrow'); $('.btns', el).remove(); $('b', el).textContent = 'Moved to tomorrow'; bump($('.dot', el), .4); buzz('Set done'); }; }
  }, 500 + i * 900));
};

const none = () => {}; note('heart', '#FF7B7B', 'Rest day moved', 'From Wednesday to Thursday', none, none, 'Yesterday'); note('lift', '#3DDC84', 'Reps changed', 'Incline row, 9 to 8', none, none, 'Yesterday'); note('swap', '#3DDC84', 'New exercise', 'Split squat is now Bulgarian split squat', none, none);

/* sending */
