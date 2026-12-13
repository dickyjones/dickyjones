-- All game tuning lives here. Balance the economy by editing these tables.
local Config = {}

Config.GameName = "Crater Rush"

-- Seconds between swings (the server enforces it, so autoclickers gain nothing).
Config.SwingCooldown = 0.25
Config.OreValue = 1 -- coins per ore when selling
Config.MaxEquippedPets = 3
Config.MaxPets = 60

----------------------------------------------------------------------
-- MONETIZATION
-- Create these in the Creator Dashboard (Monetization > Passes / Developer
-- Products), then paste the IDs here. An id of 0 means "not set up yet":
-- the item still shows in the store but cannot be bought.
----------------------------------------------------------------------
Config.GamePasses = {
	{ key = "DoubleCoins", id = 0, price = 199, name = "2x Coins", description = "Double coins every time you sell." },
	{ key = "AutoMine", id = 0, price = 299, name = "Auto Mine", description = "Mines for you every second, hands free." },
	{ key = "MegaBackpack", id = 0, price = 149, name = "Mega Backpack", description = "Triple backpack capacity, forever." },
	{ key = "LuckyHatch", id = 0, price = 249, name = "Lucky Hatch", description = "2x chance of Epic and Legendary pets." },
}

-- Coin rewards scale with the rebirth multiplier, so packs stay worth buying late game.
Config.Products = {
	{ key = "CoinsSmall", id = 0, price = 49, name = "Bag of Coins", description = "Instant coins.", coins = 5000 },
	{ key = "CoinsMedium", id = 0, price = 149, name = "Chest of Coins", description = "Lots of instant coins.", coins = 25000 },
	{ key = "CoinsLarge", id = 0, price = 399, name = "Vault of Coins", description = "A mountain of coins.", coins = 100000 },
}

-- For testing in Studio: pretend the player owns every game pass.
Config.StudioOwnsAllPasses = false

----------------------------------------------------------------------
-- UPGRADES
----------------------------------------------------------------------
Config.Pickaxes = {
	{ name = "Rusty Pick", power = 1, cost = 0, color = Color3.fromRGB(140, 100, 70) },
	{ name = "Iron Pick", power = 3, cost = 100, color = Color3.fromRGB(170, 170, 180) },
	{ name = "Gold Pick", power = 8, cost = 1200, color = Color3.fromRGB(255, 200, 60) },
	{ name = "Crystal Pick", power = 20, cost = 8000, color = Color3.fromRGB(120, 220, 255) },
	{ name = "Magma Pick", power = 50, cost = 45000, color = Color3.fromRGB(255, 90, 30) },
	{ name = "Meteor Pick", power = 130, cost = 250000, color = Color3.fromRGB(160, 80, 255) },
	{ name = "Void Pick", power = 350, cost = 1500000, color = Color3.fromRGB(30, 20, 50) },
	{ name = "Starforged Pick", power = 1000, cost = 10000000, color = Color3.fromRGB(255, 255, 200) },
}

Config.Backpacks = {
	{ name = "Pouch", capacity = 40, cost = 0 },
	{ name = "Sack", capacity = 100, cost = 200 },
	{ name = "Crate", capacity = 400, cost = 2000 },
	{ name = "Mine Cart", capacity = 1500, cost = 15000 },
	{ name = "Ore Silo", capacity = 6000, cost = 90000 },
	{ name = "Black Hole Bag", capacity = 25000, cost = 600000 },
	{ name = "Pocket Dimension", capacity = 120000, cost = 4000000 },
}

----------------------------------------------------------------------
-- REBIRTH: resets coins, ore, pickaxe and backpack; keeps pets.
----------------------------------------------------------------------
function Config.RebirthCost(rebirths: number): number
	return math.floor(30000 * 2.5 ^ rebirths)
end

function Config.RebirthMultiplier(rebirths: number): number
	return 1 + rebirths * 0.5
end

----------------------------------------------------------------------
-- EGGS & PETS. A pet's bonus adds to the multiplier (bonus 0.5 = +50%).
-- Pets are listed common -> legendary; weights are relative odds.
----------------------------------------------------------------------
Config.Rarities = {
	{ name = "Common", color = Color3.fromRGB(200, 200, 200) },
	{ name = "Rare", color = Color3.fromRGB(80, 160, 255) },
	{ name = "Epic", color = Color3.fromRGB(190, 90, 255) },
	{ name = "Legendary", color = Color3.fromRGB(255, 200, 40) },
}

Config.Eggs = {
	{
		id = "Basic",
		name = "Pebble Egg",
		cost = 500,
		color = Color3.fromRGB(190, 170, 140),
		pets = {
			{ name = "Pebble Pup", bonus = 0.2, weight = 60 },
			{ name = "Dusty Bat", bonus = 0.4, weight = 28 },
			{ name = "Quartz Fox", bonus = 0.8, weight = 10 },
			{ name = "Golden Mole", bonus = 2, weight = 2 },
		},
	},
	{
		id = "Lava",
		name = "Lava Egg",
		cost = 15000,
		color = Color3.fromRGB(255, 90, 30),
		pets = {
			{ name = "Ember Newt", bonus = 1, weight = 55 },
			{ name = "Cinder Hound", bonus = 2, weight = 30 },
			{ name = "Magma Wyrm", bonus = 4, weight = 12 },
			{ name = "Phoenix Chick", bonus = 10, weight = 3 },
		},
	},
	{
		id = "Star",
		name = "Star Egg",
		cost = 400000,
		color = Color3.fromRGB(140, 110, 255),
		pets = {
			{ name = "Comet Cat", bonus = 6, weight = 55 },
			{ name = "Nebula Ray", bonus = 12, weight = 30 },
			{ name = "Pulsar Owl", bonus = 25, weight = 12 },
			{ name = "Galaxy Dragon", bonus = 75, weight = 3 },
		},
	},
}

-- Lookup tables built from the lists above.
Config.EggsById = {}
Config.PetsByName = {}
for _, egg in Config.Eggs do
	Config.EggsById[egg.id] = egg
	for index, pet in egg.pets do
		pet.rarity = index
		pet.egg = egg.id
		Config.PetsByName[pet.name] = pet
	end
end

Config.GamePassesByKey = {}
for _, pass in Config.GamePasses do
	Config.GamePassesByKey[pass.key] = pass
end

return Config
