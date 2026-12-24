-- Everything in the world that's always in the same place: perches, tins,
-- drawers, notes, hoop runs, oddities, dens, sitters and stands. Worked out
-- from the map, so the server and every player agree without sending any.
local Regions = require(script.Parent.Regions)
local WorldMap = require(script.Parent.WorldMap)
local Rng = require(script.Parent.Rng)

local Places = {}

export type Place = { id: number, region: number, at: Vector3 }
export type Drawer = Place & { element: string }
export type Hoop = { at: Vector3, turn: number } -- turn is the way through, in radians
export type HoopRun = Place & { hoops: { Hoop }, length: number }
export type Den = Place & { best: boolean }
export type All = {
	perches: { Place }, -- 1 to 10 by room, 11 is the town
	tins: { Place }, drawers: { Drawer }, notes: { Place }, runs: { HoopRun }, oddities: { Place },
	dens: { Place }, sitters: { Place }, stands: { Place }, landmarks: { Place },
	byChunk: { [number]: { Vector3 } },
}

Places.TINS, Places.DRAWERS, Places.NOTES, Places.RUNS, Places.ODDITIES = 60, 20, 30, 10, 10
Places.TOWN_PERCH = 11
Places.HOOPS = 12 -- in every run
Places.HOOP_SIZE = 28 -- across the inside

local ELEMENTS = { "Moss", "Sun", "Tide", "Stone", "Frost", "Storm", "Shadow", "Ember", "Crystal" }
local P = WorldMap.P
local V3 = Vector3.new
local SIZE = WorldMap.ChunkSize

local made: { [WorldMap.Map]: All } = {}

function Places.New(map: WorldMap.Map): All
	if made[map] then
		return made[map]
	end
	local taken: { Vector3 } = {}
	local byChunk: { [number]: { Vector3 } } = {}

	local function keep(at: Vector3)
		table.insert(taken, at)
		for _, dx in { -20, 20 } do
			for _, dz in { -20, 20 } do
				local key = (math.floor((at.X + dx) / SIZE) + 512) * 1024 + math.floor((at.Z + dz) / SIZE) + 512
				byChunk[key] = byChunk[key] or {}
				if not table.find(byChunk[key], at) then
					table.insert(byChunk[key], at)
				end
			end
		end
	end
	local function ground(x: number, z: number): Vector3
		return V3(x, WorldMap.GroundAt(map, x, z), z)
	end
	local function middle(n: number): number
		return (math.floor(n / 12) + 0.5) * 12
	end
	-- Flat, dry, off the paths and pads, and not next to anything else.
	local function fits(region: number, x: number, z: number, apart: number): boolean
		if WorldMap.InTown(x, z) or WorldMap.RegionAt(map, x, z) ~= region or not WorldMap.IsGoodGround(map, x, z) then
			return false
		end
		local _, paint = WorldMap.Shape(map, x, z, 1)
		if paint == P.paving then
			return false
		end
		for _, pad in map.pads do
			if pad.region == region and (pad.x - x) ^ 2 + (pad.z - z) ^ 2 < (pad.r + 14) ^ 2 then
				return false
			end
		end
		for _, other in taken do
			if (other.X - x) ^ 2 + (other.Z - z) ^ 2 < apart * apart then
				return false
			end
		end
		return true
	end
	-- Each place has its own dice, so one can't throw off the next.
	local function find(region: number, salt: number, apart: number, near: { x: number, z: number, from: number, to: number }?): Vector3
		local rng = Rng.new(map.seed * 100003 + salt * 7919 + region)
		local room = Regions.List[region]
		for i = 1, 600 do
			local x, z
			if near then
				local angle, distance = rng:Range(0, math.pi * 2), rng:Range(near.from, near.to + i * 0.4)
				x, z = middle(near.x + math.cos(angle) * distance), middle(near.z + math.sin(angle) * distance)
			else
				x, z = middle(room.x + rng:Range(-0.94, 0.94) * room.rx), middle(room.z + rng:Range(-0.94, 0.94) * room.rz)
			end
			if fits(region, x, z, if i < 400 then apart else 30) then
				local at = ground(x, z)
				keep(at)
				return at
			end
		end
		local pad = WorldMap.PadOf(map, region, "perch") :: WorldMap.Pad
		return ground(pad.x, pad.z)
	end
	local function pad(region: number, kind: string): Vector3
		local at = WorldMap.PadOf(map, region, kind) :: WorldMap.Pad
		return V3(at.x, if kind == "landmark" and region == 5 then 0 else WorldMap.LevelTop(at.level), at.z)
	end

	local all: All = {
		perches = {}, tins = {}, drawers = {}, notes = {}, runs = {}, oddities = {}, dens = {}, sitters = {}, stands = {}, landmarks = {}, byChunk = byChunk,
	}
	for region = 1, #Regions.List do
		all.perches[region] = { id = region, region = region, at = pad(region, "perch") }
		all.stands[region] = { id = region, region = region, at = pad(region, "stand") }
		all.landmarks[region] = { id = region, region = region, at = pad(region, "landmark") }
		if region > 1 then
			table.insert(all.sitters, { id = region - 1, region = region, at = pad(region, "sitter") })
		end
		table.insert(all.dens, { id = region * 2 - 1, region = region, at = pad(region, "den1") })
		table.insert(all.dens, { id = region * 2, region = region, at = pad(region, "den2") })
	end
	all.perches[Places.TOWN_PERCH] = { id = Places.TOWN_PERCH, region = 1, at = V3(-60, WorldMap.TownHeight, -60) }

	-- Three notes a room: one by the way in, one by the landmark, and one
	-- near whoever has been left in charge.
	for region = 1, #Regions.List do
		for i, kind in { "perch", "landmark", if region == 1 then "stand" else "sitter" } do
			local by = WorldMap.PadOf(map, region, kind) :: WorldMap.Pad
			local id = (region - 1) * 3 + i
			table.insert(all.notes, { id = id, region = region, at = find(region, 1000 + id, 40, { x = by.x, z = by.z, from = by.r + 20, to = by.r + 80 }) })
		end
		all.oddities[region] = { id = region, region = region, at = find(region, 2000 + region, 120) }
	end
	for id = 1, Places.DRAWERS do
		local region = (id - 1) % #Regions.List + 1
		-- Never the room's own element: you have to bring somebody.
		local element = ELEMENTS[(id * 4 + (id - 1) // 10) % #ELEMENTS + 1]
		if element == Regions.List[region].elements[1] then
			element = ELEMENTS[(id * 4 + (id - 1) // 10 + 3) % #ELEMENTS + 1]
		end
		table.insert(all.drawers, { id = id, region = region, at = find(region, 3000 + id, 110), element = element })
	end
	for id = 1, Places.TINS do
		local islet = if id % 6 == 0 then map.islets[id // 6] else nil
		if islet then
			local at = ground(middle(islet.x - 14), middle(islet.z + 14))
			keep(at)
			table.insert(all.tins, { id = id, region = 0, at = at })
		else
			local region = (id - 1) % #Regions.List + 1
			table.insert(all.tins, { id = id, region = region, at = find(region, 4000 + id, 95) })
		end
	end

	-- Hoop runs: out from the perch, round the landmark, and home.
	for region = 1, #Regions.List do
		local rng = Rng.new(map.seed * 100003 + 5000 + region)
		local from, centre = all.perches[region].at, all.landmarks[region].at
		local out = V3(from.X - centre.X, 0, from.Z - centre.Z)
		local start = math.atan2(out.Z, out.X)
		local way = if rng:Chance(0.5) then 1 else -1
		local swing = (WorldMap.PadOf(map, region, "landmark") :: WorldMap.Pad).r + 95
		local points: { Vector3 } = {}
		-- Three on the way out, six round the landmark, three coming back.
		local gate = centre + out.Unit * swing
		local sweep = way * math.pi * 1.6
		local last = centre + V3(math.cos(start + sweep), 0, math.sin(start + sweep)) * swing
		local aside = V3(-out.Unit.Z, 0, out.Unit.X) * way * -70
		for i = 1, Places.HOOPS do
			local spot: Vector3
			if i <= 3 then
				spot = from:Lerp(gate, (i - 0.6) / 3.2)
			elseif i <= 9 then
				local a = start + sweep * (i - 4) / 5
				spot = centre + V3(math.cos(a), 0, math.sin(a)) * (swing + rng:Range(-14, 22))
			else
				spot = last:Lerp(from + aside, (i - 9) / 3.4)
			end
			local floor = WorldMap.GroundAt(map, spot.X, spot.Z)
			local sky = Regions.List[region].sky
			floor = if sky then sky else math.max(floor, centre.Y)
			local wave = math.sin(i * 1.15 + region) * 26
			points[i] = V3(math.floor(spot.X + 0.5), math.floor(floor + 62 + wave + rng:Range(-8, 8) + 0.5), math.floor(spot.Z + 0.5))
		end
		local hoops, length = {}, 0
		for i, at in points do
			local before, after = points[math.max(1, i - 1)], points[math.min(#points, i + 1)]
			local along = after - before
			local turn = math.atan2(-along.X, -along.Z)
			hoops[i] = { at = at, turn = math.floor(turn / (math.pi / 4) + 0.5) * (math.pi / 4) }
			if i > 1 then
				length += (at - points[i - 1]).Magnitude
			end
		end
		all.runs[region] = { id = region, region = region, at = from, hoops = hoops, length = length }
	end

	made[map] = all
	return all
end

local NONE: { Vector3 } = {}
function Places.InChunk(map: WorldMap.Map, cx: number, cz: number): { Vector3 }
	return Places.New(map).byChunk[(cx + 512) * 1024 + cz + 512] or NONE
end

return Places
