# Balloon Heist 🎈

A kid-friendly Roblox multiplayer game. Collect balloons, tie them to your floating island so it rises into the sky, sneak onto other islands to steal their balloons, and bonk thieves with your pillow.

The whole game is code, including the world and UI, so it lives in git and builds with [Rojo](https://rojo.space).

## How it plays

- **Collect:** loose balloons float over the big hub island (sometimes a golden one worth 10). Walk into them to grab them, up to your carry limit.
- **Tie:** go home and tie them to the glowing post on your island. More balloons make your island float higher (the leaderboard shows balloons).
  - **Ways home:** the **Fly Home** button, or a hub launcher (each points to one player's island).
- **Earn:** every tied balloon earns coins every second, and your pump makes new balloons automatically. It keeps going at half speed for up to an hour while you're offline.
- **Upgrade:** better pumps (Hand Pump up to Sky Factory) and bigger carry limits (Two Hands up to Blimp).
- **Heist:** fly to someone's island, hold E at their post for 3 seconds, and grab 15% of their balloons. The owner gets an alert. Thieves can't use Fly Home: they have to take the island's "To Hub" pad and then their own launcher, while a bright **THIEF!** tag shows through walls.
- **Defend:** everyone has a pillow. Bonk a thief and they get dizzy for a moment and drop the balloons, which float back to their owner. You get coins for stopping them.
- **Kid-friendly safety:**
  - Islands under 25 balloons can't be robbed.
  - An island can't be robbed again for 45 seconds after a heist.
  - Players who leave can't be robbed, because their island leaves with them.
  - Falling off just sends you home.

**Controls:** standard Roblox controls only. Move with WASD or the thumbstick, press E or tap for prompts, and click or tap with the pillow equipped (press 1 to equip). It works on PC, mobile, tablet and console.

## Skins, crates and rerolls

**Balloon skins** (12, from Common to Mythic) change the color of your island's balloons and the ones you carry. They're **cosmetic only** and never give an advantage.

- **Mystery Crate:** one random skin, for 2,500 coins or Robux. The odds are shown on screen before buying. Epic or better is guaranteed at least every 10 crates, and duplicates refund coins.
- **Daily Shop:** 3 skins you can buy outright for coins. You get one free reroll a day; after that, rerolls cost 500 coins or a small Robux product.

**Roblox rules for paid random items** (anything random bought with Robux, or with coins that can be bought with Robux). The game follows these:
1. **Odds are shown before purchase** (the Crates panel).
2. **Crates are hidden for players where they're restricted by law.** The game checks `PolicyService:GetPolicyInfoForPlayerAsync` (`ArePaidRandomItemsRestricted`) and defaults to hidden if the check fails. The Daily Shop isn't random, so it stays available.
3. **The maturity questionnaire:** when you publish, answer **yes** to paid random items.

## Robux items

| Item | Type | Placeholder price |
|---|---|---|
| 2x Coins | Game pass | R$199 |
| Mega Pump (2× pump speed) | Game pass | R$249 |
| Big Hands (2× carry) | Game pass | R$149 |
| Coin Pouch / Coin Chest | Dev product (repeatable) | R$49 / 199 |
| Mystery Crate | Dev product (repeatable) | R$49 |
| Shop Reroll | Dev product (repeatable) | R$19 |

Coin packs scale with your pump level. No pass protects you from being robbed, so paying saves time but can't win the game. Purchases are handled server-side and only confirmed once saved.

## Setup

1. Install [Rokit](https://github.com/rojo-rbx/rokit), then run `rokit install` in this folder (installs Rojo 7.4.4).
2. Install the Rojo plugin in Roblox Studio (`rojo plugin install`).
3. Run `rojo serve`, open a new Baseplate in Studio, and click **Connect** in the Rojo plugin. Delete the default Baseplate, because the game builds its own world.
   - Or build a place file: `rojo build -o BalloonHeist.rbxlx` and open it.
4. **Game Settings → Security**: turn on *Enable Studio Access to API Services* so saving works while testing.
5. Press Play. To test heists, use **Test → Clients and Servers** with 2 players.

To test paid features in Studio, set `Config.StudioOwnsAllPasses = true`.

## Going live

1. **Publish** from Studio (File → Publish to Roblox).
2. **Set Max Players to 8** under Game Settings → Places, to match the 8 islands. If a server is somehow full, a 9th player is told to join another server.
3. **Create the passes and products** in the [Creator Dashboard](https://create.roblox.com/dashboard/creations) → your experience → Monetization, and paste each ID into `src/shared/Config.luau`.
4. **Fill in the maturity questionnaire** (yes to paid random items; no violence). Then add an icon, thumbnails and a description, and set it to Public.

## Technical notes

- **Server authority:** the server decides every pickup, steal, bonk, crate roll and price. Every remote is rate-limited, and the client only sends an action name, plus a skin id or shop slot that's checked against fixed lists.
- **Saving:** [ProfileStore](https://github.com/MadStudioRoblox/ProfileStore) (vendored in `src/server/Packages`, Apache-2.0, see `vendor-licenses/`) session-locks player data, so it can't be duplicated across servers.

## Ideas for next updates

- Island decorations bought with coins (fences, flags, a cannon that "shoots" confetti)
- Guard dogs or trap balloons for defense
- Weekly events (double golden balloons, a giant balloon boss on the hub)
- A global leaderboard for the highest island ever (OrderedDataStore)
- Daily login rewards

## Layout

```
src/
  shared/    Config (all tuning, skins, crate odds, monetization IDs), Format
  server/    Main (game loop), Islands (world + island heights), Flight (balloon rides),
             Field (loose balloons), Crates (crates + Daily Shop + PolicyService),
             DataService (ProfileStore saving), Monetization, Packages/ProfileStore
  client/    UI (HUD, upgrades, crates, skins, shop, store, reveal popup),
             Effects (sounds, shake, prompts, guide beam, floating numbers)
```
