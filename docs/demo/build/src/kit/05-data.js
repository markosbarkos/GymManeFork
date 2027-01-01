/* ---- kit: what the pages show. MOVES: {id, n (name), m (muscle), s (others), e (things needed), d (how hard), steps, img}, FOODS: {id, n, k (kcal for 100 g), p, c, f, cat, g (one piece), why, img}, DISHES: {id, n, kind, min, items, steps, why} */
const MOVES = @MOVES@.map(([id, n, m, s, e, d, steps]) => ({ id, n, m, s, e, d, steps, img: 'x-' + id })), moveOf = (n) => MOVES.find((m) => m.n === n || m.id === n);
const FOODS = @FOODS@.map(([id, n, k, p, c, f, cat, g, why]) => ({ id, n, k, p, c, f, cat, g, why, img: 'f-' + id })), foodOf = (id) => FOODS.find((f) => f.id === id || f.n === id);
const DISHES = @DISHES@.map(([id, n, kind, min, items, steps, why]) => ({ id, n, kind, min, items, steps, why }));
const BODY = @BODY@, MUSCLE = { biceps: 'Biceps', forearm: 'Forearms', chest: 'Chest', triceps: 'Triceps', abdomen: 'Abs', obliques: 'Obliques', quads: 'Quads', shoulders: 'Shoulders', calves: 'Calves', trapezius: 'Traps', back: 'Back', lowerback: 'Lower back', hamstrings: 'Hamstrings', glutes: 'Glutes' };
/* drawings that move: LIVE[id] is a picture that plays by itself */
const LIVE = { EIeI8Vf: 1, I4hDWkc: 1, eZyBC3j: 1, 'glute-bridge': 1, lBDjFxJ: 1, 'plank-hold': 1, yn8yg1r: 1 }, liveOf = (id) => (LIVE[id] && !still.matches ? 'live-' + id : 'x-' + id);
