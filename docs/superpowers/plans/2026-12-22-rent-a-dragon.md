# Rent a Dragon Implementation Plan

**Goal:** Replace Balloon Heist with Rent a Dragon, a multiplayer Roblox game about hatching, flying, renting and stealing one-of-a-kind dragons.

**Architecture:** The server owns every number and places invisible anchors; clients draw dragons from seeds. Pure rules live in `src/shared` so they can be tested outside Roblox. ProfileStore keeps saving players.

**Tech stack:** Luau, Rojo 7.4.4, ProfileStore, Lune 0.10.4 (tests), luau-lsp (type check).

**Spec:** `docs/superpowers/specs/2026-12-22-rent-a-dragon-design.md`

**Execution:** inline in this session.

## Global constraints

- No Robux purchases. Egg seeds never reach clients before hatching.
- Rental lengths are 5, 10 or 15 minutes. One rental at a time per player.
- Rented-out dragons can't be stolen. The last dragon can't be stolen.
- 8 lairs, max 8 players.

## Review focus

1. Owner leaves while their dragon is stolen or rented: the owner keeps it; the renter keeps flying until time is up.
2. Thief dies, leaves or is bonked mid-run: the dragon goes back.
3. Lair or nests full when hatching, stealing, taming or bringing an egg home: refused with a clear message, nothing lost.
4. Renter can't afford it, or two players rent the same dragon: exactly one pays, once.
5. Client sends junk (NaN, negative or huge price, wrong types): rejected.

## Tasks

- [x] **1. Dragon genome.** `src/shared/Rng.luau`, `Dragon.luau`. `Rng.new(seed)` with `:Next()`, `:Int(a,b)`, `:Range(a,b)`, `:Pick(list)`, `:Weighted(weights)`. `Dragon.NewSeed(rarity, base)`, `Dragon.RarityOf(seed)`, `Dragon.FromSeed(seed) -> traits` (body, element, wings, horns, tail, crest, pattern, proportions, name, speed, power, income). Tests: same seed gives same traits; 5,000 seeds give 5,000 distinct looks; every option appears; rarity survives; stats rise with rarity.
- [x] **2. Dragon model.** `src/shared/DragonArt.luau`. `Build(traits, scale) -> Model` with animated joints, `BuildEgg(look, scale)`. Test: 500 random builds have finite sizes and sane part counts. Render a sheet and look at it.
- [x] **3. World map.** `src/shared/WorldMap.luau`. `New(seed)`, `BiomeAt(map,x,z)`, `HeightAt(map,x,z)`. Tests: flat town, all five biomes, sea at the edge, no cliffs in the town ring. Render a picture of it.
- [x] **4. Rules.** `src/shared/Config.luau`, `src/server/Rentals.luau`. Rental book with the clock passed in: list, unlist, rent, expire, release by renter. Tests cover review focus 4 and 5.
- [x] **5. Server.** `DataService`, `World` (terrain, caves, props, town, lairs), `Lairs`, `Eggs`, `Wild`, `Main.server`.
- [x] **6. Client.** `Dragons` (draw and animate), `Flight` (flying), `Effects` (prompts, sounds, guide), `UI`.
- [x] **7. Whole-game test.** `tests/`: run the real server scripts under Lune with stand-in Roblox services and play through hatch, carry, snatch, rent, expire, steal, bonk, tame and leave. Covers review focus 1 to 3.
- [x] **8. Finish.** README, `rojo build`, type check clean, commit and push.
