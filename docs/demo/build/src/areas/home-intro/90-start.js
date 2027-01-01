/* ---- the keys of Home, and the keys beside the phone */
paintP(); look(true); blocks(); streak1();
after(() => {
  Object.assign(DO, { workout: () => { const s = HS.now; if (s === 'parked') return go('guide'); if (s === 'done' && !sub) return go('start'); if (sub === 'course' && !fit1.course) return go('guide'); return startNow(); }, day: () => dayKeys(), start: () => go('today-list') }); look(true);
  const old = $$('.chips[data-g=Course] button').find((b) => b.textContent.trim() === 'Change the day'); if (old) old.onclick = () => { if (HS.demo) { HS.demo = null; look(); } dayKeys(); };
}, 60);
/* the next day: on a training day Home asks first, on the others it rests */
after(() => {
  const g = (n) => $(`.chips[data-g=${n}]`), chip = (n, i, c, t, f, first) => { const h = g(n); if (!h) return; const b = make(`<button data-s=".96">${dot({ i, c }, 19)}<span>${t}</span></button>`); b.onclick = () => { if (!lock.hidden) unlock(); f(b); }; first ? h.prepend(b) : h.append(b); return b; };
  chip('Course', 'sneaker', '#3DDC84', 'First start', () => openIntro(0), true); const S = [['rest', 'Rest day'], ['ask', 'Train today?'], ['later', 'Later today'], ['done', 'Done for today'], ['parked', 'Left halfway'], ['plan', 'Own workout'], ['ownrest', 'Own rest day'], ['free', 'Push, pull or legs'], ['none', 'Nothing planned'], ['light', 'Light week'], ['back', 'After a long break'], [null, 'Back to today']]; let at = 0;
  chip('Course', 'squares', '#FFFFFF', 'Home: Rest day', (b) => {
    const f = () => { const [k] = S[at]; HS.light = k === 'light'; HS.best = k === 'back' ? level + 3 : 0; HS.demo = k === 'light' || k === 'back' || !k ? null : k; HS.later = k === 'later' ? { d: D, at: 1210 } : null; at = (at + 1) % S.length; b.lastChild.textContent = `Home: ${S[at][1]}`; look(); }; if (sheet) sheet?.close(); if (here !== 0 || sub || path.length) { tab('home'); after(f, 380); } else f();
  });
  chip('Course', 'nine', '#6FB6FF', 'Everything on Home', (b) => { const on1 = !me.home.order.every((k) => me.home.on[k]); me.home.order.forEach((k) => { me.home.on[k] = on1; }); news1('home'); b.lastChild.textContent = on1 ? 'Only the card' : 'Everything on Home'; if (here !== 0 || sub || path.length) tab('home'); });
}, 0);
