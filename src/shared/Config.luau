-- All game tuning lives here.
local Config = {}

Config.GameName = "Balloon Heist"

----------------------------------------------------------------------
-- WORLD
----------------------------------------------------------------------
Config.MaxPlots = 8 -- also set Max Players to 8 in Game Settings
Config.HubCenter = Vector3.new(0, 80, 0)
Config.HubRadius = 110
Config.PlotRingRadius = 380
Config.PlotRadius = 40
Config.PlotBaseHeight = 50
Config.RiseSpeed = 3 -- studs per second while an island floats up/down
Config.CloudSeaHeight = -40 -- fall below this and you're sent home

-- Wild islands: scattered far out, with free balloons and monsters to tame.
-- Farther islands (higher tier) have richer balloons and rarer monsters.
Config.WildIslandCount = 12
Config.WildMinDistance = 720
Config.WildMaxDistance = 1350
Config.WildNames = {
	"Marshmallow Meadow", "Gumdrop Cliffs", "Sleepy Cloud", "Fizzy Peaks",
	"Pudding Pond", "Sprinkle Shore", "Lullaby Hill", "Bubble Bay",
	"Jellybean Jungle", "Cotton Candy Cove", "Moonbeam Mesa", "Rainbow Rim",
}
Config.WildTiers = {
	{ name = "Near", balloonValue = 2, monsterOdds = { 70, 25, 5, 0, 0 } },
	{ name = "Far", balloonValue = 5, monsterOdds = { 45, 35, 15, 5, 0 } },
	{ name = "Very Far", balloonValue = 12, monsterOdds = { 25, 35, 25, 12, 3 } },
}
Config.WildBalloonsPerIsland = 10
Config.WildMonstersPerIsland = 3
Config.WildMonsterRespawnSeconds = 30

-- How high an island floats above its base height (slows down as it grows).
function Config.IslandLift(balloons: number): number
	return math.min(500, 45 * math.log10(1 + math.max(0, balloons)))
end

-- Balloon rides take longer over longer distances.
function Config.FlightTime(distance: number): number
	return math.clamp(1.5 + distance / 250, 2, 6)
end

----------------------------------------------------------------------
-- BALLOONS & COINS
----------------------------------------------------------------------
Config.StarterBalloons = 10
Config.HubBalloons = 30 -- loose balloons on the hub at once
Config.FieldRespawnSeconds = 3
Config.GoldenChance = 0.06
Config.GoldenMultiplier = 10

-- Every tied balloon earns this many coins per second.
Config.CoinsPerBalloonPerSecond = 0.05

----------------------------------------------------------------------
-- CLICKING (the big PUMP! button)
-- Each Click Power level doubles balloons per click.
----------------------------------------------------------------------
Config.MaxClicksPerSecond = 12 -- the server ignores clicks beyond this
Config.MaxClickLevel = 15
function Config.ClickPower(level: number): number
	return 2 ^ (level - 1)
end
function Config.ClickUpgradeCost(level: number): number
	-- Cost to go from `level` to `level + 1`.
	return math.floor(50 * 8 ^ (level - 1))
end

----------------------------------------------------------------------
-- PUMPS: buy as many as you like; each one costs 15% more than the last.
-- rate = balloons per second, each.
----------------------------------------------------------------------
Config.CostGrowth = 1.15
Config.Producers = {
	{ id = "HandPump", name = "Hand Pump", rate = 0.2, cost = 15 },
	{ id = "BikePump", name = "Bike Pump", rate = 1, cost = 100 },
	{ id = "Compressor", name = "Air Compressor", rate = 8, cost = 1100 },
	{ id = "CloudFarm", name = "Cloud Farm", rate = 47, cost = 12000 },
	{ id = "Factory", name = "Balloon Factory", rate = 260, cost = 130000 },
	{ id = "Storm", name = "Storm Engine", rate = 1400, cost = 1400000 },
	{ id = "Rainbow", name = "Rainbow Rig", rate = 7800, cost = 20000000 },
	{ id = "Moon", name = "Moon Pump", rate = 44000, cost = 330000000 },
}

function Config.ProducerCost(producer, owned: number): number
	return math.floor(producer.cost * Config.CostGrowth ^ owned)
end

-- How many balloons you can carry at once.
Config.Hands = {
	{ name = "Two Hands", capacity = 10, cost = 0 },
	{ name = "Basket", capacity = 30, cost = 40 },
	{ name = "Wagon", capacity = 100, cost = 600 },
	{ name = "Hot Air Basket", capacity = 400, cost = 5000 },
	{ name = "Blimp", capacity = 2000, cost = 40000 },
	{ name = "Sky Ship", capacity = 10000, cost = 400000 },
	{ name = "Cloud Whale", capacity = 60000, cost = 4000000 },
	{ name = "Pocket Sky", capacity = 400000, cost = 50000000 },
}

-- While you're offline your pumps keep going at half speed, for up to an hour.
Config.OfflineRate = 0.5
Config.OfflineCapSeconds = 3600

----------------------------------------------------------------------
-- MONSTERS: tame them on wild islands; each one boosts everything you
-- make (clicks and pumps). They live on your island and can be stolen.
----------------------------------------------------------------------
Config.Monsters = {
	{ id = "Puffling", name = "Puffling", rarity = 1, bonus = 0.10, body = Color3.fromRGB(255, 240, 250), accent = Color3.fromRGB(255, 170, 200), size = 3, look = "wings" },
	{ id = "Gumdrop", name = "Gumdrop Slime", rarity = 1, bonus = 0.10, body = Color3.fromRGB(120, 230, 140), accent = Color3.fromRGB(80, 190, 110), size = 3.2, look = "slime" },
	{ id = "CloudKitten", name = "Cloud Kitten", rarity = 2, bonus = 0.25, body = Color3.fromRGB(235, 240, 255), accent = Color3.fromRGB(170, 190, 255), size = 3.4, look = "cat" },
	{ id = "BubbleBear", name = "Bubble Bear", rarity = 2, bonus = 0.25, body = Color3.fromRGB(190, 140, 100), accent = Color3.fromRGB(240, 200, 160), size = 3.8, look = "bear" },
	{ id = "ZapBunny", name = "Zap Bunny", rarity = 3, bonus = 0.6, body = Color3.fromRGB(255, 240, 120), accent = Color3.fromRGB(255, 180, 40), size = 3.2, look = "bunny" },
	{ id = "MoonMoth", name = "Moon Moth", rarity = 3, bonus = 0.6, body = Color3.fromRGB(180, 160, 255), accent = Color3.fromRGB(120, 230, 255), size = 3.2, look = "wings" },
	{ id = "JellyPup", name = "Jelly Pup", rarity = 4, bonus = 1.5, body = Color3.fromRGB(255, 120, 160), accent = Color3.fromRGB(255, 200, 220), size = 3.6, look = "dog" },
	{ id = "StarDrake", name = "Star Drake", rarity = 4, bonus = 1.5, body = Color3.fromRGB(90, 120, 255), accent = Color3.fromRGB(255, 220, 90), size = 4.2, look = "drake" },
	{ id = "RainbowYeti", name = "Rainbow Yeti", rarity = 5, bonus = 4, body = Color3.fromRGB(250, 250, 255), accent = Color3.fromRGB(255, 120, 200), size = 5, look = "yeti" },
}
-- Coins to tame, by rarity (Common .. Mythic).
Config.TameCost = { 200, 2500, 30000, 400000, 6000000 }
Config.TameHoldSeconds = 2
Config.MaxShownMonsters = 8 -- per island; the rest rest in the pen

-- How many monsters your pen holds.
Config.Pens = {
	{ name = "Tiny Pen", capacity = 3, cost = 0 },
	{ name = "Cozy Pen", capacity = 5, cost = 1000 },
	{ name = "Big Pen", capacity = 8, cost = 15000 },
	{ name = "Monster Barn", capacity = 12, cost = 200000 },
	{ name = "Monster Ranch", capacity = 18, cost = 3000000 },
	{ name = "Sky Zoo", capacity = 25, cost = 40000000 },
}

----------------------------------------------------------------------
-- HEISTS & DEFENSE
----------------------------------------------------------------------
Config.StealMinBalloons = 25 -- islands smaller than this can't be robbed
Config.MonsterStealExtraHold = 2 -- monsters take longer to steal than balloons

Config.Defense = {
	{
		key = "Lock",
		name = "Lock",
		description = "Thieves must hold longer to steal.",
		costs = { 0, 500, 5000, 50000, 500000, 5000000 },
		value = function(level: number): number
			return 3 + (level - 1) * 1.5 -- seconds to steal balloons
		end,
		format = "%.1fs to steal",
	},
	{
		key = "Vault",
		name = "Vault",
		description = "Thieves grab a smaller share of your balloons.",
		costs = { 0, 800, 8000, 80000, 800000, 8000000 },
		value = function(level: number): number
			return 0.15 - (level - 1) * 0.02 -- share taken per heist
		end,
		format = "%d%% per heist",
		percent = true,
	},
	{
		key = "Bubble",
		name = "Bubble Shield",
		description = "Longer protection after you've been robbed.",
		costs = { 0, 600, 6000, 60000, 600000, 6000000 },
		value = function(level: number): number
			return 45 + (level - 1) * 30 -- seconds of protection
		end,
		format = "%ds shield",
	},
}
Config.DefenseByKey = {}
for _, defense in Config.Defense do
	Config.DefenseByKey[defense.key] = defense
end

Config.PillowRange = 9
Config.PillowCooldown = 1.2
Config.DizzySeconds = 1.5
Config.HomeCooldown = 8
Config.TravelCooldown = 5

----------------------------------------------------------------------
-- MONETIZATION
-- Passes save time; they can't stop you being robbed. Crates (paid random
-- items) are cosmetic only, show their odds before purchase, and are hidden
-- for players in countries where they're restricted (see PolicyService).
-- Create these in the Creator Dashboard and paste the IDs here.
----------------------------------------------------------------------
Config.GamePasses = {
	{ key = "DoubleCoins", id = 0, price = 199, name = "2x Coins", description = "Your balloons earn double coins." },
	{ key = "MegaPump", id = 0, price = 249, name = "Mega Pump", description = "All your pumps make balloons twice as fast." },
	{ key = "BigHands", id = 0, price = 149, name = "Big Hands", description = "Carry twice as many balloons." },
}

-- Coin packs give at least `coins`, or `minutes` of your current coin income if that's more.
Config.Products = {
	{ key = "CoinsSmall", id = 0, price = 49, name = "Coin Pouch", description = "Instant coins (10 minutes of income).", coins = 1000, minutes = 10 },
	{ key = "CoinsLarge", id = 0, price = 199, name = "Coin Chest", description = "Lots of instant coins (1 hour of income).", coins = 6000, minutes = 60 },
	{ key = "CrateKey", id = 0, price = 49, name = "Mystery Crate", description = "Open one Mystery Crate.", crate = true },
	{ key = "ShopReroll", id = 0, price = 19, name = "Shop Reroll", description = "New skins in the Daily Shop.", reroll = true },
}

-- For testing in Studio: pretend the player owns every game pass.
Config.StudioOwnsAllPasses = false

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

Config.MonstersById = {}
for _, monster in Config.Monsters do
	Config.MonstersById[monster.id] = monster
end

function Config.Capacity(level: number, hasBigHands: boolean?): number
	local hands = Config.Hands[level] or Config.Hands[1]
	return hands.capacity * (hasBigHands and 2 or 1)
end

function Config.PenCapacity(level: number): number
	return (Config.Pens[level] or Config.Pens[1]).capacity
end

-- Monsters add up: two +25% monsters make you 1.5x.
function Config.MonsterMultiplier(monsters): number
	local total = 1
	for _, monster in monsters do
		local species = Config.MonstersById[monster.s]
		if species then
			total += species.bonus
		end
	end
	return total
end

-- Balloons per second from pumps, before monsters and passes.
function Config.BaseProduction(producers): number
	local total = 0
	for _, producer in Config.Producers do
		total += producer.rate * (producers[producer.id] or 0)
	end
	return total
end

return Config
