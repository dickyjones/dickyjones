-- All game tuning lives here.
local Config = {}

----------------------------------------------------------------------
-- PLAYERS
----------------------------------------------------------------------
Config.MaxPlayers = 8 -- one lair each; set the same number in Game Settings
Config.StartCoins = 100
Config.WalkSpeed = 20
Config.ThiefSpeed = 17 -- slower than the owner chasing them
Config.OfflineRate = 0.5 -- dragons earn half while you're away...
Config.OfflineHours = 2 -- ...for up to this long

----------------------------------------------------------------------
-- BIOMES. Farther out means better odds. `odds` are weights for Common,
-- Uncommon, Rare, Epic, Legendary, Mythic. Caves use `caveOdds`.
----------------------------------------------------------------------
Config.Biomes = {
	{
		name = "Meadow", eggs = 16, wild = 5, hatchSeconds = 20,
		odds = { 70, 24, 5.5, 0.5, 0, 0 }, caveOdds = { 40, 38, 18, 4, 0, 0 },
		elements = { "Sun", "Moss", "Tide" }, color = Color3.fromRGB(130, 215, 110),
	},
	{
		name = "Forest", eggs = 16, wild = 5, hatchSeconds = 45,
		odds = { 45, 38, 14, 2.7, 0.3, 0 }, caveOdds = { 18, 40, 30, 10, 2, 0 },
		elements = { "Moss", "Shadow", "Storm" }, color = Color3.fromRGB(60, 150, 80),
	},
	{
		name = "Desert", eggs = 12, wild = 4, hatchSeconds = 90,
		odds = { 20, 40, 29, 9, 1.8, 0.2 }, caveOdds = { 5, 28, 40, 21, 5.5, 0.5 },
		elements = { "Sun", "Stone", "Crystal" }, color = Color3.fromRGB(235, 200, 120),
	},
	{
		name = "Snow Peaks", eggs = 12, wild = 4, hatchSeconds = 150,
		odds = { 8, 30, 38, 19, 4.5, 0.5 }, caveOdds = { 0, 15, 40, 33, 10, 2 },
		elements = { "Frost", "Crystal", "Storm" }, color = Color3.fromRGB(225, 240, 255),
	},
	{
		name = "Volcano", eggs = 12, wild = 4, hatchSeconds = 240,
		odds = { 0, 15, 40, 32, 11, 2 }, caveOdds = { 0, 0, 30, 45, 20, 5 },
		elements = { "Ember", "Stone", "Shadow" }, color = Color3.fromRGB(255, 110, 60),
	},
}
Config.CavesPerBiome = 3
Config.EggRespawnSeconds = 25
Config.CaveEggRespawnSeconds = 90
Config.DroppedEggSeconds = 60

----------------------------------------------------------------------
-- WILD DRAGONS. You need to be riding a dragon with some power to impress
-- a wild one, so a strong rental is worth paying for.
----------------------------------------------------------------------
Config.TameCost = { 50, 250, 1200, 6000, 30000, 150000 } -- by rarity
Config.TameHold = 2
Config.WildRespawnSeconds = 40

function Config.TamePower(power: number): number
	return math.floor(power * 0.5)
end

----------------------------------------------------------------------
-- RENTING
----------------------------------------------------------------------
Config.RentMinutes = { 5, 10, 15 }
Config.MinRent = 10
Config.MaxRent = 1000000
-- The town stable. New dragons arrive every StableRefreshSeconds.
Config.Stable = {
	{ rarity = 1, price = 25 },
	{ rarity = 2, price = 200 },
	{ rarity = 3, price = 1200 },
	{ rarity = 4, price = 7000 },
}
Config.StableMinutes = 5
Config.StableRefreshSeconds = 600

----------------------------------------------------------------------
-- LAIRS. Index = level. cost[i] is the price of reaching level i.
----------------------------------------------------------------------
Config.Upgrades = {
	Nests = {
		order = 1, name = "More Nests", unit = "nests",
		values = { 2, 3, 4, 5, 6 }, cost = { 0, 500, 4000, 30000, 200000 },
	},
	Space = {
		order = 2, name = "Bigger Lair", unit = "dragons",
		values = { 4, 6, 8, 10, 12 }, cost = { 0, 300, 3000, 25000, 180000 },
	},
	Locks = {
		order = 3, name = "Better Locks", unit = "seconds to steal",
		values = { 3, 4, 5.5, 7, 9 }, cost = { 0, 400, 3500, 28000, 190000 },
	},
}
Config.ShieldSeconds = { 90, 110, 130, 150, 180 } -- after a theft, by Locks level
Config.JoinShieldSeconds = 120

----------------------------------------------------------------------
-- STEALING AND BONKING
----------------------------------------------------------------------
Config.HeistSeconds = 120 -- get home in time or the dragon wriggles free
Config.PillowRange = 11
Config.RiderPillowRange = 22 -- when either player is flying
Config.PillowCooldown = 0.8
Config.DizzySeconds = 2.5
Config.BonkReward = 150

----------------------------------------------------------------------
-- MISC
----------------------------------------------------------------------
Config.BookReward = { 50, 150, 500, 2500, 10000, 50000 } -- first of a kind, by rarity
Config.FlightCeiling = 520
Config.FlightRadius = 1750

function Config.ReleaseValue(income: number): number
	return income * 60
end

-- Sounds built into the Roblox client. Swap in rbxassetid:// sounds from the
-- Creator Store for something punchier.
Config.Sounds = {
	Ping = "rbxasset://sounds/electronicpingshort.wav",
	Swoosh = "rbxasset://sounds/swoosh.wav",
	Alert = "rbxasset://sounds/button.wav",
	Snap = "rbxasset://sounds/snap.wav",
}

return Config
