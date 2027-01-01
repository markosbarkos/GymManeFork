/* the bell */
const bell = $('#bell'), bellArt = $('svg', bell), dotEl = $('#bdot');
const swing = new Spring(0, .5, .13), dotS = new Spring(0, .5, .62), push = new Spring(0, .42, .5); let pushTo = [0, 0];
const bellBody = body([swing, dotS, push], () => { bellArt.style.rotate = swing.x + 'deg'; bellArt.style.translate = `${pushTo[0] * push.x}px ${pushTo[1] * push.x}px`; dotEl.style.scale = Math.max(0, dotS.x); });
const ring = (hard = 1) => { swing.v += 620 * hard; wake(bellBody); };
let news = [
  { k: 'course', fresh: true, day: 'Today' },
  { k: 'photo', fresh: false, day: 'Yesterday' },
];
let dotColor = '#3DDC84'; const paintDot = (c) => { dotColor = c; dotEl.style.background = c; };
const arrived = (k) => { const i = Math.max(0, news.findIndex((n) => n.k === k)); news.forEach((n, j) => { if (j >= i) n.air = false; }); };
const showDot = (jump) => { const first = news.find((n) => n.fresh && !n.air), any = !!first; if (first && !owner) paintDot(K[first.k].c); if (jump && any && !dotS.to) dotS.x = .2; dotS.go(any ? 1 : 0); bell.setAttribute('aria-label', any ? 'Notifications, new' : 'Notifications'); wake(bellBody); };

