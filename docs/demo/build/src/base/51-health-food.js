/* Health */
const Q = { Great: ['#3DDC84', 1], Good: ['#A9DB62', .79], Okay: ['#FFD24A', .56], Poor: ['#FF9A4D', .33], Terrible: ['#FF6B6B', .12] };
const DAYS = [['Today', 'Good', '7 h 20 min', 'Low'], ['Yesterday', 'Great', '8 h 10 min', 'Low'], ['Tuesday', 'Great', '8 h', 'Low'], ['Monday', 'Good', '7 h 30 min', 'Low'], ['Sunday', 'Okay', '6 h 30 min', 'Medium'], ['Saturday', 'Poor', '5 h 40 min', 'High'], ['Friday', 'Good', '7 h 10 min', 'Low'], ['Thursday', 'Terrible', '3 h 50 min', 'High']];
const round = (q, s, w) => { const r = (s - w) / 2, c = 6.2832 * r; return `<svg width="${s}" height="${s}" viewBox="0 0 ${s} ${s}" aria-hidden="true"><circle cx="${s / 2}" cy="${s / 2}" r="${r}" fill="none" stroke="#fff" stroke-opacity=".12" stroke-width="${w}"/><circle class="arc" data-c="${c}" data-q="${Q[q][1]}" cx="${s / 2}" cy="${s / 2}" r="${r}" fill="none" stroke="${Q[q][0]}" stroke-width="${w}" stroke-linecap="round" stroke-dasharray="${c * Q[q][1]} ${c}" transform="rotate(-90 ${s / 2} ${s / 2})"/></svg>`; };
const setNight = (i) => {
  const n = K.sleep = NIGHT[i], q = n.t.split(' ')[0], h = n.l.split(',')[0]; DAYS[0] = ['Today', q, h, 'Low'];
  $('#ovq').textContent = q; $('#ovl').textContent = `Slept ${h}, low stress`; $('#ovs').textContent = h; $('#ovr').setAttribute('stroke', Q[q][0]);
};
const overall = () => open(`<div id="dtop"></div><div class="body" id="dl">${DAYS.map((d) => `<button class="row" data-in data-s=".97" style="min-height:52px;padding:6px 16px;background:none;margin:0 0 4px"><span><b>${d[0]}</b></span><b style="color:${Q[d[1]][0]}">${d[1]}</b>${round(d[1], 30, 5)}</button>`).join('')}</div>`, (el) => {
  const show = (d, i, first) => {
    $('#dtop', el).innerHTML = `<div class="sh"><div><h2 style="font-size:32px;font-weight:900;color:${Q[d[1]][0]}">${d[1]}</h2><span class="sub">${d[0]}</span></div>${round(d[1], 62, 8)}</div><div class="facts"><div><span class="sub">Sleep</span><b>${d[2]}</b></div><div><span class="sub">Stress</span><b>${d[3]}</b></div></div>`;
    const a = $('#dtop .arc', el), c = +a.dataset.c, s = new Spring(0, .7, .6).go(+a.dataset.q); wake(body([s], () => a.setAttribute('stroke-dasharray', `${c * clamp(s.x, 0, 1)} ${c}`)));
    $$('#dl .row', el).forEach((r, j) => { r.style.background = i === j ? '#3B4340' : 'none'; }); if (!first) { bump($('h2', el), .86, .5); buzz('Tick'); }
  };
  show(DAYS[0], 0, true); pick(DAYS, (d, i) => show(d, i))(el); $('#dl', el).style.maxHeight = Math.min(330, phone.clientHeight - 320) + 'px';
});

/* Food and Exercises */
const FOOD = [['Banana', 105], ['Greek yogurt', 150], ['Oatmeal', 210], ['Chicken and rice', 480]];
const kc = new Spring(820, .6, .75), kcB = body([kc], () => { $('#kc').textContent = Math.round(kc.x).toLocaleString('en-US'); });
$('#p-food').append(stack(FOOD.map(([n, c]) => { const r = make(`<button class="row"><span style="padding-left:8px"><b>${n}</b><span>${c} kcal</span></span><span class="dot" style="background:#FF9E6B2E;color:#FF9E6B;flex:none">${ic('plus', 22)}</span></button>`); r.onclick = () => { kc.go(kc.to + c); wake(kcB); foodDay(); bump($('.dot', r), .5); const h = note('food', '#FF9E6B', n, `${c} kcal, Breakfast`, () => { kc.go(kc.to - c); wake(kcB); foodDay(); }, () => { kc.go(kc.to + c); wake(kcB); foodDay(); }); say({ i: 'food', c: '#FF9E6B', t: 'Added to Breakfast', l: `${n}, ${c} kcal`, f: 'Landing', act: 'Undo', sw: 'small', do: () => { h.off || flip(h); buzz('Tick'); } }); }; return r; })));


