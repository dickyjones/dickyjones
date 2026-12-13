-- All game tuning lives here. Balance the economy by editing these tables.
--
-- Naming: in code the mined resource is "Ore" and the currency is "Coins".
-- Players see them as "Memes" (mined, stored in your camera roll) and
-- "Likes" (earned by posting memes).
local Config = {}

Config.GameName = "Meme Mine"

-- Seconds between swings (the server enforces it, so autoclickers gain nothing).
Config.SwingCooldown = 0.25
Config.OreValue = 1 -- likes per meme when posting
Config.MaxEquippedMemes = 3
Config.MaxCollection = 60

-- Chance per swing to dig up a collectible meme for free.
Config.DiscoverChance = 0.004

-- Live meme names come from here (refreshed hourly). Needs
-- Game Settings > Security > Allow HTTP Requests.
Config.MemeFeedUrl = "https://api.imgflip.com/get_memes"
Config.MemeFeedRefresh = 3600

-- Meme of the Hour: chance a crate or dig gives the featured meme, and how
-- much it boosts while featured.
Config.FeaturedChance = 0.1
Config.FeaturedBoost = 3

-- First five minutes: every new player gets one free crate with at least this rarity.
Config.StarterCrate = "Basic"
Config.StarterMinRarity = 2

-- Sounds. These are built into the Roblox client; swap in rbxassetid://
-- sounds from the Creator Store for something punchier.
Config.Sounds = {
	Swing = "rbxasset://sounds/swoosh.wav",
	Post = "rbxasset://sounds/electronicpingshort.wav",
	Meme = "rbxasset://sounds/snap.wav",
	Button = "rbxasset://sounds/button.wav",
}

-- Optional pictures. Roblox can't show images from the internet, so upload
-- the ones you want (Creator Dashboard > Development Items > Decals) and map
-- meme name -> image asset id here. Memes without one show as a text card.
Config.MemeImages = {
	-- ["Drake Hotline Bling"] = 1234567890,
}

----------------------------------------------------------------------
-- MONETIZATION
-- Create these in the Creator Dashboard (Monetization > Passes / Developer
-- Products), then paste the IDs here. An id of 0 means "not set up yet":
-- the item still shows in the store but cannot be bought.
----------------------------------------------------------------------
Config.GamePasses = {
	{ key = "DoubleCoins", id = 0, price = 199, name = "2x Likes", description = "Double likes every time you post." },
	{ key = "AutoMine", id = 0, price = 299, name = "Auto Mine", description = "Mines memes for you every second, hands free." },
	{ key = "MegaBackpack", id = 0, price = 149, name = "Mega Storage", description = "Triple camera roll space, forever." },
	{ key = "LuckyHatch", id = 0, price = 249, name = "Lucky Crates", description = "2x chance of Dank and Legendary memes." },
}

-- Rewards scale with the rebirth multiplier, so packs stay worth buying late game.
Config.Products = {
	{ key = "CoinsSmall", id = 0, price = 49, name = "Small Like Boost", description = "Instant likes.", coins = 5000 },
	{ key = "CoinsMedium", id = 0, price = 149, name = "Trending Boost", description = "Lots of instant likes.", coins = 25000 },
	{ key = "CoinsLarge", id = 0, price = 399, name = "Gone Viral", description = "A mountain of likes.", coins = 100000 },
}

-- For testing in Studio: pretend the player owns every game pass.
Config.StudioOwnsAllPasses = false

----------------------------------------------------------------------
-- UPGRADES
----------------------------------------------------------------------
Config.Pickaxes = {
	{ name = "Plastic Spoon", power = 1, cost = 0, color = Color3.fromRGB(240, 240, 240) },
	{ name = "Rusty Pick", power = 3, cost = 60, color = Color3.fromRGB(140, 100, 70) },
	{ name = "Gold Pick", power = 8, cost = 1200, color = Color3.fromRGB(255, 200, 60) },
	{ name = "Diamond Pick", power = 20, cost = 8000, color = Color3.fromRGB(120, 220, 255) },
	{ name = "Keyboard Smasher", power = 50, cost = 45000, color = Color3.fromRGB(60, 60, 70) },
	{ name = "Laser Drill", power = 130, cost = 250000, color = Color3.fromRGB(255, 50, 80) },
	{ name = "Quantum Drill", power = 350, cost = 1500000, color = Color3.fromRGB(160, 80, 255) },
	{ name = "Galaxy Brain Drill", power = 1000, cost = 10000000, color = Color3.fromRGB(255, 120, 255) },
}

-- Where mined memes are stored until you post them.
Config.Backpacks = {
	{ name = "Flip Phone", capacity = 40, cost = 0 },
	{ name = "Cracked Phone", capacity = 100, cost = 200 },
	{ name = "Smartphone", capacity = 400, cost = 2000 },
	{ name = "Laptop", capacity = 1500, cost = 15000 },
	{ name = "External Hard Drive", capacity = 6000, cost = 90000 },
	{ name = "Server Rack", capacity = 25000, cost = 600000 },
	{ name = "The Cloud", capacity = 120000, cost = 4000000 },
}

----------------------------------------------------------------------
-- REBIRTH: resets likes, memes, tool and storage; keeps your collection.
----------------------------------------------------------------------
function Config.RebirthCost(rebirths: number): number
	return math.floor(30000 * 2.5 ^ rebirths)
end

function Config.RebirthMultiplier(rebirths: number): number
	return 1 + rebirths * 0.5
end

----------------------------------------------------------------------
-- COLLECTIBLE MEMES
-- Live memes are ranked by popularity: the top 10 are Legendary, 11-30
-- Dank, 31-60 Spicy, the rest Normie. A meme's bonus is its rarity bonus
-- times the power of the crate (or dig site) it came from.
----------------------------------------------------------------------
Config.Rarities = {
	{ name = "Normie", color = Color3.fromRGB(200, 200, 200), bonus = 0.2, topRank = 100 },
	{ name = "Spicy", color = Color3.fromRGB(80, 160, 255), bonus = 0.5, topRank = 60 },
	{ name = "Dank", color = Color3.fromRGB(190, 90, 255), bonus = 1, topRank = 30 },
	{ name = "Legendary", color = Color3.fromRGB(255, 200, 40), bonus = 3, topRank = 10 },
}

-- weights are relative odds for Normie, Spicy, Dank, Legendary.
Config.Crates = {
	{ id = "Basic", name = "Meme Crate", cost = 500, power = 1, color = Color3.fromRGB(190, 170, 140), weights = { 60, 28, 10, 2 } },
	{ id = "Viral", name = "Viral Crate", cost = 15000, power = 5, color = Color3.fromRGB(255, 90, 60), weights = { 50, 32, 14, 4 } },
	{ id = "Cursed", name = "Cursed Crate", cost = 400000, power = 30, color = Color3.fromRGB(140, 110, 255), weights = { 40, 35, 19, 6 } },
}

-- Memes dug up while mining use this crate's odds, based on tool level.
function Config.DigCrateFor(pickaxeLevel: number)
	if pickaxeLevel >= 7 then
		return Config.Crates[3]
	elseif pickaxeLevel >= 4 then
		return Config.Crates[2]
	end
	return Config.Crates[1]
end

-- Lookup tables built from the lists above.
Config.CratesById = {}
for _, crate in Config.Crates do
	Config.CratesById[crate.id] = crate
end

Config.GamePassesByKey = {}
for _, pass in Config.GamePasses do
	Config.GamePassesByKey[pass.key] = pass
end

return Config
