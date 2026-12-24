-- The shape of the whole world, worked out from one number. Everybody's
-- computer has the same number, so everybody builds the same land.
--
-- The ground is a grid of square columns, 12 studs across, whose tops go up
-- in steps of 4 (a player can jump up one step). Shape() describes any one
-- column; Land turns columns into boxes.
--
-- Three rooms are soft and run into each other: the Lawn, the Hedge and the
-- Rockery. The rest have hard edges. Two hang in the air.
local Regions = require(script.Parent.Regions)
local Rng = require(script.Parent.Rng)

local WorldMap = {}

WorldMap.Seed = 61 -- change this and the scenery, tins and notes all move
WorldMap.Cell = 12
WorldMap.Step = 4
WorldMap.Chunk = 32 -- columns across a chunk
WorldMap.ChunkSize = 384
WorldMap.TownHeight = 16
WorldMap.Blanket = 336 -- half the width of the picnic blanket the town is on
WorldMap.Check = 24 -- the squares on it, which the server lays over the ground
WorldMap.YardRadius = 54
WorldMap.YardCount = 8
WorldMap.SeaBed = -12 -- the flat floor under the Spill
WorldMap.Limit = 5400 -- flying stops here
WorldMap.Ceiling = 1250

export type Pad = { x: number, z: number, r: number, level: number, kind: string, region: number }
export type Islet = { x: number, z: number, r: number, kind: string, level: number }
type Near = { regions: { number }, pads: { Pad }, islets: { Islet }, town: boolean }
export type Map = { seed: number, ox: number, oz: number, pads: { Pad }, islets: { Islet }, near: { [number]: Near } }

local noise, floor, abs, sqrt, max, min = math.noise, math.floor, math.abs, math.sqrt, math.max, math.min
local List = Regions.List
local TOWN = WorldMap.TownHeight
local BLANKET = WorldMap.Blanket
local LAWN, HEDGE, SANDPIT, ROCKERY, BATHTUB, CELLAR, ATTIC, ICEBOX, CHANDELIER, STOVE = 1, 2, 3, 4, 5, 6, 7, 8, 9, 10

----------------------------------------------------------------------
-- Paint. `alt` is used on every other step, `cliff` where the ground drops
-- away. Land picks which; everything else just names a paint.
----------------------------------------------------------------------
export type Paint = { color: Color3, alt: Color3, cliff: Color3, material: Enum.Material }
local Paints: { Paint } = {}
WorldMap.Paints = Paints

local function paint(color: { number }, alt: { number }?, cliff: { number }?, material: Enum.Material?): number
	local c = Color3.fromRGB(color[1], color[2], color[3])
	local a = if alt then Color3.fromRGB(alt[1], alt[2], alt[3]) else c
	table.insert(Paints, {
		color = c, alt = a, cliff = if cliff then Color3.fromRGB(cliff[1], cliff[2], cliff[3]) else c,
		material = material or Enum.Material.SmoothPlastic,
	})
	return #Paints
end

local NEON = Enum.Material.Neon
local SOIL = { 128, 90, 62 }
local P = {
	red = paint({ 214, 62, 58 }), pink = paint({ 234, 146, 138 }), white = paint({ 248, 242, 232 }),
	grass = paint({ 130, 206, 86 }, { 124, 199, 81 }, SOIL), mown = paint({ 104, 180, 70 }, { 99, 173, 66 }, SOIL),
	soil = paint({ 124, 88, 60 }, { 112, 78, 54 }), paving = paint({ 212, 202, 182 }, { 198, 188, 168 }),
	gravel = paint({ 186, 160, 118 }, { 174, 148, 108 }, { 58, 120, 60 }), hedge = paint({ 60, 134, 64 }, { 52, 120, 58 }, { 46, 106, 52 }),
	hedgeLight = paint({ 86, 158, 74 }, { 76, 146, 68 }, { 46, 106, 52 }),
	sand = paint({ 242, 212, 146 }, { 235, 202, 134 }, { 214, 176, 108 }), frame = paint({ 176, 122, 78 }, { 158, 106, 66 }),
	rock = paint({ 178, 174, 178 }, { 168, 164, 170 }, { 148, 142, 152 }), rockPale = paint({ 206, 200, 194 }, { 196, 189, 184 }, { 166, 158, 160 }),
	moss = paint({ 134, 168, 92 }, { 124, 158, 84 }, { 148, 142, 152 }),
	porcelain = paint({ 244, 247, 248 }, { 236, 241, 244 }, { 226, 233, 238 }), aqua = paint({ 130, 214, 222 }, { 120, 206, 216 }),
	soapPink = paint({ 248, 178, 196 }, { 242, 164, 184 }), soapLilac = paint({ 204, 184, 240 }, { 192, 170, 232 }),
	soapCream = paint({ 250, 240, 206 }, { 242, 230, 192 }), sponge = paint({ 246, 212, 92 }, { 234, 196, 74 }), foam = paint({ 252, 254, 255 }, { 242, 248, 252 }),
	flag = paint({ 88, 84, 100 }, { 78, 74, 90 }), flagDark = paint({ 72, 68, 84 }, { 64, 60, 76 }), brick = paint({ 126, 70, 62 }, { 114, 62, 56 }), coal = paint({ 40, 37, 48 }, { 52, 48, 60 }),
	plank = paint({ 172, 122, 80 }, { 158, 110, 70 }), plankDark = paint({ 146, 100, 64 }, { 134, 90, 58 }), plankPale = paint({ 190, 142, 98 }, { 178, 130, 88 }), joist = paint({ 100, 68, 46 }),
	snow = paint({ 242, 248, 253 }, { 230, 240, 249 }, { 176, 214, 238 }), ice = paint({ 170, 216, 244 }, { 152, 204, 238 }), iceDeep = paint({ 132, 188, 230 }), wall = paint({ 216, 228, 238 }, { 206, 220, 232 }),
	brass = paint({ 222, 178, 88 }, { 212, 166, 76 }), brassDark = paint({ 172, 126, 54 }), brassPale = paint({ 242, 206, 122 }),
	iron = paint({ 62, 60, 68 }, { 68, 66, 75 }), ironPale = paint({ 80, 78, 88 }), steel = paint({ 164, 168, 178 }), glow = paint({ 255, 112, 42 }, nil, nil, NEON), enamel = paint({ 42, 44, 54 }),
	shallows = paint({ 116, 196, 214 }), seabed = paint({ 222, 202, 150 }, { 208, 188, 138 }),
	cork = paint({ 206, 160, 108 }), corkStain = paint({ 168, 120, 78 }), biscuit = paint({ 226, 176, 100 }), biscuitDark = paint({ 178, 126, 66 }), lily = paint({ 92, 172, 92 }), lilyPale = paint({ 124, 194, 104 }),
	paper = paint({ 246, 238, 220 }), stamp = paint({ 86, 126, 190 }), cap = paint({ 210, 66, 62 }), capRim = paint({ 226, 226, 232 }),
}
WorldMap.P = P

----------------------------------------------------------------------
-- Maths
----------------------------------------------------------------------
local function smoothstep(low: number, high: number, x: number): number
	local a = math.clamp((x - low) / (high - low), 0, 1)
	return a * a * (3 - 2 * a)
end

-- Layered noise, about -1 to 1.
local function fbm(x: number, z: number, scale: number): number
	local a, b = x / scale, z / scale
	return noise(a, b, 0.37) + noise(a * 2.1, b * 2.1, 5.2) * 0.5 + noise(a * 4.3, b * 4.3, 9.1) * 0.22
end

-- Three whole numbers in, 0 to 1 out, the same everywhere.
local function hash(a: number, b: number, c: number): number
	local n = (a * 92837111 + b * 689287499 + c * 283923481) % 2147483647
	n = n * 48271 % 2147483647
	n = bit32.bxor(n, bit32.rshift(n, 15))
	n = n * 48271 % 2147483647
	return n / 2147483647
end
WorldMap.Hash = hash

-- How far out a point is in a room: 0 in the middle, 1 at the edge.
local function reach(index: number, x: number, z: number): number
	local room = List[index]
	local a, b, p = abs(x - room.x) / room.rx, abs(z - room.z) / room.rz, room.square
	if p == 2 then
		return sqrt(a * a + b * b)
	elseif p >= 12 then
		return max(a, b)
	end
	local high = max(a, b)
	if high <= 0 then
		return 0
	end
	local low = min(a, b) / high
	return high * (1 + low ^ p) ^ (1 / p)
end

----------------------------------------------------------------------
-- The soft rooms: height, then paint
----------------------------------------------------------------------
local function lawn(map: Map, x: number, z: number): (number, number)
	local height = TOWN + fbm(x + map.ox, z + map.oz, 300) * 13
	height = TOWN + (height - TOWN) * smoothstep(BLANKET, BLANKET + 150, max(abs(x), abs(z)))
	return height, if floor(x / 96) % 2 == 0 then P.grass else P.mown
end

local MAZE = 96
local WALL = 32
-- Every square of the maze opens to the west or the north, which is enough
-- to make a maze with no closed-off corners. A few open both ways.
local function inWall(x: number, z: number, scale: number): boolean
	if scale >= 8 then
		return true
	end
	local mx, mz = floor(x / MAZE), floor(z / MAZE)
	local fx, fz = x - mx * MAZE, z - mz * MAZE
	local thick = max(24, 12 * scale)
	local west, north = fx < thick, fz < thick
	if not west and not north then
		return false
	elseif west and north then
		return true
	end
	local roll = hash(mx, mz, 7)
	if west then
		return roll >= 0.58
	end
	return roll < 0.42
end

local function hedge(map: Map, x: number, z: number): (number, number)
	return TOWN + 4 + fbm(x + map.ox, z + map.oz, 340) * 6, P.gravel
end

local SHELF = 24
local function rockery(map: Map, x: number, z: number, d: number): (number, number)
	local nx, nz = x + map.ox, z + map.oz
	local ridge = 1 - min(1, abs(noise(nx / 430, nz / 430, 7.7)) * 2)
	local mass = smoothstep(1, 0.5, d)
	local raw = 20 + mass * (20 + ridge * ridge * 120 + noise(nx / 260, nz / 260, 31.4) * 40)
	-- Broad shelves with steep faces, and gullies you can walk up.
	local shelf = raw / SHELF
	local whole = floor(shelf)
	local gully = smoothstep(0.12, 0.3, noise(nx / 190, nz / 190, 21.5))
	local stepped = (whole + smoothstep(0.72, 0.98, shelf - whole)) * SHELF
	local height = stepped + (raw - stepped) * gully
	local mossy = noise(nx / 90, nz / 90, 3.9) > 0.2
	return height, if mossy then P.moss elseif whole % 2 == 0 then P.rock else P.rockPale
end

----------------------------------------------------------------------
-- The hard-edged rooms. Each returns a level (nil for no ground), a paint
-- and, in the air, the level of the underside.
----------------------------------------------------------------------
local function sandpit(map: Map, x: number, z: number, d: number): (number?, number)
	local cells = (1 - d) * 760 / 12 -- columns in from the edge
	if cells < 4 then
		return if cells < 1 then 5 elseif cells < 2 then 6 elseif cells < 3 then 7 else 6, P.frame
	end
	local nx, nz = x + map.ox, z + map.oz
	local dune = 1 - abs(noise(nx / 150, nz / 240, 3.3)) * 2
	local height = 20 + (dune * 15 + fbm(nx, nz, 330) * 12) * smoothstep(1, 0.86, d)
	return floor(height / 4 + 0.5), P.sand
end

local SOAPS = { P.soapPink, P.soapLilac, P.soapCream }
-- Bars of soap and one or two sponges, scattered on a rough grid.
local function floating(x: number, z: number): (number?, number)
	local gx, gz = floor(x / 330), floor(z / 330)
	if hash(gx, gz, 31) > 0.62 then
		return nil, 0
	end
	local cx = (gx + 0.3 + hash(gx, gz, 32) * 0.4) * 330
	local cz = (gz + 0.3 + hash(gx, gz, 33) * 0.4) * 330
	local wide, long = 40 + hash(gx, gz, 34) * 34, 34 + hash(gx, gz, 35) * 22
	if hash(gx, gz, 36) > 0.5 then
		wide, long = long, wide
	end
	local a, b = abs(x - cx) / wide, abs(z - cz) / long
	local d = (a ^ 4 + b ^ 4) ^ 0.25
	if d > 1 then
		return nil, 0
	end
	local kind = floor(hash(gx, gz, 37) * 4) + 1
	if kind == 4 then
		-- A sponge, with holes.
		local hole = hash(floor(x / 12), floor(z / 12), 38) > 0.84 and d < 0.8
		return if hole then 5 else 8, P.sponge
	end
	return if d > 0.8 then 4 else 5, SOAPS[kind]
end

local function bathtub(map: Map, x: number, z: number, d: number): (number?, number)
	if d > 0.9 then
		return 24, P.porcelain
	elseif d > 0.8 then
		local t = (d - 0.8) / 0.1
		return floor(-3 + 27 * t * t + 0.5), P.porcelain
	end
	local level, color = floating(x, z)
	if level then
		return level, color
	end
	local foam = noise((x + map.ox) / 120, (z + map.oz) / 120, 14.2) + smoothstep(0.55, 0.8, d) * 0.22
	if foam > 0.36 then
		return min(4, 1 + floor((foam - 0.36) * 14)), P.foam
	end
	return -2, P.aqua
end

local function cellar(map: Map, x: number, z: number, d: number): (number?, number)
	if d > 0.957 then
		return 38, P.brick
	end
	local room = List[CELLAR]
	-- Coal in the far corner.
	local cu, cv = x - (room.x - 600), z - (room.z + 560)
	local heap = 1 - sqrt(cu * cu + cv * cv) / 270
	if heap > 0 then
		local height = 3 + heap * 26 + noise((x + map.ox) / 40, (z + map.oz) / 40, 6.1) * 5 * min(1, heap * 4)
		if height > 4.5 then
			return floor(height), P.coal
		end
	end
	local sx, sz = floor(x / 96), floor(z / 96)
	local raised = hash(sx, sz, 41)
	return if raised > 0.72 then 4 else 3, if (sx + sz) % 2 == 0 then P.flag else P.flagDark
end

local PLANKS = { P.plank, P.plankDark, P.plank, P.plankPale }
local function attic(map: Map, x: number, z: number, d: number, scale: number): (number?, number, number?)
	local room = List[ATTIC]
	local plank = floor(z / 96)
	local along = (x - room.x) / room.rx
	local left, right = -1 + hash(plank, 1, 51) * 0.22, 1 - hash(plank, 2, 51) * 0.22
	local here = along > left and along < right
	if here and scale == 1 and z - plank * 96 >= 84 then
		here = false -- the gap between boards
	end
	if here and noise((x + map.ox) / 170, plank * 0.731, 17.3) > 0.4 then
		here = false -- a board that's gone
	end
	if here then
		local lift = if hash(plank, 3, 51) > 0.7 then 1 else 0
		return 100 + lift, PLANKS[floor(hash(plank, 4, 51) * 4) + 1], 97
	end
	-- What the boards are nailed to.
	if (x - 40) % 288 < 24 * max(1, scale / 2) and abs(along) < 0.97 then
		return 98, P.joist, 94
	end
	return nil, 0, nil
end

local function icebox(map: Map, x: number, z: number, d: number): (number?, number)
	local room = List[ICEBOX]
	local u, v = (x - room.x) / room.rx, (z - room.z) / room.rz
	-- Walls on three sides. The door's on the fourth, and it's open.
	if d > 0.955 and u > -0.9 then
		return 52, P.wall
	elseif u < -0.86 then
		return max(1, floor(1 + (u + 1) / 0.14 * 5)), P.snow
	end
	local shelf = if u > 0.3 then 18 else 0
	local nx, nz = x + map.ox, z + map.oz
	local drift = 6 + shelf + floor(fbm(nx, nz, 260) * 3 + 0.5)
	-- Ice cubes, half sunk in the frost.
	local bx, bz = floor(x / 96), floor(z / 96)
	local roll = hash(bx, bz, 61)
	if roll > 0.7 then
		local wide = if hash(bx, bz, 62) > 0.5 then 96 else 72
		if x - bx * 96 < wide and z - bz * 96 < wide then
			return drift + 3 + floor((roll - 0.7) * 44), if roll > 0.88 then P.iceDeep else P.ice
		end
	end
	if noise(nx / 130, nz / 130, 8.8) > 0.34 then
		return 6 + shelf, P.ice -- somebody spilled something and it set
	end
	return drift, P.snow
end

local EIGHTH = math.pi / 4
local function chandelier(_map: Map, x: number, z: number): (number?, number, number?)
	local room = List[CHANDELIER]
	local u, v = x - room.x, z - room.z
	local r = sqrt(u * u + v * v)
	local function ring(inner: number, outer: number, level: number): (number?, number, number?)
		if r >= inner and r <= outer then
			local edge = min(r - inner, outer - r)
			if edge < 13 then
				return level + 1, P.brassDark, level - 4
			end
			return level, if floor(r / 36) % 2 == 0 then P.brass else P.brassPale, level - 3
		end
		return nil, 0, nil
	end
	if r < 156 then
		return 155, if r > 143 then P.brassDark elseif floor(r / 36) % 2 == 0 then P.brass else P.brassPale, 150
	end
	local level, color, under = ring(318, 426, 150)
	if level then
		return level, color, under
	end
	level, color, under = ring(612, 744, 158)
	if level then
		return level, color, under
	end
	if r < 620 then
		-- Eight arms.
		local angle = math.atan2(v, u) / EIGHTH
		local off = (angle - floor(angle + 0.5)) * EIGHTH * r
		if abs(off) < 21 then
			local at = if r < 372 then 155 - (r - 150) / 170 * 5 else 150 + (r - 424) / 190 * 8
			at = math.clamp(floor(at + 0.5), 150, 158)
			return at, P.brass, at - 2
		end
	end
	return nil, 0, nil
end

WorldMap.Burners = { { -440, -380, true }, { 440, -380, true }, { -440, 380, false }, { 440, 380, false } }
local function stove(_map: Map, x: number, z: number, d: number, scale: number): (number?, number)
	if d > 0.975 then
		return 16, P.steel
	end
	local room = List[STOVE]
	local u, v = x - room.x, z - room.z
	for _, burner in WorldMap.Burners :: any do
		local r = sqrt((u - burner[1]) ^ 2 + (v - burner[2]) ^ 2)
		if r < 252 then
			if scale >= 4 then
				return 15, if burner[3] then P.glow else P.ironPale
			end
			local band = floor(r / 24)
			if band % 2 == 0 then
				return 16, P.ironPale
			end
			return 15, if burner[3] then P.glow else P.enamel
		end
	end
	return 15, if hash(floor(x / 96), floor(z / 96), 71) > 0.8 then P.ironPale else P.iron
end

local HARD: { [number]: (Map, number, number, number, number) -> (number?, number, number?) } = {
	[SANDPIT] = sandpit, [BATHTUB] = bathtub, [CELLAR] = cellar, [ATTIC] = attic,
	[ICEBOX] = icebox, [CHANDELIER] = chandelier :: any, [STOVE] = stove,
}
local PAD_PAINT = {
	[LAWN] = P.paving, [HEDGE] = P.gravel, [SANDPIT] = P.sand, [ROCKERY] = P.rockPale, [BATHTUB] = P.soapCream, [CELLAR] = P.flag,
	[ATTIC] = P.plankPale, [ICEBOX] = P.snow, [CHANDELIER] = P.brassPale, [STOVE] = P.ironPale,
}

----------------------------------------------------------------------
-- Islets: things left floating in the Spill
----------------------------------------------------------------------
local ISLET_KINDS = { "coaster", "biscuit", "lily", "stamp", "cap" }
local ISLETS = 15

local function isletShape(islet: Islet, x: number, z: number): (number?, number)
	local u, v = x - islet.x, z - islet.z
	local r, kind, level = islet.r, islet.kind, islet.level
	local out = sqrt(u * u + v * v) / r
	if kind == "stamp" then
		out = max(abs(u) / r, abs(v) / (r * 0.8))
		if out > 1 or (out > 0.88 and (floor(x / 12) + floor(z / 12)) % 2 == 0) then
			return nil, 0
		end
		return level, if out > 0.7 then P.paper else P.stamp
	elseif out > 1 then
		return nil, 0
	elseif kind == "coaster" then
		return level, if out > 0.5 and out < 0.68 then P.corkStain else P.cork
	elseif kind == "biscuit" then
		return if out > 0.88 then level + 1 else level, if hash(floor(x / 12), floor(z / 12), 81) > 0.9 and out < 0.8 then P.biscuitDark else P.biscuit
	elseif kind == "lily" then
		if u > 0 and abs(v) < u * 0.35 then
			return nil, 0
		end
		return level, if out > 0.86 or abs(v) < 6 then P.lilyPale else P.lily
	end
	-- A bottle cap, crimped round the edge.
	if out > 0.84 then
		return level + (if floor(math.atan2(v, u) * 5) % 2 == 0 then 2 else 1), P.capRim
	end
	return level, P.cap
end

local PATHS = {
	{ 0, 336, -270, 1080 }, { -336, -130, -850, -580 }, { 336, -120, 1085, -410 }, { 336, 160, 560, 360 }, { -336, 100, -550, 160 },
}

----------------------------------------------------------------------
-- Any column
----------------------------------------------------------------------
local CHUNK = WorldMap.ChunkSize
local function nearOf(map: Map, x: number, z: number): Near
	local cx, cz = floor(x / CHUNK), floor(z / CHUNK)
	local key = (cx + 512) * 1024 + cz + 512
	local known = map.near[key]
	if known then
		return known
	end
	local mx, mz = (cx + 0.5) * CHUNK, (cz + 0.5) * CHUNK
	local near: Near = { regions = {}, pads = {}, islets = {}, town = max(abs(mx), abs(mz)) < BLANKET + CHUNK / 2 }
	for index, room in List do
		if abs(mx - room.x) < room.rx * 1.18 + CHUNK / 2 and abs(mz - room.z) < room.rz * 1.18 + CHUNK / 2 then
			table.insert(near.regions, index)
		end
	end
	for _, pad in map.pads do
		if max(abs(mx - pad.x), abs(mz - pad.z)) < pad.r + 80 + CHUNK / 2 then
			table.insert(near.pads, pad)
		end
	end
	for _, islet in map.islets do
		if max(abs(mx - islet.x), abs(mz - islet.z)) < islet.r + CHUNK / 2 then
			table.insert(near.islets, islet)
		end
	end
	map.near[key] = near
	return near
end

-- What the column at (x, z) is like: the level of its top (nil for open
-- water), its paint, the level of its underside if it hangs in the air, and
-- which room it's in (0 for none). `scale` is how many real columns this one
-- stands for, when it's being drawn from far off.
function WorldMap.Shape(map: Map, x: number, z: number, scale: number): (number?, number, number?, number)
	local near = nearOf(map, x, z)
	if near.town and abs(x) < BLANKET and abs(z) < BLANKET then
		return TOWN / 4, P.white, nil, LAWN
	end

	local wobble = noise((x + map.ox) / 260, (z + map.oz) / 260, 2.7) * 0.07
	local total, sum, land, best, bestReach, color = 0, 0, 0, 0, 9, 0
	local calm, maze = 0, 0
	for _, index in near.regions do
		local d = reach(index, x, z)
		local hard = HARD[index]
		if hard then
			if d < 1 then
				local level, paintId, under = hard(map, x, z, d, scale)
				for _, pad in near.pads do
					if pad.region == index and (x - pad.x) ^ 2 + (z - pad.z) ^ 2 < pad.r * pad.r then
						if index == BATHTUB and pad.kind == "landmark" then
							return -2, P.aqua, nil, index -- the duck wants open water
						end
						return pad.level, PAD_PAINT[index], if List[index].sky then pad.level - 5 else nil, index
					end
				end
				return level, paintId, under, if level then index else 0
			end
			calm = max(calm, smoothstep(1.16, 1.02, d))
		else
			d += wobble
			if d < 1.05 then
				local height, paintId
				if index == LAWN then
					height, paintId = lawn(map, x, z)
				elseif index == HEDGE then
					height, paintId = hedge(map, x, z)
					maze = d
				else
					height, paintId = rockery(map, x, z, d)
				end
				local weight = smoothstep(1.06, 0.84, d) + 0.0001
				sum += height * weight
				total += weight
				land = max(land, smoothstep(1.04, 0.93, d))
				if d < bestReach then
					best, bestReach, color = index, d, paintId
				end
			end
		end
	end

	if best > 0 then
		local height = sum / total
		-- Level off next to a hard edge, so you can walk up to it.
		height += (TOWN - height) * calm
		height = -24 + (height + 24) * land
		local open = false
		for _, pad in near.pads do
			if pad.region == best then
				local away = sqrt((x - pad.x) ^ 2 + (z - pad.z) ^ 2) - pad.r
				if away < 0 then
					return pad.level, PAD_PAINT[best], nil, best
				elseif away < 70 then
					height += (pad.level * 4 - height) * (1 - away / 70)
					open = open or away < 34
				end
			end
		end
		local level = floor(height / 4 + 0.5)
		if land > 0.97 then
			level = max(2, level) -- no puddles inland
		end
		if level < -2 then
			return nil, 0, nil, 0
		elseif level <= 1 then
			return level, if level < 0 then P.seabed else P.soil, nil, best
		end
		if best == HEDGE and maze < 0.94 and not open and inWall(x, z, scale) then
			return level + WALL / 4, if hash(floor(x / 48), floor(z / 48), 5) > 0.66 then P.hedgeLight else P.hedge, nil, best
		end
		for _, path in PATHS :: any do
			local ax, az, bx, bz = path[1], path[2], path[3], path[4]
			local dx, dz = bx - ax, bz - az
			local along = math.clamp(((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz), 0, 1)
			if (x - ax - dx * along) ^ 2 + (z - az - dz * along) ^ 2 < 200 * scale then
				return level, P.paving, nil, best
			end
		end
		return level, color, nil, best
	end

	for _, islet in near.islets do
		local level, paintId = isletShape(islet, x, z)
		if level then
			return level, paintId, nil, 0
		end
	end
	return nil, 0, nil, 0
end

----------------------------------------------------------------------
-- Making a map
----------------------------------------------------------------------
local made: { [number]: Map } = {}
function WorldMap.New(seed: number?): Map
	local s = seed or WorldMap.Seed
	if made[s] then
		return made[s]
	end
	-- Offsets keep noise away from whole numbers, where it is always 0.
	local map: Map = { seed = s, ox = (s * 7.317) % 5000 + 0.43, oz = (s * 13.713) % 5000 + 0.71, pads = {}, islets = {}, near = {} }
	made[s] = map

	-- Flat places for the things that need them, at whatever height the land
	-- happens to be there.
	local pads: { Pad } = {}
	for index, room in List do
		for kind, spot in room.spots do
			local x, z = room.x + spot[1], room.z + spot[2]
			local level: number
			if room.sky then
				level = if index == CHANDELIER then (if kind == "landmark" then 155 elseif kind == "stand" or kind == "den2" then 150 else 158) else 100
			elseif index == BATHTUB then
				level = 6
			elseif index == STOVE then
				level = 16
			elseif index == CELLAR then
				level = 4
			elseif index == HEDGE then
				level = 5
			else
				level = max(4, (WorldMap.Shape(map, x, z, 1)) or 4)
			end
			table.insert(pads, { x = x, z = z, r = spot[3], level = level, kind = kind, region = index })
		end
	end
	table.sort(pads, function(a, b)
		return if a.region ~= b.region then a.region < b.region else a.kind < b.kind
	end)

	local rng = Rng.new(s * 31 + 7)
	local islets: { Islet } = {}
	for _ = 1, 4000 do
		if #islets >= ISLETS then
			break
		end
		local angle, distance = rng:Range(0, math.pi * 2), rng:Range(1500, 4700)
		local x, z = floor(math.cos(angle) * distance / 12 + 0.5) * 12, floor(math.sin(angle) * distance / 12 + 0.5) * 12
		local r = rng:Int(4, 8) * 12
		local clear = true
		for index, room in List do
			if reach(index, x, z) < 1.12 + r / min(room.rx, room.rz) then
				clear = false
				break
			end
		end
		for _, other in islets do
			clear = clear and (other.x - x) ^ 2 + (other.z - z) ^ 2 > 700 ^ 2
		end
		if clear then
			table.insert(islets, { x = x, z = z, r = r, kind = ISLET_KINDS[#islets % #ISLET_KINDS + 1], level = rng:Int(1, 3) })
		end
	end
	map.pads, map.islets, map.near = pads, islets, {}
	return map
end

function WorldMap.PadOf(map: Map, region: number, kind: string): Pad?
	for _, pad in map.pads do
		if pad.region == region and pad.kind == kind then
			return pad
		end
	end
	return nil
end

----------------------------------------------------------------------
-- Asking about places
----------------------------------------------------------------------
local CELL = WorldMap.Cell

-- The top of a level. The waterline is raised a touch so it isn't awash.
function WorldMap.LevelTop(level: number): number
	return if level == 0 then 1 else level * WorldMap.Step
end

function WorldMap.LevelAt(map: Map, x: number, z: number): number?
	return (WorldMap.Shape(map, (floor(x / CELL) + 0.5) * CELL, (floor(z / CELL) + 0.5) * CELL, 1))
end

-- Where feet would be at (x, z): the ground, or the water.
function WorldMap.GroundAt(map: Map, x: number, z: number): number
	local level = WorldMap.LevelAt(map, x, z)
	return if level and level >= 0 then WorldMap.LevelTop(level) else 0
end

-- Which room you're in: 1 to 10, or 0 out on the Spill. Give a height to
-- tell the Attic from the water a long way under it.
function WorldMap.RegionAt(map: Map, x: number, z: number, y: number?): number
	local best, bestReach = 0, 1
	for _, index in nearOf(map, x, z).regions do
		local d = reach(index, x, z)
		if HARD[index] and d < 1 then
			local sky = List[index].sky
			return if sky and y and y < sky - 120 then 0 else index
		elseif d < bestReach then
			best, bestReach = index, d
		end
	end
	return best
end

function WorldMap.InTown(x: number, z: number): boolean
	return max(abs(x), abs(z)) < BLANKET
end

-- True for dry, fairly flat ground, where eggs, plants and dragons can go.
function WorldMap.IsGoodGround(map: Map, x: number, z: number): boolean
	local level = WorldMap.LevelAt(map, x, z)
	if not level or level < 2 then
		return false
	end
	for _, side in { -9, 9 } do
		local a, b = WorldMap.LevelAt(map, x + side, z), WorldMap.LevelAt(map, x, z + side)
		if not a or not b or abs(a - level) > 1 or abs(b - level) > 1 then
			return false
		end
	end
	return true
end

-- Yards are plates round the edge of the blanket. Returns the middle, and
-- which way the front faces.
local YARDS = {
	{ -250, -250, 0, 1 }, { 0, -272, 0, 1 }, { 250, -250, 0, 1 }, { 272, 0, -1, 0 },
	{ 250, 250, 0, -1 }, { 0, 272, 0, -1 }, { -250, 250, 0, -1 }, { -272, 0, 1, 0 },
}
function WorldMap.YardSpot(index: number): (Vector3, Vector3)
	local yard = YARDS[index]
	return Vector3.new(yard[1], TOWN, yard[2]), Vector3.new(yard[3], 0, yard[4])
end

return WorldMap
