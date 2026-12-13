# Crater Rush ⛏️

A Roblox mining simulator. Click to mine ore, sell it, buy better pickaxes and backpacks, rebirth for a permanent multiplier, and hatch pets from eggs.

The whole game is code, including the map and UI, so it lives in git and builds with [Rojo](https://rojo.space).

## The loop

1. **Mine**: click with the pickaxe. Each swing gives `pickaxe power × multiplier` ore.
2. **Sell**: step on the green pad. Ore becomes coins.
3. **Upgrade**: 8 pickaxes (more ore per swing) and 7 backpacks (more ore per trip).
4. **Hatch**: 3 eggs, 12 pets. Your best 3 pets are equipped automatically and add to your multiplier. When someone hatches a Legendary, the whole server sees it.
5. **Rebirth**: reset coins and upgrades in exchange for a permanent +0.5× multiplier. Pets are kept.

From a pacing simulation of a free player clicking 4×/sec: the first upgrade comes at about 1 minute and the first rebirth at about 37 minutes (sooner with pets).

## Making money (Robux)

| Item | Type | Placeholder price |
|---|---|---|
| 2x Coins | Game pass | R$199 |
| Auto Mine | Game pass | R$299 |
| Mega Backpack (3× capacity) | Game pass | R$149 |
| Lucky Hatch (2× Epic/Legendary odds) | Game pass | R$249 |
| Bag / Chest / Vault of Coins | Dev product (repeatable) | R$49 / 149 / 399 |

Coin packs scale with the rebirth multiplier, so they stay worth buying late in the game. Purchases are handled server-side, with receipt de-duplication so nobody is charged without getting the item, or gets it twice.

## Setup

1. Install [Rokit](https://github.com/rojo-rbx/rokit), then run `rokit install` in this folder (installs Rojo 7.4.4).
2. Install the Rojo plugin in Roblox Studio (`rojo plugin install`).
3. Run `rojo serve`, open a new Baseplate in Studio, and click **Connect** in the Rojo plugin. Delete the default Baseplate, because the game builds its own map.
   - Or build a place file: `rojo build -o CraterRush.rbxlx` and open it.
4. **Game Settings → Security**: turn on *Enable Studio Access to API Services* so saving works while testing.
5. Press Play.

To test paid features in Studio, set `Config.StudioOwnsAllPasses = true`.

## Going live

1. **Publish** from Studio (File → Publish to Roblox).
2. **Create the passes and products** in the [Creator Dashboard](https://create.roblox.com/dashboard/creations) → your experience → Monetization. Paste each ID into `src/shared/Config.luau` (`id = 0` → the real ID). The in-game store shows real prices automatically.
3. **Add an icon, thumbnails and a description.** These decide whether people click.
4. Set the experience to **Public**, and fill in the maturity questionnaire.

## Honest notes on "getting rich"

Most Roblox games make R$0. The ones that earn share a few habits, and that's where the effort should go after launch:

- **Retention comes before monetization.** Watch Day-1 and Day-7 retention in the Analytics dashboard. If players leave in 2 minutes, a better store won't help.
- **The thumbnail and icon decide your click-through rate.** Test several versions.
- **Update every week or two**: new eggs, new pickaxes, a new zone, limited-time events. Updates bring players back and get you recommended.
- **Get some initial traffic**: sponsored ads, or Robux-funded ads in the Ads Manager. The algorithm needs players before it promotes you.
- **Premium Payouts**: you earn for time Premium members spend in your game, even with no purchases.
- **Cashing out** goes through DevEx: you need at least 30,000 earned Robux and a verified, 13+ account in good standing. Check Roblox's current DevEx rate and terms.

## Ideas for next updates

- A second zone behind a coin gate (new ore, higher value)
- Pets that follow you around (models plus a follow script)
- Global leaderboards (OrderedDataStore) for coins and rebirths
- Daily login rewards and timed free gifts (big for retention)
- Trading, and pet fusion (3 of a pet → a golden version)
- Swap `DataService` for [ProfileStore](https://github.com/MadStudioRoblox/ProfileStore) before trading goes in (session locking prevents duplication)

## Layout

```
src/
  shared/    Config (all tuning + monetization IDs), Stats, Format
  server/    Main (game loop), DataService (saving), Monetization, World (map + tool)
  client/    UI (HUD, upgrades, rebirth, pets, store)
```
