/* history */
let past = [], count = 0;
const note = (i, c, t, l, undo, redo, day = 'Today') => { const h = { id: ++count, i, c, t, l, undo, redo, day, off: false }; past.unshift(h); return h; };
const flip = (h) => { h.off = !h.off; (h.off ? h.undo : h.redo)(); };
const word = (h) => `<span class="un">${ic(h.off ? 'redo' : 'undo', 18)}${h.off ? 'Redo' : 'Undo'}</span>`;
const pair = (left, id, on, can = true) => `<div class="join pair"><button id="${id}"${can ? '' : ' disabled'}>${left}</button><button id="hist" aria-label="History" aria-pressed="${on}">${ic('hist', 22)}</button></div>`;
const history = () => [head('History', pair('Undo last', 'last', true, past.some((h) => !h.off))) + `<div class="body">${['Today', 'Yesterday'].filter((d) => past.some((h) => h.day === d)).map((d) => `<div class="lab" data-in>${d}</div><div class="stack">${past.filter((h) => h.day === d).map((h) => `<div class="row${h.off ? ' off' : ''}" data-h="${h.id}" data-in>${dot(h)}<span><b>${h.t}</b><span>${h.l}</span></span><button class="sm" aria-label="${h.off ? 'Redo' : 'Undo'}: ${h.t}">${word(h)}</button></div>`).join('')}</div>`).join('')}</div>`, (el, s) => {
  const show = (h) => { const r = $(`[data-h="${h.id}"]`, el); if (!r) return; const b = $('.sm', r); r.classList.toggle('off', h.off); b.innerHTML = word(h); b.setAttribute('aria-label', (h.off ? 'Redo: ' : 'Undo: ') + h.t); bump($('.dot', r), .55); bump($('.un svg', r), .5); $('#last', el).disabled = !past.some((x) => !x.off); buzz('Set done'); };
  past.forEach((h) => { const b = $(`[data-h="${h.id}"] .sm`, el); if (b) b.onclick = () => { flip(h); show(h); }; });
  $('#last', el).onclick = () => { const h = past.find((x) => !x.off); if (h) { flip(h); show(h); const at = $(`[data-h="${h.id}"]`, el); if (!at) return; const q = $('.body', el), g = at.getBoundingClientRect(), a = q.getBoundingClientRect(); if (g.top < a.top || g.bottom > a.bottom) q.scrollBy({ top: g.top - a.top - 60, behavior: 'smooth' }); } };
  $('#hist', el).onclick = () => s.turn(...inbox());
}];

