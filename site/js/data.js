// 2AM ORBIT — site content. Edit these arrays to change what shows on the page.
// Reviews are the station's own opinions. News items are station dispatches.
window.ORBIT = {

  // Palettes taken from Sanzo Wada's "A Dictionary of Color Combinations"
  // (配色総鑑, Haishoku Soukan, 1930s; reissued by Seigensha). Hex values from
  // the open digitization at github.com/mattdesl/dictionary-of-colour-combinations.
  // "from" lists the book's colours for that combination; the other values are
  // darker or lighter mixes of them so text stays readable.
  // Roles: night = the dark, wall = page ground, paper = cards, ink = text on paper,
  // pri = the shop sign and buttons, hi = small accents.
  palettes: [
    { id: "broadcast", name: "Broadcast", combo: 295,
      from: [["Dull Violet Black", "#1e0e3f"], ["Blue", "#006eb8"], ["Yellow", "#fff200"], ["Cream Yellow", "#fdbf68"]],
      v: { night: "#1e0e3f", wall: "#006eb8", onWall: "#ffffff", paper: "#fdf3d8", ink: "#1e0e3f", pri: "#fff200", onPri: "#1e0e3f", hi: "#fdbf68" } },
    { id: "latenight", name: "Late Show", combo: 232,
      from: [["Deep Indigo", "#051230"], ["Carmine", "#cc1236"], ["Pinkish Cinnamon", "#eeb480"]],
      v: { night: "#051230", wall: "#cc1236", onWall: "#ffffff", paper: "#fbeadb", ink: "#051230", pri: "#eeb480", onPri: "#051230", hi: "#f7d3b0" } },
    { id: "arcade", name: "Cotinga Night", combo: 253,
      from: [["Cotinga Purple", "#501345"], ["Slate Color", "#34454c"], ["Apricot Orange", "#f68c50"], ["Lemon Yellow", "#f8ed43"]],
      v: { night: "#501345", wall: "#f68c50", onWall: "#2a0a24", paper: "#fff3dc", ink: "#40103a", pri: "#f8ed43", onPri: "#501345", hi: "#b9c8ce" } },
    { id: "phosphor", name: "Phosphor", combo: 340,
      from: [["Black", "#111314"], ["Sea Green", "#00b49b"], ["Peach Red", "#f15a30"], ["Neutral Gray", "#b6bfc1"]],
      v: { night: "#111314", wall: "#00b49b", onWall: "#111314", paper: "#e9edec", ink: "#111314", pri: "#f15a30", onPri: "#111314", hi: "#b6bfc1" } },
    { id: "venice", name: "Venice Tape", combo: 189,
      from: [["Deep Slate Olive", "#253122"], ["Venice Green", "#62c6bf"], ["Lemon Yellow", "#f8ed43"]],
      v: { night: "#253122", wall: "#62c6bf", onWall: "#1b2418", paper: "#f2f5e2", ink: "#253122", pri: "#f8ed43", onPri: "#253122", hi: "#c9eeea" } }
  ],

  reviews: [
    {
      kind: "game", title: "Mizzurna Falls", sub: "PlayStation · 1998 · Human Entertainment · Japan only",
      score: "9.0", wada: 190, c: ["#111314", "#ebd3a2", "#d96629"],
      verdict: "Everyone in this town has somewhere to be, and they'll go there without you.",
      body: [
        "You play a high-school kid in a small Colorado mountain town after a classmate goes missing. The townsfolk walk their own routes on their own clocks, and if you are not standing in the diner at the right hour you miss the conversation for good.",
        "The driving handles like a shopping cart on ice and the menus are a fight. None of that matters once the fog rolls in over the lake at dusk. A fan translation exists; play it with a notebook next to you."
      ], tags: ["mystery", "open town", "import"]
    },
    {
      kind: "game", title: "moon: Remix RPG Adventure", sub: "PlayStation · 1997 · Love-de-Lic",
      score: "9.5", wada: 295, c: ["#1e0e3f", "#fff200", "#006eb8"],
      verdict: "The hero kills everything he meets. You walk behind him and apologise.",
      body: [
        "A kid gets pulled into the RPG he was playing, only he's not the hero. The hero is a sword-swinging menace who murders every cute monster he meets. Your job is to release their souls and help the townspeople, and you level up on love instead of experience points.",
        "It finally got an official English release in 2020. The soundtrack is a pile of strange indie records you pick up and swap out, and it's the best thing about the game."
      ], tags: ["anti-rpg", "love-de-lic", "cult"]
    },
    {
      kind: "game", title: "LSD: Dream Emulator", sub: "PlayStation · 1998 · Asmik Ace",
      score: "8.0", wada: 253, c: ["#501345", "#f8ed43", "#f68c50"],
      verdict: "Touch a wall and you're somewhere else. That's the whole game and I've lost weekends to it.",
      body: [
        "Built from an artist's ten-year dream journal. You walk, you touch a wall, you are somewhere else. The game quietly charts whether your dreams are getting upper or downer, static or dynamic.",
        "Play it at 2am with the lights off. Play it once at noon and it falls apart. That's what it's for."
      ], tags: ["dream", "experimental", "import"]
    },
    {
      kind: "game", title: "Incredible Crisis", sub: "PlayStation · 1999 · Polygon Magic",
      score: "8.5", wada: 298, c: ["#111314", "#f8ed43", "#f15a30"],
      verdict: "Dad outruns a boulder at work. Everyone else's day is worse.",
      body: [
        "A salaryman, his wife, their daughter and grandma each have the worst afternoon in the city's history. Boulders, ambulance trolleys, a rhythm-based massage and a ferris wheel that has gone rogue.",
        "It gets a bit tiring in the middle stretch. Then the ending shows up and justifies all of it."
      ], tags: ["minigames", "comedy", "ps1"]
    },
    {
      kind: "game", title: "Gitaroo Man", sub: "PlayStation 2 · 2001 · iNiS / Koei",
      score: "9.0", wada: 232, c: ["#051230", "#eeb480", "#cc1236"],
      verdict: "You duel a funk-playing bee and then the game makes you cry on a beach.",
      body: [
        "U-1 is a nobody kid with a talking dog. Then a living guitar makes him the last of a warrior bloodline. Each stage is a duel against a different band, and every one of them has its own genre.",
        "The difficulty spike in the back half is brutal. The love song stage is still worth getting to."
      ], tags: ["rhythm", "ps2", "space"]
    },
    {
      kind: "game", title: "Mister Mosquito", sub: "PlayStation 2 · 2001 · Zoom",
      score: "7.5", wada: 189, c: ["#253122", "#62c6bf", "#f8ed43"],
      verdict: "You are a mosquito with one summer and one family to drink.",
      body: [
        "One house, one family, one very small protagonist. Find a weak spot, stab in slowly, drain carefully. If you go too fast they notice, and the swatting starts.",
        "The camera never really settles down. But the premise alone earns it a spot on the shelf."
      ], tags: ["weird", "ps2", "summer"]
    },
    {
      kind: "anime", title: "Haibane Renmei", sub: "TV · 2002 · 13 episodes · Yoshitoshi ABe",
      score: "9.5", wada: 229, c: ["#253122", "#f3a257", "#b6bfc1"],
      verdict: "Girls with wings and halos do chores in a walled town. It's about grief.",
      body: [
        "Rakka wakes up inside a giant cocoon with no memory, grows a pair of ash-grey wings, and gets a halo. The town has rules nobody explains, and nobody is allowed to leave through the wall.",
        "The first half feels slow on purpose. The second half shows you why the pacing was the point. Bring tissues."
      ], tags: ["iyashikei", "mystery", "abe"]
    },
    {
      kind: "anime", title: "Boogiepop Phantom", sub: "TV · 2000 · 12 episodes · Madhouse",
      score: "8.0", wada: 288, c: ["#111314", "#f99d1b", "#7a4456"],
      verdict: "Horror in brown and grey, told in the wrong order. Take notes or don't.",
      body: [
        "A month after a pillar of light shoots up from the city, kids start disappearing. Each episode follows somebody else, and the timeline only comes together at the end.",
        "It's washed out and grainy and it hums. Read the light novel first if you want a map. Skip it if you'd rather be lost."
      ], tags: ["horror", "nonlinear", "madhouse"]
    },
    {
      kind: "anime", title: "Kino's Journey", sub: "TV · 2003 · 13 episodes · A.C.G.T",
      score: "9.0", wada: 149, c: ["#112f2c", "#d6b43e", "#f37420"],
      verdict: "One traveler, one talking motorcycle, three days per country.",
      body: [
        "Every episode is a new country with its own strange logic. A land where people read minds. A land that moves. A land that votes on everything.",
        "It never preaches. It just watches, the same way Kino does, and that's why it lands so hard."
      ], tags: ["episodic", "travel", "philosophy"]
    },
    {
      kind: "anime", title: "Texhnolyze", sub: "TV · 2003 · 22 episodes · Madhouse",
      score: "8.5", wada: 340, c: ["#111314", "#00b49b", "#f15a30"],
      verdict: "Hardly a word spoken in episode one. By the end you'll miss the quiet.",
      body: [
        "An underground city run by gangs, where people swap lost limbs for machine parts. The first episode barely speaks. Plenty of viewers bail. Stay.",
        "Same producer team as Lain, and you can feel it. Every frame looks like it got left out in the rain."
      ], tags: ["cyberpunk", "slow burn", "madhouse"]
    },
    {
      kind: "anime", title: "Mind Game", sub: "Film · 2004 · Masaaki Yuasa · Studio 4°C",
      score: "10", wada: 265, c: ["#1e0e3f", "#ffdd00", "#d46d7a"],
      verdict: "A man argues with God, outruns him, and moves into a whale. Rent this first.",
      body: [
        "A loser gets shot by a yakuza, argues with God, runs back to life, and ends up living inside a whale. Every scene changes art style, sometimes mid-line.",
        "It plays like the director dumped out his entire sketchbook at once, and somehow it ends up being about wanting to live."
      ], tags: ["yuasa", "film", "experimental"]
    },
    {
      kind: "anime", title: "Serial Experiments Lain", sub: "TV · 1998 · 13 episodes · Triangle Staff",
      score: "9.0", wada: 307, c: ["#501345", "#b5b1d8", "#cc1236"],
      verdict: "A girl gets a computer in 1998 and it goes about how you'd expect now.",
      body: [
        "A shy girl gets a new computer after a classmate's suicide email arrives. Then the Wired starts bleeding into the real world.",
        "Not exactly undiscovered, but anyone who hangs around a site like this ends up here eventually. Present day. Present time."
      ], tags: ["cyber", "psychological", "classic"]
    }
  ],

  // Items with a "url" were checked against that page before being posted.
  news: [
    { date: "2026-12-17", tag: "Translations", title: "The White Witch patch is up to v1.2",
      body: "The Legend of Heroes III: The White Witch came out on PlayStation in Japan in 1998 and never left. Game Translate's English patch now covers all 16,355 script records, and v1.2 fixes a freeze during Chief Torita's scene. The team says its drafts are made with AI help, then checked and play-tested. You need your own copy of the disc.",
      url: "https://gametranslate.us/translations/legend-of-heroes-iii-english-patch/", src: "Game Translate" },
    { date: "2026-12-08", tag: "Translations", title: "AnEarth Fantasy Stories, in English on Saturn",
      body: "A free English patch for the Saturn RPG AnEarth Fantasy Stories: The First Volume. An update has already fixed a bug on the name-entry screen. Same team and same method as The White Witch, so the same AI note applies. Bring your own disc.",
      url: "https://gametranslate.us/translations/anearth-fantasy-stories-english-patch/", src: "Game Translate" },
    { date: "2026-10-05", tag: "Translations", title: "Snatcher's PS1 and Saturn versions can be played in English",
      body: "A translator called pepa released a patch for both ports, with subtitles for the voice acting. It started from a machine translation. After that the script was redone and nearly 11,000 lines were changed by hand. Free, and no disc images are included.",
      url: "https://www.brokenjoysticks.net/2026/10/05/snatchers-long-lost-saturn-and-ps1-ports-are-now-playable-in-english/", src: "Broken Joysticks" },
    { date: "2026-12-16", tag: "Shop", title: "Four boards are open", body: "/jg/ is for Japanese games, /a/ is for anime, /lo/ is for music and /cw/ is for creators. The rules are at the top of each one." },
    { date: "2026-12-14", tag: "Shop", title: "Nominate a creator", body: "Know someone small who makes great things? Ask them first, then fill in the slip on the creator page and link to their own site." },
    { date: "2026-12-10", tag: "Wanted", title: "Tapes we're looking for", body: "Japan-only PS1 games, anything else by Love-de-Lic, and translations nobody has written about. Leave a tip on /jg/." }
  ],

  bumps: [
    "it's 2am. you should probably be asleep.\nwe're glad you're not.",
    "your mom called.\nthe vcr is blinking 12:00 again.",
    "remember waiting a whole week\nfor the next episode?\n\nyou missed it. your brother was playing madden.",
    "this bump is sponsored by\nthe snooze button.",
    "the tape you wanted is checked out.\nit's been checked out since march.\n\nwe know who has it.",
    "somebody returned mind game\nwith a birthday party taped over it.\n\nit was a pretty good party.",
    "the robot is not for rent.\nplease stop asking.",
    "we counted the tapes tonight.\nthere's one extra.\nnobody wants to watch it."
  ],

  hostLines: [
    "Welcome in. I am Vektor. I work nights.",
    "You can pick up any box behind me.",
    "Please do not touch the left turntable.",
    "If a customer asks for something normal, I point at the door.",
    "Credit the artist. I check.",
    "Someone returned a tape in the freezer. I have questions.",
    "The radio is in the corner. Press play and I will follow it."
  ],

  boards: [
    { id: "jg", name: "/jg/ - Japanese Games", desc: "Imports, fan translations, dead consoles, and games that never left Japan.", rules: "No piracy links. Say where you found a translation, credit the translator." },
    { id: "a", name: "/a/ - Anime", desc: "Cult series, OVAs, and things that aired once at 1am.", rules: "Spoiler warnings in the subject line. Be nice to newcomers." },
    { id: "lo", name: "/lo/ - Lofi & Late Night", desc: "Beats, city pop, game soundtracks, and whatever you have on right now.", rules: "Post the artist name with every track. Support people's real pages." },
    { id: "cw", name: "/cw/ - Creators", desc: "Artists, musicians, modders, translators and zine makers worth knowing.", rules: "Credit + permission or the post goes. No reposting art without a source." }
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
    craft: "Pixel artist. Tiny looping scenes of rainy train stations",
    why: "Sixteen colours, and you can still tell which platform the last train left from.",
    submittedBy: "Anonymous from /cw/",
    permission: "Creator agreed to be featured",
    link: "#creator"
  },
  hall: [
    { week: "wk 49", handle: "cassette_kaiju", craft: "lofi beat tapes sampled from old anime eyecatches" },
    { week: "wk 48", handle: "mothlight_tl", craft: "fan translator, one forgotten Saturn novel at a time" },
    { week: "wk 47", handle: "dot_dot_drift", craft: "papercraft models of retro consoles" },
    { week: "wk 46", handle: "neon_ume", craft: "zine maker, hand-drawn guides to obscure RPGs" }
  ]
};
