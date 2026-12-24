-- Which bits of scenery stand where, one chunk at a time. Worked out from
-- the map's seed, so nothing needs sending and everybody sees the same.
local WorldMap = require(script.Parent.WorldMap)
local PropArt = require(script.Parent.PropArt)
local Places = require(script.Parent.Places)
local Rng = require(script.Parent.Rng)

local Scatter = {}

export type Prop = { kind: string, x: number, y: number, z: number, turn: number, seed: number, r: number, tall: boolean }

-- { what, how common, room it needs, tall enough to draw from far off }
local ON_GROUND: { [number]: { count: number, props: { any } } } = {
	[1] = { count = 40, props = {
		{ "grass", 40, 7, true }, { "daisy", 16, 5, true }, { "dandelion", 9, 5, true }, { "clover", 12, 6 }, { "toadstool", 4, 9, true },
		{ "leaf", 4, 11 }, { "pebble", 5, 8 }, { "croquet", 0.7, 20, true }, { "golfball", 0.7, 9 },
	} },
	[2] = { count = 30, props = {
		{ "rose", 14, 5, true }, { "snail", 5, 11 }, { "leafpile", 8, 8 }, { "flowerpot", 5, 10, true }, { "ladybird", 4, 9 }, { "clover", 8, 6 },
		{ "plantlabel", 3, 6, true }, { "topiary", 5, 10, true }, { "toadstool", 4, 9, true },
	} },
	[3] = { count = 22, props = {
		{ "castle", 5, 18, true }, { "shell", 7, 9 }, { "lollystick", 8, 4, true }, { "marble", 5, 9 }, { "flag", 5, 6, true }, { "digger", 1.2, 20, true },
		{ "mould", 3, 12 }, { "pebble", 6, 8 },
	} },
	[4] = { count = 32, props = {
		{ "boulder", 11, 16, true }, { "slate", 6, 13 }, { "cushion", 12, 9 }, { "fern", 9, 12 }, { "heather", 11, 8 }, { "gardenlamp", 1.6, 6, true }, { "snail", 1.5, 11 },
	} },
	[5] = { count = 14, props = { { "cottonbud", 5, 14 }, { "bubbles", 8, 9 }, { "shampoo", 2, 12, true } } },
	[6] = { count = 26, props = {
		{ "winebottle", 10, 10, true }, { "jamjar", 8, 9, true }, { "candle", 6, 8 }, { "barrel", 5, 14, true }, { "glowcap", 9, 9 }, { "coal", 6, 9 }, { "potato", 4, 11 },
	} },
	[7] = { count = 26, props = {
		{ "cardbox", 9, 17, true }, { "trunk", 4, 21, true }, { "books", 7, 13, true }, { "reel", 6, 9 }, { "button", 6, 10 }, { "pins", 5, 9 },
		{ "lampshade", 3, 13, true }, { "portrait", 2.4, 18, true }, { "toyblocks", 3, 14, true }, { "fluff", 6, 6 },
	} },
	[8] = { count = 26, props = {
		{ "lolly", 10, 8, true }, { "cone", 6, 9, true }, { "peas", 8, 11 }, { "icecube", 6, 12 }, { "frost", 9, 8, true }, { "fishfinger", 3, 17 },
	} },
	[9] = { count = 34, props = { { "waxcandle", 10, 8, true }, { "drop", 16, 5, true }, { "finial", 5, 7, true }, { "prism", 7, 8 } } },
	[10] = { count = 34, props = {
		{ "match", 26, 4, true }, { "toastcrumb", 8, 11 }, { "peppercorn", 5, 6 }, { "salt", 6, 9 }, { "chilli", 2.4, 14 }, { "eggshell", 2, 11 }, { "macaroni", 3, 12 },
	} },
}
-- Standing in the bath water.
local IN_WATER = { count = 9, props = { { "toothbrush", 3, 7, true }, { "bubbles", 8, 9 }, { "paperboat", 3, 17, true }, { "shampoo", 1.4, 12, true } } }
local ON_WATER = { bubbles = true, paperboat = true }

local TURNS = 4
local SIZE = WorldMap.ChunkSize
local P = WorldMap.P

local kept: { [WorldMap.Map]: { [number]: { Prop } } } = setmetatable({}, { __mode = "k" }) :: any
local keptCount = 0

local function weighted(rng: Rng.Rng, props: { any }): any
	local total = 0
	for _, prop in props do
		total += prop[2]
	end
	local roll = rng:Next() * total
	for _, prop in props do
		roll -= prop[2]
		if roll < 0 then
			return prop
		end
	end
	return props[#props]
end

function Scatter.InChunk(map: WorldMap.Map, cx: number, cz: number): { Prop }
	local mine = kept[map]
	if not mine or keptCount > 400 then
		mine = {}
		kept[map] = mine
		keptCount = 0
	end
	local key = (cx + 512) * 1024 + cz + 512
	if mine[key] then
		return mine[key]
	end
	local props: { Prop } = {}
	local rng = Rng.new(math.floor(WorldMap.Hash(cx, cz, map.seed) * 2147483000) + 1)
	local x0, z0 = cx * SIZE, cz * SIZE
	local busy = Places.InChunk(map, cx, cz)

	local function try(list: { count: number, props: { any } }?, region: number, x: number, z: number, y: number)
		if not list then
			return
		end
		local pick = weighted(rng, list.props)
		local r, seed, turn = pick[3], rng:Int(1, 1000000), rng:Int(0, TURNS - 1)
		for _, other in props do
			if (other.x - x) ^ 2 + (other.z - z) ^ 2 < (other.r + r) ^ 2 then
				return
			end
		end
		for _, pad in map.pads do
			if pad.region == region and (pad.x - x) ^ 2 + (pad.z - z) ^ 2 < (pad.r + r + 6) ^ 2 then
				return
			end
		end
		for _, at in busy do
			if (at.X - x) ^ 2 + (at.Z - z) ^ 2 < (r + 13) ^ 2 then
				return
			end
		end
		table.insert(props, { kind = pick[1], x = x, y = y, z = z, turn = turn, seed = seed, r = r, tall = pick[4] == true })
	end

	-- Enough tries for the busiest room; quieter ones skip some.
	for i = 1, 44 do
		local x, z = x0 + rng:Range(4, SIZE - 4), z0 + rng:Range(4, SIZE - 4)
		local level, paint, _, region = WorldMap.Shape(map, (math.floor(x / 12) + 0.5) * 12, (math.floor(z / 12) + 0.5) * 12, 1)
		local list = ON_GROUND[region]
		if not level or not list or WorldMap.InTown(x, z) then
			continue
		elseif paint == P.aqua then
			if i <= IN_WATER.count then
				try(IN_WATER, region, x, z, 0)
				local last = props[#props]
				if last and last.x == x and not ON_WATER[last.kind] then
					last.y = -2
				end
			end
		elseif i <= list.count and paint ~= P.paving and level >= 2 then
			local flat = WorldMap.IsGoodGround(map, x, z)
			-- Nothing but roses and rubbish in the maze: the walls stay clear.
			if flat and not (region == 2 and (paint == P.hedge or paint == P.hedgeLight)) then
				try(list, region, x, z, WorldMap.LevelTop(level))
			end
		end
	end
	mine[key] = props
	keptCount += 1
	return props
end

function Scatter.Draw(prop: Prop, far: boolean, into: { any })
	PropArt.Draw(prop.kind, Rng.new(prop.seed), prop.x, prop.y, prop.z, prop.turn, far, into)
end

-- True if nothing within `room` studs is in the way.
function Scatter.IsClear(map: WorldMap.Map, x: number, z: number, room: number): boolean
	local cx, cz = math.floor(x / SIZE), math.floor(z / SIZE)
	for i = cx - 1, cx + 1 do
		for j = cz - 1, cz + 1 do
			if x > i * SIZE - 60 and x < (i + 1) * SIZE + 60 and z > j * SIZE - 60 and z < (j + 1) * SIZE + 60 then
				for _, prop in Scatter.InChunk(map, i, j) do
					if (prop.x - x) ^ 2 + (prop.z - z) ^ 2 < (prop.r + room) ^ 2 then
						return false
					end
				end
			end
		end
	end
	return true
end

return Scatter
