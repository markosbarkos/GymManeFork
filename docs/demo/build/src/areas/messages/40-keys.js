/* the test keys beside the phone, behind No internet. In the tab All the same titles do the same. The base key Problem would be Backup failed a second time */
const SHOWN = [
  ['Sign in failed', 'Xiaomi', 'Try again', () => say({ i: 'heart', c: R1, t: 'Signed in', l: 'Xiaomi', f: 'Set done' })], ['Backup failed', 'Folder not found', 'Pick', () => say('backup')], ['Could not save', 'Your phone is full'],
  ['Could not read it', 'A copy is kept'], ['No code found', 'Try a sharper picture'], ['No permission', 'Health Connect', 'Open', () => say({ i: 'heart', c: R1, t: 'Health Connect is on', l: '', f: 'Set done' })],
].map(([t, l, act, f]) => ({ i: 'bad', c: R1, t, l, f: 'Problem', ...(act ? { act, do: f } : {}) }));
after(() => {
  const all = $$('#chips button'), named = (t, g) => all.find((b) => b.textContent === t && b.parentElement.dataset.g === g), at = named('No internet', 'Pop-ups'), more = named('Problem', 'Pop-ups'); if (!at) return; if (more) more.remove();
  const keyOf = (n) => { const b = make(`<button data-s=".96">${dot({ ...n, i: STILL[signFor(n)] }, 19)}<span>${n.t}</span></button>`); b.onclick = () => { if (!lock.hidden) unlock(); say({ ...n }); }; return b; };
  at.after(...SHOWN.map(keyOf)); SHOWN.forEach((n) => { const b = named(n.t, 'All'); if (b) b.replaceWith(keyOf(n)); }); $('#chips [data-g=All]').append(keyOf({ i: 'bad', c: R1, t: 'That name is taken', l: '', f: 'Problem', bell: 0 }));
}, 0);
