# 2AM ORBIT

A late-90s / early-2000s fan site for niche Japanese games and cult anime, built in the style of a late-night anime block.

Open `index.html` in a browser, or serve the folder: `python3 -m http.server`.

## What's in it

- **Home**: an ON AIR hero with VEKTOR, the station's robot host, DJing in 3D (three.js, toon-shaded) on a curved CRT TV. He loops a 16-beat routine (scratching, crossfader, headphone check, hands up for the drop) and follows ORBIT FM's tempo while it plays. Also on Home: black lowercase bumper cards, a featured review that changes daily, dispatches, a schedule and a guestbook.
- **The Shelves** (reviews): a video rental store. 12 real releases (6 games, 6 anime) stand as tape spines in aisles under hanging signs, with a face-out Staff Picks wall. Pull a tape to open its case: front cover, review on the back, rating sticker, barcode and a rent button. Rentals last three nights (saved in the browser), and returning one makes you rewind it first.
- **Staff pick** shelf card on Home, handwritten by VEKTOR, plus a neon OPEN 'TIL 2AM sign, a Your Rentals box and arcade carpet in the footer.
- **Corkboard** (news): store news pinned up as paper flyers.
- **Boards**: chan-style anonymous boards (`/jg/`, `/a/`, `/lo/`, `/cw/`) with threads, replies, `>greentext`, `>>quotes`, `name#secret` tripcodes and 15 s flood control.
- **Creator of the Week**: a night-drop nomination form that requires credit (a link to the creator's own page) and permission. Nominations wait in a moderation queue.
- **ORBIT FM**: a lofi radio generated live with Web Audio (keys, bass, swung drums, vinyl crackle). It has three channels and no audio files.
- **Colour schemes** from Sanzo Wada's *A Dictionary of Color Combinations* (配色総鑑). Pick one with the TINT swatches in the nav. Every review cover also uses a Wada combination, with its number shown. Hex values come from github.com/mattdesl/dictionary-of-colour-combinations.
- Curved CRT glass over the whole page (rounded tube corners, glare, a rolling bar, colour fringing, flicker, grain), plus a CRT shader on the 3D screen. Also: scanlines, VHS noise, RGB-split glitches, screen tearing, a cursor trail, a webring and an under-construction sign. Effects turn off under `prefers-reduced-motion`.

## Street, channels and motion

- The header is a storefront on a rainy street at night: a skyline with lit windows, a moon, a lightbox sign, an awning, the TV in the window, a door, posters and a shelf seen through the glass, and a chalkboard sign out front. Layers drift with the pointer, and with scrolling where scroll-driven animations are supported.
- Sections are TV channels. Number keys 1 to 5 change channel, a VCR on-screen display shows which one, and browsers that support view transitions play a CRT switch-off/switch-on effect.
- A VCR tape counter in the corner runs as you scroll (FF and REW).
- Boxes, shelves, flyers and threads rise in as they scroll into view, using `animation-timeline: view()` inside `@supports` so other browsers just show them.
- Shelves have search and sort. Opening a tape shows a 3D clamshell box you can drag or turn with the arrow keys.
- Boards have an Index and a Catalog view.

## Data and storage

- Content lives in `js/data.js`. Edit the arrays to add reviews, news, bumps or boards.
- When the page runs as a hosted Claude artifact with the `db` capability, board posts (`posts` collection) and nominations (`submissions` collection) are shared between visitors. Anywhere else they're saved in the visitor's own browser (`localStorage`), so posts don't reach other people until you connect a real backend.
- The featured creator and the Hall of Past Weeks are fictional placeholders. Replace them with real, approved nominations.
