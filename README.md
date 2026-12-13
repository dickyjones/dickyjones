# Meme Mine ⛏️😂

A Roblox mining simulator where you mine **memes**. Dig them up, post them for Likes, upgrade your gear, and collect rare memes. The rare memes come from a **live feed of today's most popular memes on the internet**.

The whole game is code, including the map and UI, so it lives in git and builds with [Rojo](https://rojo.space).

## The loop

1. **Mine**: click with your tool. Each swing gives `tool power × multiplier` memes.
2. **Post**: step on the green POST pad. Memes become Likes, the currency.
3. **Upgrade**: 8 tools (Plastic Spoon up to Galaxy Brain Drill) and 7 storage tiers (Flip Phone up to The Cloud).
4. **Collect**: every swing has a small chance to dig up a collectible meme, and you can spend Likes on 3 crates. Your best 3 memes are equipped automatically and boost your multiplier. When someone finds a Legendary, the whole server sees it.
5. **Rebirth**: reset Likes and upgrades in exchange for a permanent +0.5× multiplier. Your collection is kept.

**First five minutes:** new players get a free starter crate (guaranteed Spicy or better) a few seconds after joining. The first tool upgrade comes at about 40 seconds, and a glowing beam and a bobbing marker point to the POST pad once the camera roll is half full.

**Feel:** every click plays a slash animation, sparks, a swing sound, a small screen shake, and a "+N" at the cursor. Posting gives a big "+N Likes" pop with a sound and a heavier shake. Rare finds play a rising sound and a shake that grows with rarity. The effects are local and cosmetic only (`src/client/Juice.client.luau`).

**Meme of the Hour:** each time the feed refreshes, one live meme (Spicy or Dank) is featured server-wide. It turns up in 10% of crates and digs and counts 3× while featured, and a banner counts down to the next one.

**Server authority:** the server decides every hit, crate roll and price. Clicks are capped at 4 per second on the server (so auto-clickers gain nothing over a fast human), and every remote is rate-limited. The only client input is an action name checked against a fixed list.

**Saving:** [ProfileStore](https://github.com/MadStudioRoblox/ProfileStore) (vendored in `src/server/Packages`, Apache-2.0, see `vendor-licenses/`) session-locks each player's data so two servers can never load it at once, which blocks duplication exploits. Robux purchases are only confirmed once the record of them is saved.

## Memes from the internet

`src/server/MemeFeed.luau` fetches the top 100 memes from the [imgflip API](https://imgflip.com/api) every hour (free, no key needed). Rarity follows popularity:

| Rank | Rarity |
|---|---|
| 1–10 | Legendary |
| 11–30 | Dank |
| 31–60 | Spicy |
| 61–100 | Normie |

So the rarest memes are the most iconic ones, and the lineup shifts as trends change.

**Roblox rules this has to follow:**
- **Text filter.** Roblox requires text from outside Roblox to go through its filter before players see it. Every live name is checked with `TextService`, and any name the filter changes is skipped.
- **No web images.** Roblox games can't display images from the internet; only images uploaded to Roblox (which pass its moderation) can be shown. Collectibles show as name cards unless you upload a picture and add it to `Config.MemeImages`.
  - Most meme templates are stills from movies, TV or photos that other people own. Uploading them risks copyright takedowns and moderation strikes on your account. The safe route is original art, like your own drawings or AI art of the *idea* of each meme.
- **Fallback list.** If HTTP is off or the site is down, the game uses a built-in list of 20 memes, so it never breaks.

**Turn on HTTP:** Game Settings → Security → *Allow HTTP Requests*.

## Making money (Robux)

| Item | Type | Placeholder price |
|---|---|---|
| 2x Likes | Game pass | R$199 |
| Auto Mine | Game pass | R$299 |
| Mega Storage (3× capacity) | Game pass | R$149 |
| Lucky Crates (2× Dank/Legendary odds) | Game pass | R$249 |
| Small Like Boost / Trending Boost / Gone Viral | Dev product (repeatable) | R$49 / 149 / 399 |

Like packs scale with the rebirth multiplier, so they stay worth buying late in the game. Purchases are handled server-side, with receipt de-duplication so nobody is charged without getting the item, or gets it twice.

From a pacing simulation of a free player clicking 4×/sec: the first upgrade comes at about 40 seconds and the first rebirth at about 37 minutes (sooner with collectibles).

## Setup

1. Install [Rokit](https://github.com/rojo-rbx/rokit), then run `rokit install` in this folder (installs Rojo 7.4.4).
2. Install the Rojo plugin in Roblox Studio (`rojo plugin install`).
3. Run `rojo serve`, open a new Baseplate in Studio, and click **Connect** in the Rojo plugin. Delete the default Baseplate, because the game builds its own map.
   - Or build a place file: `rojo build -o MemeMine.rbxlx` and open it.
4. **Game Settings → Security**: turn on *Enable Studio Access to API Services* (saving) and *Allow HTTP Requests* (the live meme feed).
5. Press Play.

To test paid features in Studio, set `Config.StudioOwnsAllPasses = true`. To see collectibles quickly, raise `Config.DiscoverChance`.

## Going live

1. **Publish** from Studio (File → Publish to Roblox), then turn on the two settings above for the published game too.
2. **Create the passes and products** in the [Creator Dashboard](https://create.roblox.com/dashboard/creations) → your experience → Monetization. Paste each ID into `src/shared/Config.luau` (`id = 0` → the real ID). The in-game store shows real prices automatically.
3. **Add an icon, thumbnails and a description.** These decide whether people click. "Mine memes" is a strong hook, so make the thumbnail show it.
4. Set the experience to **Public**, and fill in the maturity questionnaire.

## Honest notes on "getting rich"

Most Roblox games make R$0. The ones that earn share a few habits, and that's where the effort should go after launch:

- **Retention comes before monetization.** Watch Day-1 and Day-7 retention in the Analytics dashboard.
- **The thumbnail and icon decide your click-through rate.** Test several versions.
- **Update every week or two.** The live feed keeps collectibles fresh for free; add zones, tools and events on top.
- **Get some initial traffic** with Ads Manager. The algorithm needs players before it promotes you.
- **Premium Payouts**: you earn for time Premium members spend in your game, even with no purchases.
- **Cashing out** goes through DevEx: you need at least 30,000 earned Robux and a verified, 13+ account in good standing. Check Roblox's current DevEx rate and terms.

## Ideas for next updates

- A second zone (the Cursed Mines) behind a Likes gate
- Global leaderboards (OrderedDataStore) for Likes and rebirths
- Daily login rewards and timed free gifts
- Trading, and fusing 3 copies of a meme into a Golden version
- Validated remotes ([Blink](https://github.com/1Axen/blink) or [Zap](https://github.com/red-blox/zap)) once there are more than a couple of remotes, e.g. when trading arrives

## Layout

```
src/
  shared/    Config (all tuning + monetization IDs), Stats, Format
  server/    Main (game loop), MemeFeed (live memes, text filter, Meme of the Hour),
             DataService (ProfileStore saving), Monetization, World (map + tool),
             Packages/ProfileStore
  client/    UI (HUD, upgrades, rebirth, collection, store, banner),
             Juice (click effects, sounds, shake, guide arrow)
```
