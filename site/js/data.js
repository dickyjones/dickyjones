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
    },
    {
      kind: "game", title: "Boku no Natsuyasumi", sub: "PlayStation · 2000 · Millennium Kitchen · Japan only",
      score: "9.0", wada: 284, c: ["#004f46", "#ffdd00", "#e2625e", "#00b49b"],
      verdict: "It's August. You're nine. There is nothing to do and it's wonderful.",
      body: [
        "Your parents drop you at your aunt and uncle's house in the country for a month. You catch beetles, fly a kite, eat dinner with the family and write it all down in a picture diary before bed. Then the next day happens.",
        "Every screen is a painted background with cicadas on top. Nothing bad is coming for you except the end of the month, and that turns out to be plenty. The sequel has a very good English patch if you can't read this one."
      ], tags: ["summer", "slow", "import"]
    },
    {
      kind: "game", title: "Vib-Ribbon", sub: "PlayStation · 1999 · NanaOn-Sha",
      score: "9.0", wada: 221, c: ["#111314", "#b6bfc1", "#a62c37"],
      verdict: "A rabbit made of six lines walks along your CD collection.",
      body: [
        "The whole game loads into memory, so you can take the disc out and put in any music CD you own. It listens to the song and draws the obstacle course from it. Loops, pits, blocks, waves, and combinations of those when the music gets rude.",
        "Miss too many and Vibri devolves into a frog, then a worm. Slow songs are a stroll. Do not put in a drum and bass album on your first night."
      ], tags: ["rhythm", "ps1", "wireframe"]
    },
    {
      kind: "game", title: "Chulip", sub: "PlayStation 2 · 2002 · Punchline",
      score: "7.5", wada: 276, c: ["#111314", "#f37f94", "#afd472", "#fdd4bd"],
      verdict: "Kiss everyone in town. They all have opinions about it.",
      body: [
        "You've moved to a poor little town, you have a crush, and she won't look at you until your reputation improves. So you practise on the neighbours. Each one has a routine and a problem, and if you lean in at the wrong moment it hurts.",
        "It explains nothing. The American release had a full walkthrough in the manual, which tells you what the publisher thought. Use it, feel no shame, and enjoy the strangest small town on the PS2."
      ], tags: ["weird", "ps2", "love"]
    },
    {
      kind: "game", title: "Kowloon's Gate", sub: "PlayStation · 1997 · Sony Music Entertainment · Japan only",
      score: "8.0", wada: 313, c: ["#111314", "#fff200", "#cc1236", "#1a7444"],
      verdict: "The Walled City came back from the dead and somebody has to fix its feng shui.",
      body: [
        "You're a feng shui master sent into a Kowloon Walled City that shouldn't exist any more, looking for the Four Symbols. The corridors are pre-rendered, wet and lit like a fish tank, and the people in them have started turning into objects.",
        "It walks slowly and talks in riddles. I got lost for an hour and a half and didn't mind until I noticed the time. Four discs."
      ], tags: ["cyberpunk", "adventure", "import"]
    },
    {
      kind: "game", title: "Linda³ Again", sub: "PlayStation · 1997 · MARS / Alfa System · Japan only",
      score: "8.5", wada: 325, c: ["#112f2c", "#fbe6a0", "#da525d", "#e2b540"],
      verdict: "Collect two of every animal before the planet goes. It gets much worse than that.",
      body: [
        "The planet Neo Kenya has been told it's finished, so Ken and Linda go out and catch animals in pairs. You hunt, you trap, you turn some of them into tools. It's a monster-catching game with a deadline.",
        "There are three scenarios with the same cast, and the first one is a horror story at Christmas. A fan translation took its two makers ten years on and off. It came out in 2024."
      ], tags: ["rpg", "horror", "import"]
    },
    {
      kind: "game", title: "Segagaga", sub: "Dreamcast · 2001 · Hitmaker · Japan only",
      score: "8.5", wada: 344, c: ["#1c4286", "#fdc57e", "#a36aa5", "#111314"],
      verdict: "Sega made an RPG about Sega going under, and sold it to you while going under.",
      body: [
        "You're put in charge of saving the company. That means walking into development studios and arguing with exhausted staff in turn-based battles until they agree to finish a game. Director Tez Okano worked on it in secret for two years.",
        "Half the jokes are about consoles nobody bought, told by the people who made them. An English fan patch finally arrived in 2026, so there's no excuse now."
      ], tags: ["dreamcast", "satire", "import"]
    },
    {
      kind: "anime", title: "Cat Soup", sub: "OVA · 2001 · 1 episode · J.C.Staff",
      score: "9.0", wada: 342, c: ["#253122", "#fdbf68", "#f8b6ba", "#986f2d"],
      verdict: "A kitten goes to get his sister's soul back. He only gets half.",
      body: [
        "Half an hour, hardly any words. Two cats cross a desert, an ocean and a circus, and time stops and has to be cranked by hand. It looks like a picture book and it is not for children.",
        "Based on the manga by Nekojiru. Put it on after midnight for a friend who hasn't been warned, and watch the friend."
      ], tags: ["surreal", "ova", "short"]
    },
    {
      kind: "anime", title: "Angel's Egg", sub: "OVA · 1985 · Mamoru Oshii · Studio Deen",
      score: "9.0", wada: 139, c: ["#051230", "#b6bfc1", "#97acc8"],
      verdict: "A girl carries an egg through an empty city. I've seen it four times and I couldn't tell you.",
      body: [
        "Oshii directs, Yoshitaka Amano draws, and nobody speaks for a very long time. Men with harpoons chase the shadows of fish across the walls. It rains.",
        "People bring theories about Noah and lost faith, and they may be right. It's also fine to just look. Every frame would work on a wall."
      ], tags: ["oshii", "amano", "slow burn"]
    },
    {
      kind: "anime", title: "Paranoia Agent", sub: "TV · 2004 · 13 episodes · Satoshi Kon · Madhouse",
      score: "9.5", wada: 289, c: ["#1e0e3f", "#f8ed43", "#c7d14f", "#40456a"],
      verdict: "A kid on gold skates hits people with a bent bat. Some of them are relieved.",
      body: [
        "Attacks spread across Tokyo and so do the stories about them. Each episode follows somebody different: a designer with a deadline, two detectives, a boy who needs to be popular, three strangers with a plan.",
        "Kon's only TV series. Watch the opening every time. Everyone's laughing and nobody should be."
      ], tags: ["kon", "madhouse", "thriller"]
    },
    {
      kind: "anime", title: "Mushishi", sub: "TV · 2005 · 26 episodes · Artland",
      score: "9.5", wada: 348, c: ["#253122", "#c1c494", "#437742", "#501345"],
      verdict: "A man with a wooden box walks from village to village. Something is always living in someone's ear.",
      body: [
        "Mushi are neither plant nor animal, and people get tangled up with them. Ginko arrives, smokes, listens, and does what he can. Sometimes that isn't much.",
        "No villains and hardly any running plot, so you can start anywhere. Each episode has its own music at the end. One a night is the correct dose."
      ], tags: ["quiet", "folklore", "episodic"]
    },
    {
      kind: "anime", title: "Princess Tutu", sub: "TV · 2002 · 26 episodes · Hal Film Maker",
      score: "9.0", wada: 273, c: ["#7d133a", "#f9c1ce", "#b6bfc1", "#a36752"],
      verdict: "A duck who is a girl who is a ballerina. Yes, really. Stay for the second half.",
      body: [
        "A dead author's story won't end, so a duck gets to be a girl and dance the pieces of a prince's heart back together. She settles things by asking her opponents to dance with her. It works.",
        "I put this off for years because of the name. Then it started arguing with its own narrator, and I finished it in four nights."
      ], tags: ["ballet", "fairy tale", "meta"]
    },
    {
      kind: "anime", title: "Dennou Coil", sub: "TV · 2007 · 26 episodes · Mitsuo Iso · Madhouse",
      score: "9.0", wada: 211, c: ["#051230", "#f68c50", "#a6a159"],
      verdict: "Kids with internet glasses hunt for urban legends in a town with bugs in it.",
      body: [
        "Everyone in Daikoku wears glasses that lay a second world over the first one. The kids trade illegal patches, keep virtual pets, and get chased by the software that's supposed to tidy up. It aired in 2007.",
        "It starts out as a summer adventure. Then someone's dog gets sick and it turns into something else."
      ], tags: ["cyber", "mystery", "madhouse"]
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

  // Starter threads, written by the shop and marked that way on the page. Visitors can
  // reply to them. "at" is the time of the first post (UTC). A reply is [minutes after the
  // previous post, text, name?]. {1} is the first post in the thread, {2} the next, and so on.
  // Keep them in good humour: no slurs, no real people as the butt of the joke.
  seedThreads: {
    jg: [
      { at: "2026-12-21T04:12", sub: "/imp/ - Import General #47", text: "Untranslated Edition\n\n>What did you finish?\n>What did you drop?\n>What are you pretending you can read?\n\nPrevious thread hit the bump limit because two anons argued about CRT cables for 180 posts.", replies: [
        [6, "first for kowloon's gate"],
        [3, "{2}\n>first for being lost in a hallway for 3 hours"],
        [2, "{3}\n>he didn't align the elements\nngmi"],
        [14, "currently pretending i can read linda cubed"],
        [5, "{5}\nit's been in english since 2024 anon"],
        [1, "{6}\nyou're telling me i've been playing with a dictionary for NOTHING"],
        [2, "{7}\nkek"],
        [1, "{7}\nnot for nothing. you learned 40 words for wild boar"] ] },
      { at: "2026-12-20T22:40", sub: "", text: ">be me\n>9 years old\n>rent game because the box has a mosquito on it\n>think it's a flight sim\n>it is technically a flight sim\n>get slapped to death by a dad in his underwear\n>mfw", replies: [
        [9, "many such cases"],
        [4, ">flight sim\nhe's not wrong"],
        [11, "trying to drink from the dad while he's on the phone is the most stressful stealth section on the ps2 and i will not be taking questions"],
        [3, "{4}\nmetal gear could never"],
        [20, "{1}\ncheckmarks on the back of the box:\n[x] mosquito\n[x] dad\n[ ] mercy"] ] },
      { at: "2026-12-20T03:33", sub: "is chulip actually good or are you all memeing", text: "be honest with me /jg/. i have $0 of patience left.", replies: [
        [7, "yes"],
        [1, "no"],
        [2, "both of these anons are correct"],
        [8, "filtered by the first kiss, i guarantee it"],
        [5, "{5}\ni got punched by an old man"],
        [1, "{6}\nyeah that's the tutorial"],
        [6, "use the guide. it came IN THE MANUAL. the publisher looked at this game and said they're gonna need help"] ] },
      { at: "2026-12-19T06:05", sub: "ITT: games that only exist because someone's boss wasn't looking", text: "i'll start\n>segagaga\nthe man made it in secret for two years", replies: [
        [12, "vib-ribbon\n>so the player takes the disc out\n>they what"],
        [4, "{2}\nhow many people put it on top of the console and scratched it to death, be honest"],
        [2, "{3}\n...it still plays"],
        [15, "lsd dream emulator. nobody approved that. it just showed up in the office one morning"],
        [6, "{5}\n>touch the producer\n>you're in a different meeting"],
        [2, "{6}\nmy sides"] ] },
      { at: "2026-12-19T01:20", sub: "sauce on this one? driving me insane", text: ">ps1\n>japan only i think\n>you're in a snowy town\n>everyone walks around on a schedule\n>i missed the bus and a guy died\nsaw it at my cousin's house once and he says it never happened", replies: [
        [2, "mizzurna falls"],
        [1, "mizzurna falls"],
        [1, "mizzurna falls\n\nedit: fug i'm slow"],
        [3, "{4}\n>edit\nyou can't edit here newfriend"],
        [30, "{1}\nOP here. it was mizzurna falls. thank you anons. calling my cousin."],
        [4, "{6}\nbased closure"] ] },
      { at: "2026-12-18T23:10", sub: "daily reminder", text: "you have 400 games in your backlog and you're going to play moon again.", replies: [
        [3, "i feel seen and i don't like it"],
        [2, ">implying i've ever stopped"],
        [9, "the hero broke into my house and took 30 gold, i have to see this through"] ] }
    ],
    a: [
      { at: "2026-12-21T05:30", sub: "3x3 thread", text: "Post yours. Be judged. No images on this board so type it out like an animal.", replies: [
        [4, "lain / haibane / texhnolyze\nboogiepop / angel's egg / kaiba\nkino / mushishi / mind game"],
        [2, "{2}\n>every show has rain in it\nare you doing ok"],
        [1, "{3}\nno but the ost is great"],
        [6, "{2}\nthis is just the shelf by the counter. the robot gave you that list"],
        [8, "princess tutu\nprincess tutu\nprincess tutu\n(x3)"],
        [2, "{6}\nfinally some taste"],
        [5, "{6}\n>he posted the same show nine times\n>and he's right"] ] },
      { at: "2026-12-21T02:14", sub: "", text: ">finally watch angel's egg\n>71 minutes\n>understand none of it\n>think about it every day for two weeks\n\nis this kino?", replies: [
        [3, "yes. welcome."],
        [5, "QRD?"],
        [2, "{3}\n>girl\n>egg\n>guy\n>...\n>no egg"],
        [1, "{4}\nSPOILERS YOU ABSOLUTE MADMAN"],
        [2, "{5}\nit came out in 1985"],
        [7, "{1}\nwait until you find the interview where even the director says he isn't sure what it's about"] ] },
      { at: "2026-12-20T19:45", sub: "subs vs dubs", text: "this will be a calm and productive discussion", replies: [
        [1, "inb4 200 replies"],
        [2, "i watch raw with no subtitles and make up the plot"],
        [2, "{3}\nbased and guessing-pilled"],
        [3, "fansubs or nothing. if there isn't a paragraph at the top of the screen explaining a kind of bread i don't want it"],
        [2, "{5}\nTL note: bread means bread"],
        [4, "{6}\njust according to keikaku"],
        [1, "{7}\nTL note: keikaku means plan"],
        [9, "this was in fact calm and productive. disappointed in you all"] ] },
      { at: "2026-12-20T07:00", sub: "comfy late-night watches", text: "need something quiet. no fights, no tournament arc, nobody screaming the name of an attack.\nalready seen haibane renmei and cried like a baby.", replies: [
        [4, "mushishi. one episode, lights off, tea. you'll be asleep before the ed and it's a compliment"],
        [6, "kino's journey\n>comfy\n>mostly\n>do not think about the ones that aren't"],
        [3, "{3}\nthe colosseum episodes got me. i was eating soup"],
        [5, "texhnolyze :^)"],
        [2, "{5}\ndon't do this to him"],
        [40, "{5}\nthanks anon, starting it now!"],
        [1, "{7}\nOP NO"] ] },
      { at: "2026-12-19T21:18", sub: "paranoia agent opening", text: "why are they all laughing", replies: [
        [2, "why aren't you"],
        [3, "tfw the bat is bent but so is everybody"],
        [6, "{3}\ndeep. also he's outside your house"],
        [2, "heard this on late-night tv when i was 11 and it fixed something in my brain, or the other thing"] ] },
      { at: "2026-12-19T04:44", sub: "ITT: dropped shows you regret dropping", text: "dropped dennou coil at ep 3 in 2008 because \"it's a kids show\". picked it back up last week.\ni am a fool and a clown.", replies: [
        [5, "the first step is admitting it"],
        [4, "{1}\nhow far in are you"],
        [3, "{3}\nthe dog"],
        [1, "{4}\noh anon"],
        [2, "F"],
        [1, "F"] ] },
      { at: "2026-12-18T20:20", sub: "unpopular opinions", text: "mine: the slow first episode is a feature and you were filtered.", replies: [
        [3, "{1}\n>unpopular opinion\n>says the most popular opinion on this board"],
        [4, "cat soup is a comedy"],
        [2, "{3}\nsir"],
        [5, "vhs looked better"],
        [2, "{5}\ncope"],
        [1, "{6}\ni'm renting tapes from a robot at 2am, coping is the whole business model"] ] }
    ],
    lo: [
      { at: "2026-12-21T06:02", sub: "NOW PLAYING", text: "track + artist, them's the rules.\n\nTaeko Onuki - 4:00 A.M.\nyes it's two hours early. no i don't care.", replies: [
        [3, "Nujabes - Feather\nstill undefeated"],
        [4, "Hiroshi Yoshimura - Blink\nfor when you want to feel like a very clean window"],
        [2, "{3}\nthis is the best description of that track i've ever read"],
        [6, "Soichi Terada, the Ape Escape soundtrack. jungle for children. it goes unreasonably hard."],
        [3, "{5}\n>chasing monkeys\n>brain is at a warehouse in 1995"],
        [9, "fridge - my kitchen"] ] },
      { at: "2026-12-20T05:15", sub: "it's 5am and i have work at 8", text: "at what point is it not staying up late but getting up early", replies: [
        [2, "when the birds start"],
        [1, "the birds started"],
        [2, "{3}\nit's over"],
        [4, "drink water, anon. put the radio on low and close your eyes. three hours is three hours."],
        [3, "{5}\nwhy are you being nice to me"],
        [2, "{6}\nit's /lo/. we're too tired to be mean"] ] },
      { at: "2026-12-19T03:03", sub: "game music that has no business being this good", text: ">be moon: remix rpg adventure\n>the soundtrack is a pile of discs you find lying around\n>you choose what plays\nwhy did nobody ever do this again", replies: [
        [5, "because it's hard and it makes the other games look bad"],
        [7, "gitaroo man. the acoustic one under the tree. you know the one"],
        [1, "{3}\ndon't"],
        [2, "{3}\ni was having a normal day"] ] },
      { at: "2026-12-18T22:22", sub: "station 2 appreciation thread", text: "convenience store, 3am. it plays exactly like the hum of the drinks fridge. i've had it on for four hours.", replies: [
        [3, "station 1 or bust"],
        [2, "{2}\nstation wars"],
        [4, "station 3 anons too relaxed to reply"],
        [55, "{4}\nyeah"] ] }
    ],
    cw: [
      { at: "2026-12-21T00:00", sub: "READ THIS FIRST: how creator of the week works", name: "Vektor", trip: "!!nightshift", text: "1. Find someone small who makes good things.\n2. ASK THEM.\n3. Nominate them with a link to their own page.\n\nNo permission, no feature. I check. I do not sleep.", replies: [
        [4, ">i do not sleep\nmods are awake, post credits"],
        [3, "{2}\nthis is the most wholesome thing i've seen ruined and then un-ruined in one sentence"],
        [8, "can i nominate myself"],
        [2, "{4}\nYes. Do you give yourself permission?", "Vektor", "!!nightshift"],
        [1, "{5}\nlet me ask"] ] },
      { at: "2026-12-20T18:30", sub: "what are you working on", text: "doesn't have to be finished. doesn't have to be good. post it anyway.", replies: [
        [6, "drawing one train station a day until i get perspective or perspective gets me"],
        [4, "translating a ps1 manual for a game nobody asked about. on page 3 of 24. page 2 was just \"do not put the disc in your mouth\""],
        [2, "{3}\ndoing the lord's work"],
        [5, "a zine about vending machines. 12 copies. 11 of them are for my mum"],
        [3, "{5}\ndibs on the other one"] ] },
      { at: "2026-12-19T16:10", sub: "PSA: \"credit to the artist\" is not credit", text: "say the name. link the page. it's ten seconds.", replies: [
        [3, "signed"],
        [2, "\"found on pinterest\" is a confession"],
        [4, "{3}\nput this on a shirt\n(credit: anon, post 3)"] ] }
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
