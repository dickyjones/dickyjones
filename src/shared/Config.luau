-- All game tuning lives here.
local Config = {}

Config.GameName = "Balloon Heist"

----------------------------------------------------------------------
-- WORLD
----------------------------------------------------------------------
Config.MaxPlots = 8 -- also set Max Players to 8 in Game Settings
Config.HubCenter = Vector3.new(0, 60, 0)
Config.HubRadius = 75
Config.PlotRingRadius = 240
Config.PlotRadius = 32
Config.PlotBaseHeight = 30
Config.RiseSpeed = 3 -- studs per second while an island floats up/down
Config.CloudSeaHeight = -30 -- fall below this and you're sent home

-- How high an island floats above its base height.
function Config.IslandLift(balloons: number): number
	return math.min(400, 8 * math.sqrt(math.max(0, balloons)))
end

----------------------------------------------------------------------
-- BALLOONS
----------------------------------------------------------------------
Config.StarterBalloons = 10
Config.FieldBalloons = 24 -- loose balloons on the hub at once
Config.FieldRespawnSeconds = 3
Config.GoldenChance = 0.06
Config.GoldenValue = 10

-- Every tied balloon earns this many coins per second.
Config.CoinsPerBalloonPerSecond = 0.05

-- Pumps make balloons for your island automatically (balloons per minute).
Config.Pumps = {
	{ name = "Hand Pump", rate = 6, cost = 0 },
	{ name = "Foot Pump", rate = 15, cost = 120 },
	{ name = "Electric Pump", rate = 40, cost = 900 },
	{ name = "Turbo Pump", rate = 100, cost = 6000 },
	{ name = "Cloud Machine", rate = 250, cost = 35000 },
	{ name = "Sky Factory", rate = 600, cost = 180000 },
}

-- How many balloons you can carry at once.
Config.Hands = {
	{ name = "Two Hands", capacity = 10, cost = 0 },
	{ name = "Basket", capacity = 30, cost = 40 },
	{ name = "Wagon", capacity = 80, cost = 600 },
	{ name = "Hot Air Basket", capacity = 200, cost = 5000 },
	{ name = "Blimp", capacity = 500, cost = 30000 },
}

-- While you're offline your pump keeps going at half speed, for up to an hour.
Config.OfflineRate = 0.5
Config.OfflineCapSeconds = 3600

----------------------------------------------------------------------
-- HEISTS
----------------------------------------------------------------------
Config.StealHoldSeconds = 3
Config.StealFraction = 0.15 -- share of the island's balloons taken per heist
Config.StealMinBalloons = 25 -- islands smaller than this can't be robbed
Config.StealShieldSeconds = 45 -- an island can't be robbed again for this long

Config.PillowRange = 9
Config.PillowCooldown = 1.2
Config.DizzySeconds = 1.5

Config.FlightSeconds = 2.5
Config.HomeCooldown = 8

----------------------------------------------------------------------
-- MONETIZATION
-- Passes save time; they can't stop you being robbed. Crates (paid random
-- items) are cosmetic only, show their odds before purchase, and are hidden
-- for players in countries where they're restricted (see PolicyService).
-- Create these in the Creator Dashboard and paste the IDs here.
----------------------------------------------------------------------
Config.GamePasses = {
	{ key = "DoubleCoins", id = 0, price = 199, name = "2x Coins", description = "Your balloons earn double coins." },
	{ key = "MegaPump", id = 0, price = 249, name = "Mega Pump", description = "Your pump makes balloons twice as fast." },
	{ key = "BigHands", id = 0, price = 149, name = "Big Hands", description = "Carry twice as many balloons." },
}

-- Rewards scale with your pump level, so packs stay useful.
Config.Products = {
	{ key = "CoinsSmall", id = 0, price = 49, name = "Coin Pouch", description = "Instant coins.", coins = 1000 },
	{ key = "CoinsLarge", id = 0, price = 199, name = "Coin Chest", description = "Lots of instant coins.", coins = 6000 },
	{ key = "CrateKey", id = 0, price = 49, name = "Mystery Crate", description = "Open one Mystery Crate.", crate = true },
	{ key = "ShopReroll", id = 0, price = 19, name = "Shop Reroll", description = "New skins in the Daily Shop.", reroll = true },
}

----------------------------------------------------------------------
-- BALLOON SKINS (cosmetic): from Mystery Crates or the Daily Shop.
-- Your equipped skin colors your island's balloons and the ones you carry.
----------------------------------------------------------------------
Config.Rarities = {
	{ name = "Common", color = Color3.fromRGB(200, 200, 200), odds = 55, refund = 100, shopPrice = 800 },
	{ name = "Rare", color = Color3.fromRGB(80, 160, 255), odds = 28, refund = 300, shopPrice = 2500 },
	{ name = "Epic", color = Color3.fromRGB(190, 90, 255), odds = 12, refund = 800, shopPrice = 7000 },
	{ name = "Legendary", color = Color3.fromRGB(255, 200, 40), odds = 4.5, refund = 2500, shopPrice = 20000 },
	{ name = "Mythic", color = Color3.fromRGB(255, 80, 120), odds = 0.5, refund = 8000, shopPrice = 60000 },
}

Config.Skins = {
	{ id = "Party", name = "Party Mix", rarity = 1 }, -- everyone starts with this
	{ id = "Bubblegum", name = "Bubblegum", rarity = 1, colors = { Color3.fromRGB(255, 150, 200), Color3.fromRGB(255, 190, 220) } },
	{ id = "Ocean", name = "Ocean", rarity = 1, colors = { Color3.fromRGB(60, 140, 255), Color3.fromRGB(90, 220, 240) } },
	{ id = "Lemon", name = "Lemonade", rarity = 1, colors = { Color3.fromRGB(255, 240, 90), Color3.fromRGB(255, 255, 200) } },
	{ id = "Forest", name = "Forest", rarity = 2, colors = { Color3.fromRGB(40, 160, 70), Color3.fromRGB(140, 220, 90) } },
	{ id = "Sunset", name = "Sunset", rarity = 2, colors = { Color3.fromRGB(255, 120, 60), Color3.fromRGB(255, 70, 120), Color3.fromRGB(255, 190, 80) } },
	{ id = "Chrome", name = "Chrome", rarity = 2, colors = { Color3.fromRGB(220, 220, 230) }, material = "Foil" },
	{ id = "Glow", name = "Glow Stick", rarity = 3, colors = { Color3.fromRGB(120, 255, 120), Color3.fromRGB(120, 255, 255) }, neon = true },
	{ id = "Candy", name = "Candy Shop", rarity = 3, colors = { Color3.fromRGB(255, 90, 90), Color3.new(1, 1, 1) }, neon = true },
	{ id = "Gold", name = "Solid Gold", rarity = 4, colors = { Color3.fromRGB(255, 200, 60) }, material = "Foil" },
	{ id = "Rainbow", name = "Rainbow", rarity = 4, rainbow = true },
	{ id = "Galaxy", name = "Galaxy", rarity = 5, colors = { Color3.fromRGB(60, 20, 120), Color3.fromRGB(150, 60, 255), Color3.fromRGB(255, 120, 255) }, neon = true },
}

Config.CrateCoinCost = 2500
Config.CratePity = 10 -- Epic or better guaranteed at least every 10 crates
Config.ShopOffers = 3
Config.ShopRerollCost = 500 -- coins, after the free daily reroll

-- For testing in Studio: pretend the player owns every game pass.
Config.StudioOwnsAllPasses = false

-- Sounds built into the Roblox client; swap in rbxassetid:// sounds from
-- the Creator Store for something punchier.
Config.Sounds = {
	Pop = "rbxasset://sounds/electronicpingshort.wav",
	Bonk = "rbxasset://sounds/swoosh.wav",
	Alert = "rbxasset://sounds/button.wav",
	Tie = "rbxasset://sounds/snap.wav",
}

Config.BalloonColors = {
	Color3.fromRGB(255, 80, 90),
	Color3.fromRGB(255, 170, 40),
	Color3.fromRGB(255, 230, 70),
	Color3.fromRGB(90, 210, 110),
	Color3.fromRGB(70, 170, 255),
	Color3.fromRGB(180, 110, 255),
	Color3.fromRGB(255, 120, 200),
}

Config.SkinsById = {}
for _, skin in Config.Skins do
	Config.SkinsById[skin.id] = skin
end

Config.GamePassesByKey = {}
for _, pass in Config.GamePasses do
	Config.GamePassesByKey[pass.key] = pass
end

-- The color and material of balloon number i (of total) for a skin.
function Config.SkinLook(skinId: string, i: number, total: number): (Color3, Enum.Material)
	local skin = Config.SkinsById[skinId] or Config.SkinsById.Party
	local material = Enum.Material.SmoothPlastic
	if skin.neon then
		material = Enum.Material.Neon
	elseif skin.material then
		material = Enum.Material[skin.material]
	end
	if skin.rainbow then
		return Color3.fromHSV((i / math.max(1, total)) % 1, 0.85, 1), Enum.Material.Neon
	end
	local colors = skin.colors or Config.BalloonColors
	return colors[(i - 1) % #colors + 1], material
end

function Config.PumpRate(level: number, hasMegaPump: boolean?): number
	local pump = Config.Pumps[level] or Config.Pumps[1]
	return pump.rate * (hasMegaPump and 2 or 1)
end

function Config.Capacity(level: number, hasBigHands: boolean?): number
	local hands = Config.Hands[level] or Config.Hands[1]
	return hands.capacity * (hasBigHands and 2 or 1)
end

return Config
