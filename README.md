# Rent a Dragon

A Roblox multiplayer game. Find eggs, hatch dragons nobody else has, fly them around a big island, rent them out for coins, and steal other players' dragons while they aren't looking.

Everything is built from blocks, voxel style: the dragons, the eggs, the ground, the trees and the town. The whole game is code, including the world, the dragons and the menus, so it lives in git and builds with [Rojo](https://rojo.space).

## How it plays

- **Hatch:** every player starts with an egg. Each dragon comes from its own secret number, which picks its body, wings, horns, tail, crest, pattern, colours, size, name, speed and power. There are 6 body shapes, 9 elements and 6 rarities, and no two look alike.
- **Explore:** the island is about 2,800 studs across and different on every server. The town is in the middle, then meadow, then forest, with desert, snow peaks and a volcano round the outside. Farther out means rarer eggs, and caves have the best ones. The ground goes up in 4-stud steps you can jump, and every egg can be reached on foot.
- **Carry eggs home:** you can hold one at a time. If someone bonks you, you drop it and anyone can take it.
- **Fly:** press **Ride**. You go where the camera looks. Jump goes up, C goes down and F gets off.
- **Tame wild dragons:** ride up to one on a dragon with enough power, and pay it some coins. If yours isn't strong enough, rent one that is.
- **Rent:** put your dragon up for 5, 10 or 15 minutes at your price. It flies home by itself. The town stable always has four to rent, so you're never stuck without one.
- **Steal:** hold E on a dragon in someone's lair, then run home on foot. The owner gets an alarm and can bonk you with their pillow to get it back.
- **Dragon book:** tracks all 54 kinds (body and element) and the 6 rarities. New finds pay coins.

**What keeps it fair**

- Your last dragon can't be stolen, and neither can one that's rented out.
- A shield covers your lair when you join and after a theft.
- A stolen dragon stays in its owner's save until the thief gets home. If the thief is bonked, leaves, or takes too long, the owner keeps it.
- If you leave, your dragons go with you. Anyone renting one keeps flying until their time is up, but you still have it.

## Try it

1. Install [Rokit](https://github.com/rojo-rbx/rokit), then run `rokit install` in this folder.
2. Run `rojo build -o RentADragon.rbxlx` and open that file in Roblox Studio.
   - Or, to see edits live: `rojo plugin install`, then `rojo serve`, and click **Connect** in Studio.
3. In **Game Settings > Security**, turn on *Enable Studio Access to API Services* so saving works. (The place has to be published once first. Without it the game still runs, but nothing is saved.)
4. Press Play. To test renting and stealing, use **Test > Clients and Servers** with 2 players.

## Publish it

1. **File > Publish to Roblox**.
2. Set **Max Players to 8**, one for each lair. A ninth player is asked to join another server.
3. Fill in the maturity questionnaire, add an icon and description, and make it public.

Nothing costs Robux yet. If you add that later, note that eggs are random: selling them, or coins that buy random things, brings in Roblox's rules on paid random items (show the odds, and hide them where they aren't allowed).

## Tests

`tests/run.sh` takes about 20 seconds. It checks the rules, then plays the real server and client scripts against stand-in Roblox services: hatching, renting, stealing, bonking, people leaving at bad moments, junk requests, and half an hour with a full server. It can't check how flying feels or how fast it runs on a phone. That needs Studio.

`tests/tools/` has scripts that export dragons, the map and the menus to JSON for drawing outside Roblox.

## Changing the blocks

- `CUBE` at the top of `DragonArt.luau` is the size of a dragon's cubes. Bigger is chunkier and uses fewer parts.
- `WorldMap.Cell` and `WorldMap.Step` are the width and height of a ground block. The island is about 19,000 parts; smaller cells add a lot more. Keep `Step` under 7 or players can't jump it.

## Layout

```
src/
  shared/    Config (all the tuning numbers), Dragon (seed to traits), DragonArt (traits to voxel model),
             Voxel (sculpts cubes and merges them into few parts), DragonAnim, WorldMap (island shape), Rng, Format
  server/    Main (players, stealing, riding, bonking, requests), World (ground blocks, caves, town, lairs),
             Lairs, Eggs, Wild (wild dragons and the stable), Rentals, Anchors, DataService (saving)
  client/    Dragons (draws everything), Flight (controls), Effects (sounds, prompts, guide beam), UI
```

**Don't change how `Dragon.FromSeed` uses its numbers** once people are playing. Saves only hold the seed, so reordering rolls or adding to the lists changes the dragons players already own. A test guards against this.

Player data uses [ProfileStore](https://github.com/MadStudioRoblox/ProfileStore) (Apache-2.0, see `vendor-licenses/`). The earlier game in this repository, Balloon Heist, is on the branch `claude/vibrant-archimedes-t2xfko`.
