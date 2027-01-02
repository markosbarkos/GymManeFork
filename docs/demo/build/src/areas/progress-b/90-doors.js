/* things of this folder that other parts call in their own way */
after(() => {
  /* the back key of the phone: first the photo or the story that lies on top, then the page */
  const back0 = window.__back; window.__back = (v) => { if (box1) return void box1.close(); if (story) return void (sheet ? sheet?.close() : story.close()); back0(v); };
  TRY.back.push(() => { if (box1) { box1.close(); return true; } if (story) { story.close(); return true; } return false; });
  TRY.over.push(() => { if (box1) box1.close(true); if (story) story.close(); });
  /* the card Photos of `share`: the real days and weights, or the two days picked in Compare (pair). Without two photos there is no such card */
  const share0 = DOORS.share; if (!share0) return; DOORS.share = (o = {}) => {
    const all = me.shots || [], ps = o.pair || all; if (ps.length < 2) return share0({ ...o, photos: false }); me.shots = ps; const s = share0(o), [a, z] = ps, c = sheet && $$('.wa-sc', sheet.el)[2]; me.shots = all; if (!c) return s;
    const days = Math.abs(z.d - a.d), n = LOGS().filter((w) => w.d >= Math.min(a.d, z.d) && w.d <= Math.max(a.d, z.d)).length, [kg, ws] = $$('.wa-s3>div', c); $('h4', c).textContent = days ? `${many(days, 'day')} apart` : 'Same day'; $$('.wa-sp2 span', c).forEach((e, i) => { e.textContent = near(ps[i].d); });
    if (kg) { if (a.w && z.w && days) $('b', kg).textContent = `${plus(lb1(z.w - a.w))} ${me.unit}`; else kg.remove(); } if (ws) $('b', ws).textContent = n; return s;
  };
}, 0);
