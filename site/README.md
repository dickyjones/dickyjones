# 2AM ORBIT

A fan site for niche Japanese games and cult anime, set in a late-night video rental shop from around 2000.

Open `index.html` in a browser, or serve the folder with `python3 -m http.server`. There is no build step.

## Sections

- **Counter** (home): a 3D view into the shop on a curved CRT. Vektor, a robot, loops a 16-beat DJ routine and follows the shop radio's tempo while it plays. Boxes on the shelves behind him open their review. Below are a daily pick, a black bump card, news, boards and rentals.
- **Reviews**: 24 real releases with original box art. Filter, search and sort the shelves, turn a box around in 3D, and rent it for three nights.
- **News**: sourced translation news and shop notices.
- **Boards**: `/jg/`, `/a/`, `/lo/` and `/cw/`, with threads, replies, `>greentext`, `>>quotes`, `name#secret` tripcodes, `[spoiler]` tags, (You) and (OP) marks, backlinks, a catalog and a 15-second posting limit. Starter threads are written by the shop and marked "Shop thread"; they live in `js/data.js`.
- **Creator of the week**: nominations need a link to the creator's own page and their permission. The creators shown are made-up examples.

Keys 1 to 5 switch sections. The radio generates lofi in the browser with Web Audio and uses no audio files.

## Files

| File | What it does |
| --- | --- |
| `js/data.js` | All content: reviews, news, bumps, boards, creators, colour schemes |
| `js/covers.js` | Draws the box art on canvas, for the pages and the 3D shop |
| `js/dj.js` | The 3D shop, Vektor and the CRT shader (three.js r128) |
| `js/store.js` | Shelves, the case view and rentals |
| `js/boards.js`, `js/radio.js`, `js/palette.js`, `js/app.js` | Boards, radio, colour schemes, everything else |

A new review needs a drawing in `covers.js`; until it has one, it reuses an existing cover.

## Colour

The five schemes, and the colours on every cover, come from Sanzo Wada's *A Dictionary of Color Combinations*. Hex values are from github.com/mattdesl/dictionary-of-colour-combinations. Change the scheme in the footer.

## Storage

Rentals, visits and the chosen scheme are saved in the browser. As a hosted Claude artifact with the `db` capability, posts and nominations are shared between visitors. Anywhere else they stay in the visitor's own browser until you connect a backend.
