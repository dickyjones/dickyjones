-- Monsters on the server are invisible anchors carrying a prompt and some
-- attributes; every client draws the cute model and animates it
-- (see client/Monsters.client.luau). Wild monsters roam the wild islands
-- and can be tamed; tamed monsters live on their owner's island and can be
-- stolen.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Islands = require(script.Parent.Islands)

local Monsters = {}

-- Main sets these.
Monsters.Handlers = {
	tame = function(_player: Player, _slot) end,
	steal = function(_player: Player, _plot, _monsterId: number) end,
}

local TAG = "MonsterAnchor"
local rng = Random.new()
local folder: Folder
local wildSlots = {}

local speciesByRarity: { [number]: { string } } = {}
for _, species in Config.Monsters do
	speciesByRarity[species.rarity] = speciesByRarity[species.rarity] or {}
	table.insert(speciesByRarity[species.rarity], species.id)
end

local function rollSpecies(odds: { number }): string
	local total = 0
	for rarity, weight in odds do
		if speciesByRarity[rarity] then
			total += weight
		end
	end
	local roll = rng:NextNumber() * total
	for rarity, weight in odds do
		if speciesByRarity[rarity] then
			roll -= weight
			if roll <= 0 then
				local pool = speciesByRarity[rarity]
				return pool[rng:NextInteger(1, #pool)]
			end
		end
	end
	return Config.Monsters[1].id
end

local function makeAnchor(speciesId: string, position: Vector3): BasePart
	local anchor = Instance.new("Part")
	anchor.Name = "MonsterAnchor"
	anchor.Size = Vector3.new(2, 2, 2)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.Position = position + Vector3.new(0, 1, 0)
	anchor:SetAttribute("Species", speciesId)
	CollectionService:AddTag(anchor, TAG)
	return anchor
end

----------------------------------------------------------------------
-- Wild monsters
----------------------------------------------------------------------
local function spawnWild(slot)
	local wild = slot.wild
	local speciesId = rollSpecies(Config.WildTiers[wild.tier].monsterOdds)
	local species = Config.MonstersById[speciesId]
	local anchor = makeAnchor(speciesId, Islands.RandomPointOn(wild.center, wild.radius, 10, rng))
	anchor:SetAttribute("Wild", true)

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "TamePrompt"
	prompt.ActionText = "Tame"
	prompt.ObjectText = species.name .. " (" .. Format.Number(Config.TameCost[species.rarity]) .. " coins)"
	prompt.HoldDuration = Config.TameHoldSeconds
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = anchor
	prompt.Triggered:Connect(function(player)
		Monsters.Handlers.tame(player, slot)
	end)

	anchor.Parent = folder
	slot.anchor = anchor
	slot.speciesId = speciesId
end

-- Called once a wild monster has been tamed.
function Monsters.ClearWild(slot)
	if slot.anchor then
		slot.anchor:Destroy()
		slot.anchor = nil
	end
	task.delay(Config.WildMonsterRespawnSeconds, spawnWild, slot)
end

function Monsters.Init()
	folder = Instance.new("Folder")
	folder.Name = "WildMonsters"
	folder.Parent = workspace
	for _, wild in Islands.Wild() do
		for _ = 1, Config.WildMonstersPerIsland do
			local slot = { wild = wild }
			table.insert(wildSlots, slot)
			spawnWild(slot)
		end
	end
	-- Wild monsters wander to a new spot now and then (clients animate the walk).
	task.spawn(function()
		while true do
			task.wait(2)
			for _, slot in wildSlots do
				if slot.anchor and rng:NextNumber() < 0.3 then
					slot.anchor.Position = Islands.RandomPointOn(slot.wild.center, slot.wild.radius, 10, rng) + Vector3.new(0, 1, 0)
				end
			end
		end
	end)
end

----------------------------------------------------------------------
-- Monsters living on a player's island
----------------------------------------------------------------------
-- Shows up to Config.MaxShownMonsters of the owner's monsters (best first).
function Monsters.SetIslandMonsters(plot, ownerUserId: number, monsters, stealHold: number)
	if not plot.model then
		return
	end
	local shown = table.clone(monsters)
	table.sort(shown, function(a, b)
		local sa, sb = Config.MonstersById[a.s], Config.MonstersById[b.s]
		return (sa and sa.bonus or 0) > (sb and sb.bonus or 0)
	end)
	local ids = {}
	for i = 1, math.min(#shown, Config.MaxShownMonsters) do
		table.insert(ids, shown[i].id .. shown[i].s)
	end
	local key = table.concat(ids, ",") .. "|" .. stealHold
	if plot.monsterKey == key and plot.monsterFolder and plot.monsterFolder.Parent then
		return
	end
	plot.monsterKey = key
	if plot.monsterFolder then
		plot.monsterFolder:Destroy()
	end
	local holder = Instance.new("Folder")
	holder.Name = "Monsters"
	holder.Parent = plot.model
	plot.monsterFolder = holder

	local pivot = plot.model:GetPivot()
	local count = math.min(#shown, Config.MaxShownMonsters)
	for i = 1, count do
		local monster = shown[i]
		local angle = (i - 1) / math.max(1, count) * math.pi * 2 + 0.4
		local r = 16 + (i % 2) * 8
		local position = pivot.Position + Vector3.new(math.cos(angle) * r, 0, math.sin(angle) * r)
		local anchor = makeAnchor(monster.s, position)
		anchor:SetAttribute("OwnerUserId", ownerUserId)
		anchor:SetAttribute("MonsterId", monster.id)

		local species = Config.MonstersById[monster.s]
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "StealPrompt"
		prompt.ActionText = "Steal"
		prompt.ObjectText = species and species.name or "Monster"
		prompt.HoldDuration = stealHold + Config.MonsterStealExtraHold
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt.Parent = anchor
		prompt.Triggered:Connect(function(player)
			Monsters.Handlers.steal(player, plot, monster.id)
		end)
		anchor.Parent = holder
	end
end

-- Rolls a random species with the given odds table (used by Main for gifts).
Monsters.RollSpecies = rollSpecies

return Monsters
