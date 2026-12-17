// 2AM ORBIT — site content. Edit these arrays to change what shows on the page.
// Reviews are the station's own opinions. News items are station dispatches.
window.ORBIT = {

  // Palettes taken from Sanzo Wada's "A Dictionary of Color Combinations"
  // (配色総鑑, Haishoku Soukan, 1930s; reissued by Seigensha). Hex values from
  // the open digitization at github.com/mattdesl/dictionary-of-colour-combinations.
  // "from" lists the book's colours for that combination; the other values are
  // darker or lighter mixes of them so text stays readable.
  palettes: [
    { id: "broadcast", name: "Broadcast", combo: 295,
      from: [["Dull Violet Black", "#1e0e3f"], ["Blue", "#006eb8"], ["Yellow", "#fff200"], ["Cream Yellow", "#fdbf68"]],
      v: { void: "#12082a", panel: "#1e0e3f", line: "#3a2d6b", pri: "#fff200", onPri: "#1e0e3f", sec: "#006eb8", onSec: "#ffffff", hi: "#fdbf68", ink: "#fdf3d8", dim: "#a99cc8" } },
    { id: "latenight", name: "Late Show", combo: 232,
      from: [["Deep Indigo", "#051230"], ["Carmine", "#cc1236"], ["Pinkish Cinnamon", "#eeb480"]],
      v: { void: "#030b1f", panel: "#0c1d45", line: "#23366a", pri: "#eeb480", onPri: "#051230", sec: "#cc1236", onSec: "#ffffff", hi: "#ffd9b8", ink: "#fbeee2", dim: "#9aa6c6" } },
    { id: "arcade", name: "Cotinga Night", combo: 253,
      from: [["Cotinga Purple", "#501345"], ["Slate Color", "#34454c"], ["Apricot Orange", "#f68c50"], ["Lemon Yellow", "#f8ed43"]],
      v: { void: "#1f0719", panel: "#34454c", line: "#4d6670", pri: "#f8ed43", onPri: "#501345", sec: "#f68c50", onSec: "#1f0719", hi: "#fbd2b4", ink: "#fff6e8", dim: "#b39aa8" } },
    { id: "phosphor", name: "Phosphor", combo: 340,
      from: [["Black", "#111314"], ["Sea Green", "#00b49b"], ["Peach Red", "#f15a30"], ["Neutral Gray", "#b6bfc1"]],
      v: { void: "#0b0d0e", panel: "#1b2022", line: "#34413f", pri: "#00b49b", onPri: "#111314", sec: "#f15a30", onSec: "#111314", hi: "#b6bfc1", ink: "#e6ece9", dim: "#8a9496" } },
    { id: "venice", name: "Venice Tape", combo: 189,
      from: [["Deep Slate Olive", "#253122"], ["Venice Green", "#62c6bf"], ["Lemon Yellow", "#f8ed43"]],
      v: { void: "#141b12", panel: "#253122", line: "#3e5238", pri: "#62c6bf", onPri: "#141b12", sec: "#f8ed43", onSec: "#253122", hi: "#c9eeea", ink: "#eef3e4", dim: "#9aab95" } }
  ],

  reviews: [
    {
      kind: "game", title: "Mizzurna Falls", sub: "PlayStation · 1998 · Human Entertainment · Japan only",
      score: "9.0", motif: "snow", wada: 190, c: ["#111314", "#ebd3a2", "#d96629"],
      verdict: "A whole snowed-in town that keeps its own schedule, years before that was normal.",
      body: [
        "You play a high-school kid in a small Colorado mountain town after a classmate goes missing. The townsfolk walk their own routes on their own clocks, and if you are not standing in the diner at the right hour you miss the conversation for good.",
        "The driving handles like a shopping cart on ice and the menus are a fight. None of that matters once the fog rolls in over the lake at dusk. A fan translation exists; play it with a notebook next to you."
      ], tags: ["mystery", "open town", "import"]
    },
    {
      kind: "game", title: "moon: Remix RPG Adventure", sub: "PlayStation · 1997 · Love-de-Lic",
      score: "9.5", motif: "moon", wada: 295, c: ["#1e0e3f", "#fff200", "#006eb8"],
      verdict: "The anti-RPG. You follow a hero around and clean up the mess he leaves.",
      body: [
        "A kid gets pulled into the RPG he was playing, only he's not the hero. The hero is a sword-swinging menace who murders every cute monster he meets. Your job is to release their souls and help the townspeople, and you level up on love instead of experience points.",
        "It finally got an official English release in 2020. The soundtrack is a pile of strange indie records you pick up and swap out, and it's the best thing about the game."
      ], tags: ["anti-rpg", "love-de-lic", "cult"]
    },
    {
      kind: "game", title: "LSD: Dream Emulator", sub: "PlayStation · 1998 · Asmik Ace",
      score: "8.0", motif: "spiral", wada: 253, c: ["#501345", "#f8ed43", "#f68c50"],
      verdict: "Not really a game. A dream diary you can walk into, and it remembers you.",
      body: [
        "Built from an artist's ten-year dream journal. You walk, you touch a wall, you are somewhere else. The game quietly charts whether your dreams are getting upper or downer, static or dynamic.",
        "Play it at 2am with the lights off. Play it once at noon and it falls apart. That's what it's for."
      ], tags: ["dream", "experimental", "import"]
    },
    {
      kind: "game", title: "Incredible Crisis", sub: "PlayStation · 1999 · Polygon Magic",
      score: "8.5", motif: "burst", wada: 298, c: ["#111314", "#f8ed43", "#f15a30"],
      verdict: "One family's terrible day, told through a pile of minigames.",
      body: [
        "A salaryman, his wife, their daughter and grandma each have the worst afternoon in the city's history. Boulders, ambulance trolleys, a rhythm-based massage and a ferris wheel that has gone rogue.",
        "It gets a bit tiring in the middle stretch. Then the ending shows up and justifies all of it."
      ], tags: ["minigames", "comedy", "ps1"]
    },
    {
      kind: "game", title: "Gitaroo Man", sub: "PlayStation 2 · 2001 · iNiS / Koei",
      score: "9.0", motif: "wave", wada: 232, c: ["#051230", "#eeb480", "#cc1236"],
      verdict: "A rhythm game with real feelings and a space-shark boss fight.",
      body: [
        "U-1 is a nobody kid with a talking dog. Then a living guitar makes him the last of a warrior bloodline. Each stage is a duel against a different band, and every one of them has its own genre.",
        "The difficulty spike in the back half is brutal. The love song stage is still worth getting to."
      ], tags: ["rhythm", "ps2", "space"]
    },
    {
      kind: "game", title: "Mister Mosquito", sub: "PlayStation 2 · 2001 · Zoom",
      score: "7.5", motif: "grid", wada: 189, c: ["#253122", "#62c6bf", "#f8ed43"],
      verdict: "You are a mosquito. You must drink a family's blood before summer ends.",
      body: [
        "One house, one family, one very small protagonist. Find a weak spot, stab in slowly, drain carefully. If you go too fast they notice, and the swatting starts.",
        "The camera never really settles down. But the premise alone earns it a spot on the shelf."
      ], tags: ["weird", "ps2", "summer"]
    },
    {
      kind: "anime", title: "Haibane Renmei", sub: "TV · 2002 · 13 episodes · Yoshitoshi ABe",
      score: "9.5", motif: "halo", wada: 229, c: ["#253122", "#f3a257", "#b6bfc1"],
      verdict: "A quiet story about grief, set in a walled town of small kindnesses.",
      body: [
        "Rakka wakes up inside a giant cocoon with no memory, grows a pair of ash-grey wings, and gets a halo. The town has rules nobody explains, and nobody is allowed to leave through the wall.",
        "The first half feels slow on purpose. The second half shows you why the pacing was the point. Bring tissues."
      ], tags: ["iyashikei", "mystery", "abe"]
    },
    {
      kind: "anime", title: "Boogiepop Phantom", sub: "TV · 2000 · 12 episodes · Madhouse",
      score: "8.0", motif: "pillar", wada: 288, c: ["#111314", "#f99d1b", "#7a4456"],
      verdict: "Sepia horror told out of order, with a column of light over the city.",
      body: [
        "A month after a pillar of light shoots up from the city, kids start disappearing. Each episode follows somebody else, and the timeline only comes together at the end.",
        "It's washed out and grainy and it hums. Read the light novel first if you want a map. Skip it if you'd rather be lost."
      ], tags: ["horror", "nonlinear", "madhouse"]
    },
    {
      kind: "anime", title: "Kino's Journey", sub: "TV · 2003 · 13 episodes · A.C.G.T",
      score: "9.0", motif: "road", wada: 149, c: ["#112f2c", "#d6b43e", "#f37420"],
      verdict: "A traveler and a talking motorrad, three days in every country, no more.",
      body: [
        "Every episode is a new country with its own strange logic. A land where people read minds. A land that moves. A land that votes on everything.",
        "It never preaches. It just watches, the same way Kino does, and that's why it lands so hard."
      ], tags: ["episodic", "travel", "philosophy"]
    },
    {
      kind: "anime", title: "Texhnolyze", sub: "TV · 2003 · 22 episodes · Madhouse",
      score: "8.5", motif: "rain", wada: 340, c: ["#111314", "#00b49b", "#f15a30"],
      verdict: "The bleakest thing on this list. Almost no dialogue at the start, and then a city falls apart.",
      body: [
        "An underground city run by gangs, where people swap lost limbs for machine parts. The first episode barely speaks. Plenty of viewers bail. Stay.",
        "Same producer team as Lain, and you can feel it. Every frame looks like it got left out in the rain."
      ], tags: ["cyberpunk", "slow burn", "madhouse"]
    },
    {
      kind: "anime", title: "Mind Game", sub: "Film · 2004 · Masaaki Yuasa · Studio 4°C",
      score: "10", motif: "burst", wada: 265, c: ["#1e0e3f", "#ffdd00", "#d46d7a"],
      verdict: "The most alive anime ever made. Watch it before you watch anything else on here.",
      body: [
        "A loser gets shot by a yakuza, argues with God, runs back to life, and ends up living inside a whale. Every scene changes art style, sometimes mid-line.",
        "It plays like the director dumped out his entire sketchbook at once, and somehow it ends up being about wanting to live."
      ], tags: ["yuasa", "film", "experimental"]
    },
    {
      kind: "anime", title: "Serial Experiments Lain", sub: "TV · 1998 · 13 episodes · Triangle Staff",
      score: "9.0", motif: "wires", wada: 307, c: ["#501345", "#b5b1d8", "#cc1236"],
      verdict: "Predicted the internet's mood twenty years early. The power lines still hum.",
      body: [
        "A shy girl gets a new computer after a classmate's suicide email arrives. Then the Wired starts bleeding into the real world.",
        "Not exactly undiscovered, but anyone who hangs around a site like this ends up here eventually. Present day. Present time."
      ], tags: ["cyber", "psychological", "classic"]
    }
  ],

  news: [
    { date: "2026-12-17", title: "Transmission online", body: "2AM ORBIT is broadcasting. Reviews, boards, radio and the Creator of the Week are all running. Hang out, post, keep it lowercase.", tag: "station" },
    { date: "2026-12-16", title: "Four boards are open", body: "/jg/ for japanese games, /a/ for anime, /lo/ for beats and late-night music, /cw/ for creator talk. Rules are at the top of each board, and they're short.", tag: "boards" },
    { date: "2026-12-14", title: "Creator of the Week submissions are live", body: "Know a small artist, musician, modder or translator who deserves more eyes on their work? Submit them. You must credit them, and you must have their permission. No exceptions, and no reposting stolen art.", tag: "creators" },
    { date: "2026-12-12", title: "Radio gets a night mode", body: "The station radio is generated live in your browser: dusty keys, a lazy drum loop and vinyl crackle. No two loops are the same. Hit play in the bottom-right window.", tag: "radio" },
    { date: "2026-12-10", title: "Import shelf: what we're hunting", body: "On the list: more Japan-only PS1 oddities, Love-de-Lic's other weird experiments, and anything with a fan translation that nobody talks about. Leave tips in /jg/.", tag: "imports" },
    { date: "2026-12-08", title: "Review format, explained", body: "Scores run out of 10 and they're mostly vibes. We'd rather recommend one strange thing you'll remember than ten safe ones you won't.", tag: "station" }
  ],

  bumps: [
    "it's 2am. you should probably be asleep.\nwe're glad you're not.",
    "somewhere a crt is warming up.\nyou can hear it if you listen.",
    "your mom called.\nshe says the vcr is blinking 12:00 again.",
    "we tried to make a show about nothing.\nthen we realized that's just tuesday.",
    "remember when you had to wait\na whole week for the next episode?\nyeah. we liked that too.",
    "the signal is weak tonight.\nstay tuned anyway.",
    "if you're reading this,\nyou made it through another day.\nnice work.",
    "this bump is sponsored by\nthe snooze button.",
    "keep your ears open\nand your import discs scratch free.",
    "be kind on the boards.\nnobody likes a cruel anonymous.",
    "the tape you wanted is checked out.\nthe one next to it is better anyway.",
    "it's friday night. the new release wall is empty.\ngo to aisle 2. trust us.",
    "be kind. rewind.\nthat goes for people too."
  ],

  hostLines: [
    "STATION LOG: ALL SYSTEMS NOMINAL. VIEWER DETECTED.",
    "GREETINGS. I AM VEKTOR. I GUARD THE LATE-NIGHT SIGNAL.",
    "TONIGHT'S TRANSMISSION: STRANGE GAMES. QUIET ANIME. GOOD PEOPLE.",
    "REMINDER: CREDIT THE ARTIST. ALWAYS. THAT IS PROTOCOL.",
    "THE BOARDS ARE OPEN. SPEAK FREELY. SPEAK KINDLY.",
    "RADIO IS ONLINE. RECOMMENDED VOLUME: LOW. RECOMMENDED LIGHTS: OFF.",
    "THE TRANSMISSION ENDS WHEN YOU FALL ASLEEP. NOT BEFORE."
  ],

  ticker: "★ welcome to 2AM ORBIT ★ niche japanese games + anime, reviews + dispatches ★ boards: /jg/ /a/ /lo/ /cw/ ★ creator of the week: credit + permission required ★ best viewed at 800x600 in a dark room ★ press play on the radio ★ you are not alone out here ★",

  boards: [
    { id: "jg", name: "/jg/ - Japanese Games", desc: "imports, fan translations, forgotten consoles, games that never left japan.", rules: "no piracy links. say where you found a translation, credit the translator." },
    { id: "a", name: "/a/ - Anime", desc: "cult series, ova deep cuts, late-night broadcasts, the stuff nobody else watched.", rules: "spoiler warnings in the subject line. be nice to newcomers." },
    { id: "lo", name: "/lo/ - Lofi & Late Night", desc: "beats, city pop, vgm rips, what you're listening to at 2am.", rules: "post the artist name with every track. support people's real pages." },
    { id: "cw", name: "/cw/ - Creators", desc: "artists, musicians, modders, translators, zine makers. share the people you love.", rules: "credit + permission or the post goes. no reposting art without a source." }
  ],

  // Starter threads shown when a board is empty. They're station examples, marked in the UI.
  seedThreads: {
    jg: [
      { sub: "japan-only ps1 games that deserve a translation", name: "Anonymous", text: "starting a list.\n>mizzurna falls (done, finally)\n>boku no natsuyasumi\nwhat else is out there", replies: ["the moon soundtrack alone is worth a whole thread", ">>1 boku no natsuyasumi is pure august. bugs, ponds, sunburn."] },
      { sub: "post the game that rewired your brain", name: "Anonymous", text: "mine was lsd dream emulator at 13. haven't been the same since.", replies: ["gitaroo man. the love song stage. that's all i have to say."] }
    ],
    a: [
      { sub: "comfy late-night watches", name: "Anonymous", text: "need something quiet. no fights, no harem stuff.\nalready seen haibane renmei.", replies: ["kino's journey. one country per episode, perfect bedtime length", "mushishi if you haven't"] }
    ],
    lo: [
      { sub: "what's playing right now", name: "Anonymous", text: "post your current track + the artist. go.", replies: ["the station radio on loop tbh"] }
    ],
    cw: [
      { sub: "how creator of the week works", name: "VEKTOR", trip: "!!station", text: "1. find someone small who makes cool stuff\n2. ask them if it's ok to feature them\n3. submit with a link to their own page\nthat's it. no permission, no feature.", replies: [] }
    ]
  },

  // Example entries so the section isn't empty. These are fictional placeholders, not real people.
  creatorOfWeek: {
    handle: "pixel_wren",
    craft: "pixel artist · tiny looping scenes of rainy train stations",
    why: "Every piece looks like a screenshot from a ps1 game that never existed. Sixteen colours, endless mood.",
    submittedBy: "Anonymous from /cw/",
    permission: "Creator agreed to be featured",
    link: "#creator"
  },
  hall: [
    { week: "wk 49", handle: "cassette_kaiju", craft: "lofi beat tapes sampled from old anime eyecatches" },
    { week: "wk 48", handle: "mothlight_tl", craft: "fan translator, one forgotten sega saturn novel at a time" },
    { week: "wk 47", handle: "dot_dot_drift", craft: "papercraft models of retro consoles" },
    { week: "wk 46", handle: "neon_ume", craft: "zine maker, hand-drawn guides to obscure rpgs" }
  ]
};
