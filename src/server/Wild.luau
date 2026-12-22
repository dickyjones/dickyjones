-- Wild dragons that wander their biome until somebody tames them, and the
-- town stable's rental dragons.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Dragon = require(ReplicatedStorage.Shared.Dragon)
local Format = require(ReplicatedStorage.Shared.Format)
local WorldMap = require(ReplicatedStorage.Shared.WorldMap)
local World = require(script.Parent.World)
local Anchors = require(script.Parent.Anchors)
local Eggs = require(script.Parent.Eggs)

local Wild = {}

-- Main sets these. OnTame returns true if the dragon was tamed.
Wild.OnTame = function(_player: Player, _seed: number): boolean
	return false
end
Wild.OnRentStable = function(_player: Player, _slot: number) end

Wild.Stable = {} :: { { seed: number, price: number } }

local rng = Random.new()
local roaming: { [BasePart]: { home: Vector3, nextMove: number } } = {}

local function spawnWild(biome: number)
	local info = Config.Biomes[biome]
	local seed = Dragon.Roll(Eggs.Random, info.odds, info.elements)
	local traits = Dragon.FromSeed(seed)
	local home = World.RandomSpot(biome)
	local part: BasePart
	part = Anchors.New("DragonAnchor", CFrame.new(home), { Kind = "Wild", Seed = seed }, traits.name, {
		{
			name = "Tame",
			text = `Tame for {Format.Number(Config.TameCost[traits.rarity])} (ride with {Config.TamePower(traits.power)} power)`,
			key = Enum.KeyCode.E,
			hold = Config.TameHold,
			range = 24,
			onTriggered = function(player)
				if part.Parent and Wild.OnTame(player, seed) then
					roaming[part] = nil
					part:Destroy()
					task.delay(Config.WildRespawnSeconds, spawnWild, biome)
				end
			end,
		},
	})
	roaming[part] = { home = home, nextMove = os.clock() + rng:NextNumber(2, 10) }
end

-- Wild dragons amble about near where they appeared. Clients walk the model
-- smoothly to wherever the anchor jumps to.
function Wild.Step()
	local now = os.clock()
	for part, roam in roaming do
		if now >= roam.nextMove then
			roam.nextMove = now + rng:NextNumber(6, 14)
			local angle, distance = rng:NextNumber(0, math.pi * 2), rng:NextNumber(5, 45)
			local x, z = roam.home.X + math.cos(angle) * distance, roam.home.Z + math.sin(angle) * distance
			if WorldMap.IsGoodGround(World.Map, x, z) then
				part.CFrame = CFrame.new(World.GroundAt(x, z))
			end
		end
	end
end

local stableParts: { BasePart } = {}

function Wild.RefreshStable()
	for _, part in stableParts do
		part:Destroy()
	end
	table.clear(stableParts)
	for slot, offer in Config.Stable do
		local seed = Dragon.NewSeed(offer.rarity, Eggs.Random(0, Dragon.MaxBase))
		Wild.Stable[slot] = { seed = seed, price = offer.price }
		table.insert(stableParts, Anchors.New("DragonAnchor", World.StableStalls[slot], {
			Kind = "Stable", Seed = seed, Price = offer.price,
		}, Dragon.FromSeed(seed).name, {
			{
				name = "Rent",
				text = `Rent {Config.StableMinutes} min for {Format.Number(offer.price)}`,
				key = Enum.KeyCode.E,
				hold = 0.4,
				range = 16,
				onTriggered = function(player)
					Wild.OnRentStable(player, slot)
				end,
			},
		}))
	end
end

function Wild.Init()
	for biome, info in Config.Biomes do
		for _ = 1, info.wild do
			spawnWild(biome)
		end
	end
	Wild.RefreshStable()
end

return Wild
