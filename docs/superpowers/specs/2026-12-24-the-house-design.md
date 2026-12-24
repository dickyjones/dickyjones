# Rent a Dragon: the whole experience

Asked for: "revamp the whole game make it as addicting as you can make the world
huge and fun to explore and basically make the game a complete experience."
They handed over the how, so the choices below are mine and can be vetoed.

## The idea

You take over a run-down dragon rental yard in a town called Deposit. The last
owner left a letter, one egg, and an Overdue Book: nine dragons went out on hire
61 years ago, to one customer, and never came back. The customer left an
enormous egg as a deposit. It still sits in the town square, because the
paperwork was never closed.

The world is that customer's house and garden. She is very large. Every region
is a room: the Lawn, the Hedge, the Sandpit, the Rockery, the Bathtub, the
Cellar, the Attic, the Icebox, the Chandelier, the Stove. A real one: a rubber
duck the size of a hill, matchstick forests, a hedge maze, a floating attic.

The nine dragons were hired to house-sit. Nobody told them they could stop.
Players work this out from the notes left lying about; no text says it outright.
Finish all nine and the deposit is released: the egg hatches. She pops back for
her bag and leaves again. "Back in five minutes." (That restarts the nine,
harder, for players who want to keep going.)

## What keeps people playing (and what we don't do)

There is always something finishing soon, something to find, and something big in
the distance. Nothing punishes a player for stopping: no streaks to lose, no
timers that take things away, no paid random items. Most players are children.

- Seconds: coin trails, crumbs, hoops, boosts, skimming the sea.
- Minutes: customers coming back, eggs hatching, errands, pests, tins, events.
- Hours: raising dragons, the nine sitters, breeding, yard upgrades, licence.
- Days: the book, all 30 notes, hats, medals, finishes, long trips, the ending.

## Approaches considered for the world

1. Bigger map, server-built blocks as now. Safe, but ten times the parts, and
   far-off land vanishes past the streaming distance.
2. **Chosen: every player's own computer builds the land from one shared seed,
   with coarser blocks far away.** The whole world is visible from the air, the
   server holds almost nothing, and size is nearly free. The town and yards stay
   on the server, so nobody ever spawns over missing ground.
3. Separate places joined by teleports. Loading screens kill exploring.

The world is now the same on every server (one number in Config picks it), so
places have names, secrets can be shared, and the map can fill in. Eggs, wild
dragons, weather, customers and events stay random.

## Systems

**Dragons.** Still one seed each. New from the seed: a quirk (14, each does
something) and a rare finish (Golden, Ghost, Candy, Galaxy, Rainbow; about 1 in
14). Dragons hatch tiny and grow with XP: Hatchling (1), Fledgling (3, can be
ridden), Grown (6), Big (15), Elder (25), cap 30. Food found in the world gives
XP; each element has a favourite. Players can name them and buy them hats.
Seeds -1 to -10 are the nine sitters and the Deposit.

**Matchmaking.** Two grown dragons make an egg. The child takes its body and
element from its parents and its looks are the closest match out of many tries.
Two of the same rarity can produce the next one up.

**Customers.** They queue at your desk with a request ("Something pink. It's for
a wedding."). Send a dragon that fits; it comes home with coins, XP, a review,
and now and then a present. Some want a dragon for hours, for when you log off.

**Renting between players, the stable, stealing, bonking** stay. The stable can
order in any element. A new player's first rental is free.

**Flying.** Boost, dive for speed, barrel roll, breath.

**Exploring.** Ten regions; a perch in each for fast travel; 60 tins; 20 locked
drawers that only open to one element's breath (own one or rent one); 30 notes;
10 hoop runs with medals; 10 oddities; eleven giant objects; outposts with
people who want things.

**Pests and sitters.** Household pests at house scale (ants, moths, dust
bunnies, soot). Breath hurts them; their shots tire your dragon, and a worn-out
dragon goes home for a nap. Nobody dies. Sitters are big fights anyone nearby
can join. Beat one and it comes back to your yard to live.

**Errands, licence, book.** Three errands at a time, always. A dragon licence
that levels up from everything. A book of 54 kinds, finishes, notes and places.

**Events** every six or seven minutes for the whole server: egg shower, golden
runaway, rush hour, hoop race, northern lights, and Repossession Day (a golem
from the bank walks to town for the egg; everyone has to stop it).

**Coming back.** Dragons earn and finish long trips while you're away. A daily
parcel, seven in a cycle; missing days loses nothing.

**Look and sound.** Everything stays blocky. Menus become square paperwork:
slips, stamps, a licence card, a certificate for each hatchling. Day and night,
weather per room, and a generated music box that changes with the room.

## Rules that must hold

- The server decides every coin, roll, XP point, hit and pickup.
- What's in an egg is never sent before it hatches.
- A dragon is never lost or copied, whatever happens mid-heist, mid-trip or on
  leaving.
- Nobody falls through the world: ground under a player is built at once.
- Everything visible is a square block.
- Old saves keep working.
- Eight players a server, one yard each. No Robux.

## Left out

Trading, clans, passengers on one dragon, Robux items.
