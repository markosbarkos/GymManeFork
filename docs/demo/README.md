# The demo: how the app should look and move

Approved by the owner on 2027-01-01: "I love this UI. Make this the standard, high priority." **Nothing of it is in the app yet.** It is built after the owner has tested 1.2.0 ([NEXT_UPDATES.md](../NEXT_UPDATES.md), items 2, 3 and 24).

![Home, Your course, Profile, nights in a row](standard.webp)

| File | What it is |
|---|---|
| [`source.html`](source.html) with [`img/`](img/) | **the demo of the whole app** (newest: 2027-01-02): all pages, sheets and questions, more than 300 of them. Download the folder and open `source.html` in a browser. `index.html` only leads there |
| [`build/`](build/) | the same in parts: `src/base` (bell, pop-ups, Home, course, profile, bar), `src/kit` (the parts every page is made of), `src/areas` (one folder for each part of the app). `python3 build.py out` puts it together |
| [`KIT.md`](KIT.md) | the rules: colours, parts, movement, pop-ups, bell |
| `check-motion.js`, `check-motion.py` | the animation checker: runs the pop-up in steps of 1/120 s, reads place, size, colour and opacity at each step, takes pictures and names every jump. `node check-motion.js now` (needs Playwright), then `python3 check-motion.py now` |
| [`sounds/`](sounds/) | the owner's finished sounds as WAV, ready for the app |
| [`awards/`](awards/) | the 38 pictures of the achievements, ready for the app: 25 made by the owner, 13 from the app's own exercises ([all in one picture](awards.webp)) |
| [`standard.webp`](standard.webp) | four pages of it |

**How to use it**
- The rules made from it are in [DESIGN_SYSTEM.md](../DESIGN_SYSTEM.md), section 1a. Where the two differ, the demo wins.
- Take colours, sizes, icons and springs from `source.html`, do not guess them.
- Fixes to the look go into the demo first. The owner looks at it, then the app follows.
- **The app has to be exactly the same as this demo** (the owner on 2027-01-01, then about the version of commit `e7f93a7`; since then it has grown to the whole app and every wish of the owner goes into it first). Before it is handed over, both are compared page by page, and the movements step by step with the checker.
- The numbers and names in it are examples, nobody's real data.
