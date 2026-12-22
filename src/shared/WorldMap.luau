-- The shape of the island, worked out from one seed. The server uses it to
-- lay the ground blocks; clients use it to keep dragons' feet on the ground.
-- HeightAt is the smooth shape underneath; GroundAt is the blocky surface.
--
-- A flat town sits in the middle with meadow around it, then a ring of
-- forest. The outer ring is split three ways: desert, snow peaks, volcano.
local WorldMap = {}

WorldMap.Radius = 1400 -- roughly where the beach is
WorldMap.TownHeight = 16
WorldMap.TownRadius = 350 -- flat out to here
WorldMap.LairRing = 265
WorldMap.LairRadius = 42
WorldMap.LairCount = 8
WorldMap.VolcanoDistance = 1090
WorldMap.VolcanoRadius = 300
WorldMap.CraterRadius = 62
WorldMap.LavaHeight = 150
WorldMap.Cell = 12 -- width of a ground block
WorldMap.Step = 4 -- height of one; players can jump up a single step

export type Map = { ox: number, oz: number, turn: number, volcanoX: number, volcanoZ: number }

local noise = math.noise
local SECTOR = math.pi * 2 / 3

local function smoothstep(low: number, high: number, x: number): number
	local a = math.clamp((x - low) / (high - low), 0, 1)
	return a * a * (3 - 2 * a)
end

-- Layered noise, about -1 to 1.
local function fbm(x: number, z: number, scale: number): number
	local a, b = x / scale, z / scale
	return noise(a, b, 0.37) + noise(a * 2.1, b * 2.1, 5.2) * 0.5 + noise(a * 4.3, b * 4.3, 9.1) * 0.22
end

function WorldMap.New(seed: number): Map
	-- Offsets keep noise away from whole numbers, where it is always 0.
	local turn = (seed * 0.6180339887) % 1 * math.pi * 2
	local volcano = turn + SECTOR * 2.5
	return {
		ox = (seed * 7.317) % 5000 + 0.43,
		oz = (seed * 13.713) % 5000 + 0.71,
		turn = turn,
		volcanoX = math.cos(volcano) * WorldMap.VolcanoDistance,
		volcanoZ = math.sin(volcano) * WorldMap.VolcanoDistance,
	}
end

-- Where lair number `index` sits, and the angle from town to it.
function WorldMap.LairSpot(index: number): (Vector3, number)
	local angle = (index - 0.5) / WorldMap.LairCount * math.pi * 2
	return Vector3.new(math.cos(angle) * WorldMap.LairRing, WorldMap.TownHeight, math.sin(angle) * WorldMap.LairRing), angle
end

-- Distance and angle, wobbled so borders aren't perfect circles.
local function warped(map: Map, x: number, z: number): (number, number)
	local d = math.sqrt(x * x + z * z)
	local wobble = noise((x + map.ox) / 260, (z + map.oz) / 260, 2.7)
	return d + wobble * 110, (math.atan2(z, x) - map.turn + wobble * 0.22) % (math.pi * 2)
end

-- 0 = town, 1..5 = Config.Biomes.
function WorldMap.BiomeAt(map: Map, x: number, z: number): number
	if x * x + z * z < WorldMap.TownRadius ^ 2 then
		return 0
	end
	local d, angle = warped(map, x, z)
	if d < 570 then
		return 1
	elseif d < 850 then
		return 2
	end
	return 3 + math.min(2, math.floor(angle / SECTOR))
end

-- How much each outer sector counts here; blends across the borders.
local function sectorWeight(angle: number, index: number): number
	local centre = SECTOR * (index + 0.5)
	local away = math.abs((angle - centre + math.pi) % (math.pi * 2) - math.pi)
	return 1 - smoothstep(SECTOR / 2 - 0.16, SECTOR / 2 + 0.16, away)
end

function WorldMap.HeightAt(map: Map, x: number, z: number): number
	local real = math.sqrt(x * x + z * z)
	local town = WorldMap.TownHeight
	if real <= WorldMap.TownRadius then
		return town
	end
	local nx, nz = x + map.ox, z + map.oz
	local d, angle = warped(map, x, z)

	local meadow = town + fbm(nx, nz, 240) * 17
	local forest = town + 10 + fbm(nx, nz, 170) * 34
	local height = meadow + (forest - meadow) * smoothstep(500, 660, d)

	local outer = smoothstep(780, 930, d)
	if outer > 0 then
		local total, sum = 0, 0
		local desert = sectorWeight(angle, 0)
		if desert > 0 then
			local dune = 1 - math.abs(noise(nx / 130, nz / 210, 3.3)) * 2
			sum += desert * (town + 6 + dune * 17 + fbm(nx, nz, 380) * 14)
			total += desert
		end
		local snow = sectorWeight(angle, 1)
		if snow > 0 then
			local ridge = 1 - math.min(1, math.abs(noise(nx / 260, nz / 260, 7.7)) * 2.4)
			sum += snow * (town + 26 + ridge * ridge * 135 + fbm(nx, nz, 90) * 11)
			total += snow
		end
		local ash = sectorWeight(angle, 2)
		if ash > 0 then
			sum += ash * (town + 9 + fbm(nx, nz, 120) * 20)
			total += ash
		end
		if total > 0 then
			height += (sum / total - height) * outer
		end
	end

	-- Ease out of the flat town, and down into the sea.
	height = town + (height - town) * smoothstep(WorldMap.TownRadius, WorldMap.TownRadius + 130, real)
	local shore = WorldMap.Radius + noise(nx / 190, nz / 190, 11.3) * 95
	height = -34 + (height + 34) * smoothstep(shore + 70, shore - 90, real)

	-- The volcano goes on top, with a bowl of lava in the peak.
	local v = math.sqrt((x - map.volcanoX) ^ 2 + (z - map.volcanoZ) ^ 2)
	if v < WorldMap.VolcanoRadius then
		local slope = 1 - v / WorldMap.VolcanoRadius
		local cone = 235 * slope ^ 1.35 * (1 + noise(nx / 60, nz / 60, 1.9) * 0.12)
		if v < WorldMap.CraterRadius then
			local rim = 235 * (1 - WorldMap.CraterRadius / WorldMap.VolcanoRadius) ^ 1.35
			cone = math.min(cone, rim - 55 * smoothstep(WorldMap.CraterRadius, 18, v))
			height = math.min(height, town + 24)
		end
		height += cone
	end
	return height
end

-- Ground blocks come in whole steps. Level 4 is the town, 0 is the waterline.
function WorldMap.LevelAt(map: Map, x: number, z: number): number
	local cell = WorldMap.Cell
	return math.round(WorldMap.HeightAt(map, (math.floor(x / cell) + 0.5) * cell, (math.floor(z / cell) + 0.5) * cell) / WorldMap.Step)
end

-- The top of a level. The waterline is raised a touch so it isn't awash.
function WorldMap.LevelTop(level: number): number
	return if level == 0 then 1 else level * WorldMap.Step
end

function WorldMap.GroundAt(map: Map, x: number, z: number): number
	return WorldMap.LevelTop(WorldMap.LevelAt(map, x, z))
end

-- True for dry, fairly flat ground, where eggs, trees and dragons can go.
function WorldMap.IsGoodGround(map: Map, x: number, z: number): boolean
	local h = WorldMap.GroundAt(map, x, z)
	if h < 4 then
		return false
	end
	if (x - map.volcanoX) ^ 2 + (z - map.volcanoZ) ^ 2 < (WorldMap.CraterRadius + 25) ^ 2 then
		return false
	end
	for _, side in { -7, 7 } do
		if math.abs(WorldMap.GroundAt(map, x + side, z) - h) > WorldMap.Step or math.abs(WorldMap.GroundAt(map, x, z + side) - h) > WorldMap.Step then
			return false
		end
	end
	return true
end

return WorldMap
