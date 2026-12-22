# Rent a Dragon: design

Status: approved in conversation on 2026-12-22.

## Why

The thrill of "what will I get?" when an egg hatches, plus the drama of other players wanting your dragon.

## Goals

- **Every dragon is unique.** One saved seed decides its body, wings, horns, tail, colours, size, name, element, speed and power. The same seed always builds the same 3D dragon for everyone.
- **World:** one large island, different on every server. Town in the middle; meadow, forest, desert, snow and volcano areas. Farther out means rarer eggs.
- **Hunt:** find eggs in nests and caves, tame wild dragons, carry eggs home. Others can snatch a carried egg.
- **Hatch:** eggs crack open on your nest after a short wait, Common to Mythic.
- **Ride:** fly any dragon you own or rent.
- **Earn:** dragons in your lair make coins, which buy nests, space and locks.
- **Rent from players:** the owner picks a dragon, a price and 5, 10 or 15 minutes. It returns by itself when time runs out or the renter leaves.
- **Rent from the town stable:** always available, so a lone or new player can fly at once.
- **Steal:** hold a button in someone's lair, then run home on foot. The owner gets an alarm and can bonk the thief to get the dragon back.
- **Collection book:** body types, elements and rarities found.

## Rules

- Dragons that are rented out can't be stolen. Rented dragons can't be stolen, re-rented or sold by the renter.
- A player's last dragon can't be stolen. A lair gets a shield after a theft.
- Leaving mid-heist returns the dragon. Leaving takes your lair (and dragons) with you.
- The server decides every roll, price, pickup, rental and theft.

## Non-goals

- No Robux purchases in this version. Paid random items have extra Roblox rules.
- No trading, breeding or dragon combat.

## Anti-goals

- Dragons that feel like recolours of each other.
- An empty server with nothing to do.
- Losing a dragon to a disconnect, a rental or a full lair.

## Approaches

1. **Replace Balloon Heist, reuse its saving and patterns (picked).** One clear game in the project. Balloon Heist stays on its own branch and in git history.
2. Keep both games side by side. Nothing lost, but two games to build and confuse.
3. Dragons as custom meshes made in Blender. Better looking, but needs hand-made art and uploads, and gives a fixed set of shapes. Building from parts gives unlimited shapes from a seed.

## Left to the builder

Tuning numbers, layout, UI look, file structure. The code can be checked here but not playtested in Roblox; that needs Studio.
