# 2AM ORBIT

A fan site for video games of every era and cult anime, set in a late-night video rental shop from around 2000.

Open `index.html` in a browser, or serve the folder with `python3 -m http.server`. There is no build step.

## Sections

- **Counter** (home): a 3D view into the shop on a curved CRT. Vektor, a robot, loops a 16-beat DJ routine and follows the shop radio's tempo while it plays. Boxes on the shelves open their review.
- **Channel**: six shows on a half-hour schedule that follows the visitor's clock. They are made from the reviews, essays, photos and our own pixel demos. No game or anime footage is used.
- **Reviews**: 36 real releases from 1972 to 2024 with original box art. Filter, search, sort, pick a decade, turn a box around and rent it. Fourteen have links to official pages, trailers or soundtracks.
- **Essays**: long reads with chapters and sources. Visitors send them in; nothing appears until the owner approves it.
- **News**: sourced translation news and shop notices.
- **Boards**: eleven of them, with replies, `>greentext`, `>>quotes`, `name#secret` tripcodes, `[spoiler]` tags, a catalog, a 15-second posting limit and a Report button. Starter threads are written by the shop and marked "Shop thread".
- **Creator of the week**: nominations need a link to the creator's own page and their permission. The creators shown are made-up examples.
- **House rules**: terms, privacy, takedown requests and photo credits.
- **Back room** (owner only): approve essays, handle reports and takedowns, read nominations.

Keys 1 to 7 switch sections. The radio generates lofi in the browser and uses no audio files.

## Files

| File | What it does |
| --- | --- |
| `js/data.js` | All content: reviews, news, bumps, boards, creators, colour schemes |
| `js/programmes.js` | The shop's essays, the shows and schedule, cheat codes and hardware photos |
| `js/channel.js` | The channel, its guide and the pixel demos |
| `js/essays.js` | Essay list, reader, submission form and the back room |
| `js/desk.js` | Private slips to the owner, reports, takedowns and the age tick |
| `img/` | Hardware photos from Wikimedia Commons |
| `js/covers.js` | Draws the box art on canvas, for the pages and the 3D shop |
| `js/dj.js` | The 3D shop, Vektor and the CRT shader (three.js r128) |
| `js/store.js` | Shelves, the case view and rentals |
| `js/boards.js`, `js/radio.js`, `js/palette.js`, `js/app.js` | Boards, radio, colour schemes, everything else |

A new review needs a drawing in `covers.js`; until it has one, it reuses an existing cover.

## Colour

The five schemes, and the colours on every cover, come from Sanzo Wada's *A Dictionary of Color Combinations*. Hex values are from github.com/mattdesl/dictionary-of-colour-combinations. Change the scheme in the footer.

## Photos

Each photo's author, licence and source page are in `ORBIT.photos`. Some are Creative Commons and need their credit, so keep the list on the house rules page. Only add a photo after checking its licence.

## Storage

Rentals, visits and the chosen scheme are saved in the browser. As a hosted Claude artifact with the `db` and `user` capabilities:

| Collection | Who can read | Who can write |
| --- | --- | --- |
| `posts` | everyone with access | everyone with access |
| `essays` | everyone with access | owner |
| `essaydesk`, `nomdesk`, `reportdesk` | owner, and each sender their own | owner, and each sender their own |

Anywhere else, everything stays in the visitor's own browser until you connect a backend.

The "Remove" button only appears for the owner, but the database itself lets any visitor write to `posts`. That is fine for people you know, and not for the public.

## Before opening it to strangers

- Move it to a host with accounts and server-side moderation.
- Set `contact` in `js/data.js` to an address made for the site.
- Register a DMCA agent with the US Copyright Office, and renew it every three years.
- Have a lawyer read the house rules. They are a starting point and not legal advice.
