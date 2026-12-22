-- Eggs lying around the island, including the good ones in caves and any that
-- somebody dropped. What's inside is decided here and never sent to clients.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Dragon = require(ReplicatedStorage.Shared.Dragon)
local World = require(script.Parent.World)
local Anchors = require(script.Parent.Anchors)

local Eggs = {}

-- t = biome it came from, l = how the shell looks, s = the dragon inside.
export type Egg = { s: number, l: number, t: number }

-- Main sets this. Return true if the player took the egg.
Eggs.OnPickUp = function(_player: Player, _egg: Egg): boolean
	return false
end

local rng = Random.new()
local function random(low: number, high: number): number
	return rng:NextInteger(low, high)
end
Eggs.Random = random

function Eggs.New(biome: number, cave: boolean?): Egg
	local info = Config.Biomes[biome]
	return {
		s = Dragon.Roll(random, if cave then info.caveOdds else info.odds, info.elements),
		l = random(1, 1000000),
		t = biome,
	}
end

local function place(egg: Egg, at: Vector3, kind: string, onTaken: () -> ()): BasePart
	local part: BasePart
	part = Anchors.New("EggAnchor", CFrame.new(at) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), { Kind = kind, Look = egg.l, Biome = egg.t }, `{Config.Biomes[egg.t].name} egg`, {
		{
			name = "Take", text = "Pick up", key = Enum.KeyCode.E, hold = 0.4, range = 16, onTriggered = function(player)
				if part.Parent and Eggs.OnPickUp(player, egg) then
					part:Destroy()
					onTaken()
				end
			end,
		},
	})
	return part
end

local function wildEgg(biome: number)
	place(Eggs.New(biome), World.RandomSpot(biome), "Wild", function()
		task.delay(Config.EggRespawnSeconds, wildEgg, biome)
	end)
end

local function caveEgg(cave: { position: Vector3, biome: number })
	place(Eggs.New(cave.biome, true), cave.position + Vector3.new(0, 0.3, 0), "Cave", function()
		task.delay(Config.CaveEggRespawnSeconds, caveEgg, cave)
	end)
end

-- Somebody was bonked, fell, or left while holding this egg.
function Eggs.Drop(egg: Egg, near: Vector3)
	local ground = World.GroundAt(near.X, near.Z)
	local at = Vector3.new(near.X, math.max(ground.Y, 0), near.Z)
	local part = place(egg, at, "Dropped", function() end)
	task.delay(Config.DroppedEggSeconds, function()
		part:Destroy()
	end)
end

function Eggs.Init()
	for biome, info in Config.Biomes do
		for _ = 1, info.eggs do
			wildEgg(biome)
		end
	end
	for _, cave in World.Caves do
		caveEgg(cave)
	end
end

return Eggs
