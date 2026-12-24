-- Checks on the land itself: that it's all there, that it fits together, and
-- that you can get about on it. Run: lune run tests/world
local process = require("@lune/process")
local Loader = require("./loader")
local WorldMap, Regions, Land = Loader.Shared("WorldMap"), Loader.Shared("Regions"), Loader.Shared("Land")
local Places, Scatter, Landmarks = Loader.Shared("Places"), Loader.Shared("Scatter"), Loader.Shared("Landmarks")
local map = WorldMap.New()
local places = Places.New(map)
local SIZE, CELL = WorldMap.ChunkSize, WorldMap.Cell
local chunks = Land.Chunks(map)

local passed = 0
local function test(name, run)
	local ok, err = xpcall(run, function(e)
		return tostring(e) .. "\n" .. debug.traceback()
	end)
	if not ok then
		print("FAIL " .. name .. "\n" .. tostring(err))
		process.exit(1)
	end
	passed += 1
	print("ok   " .. name)
end

test("every room has land, and says so", function()
	for index, room in Regions.List do
		local land, right = 0, 0
		for i = -20, 20 do
			for j = -20, 20 do
				local x, z = room.x + i / 20 * room.rx, room.z + j / 20 * room.rz
				local level, _, _, region = WorldMap.Shape(map, x, z, 1)
				if level and region == index then
					land += 1
					if WorldMap.RegionAt(map, x, z) == index then
						right += 1
					end
				end
			end
		end
		assert(land > (if room.sky then 300 else 900), `{room.name} has only {land} columns of ground`)
		assert(right > land * 0.93, `{room.name}: RegionAt agrees with Shape only {right} times in {land}`)
	end
end)

-- Every column of ground is covered exactly once, at every level of detail.
test("no gaps and no overlaps in any chunk", function()
	for index, at in chunks do
		for lod = 1, 4 do
			if lod == 1 and index % 5 ~= 0 then
				continue -- the fine ones are slow, so check a fifth of them
			end
			local scale = 2 ^ (lod - 1)
			local n, size = WorldMap.Chunk // scale, CELL * scale
			local cover = {}
			for _, box in Land.Chunk(map, at[1], at[2], lod) do
				assert(box.sy > 0 and box.sx >= size and box.sz >= size, "a box with no size")
				for i = 0, math.floor(box.sx / size + 0.5) - 1 do
					for j = 0, math.floor(box.sz / size + 0.5) - 1 do
						local a = math.floor((box.x - box.sx / 2 - at[1] * SIZE) / size + i + 0.5)
						local b = math.floor((box.z - box.sz / 2 - at[2] * SIZE) / size + j + 0.5)
						assert(a >= 0 and a < n and b >= 0 and b < n, "a box sticks out of its chunk")
						assert(not cover[a * 64 + b], "two boxes on one column")
						cover[a * 64 + b] = true
					end
				end
			end
			for i = 0, n - 1 do
				for j = 0, n - 1 do
					local level = WorldMap.Shape(map, at[1] * SIZE + (i + 0.5) * size, at[2] * SIZE + (j + 0.5) * size, scale)
					assert((level ~= nil) == (cover[i * 64 + j] == true), `chunk {at[1]},{at[2]} detail {lod}: hole at {i},{j}`)
				end
			end
		end
	end
end)

-- Where a finely drawn chunk meets a coarse one, the taller side has to come
-- down at least as far as the shorter side's top.
test("chunks of different detail meet without a gap", function()
	local checked = 0
	for index, at in chunks do
		if index % 3 ~= 0 then
			continue
		end
		for lod = 1, 3 do
			local mine, theirs = Land.Chunk(map, at[1], at[2], lod), Land.Chunk(map, at[1] + 1, at[2], lod + 1)
			local edge = (at[1] + 1) * SIZE
			for _, a in mine do
				if math.abs(a.x + a.sx / 2 - edge) < 0.01 then
					for _, b in theirs do
						local touching = math.abs(b.x - b.sx / 2 - edge) < 0.01 and math.abs(a.z - b.z) < (a.sz + b.sz) / 2 - 0.01
						-- (Rooms in the air have an underside, and open sky beside it.)
						if touching and a.y - a.sy / 2 < 300 and b.y - b.sy / 2 < 300 then
							local high, low = math.max(a.y - a.sy / 2, b.y - b.sy / 2), math.min(a.y + a.sy / 2, b.y + b.sy / 2)
							assert(high <= low + 0.01, `a gap {high - low} studs tall at chunk {at[1]},{at[2]} detail {lod}`)
							checked += 1
						end
					end
				end
			end
		end
	end
	assert(checked > 500, "barely checked anything: " .. checked)
end)

test("you can walk from town to the edge of the lawn, and next door", function()
	local seen, queue, head = {}, { { 0, 0 } }, 1
	seen[0] = true
	local function key(i, j)
		return i * 4096 + j
	end
	local function levelOf(i, j)
		return WorldMap.LevelAt(map, (i + 0.5) * CELL, (j + 0.5) * CELL)
	end
	local reached = {}
	while queue[head] do
		local i, j = queue[head][1], queue[head][2]
		head += 1
		local x, z = (i + 0.5) * CELL, (j + 0.5) * CELL
		local region = WorldMap.RegionAt(map, x, z)
		reached[region] = (reached[region] or 0) + 1
		local here = levelOf(i, j) :: number
		for _, step in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			local a, b = i + step[1], j + step[2]
			if not seen[key(a, b)] and math.abs(a) < 260 and math.abs(b) < 260 then
				local level = levelOf(a, b)
				if level and level >= 0 and level - here <= 1 then
					seen[key(a, b)] = true
					table.insert(queue, { a, b })
				end
			end
		end
	end
	local lawn = math.pi * (1150 / CELL) ^ 2
	assert(reached[1] > lawn * 0.75, `only {reached[1]} of about {math.floor(lawn)} lawn columns can be walked to`)
	for region = 2, 4 do
		assert((reached[region] or 0) > 1500, `{Regions.List[region].name} can't be walked into`)
	end
end)

test("every fixed place is on dry ground in its own room", function()
	assert(#places.tins == Places.TINS and #places.drawers == Places.DRAWERS and #places.notes == Places.NOTES)
	assert(#places.runs == 10 and #places.oddities == 10 and #places.perches == 11 and #places.dens == 20 and #places.sitters == 9 and #places.stands == 10)
	for _, kind in { "perches", "tins", "drawers", "notes", "oddities", "dens", "sitters", "stands" } do
		for index, place in places[kind] do
			assert(place.id == index, `{kind} {index} has the wrong id`)
			local level = WorldMap.LevelAt(map, place.at.X, place.at.Z)
			assert(level and level >= 1, `{kind} {index} is in the water`)
			assert(math.abs(place.at.Y - WorldMap.LevelTop(level)) < 0.01, `{kind} {index} isn't on the ground`)
			if place.region > 0 then
				assert(WorldMap.RegionAt(map, place.at.X, place.at.Z) == place.region, `{kind} {index} is in the wrong room`)
			end
			if kind ~= "perches" then
				assert(not WorldMap.InTown(place.at.X, place.at.Z), `{kind} {index} is in the town`)
			end
		end
	end
	for _, drawer in places.drawers do
		assert(drawer.element ~= Regions.List[drawer.region].elements[1], "a drawer opens to its own room's element")
	end
end)

test("nothing hidden is on top of anything else", function()
	local all = {}
	for _, kind in { "tins", "drawers", "notes", "oddities" } do
		for index, place in places[kind] do
			table.insert(all, { place.at, kind .. " " .. index })
		end
	end
	for i, a in all do
		for j = i + 1, #all do
			assert((a[1] - all[j][1]).Magnitude > 24, `{a[2]} is on top of {all[j][2]}`)
		end
	end
end)

test("hoops hang in the air, a flyable distance apart", function()
	for _, run in places.runs do
		assert(#run.hoops == Places.HOOPS and run.length > 700)
		for i, hoop in run.hoops do
			local ground = WorldMap.GroundAt(map, hoop.at.X, hoop.at.Z)
			assert(hoop.at.Y - Places.HOOP_SIZE / 2 > ground, `run {run.id} hoop {i} is in the ground`)
			if i > 1 then
				local gap = (hoop.at - run.hoops[i - 1].at).Magnitude
				assert(gap > 40 and gap < 420, `run {run.id} hoop {i} is {gap} from the last`)
			end
		end
	end
end)

test("scenery keeps clear of places, paths, pads and the town", function()
	local total, kinds = 0, {}
	for _, at in chunks do
		for _, prop in Scatter.InChunk(map, at[1], at[2]) do
			total += 1
			kinds[prop.kind] = true
			assert(not WorldMap.InTown(prop.x, prop.z), "a " .. prop.kind .. " in the town")
			local _, paint, _, region = WorldMap.Shape(map, (math.floor(prop.x / CELL) + 0.5) * CELL, (math.floor(prop.z / CELL) + 0.5) * CELL, 1)
			assert(paint ~= WorldMap.P.paving, "a " .. prop.kind .. " on a path")
			for _, pad in map.pads do
				assert(pad.region ~= region or (pad.x - prop.x) ^ 2 + (pad.z - prop.z) ^ 2 > pad.r ^ 2, "a " .. prop.kind .. " on a pad")
			end
			for _, spot in Places.InChunk(map, at[1], at[2]) do
				assert((spot.X - prop.x) ^ 2 + (spot.Z - prop.z) ^ 2 > 13 ^ 2, "a " .. prop.kind .. " on top of something hidden")
			end
		end
	end
	assert(total > 3500, "only " .. total .. " bits of scenery")
	for kind in Loader.Shared("PropArt").Kinds do
		assert(kinds[kind], "nowhere has a " .. kind)
	end
end)

test("a chunk never needs too many parts", function()
	local most, mostProps = 0, 0
	for _, at in chunks do
		local boxes = {}
		for _, prop in Scatter.InChunk(map, at[1], at[2]) do
			Scatter.Draw(prop, false, boxes)
		end
		mostProps = math.max(mostProps, #boxes)
		most = math.max(most, #boxes + #Land.Chunk(map, at[1], at[2], 1))
	end
	assert(most <= 1150, "one chunk needs " .. most)
	assert(mostProps <= 420, "one chunk's scenery needs " .. mostProps)
	local giants = 0
	for i = 1, Landmarks.Count do
		giants += #Landmarks.Draw(map, i)
	end
	assert(giants < 1500, "the landmarks need " .. giants)
end)

test("the same seed gives the same world", function()
	local function fingerprint()
		local m = Loader.Shared("WorldMap").New()
		local sum = 0
		for _, tin in Loader.Shared("Places").New(m).tins do
			sum = (sum * 31 + tin.at.X * 7 + tin.at.Z * 3) % 1000000007
		end
		for _, box in Loader.Shared("Land").Chunk(m, 2, 3, 1) do
			sum = (sum * 31 + box.x * 5 + box.y + box.sz) % 1000000007
		end
		for _, prop in Loader.Shared("Scatter").InChunk(m, 2, 3) do
			sum = (sum * 31 + prop.x * 5 + prop.seed) % 1000000007
		end
		return sum
	end
	local first = fingerprint()
	Loader.Reset()
	assert(fingerprint() == first, "the world changed when it was built again")
end)

print(passed .. " world checks passed")
