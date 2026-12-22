-- The eight player lairs: who has which, and the dragons and eggs on show.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldMap = require(ReplicatedStorage.Shared.WorldMap)
local Dragon = require(ReplicatedStorage.Shared.Dragon)
local World = require(script.Parent.World)
local Anchors = require(script.Parent.Anchors)

local Lairs = {}

export type Lair = {
	index: number,
	center: Vector3,
	facing: CFrame,
	spawn: SpawnLocation,
	owner: Player?,
	shown: { [string]: { part: BasePart, stamp: string } },
}
-- What Main wants on show.
export type DragonView = { uid: number, seed: number, price: number?, minutes: number?, hold: number }
export type EggView = { look: number, readyAt: number }

-- Main sets these.
Lairs.OnSteal = function(_player: Player, _owner: Player, _uid: number) end
Lairs.OnRent = function(_player: Player, _owner: Player, _uid: number) end
Lairs.OnRide = function(_player: Player, _uid: number) end
Lairs.OnHatch = function(_player: Player, _index: number) end

local lairs: { Lair } = {}

function Lairs.Init()
	for index, spot in World.LairSpots do
		lairs[index] = { index = index, center = spot.center, facing = spot.facing, spawn = spot.spawn, shown = {} }
	end
end

function Lairs.Of(player: Player): Lair?
	for _, lair in lairs do
		if lair.owner == player then
			return lair
		end
	end
	return nil
end

function Lairs.Claim(player: Player): Lair?
	for _, lair in lairs do
		if not lair.owner then
			lair.owner = player
			World.LairSpots[lair.index].sign.Text = player.DisplayName .. "'s Lair"
			player.RespawnLocation = lair.spawn
			player:SetAttribute("Lair", lair.index)
			return lair
		end
	end
	return nil
end

function Lairs.Release(player: Player)
	local lair = Lairs.Of(player)
	if lair then
		lair.owner = nil
		World.LairSpots[lair.index].sign.Text = "Empty lair"
		for _, item in lair.shown do
			item.part:Destroy()
		end
		table.clear(lair.shown)
	end
end

function Lairs.IsIn(lair: Lair, position: Vector3): boolean
	local offset = position - lair.center
	return math.abs(offset.Y) < 30 and offset.X * offset.X + offset.Z * offset.Z < WorldMap.LairRadius ^ 2
end

-- Twelve places round the edge, looking in, leaving the entrance clear. They
-- fill from the back outwards so a few dragons still look spread out.
local FILL_ORDER = { 6, 8, 4, 10, 2, 12, 7, 5, 9, 3, 11, 1 }
local function dragonSpot(lair: Lair, slot: number): CFrame
	local angle = math.rad(42 + (FILL_ORDER[slot] - 1) / 11 * 276)
	local at = lair.facing * Vector3.new(math.sin(angle) * 30, 0.4, -math.cos(angle) * 30)
	return CFrame.lookAt(at, Vector3.new(lair.center.X, at.Y, lair.center.Z))
end

local function eggSpot(lair: Lair, slot: number): CFrame
	local angle = (slot - 1) / 6 * math.pi * 2
	return lair.facing * CFrame.new(math.sin(angle) * 10, 0.6, -math.cos(angle) * 10)
end

-- Makes the lair show exactly these dragons and eggs, touching only what
-- changed.
function Lairs.Show(player: Player, dragons: { DragonView }, eggs: { EggView })
	local lair = Lairs.Of(player)
	if not lair then
		return
	end
	local wanted = {}

	local function want(id: string, stamp: string, build: () -> BasePart)
		wanted[id] = true
		local item = lair.shown[id]
		if item and item.stamp == stamp then
			return
		end
		if item then
			item.part:Destroy()
		end
		lair.shown[id] = { stamp = stamp, part = build() }
	end

	for slot, view in dragons do
		if slot > 12 then
			break
		end
		local traits = Dragon.FromSeed(view.seed)
		want("d" .. view.uid, table.concat({ slot, view.price or 0, view.minutes or 0, view.hold }, "/"), function()
			local prompts: { Anchors.PromptInfo } = {
				{
					name = "Ride", text = "Ride", key = Enum.KeyCode.E, onTriggered = function(who)
						if who == player then
							Lairs.OnRide(who, view.uid)
						end
					end,
				},
				{
					name = "Steal", text = "Steal", key = Enum.KeyCode.E, hold = view.hold, onTriggered = function(who)
						if who ~= player then
							Lairs.OnSteal(who, player, view.uid)
						end
					end,
				},
			}
			if view.price then
				table.insert(prompts, {
					name = "Rent", text = `Rent {view.minutes} min for {view.price}`, key = Enum.KeyCode.R, hold = 0.4, offset = 76, onTriggered = function(who)
						if who ~= player then
							Lairs.OnRent(who, player, view.uid)
						end
					end,
				})
			end
			return Anchors.New("DragonAnchor", dragonSpot(lair, slot), {
				Kind = "Lair", Seed = view.seed, OwnerId = player.UserId, Price = view.price,
			}, traits.name, prompts)
		end)
	end

	for slot, view in eggs do
		want("e" .. slot, view.look .. "/" .. view.readyAt, function()
			return Anchors.New("EggAnchor", eggSpot(lair, slot), {
				Kind = "Nest", Look = view.look, ReadyAt = view.readyAt, OwnerId = player.UserId,
			}, "Dragon egg", {
				{
					name = "Hatch", text = "Hatch!", key = Enum.KeyCode.E, hold = 0.6, onTriggered = function(who)
						if who == player then
							Lairs.OnHatch(who, slot)
						end
					end,
				},
			})
		end)
	end

	for id, item in lair.shown do
		if not wanted[id] then
			item.part:Destroy()
			lair.shown[id] = nil
		end
	end
end

return Lairs
