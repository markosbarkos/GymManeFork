const DO = { bell: openBell, settings, progress, workout, day, course: () => openSub('course'), profile: () => openSub('profile'), custom, overall };
/* a page of its own takes the place of the short sheet the demo had before */
for (const k of ['settings', 'progress', 'custom', 'overall']) if (PAGES[k]) DO[k] = () => go(k);
Object.assign(window, { __go: go, __tab: tab, __back: back });
document.addEventListener('click', (e) => { const b = e.target.closest('[data-do]'); if (b) DO[b.dataset.do](); });
const fit = () => { px.set(slot(here)); qx.set(slot(here) + wide()); navB.draw(); seg3.fit(); cats.fit(); looked(); }; addEventListener('resize', fit); tab('home'); fit(); dotS.set(0); bellBody.draw(); $('#felt').textContent = 'Vibrations show up here';
setTimeout(() => { showDot(true); ring(1.2); }, 700);