-- Rules that don't need Roblox. Run: lune run tests/unit
local Loader = require("./loader")
local Rng = Loader.Shared("Rng")
local Dragon = Loader.Shared("Dragon")
local Art = Loader.Shared("DragonArt")
local WorldMap = Loader.Shared("WorldMap")
local Config = Loader.Shared("Config")
local Rentals = Loader.Shared("Rentals")

local passed = 0
local function test(name: string, run: () -> ())
	local ok, err = pcall(run)
	if not ok then
		print("FAIL " .. name .. "\n     " .. tostring(err))
		require("@lune/process").exit(1)
	end
	passed += 1
	print("ok   " .. name)
end
local function count(t)
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end

local roller = Rng.new(99)
local function random(low, high)
	return roller:Int(low, high)
end

test("the stand-in lookAt points the way Roblox's does", function()
	local V3 = Loader.globals.Vector3
	for _, to in { V3.new(3, 9, 4), V3.new(-5, 1, 2), V3.new(0, 2, -7) } do
		local at = V3.new(1, 2, 3)
		local cf = Loader.globals.CFrame.lookAt(at, to)
		assert((cf.LookVector - (to - at).Unit).Magnitude < 0.001 and cf.UpVector.Y > 0)
		assert((cf.RightVector - (to - at):Cross(V3.new(0, 1, 0)).Unit).Magnitude < 0.001)
	end
end)

test("the same seed always makes the same dragon", function()
	local a = Rng.new(4242)
	local b = Rng.new(4242)
	for _ = 1, 50 do
		assert(a:Next() == b:Next())
	end
	-- A saved dragon must never change. If this fails, players' dragons will
	-- look different after the next update.
	local t = Dragon.FromSeed(600001)
	assert(t.name == "Honkdrake" and t.body == "Serpent" and t.element == "Ember", `{t.name} {t.body} {t.element}`)
end)

test("5,000 dragons are 5,000 different dragons", function()
	local looks, seen = {}, { body = {}, element = {}, wings = {}, horns = {}, tail = {}, crest = {}, pattern = {}, eyes = {} }
	for i = 1, 5000 do
		local t = Dragon.FromSeed(Dragon.NewSeed(i % 6 + 1, i))
		assert(t.rarity == i % 6 + 1)
		local shape = { t.body, t.element, t.wings, t.horns, t.tail, t.crest, t.pattern, t.eyes, t.main:ToHex(), t.accent:ToHex(), string.format("%.2f%.2f%.2f", t.neck, t.leg, t.girth) }
		looks[table.concat(shape, "/")] = true
		for k, set in seen do
			set[t[k]] = true
		end
	end
	assert(count(looks) == 5000, count(looks))
	assert(count(seen.body) == #Dragon.Bodies and count(seen.element) == #Dragon.Elements)
	assert(count(seen.wings) == #Dragon.Wings and count(seen.horns) == #Dragon.Horns)
	assert(count(seen.tail) == #Dragon.Tails and count(seen.crest) == #Dragon.Crests)
	assert(count(seen.pattern) == #Dragon.Patterns and count(seen.eyes) == #Dragon.Eyes)
end)

test("rarer dragons are better on average", function()
	local last = { 0, 0, 0 }
	for rarity = 1, 6 do
		local sum = { 0, 0, 0 }
		for i = 1, 300 do
			local t = Dragon.FromSeed(Dragon.NewSeed(rarity, i * 31))
			sum[1] += t.income
			sum[2] += t.speed
			sum[3] += t.power
		end
		for k = 1, 3 do
			assert(sum[k] > last[k])
		end
		last = sum
	end
end)

test("rolls follow the odds and never give a zero-odds rarity", function()
	for _, biome in Config.Biomes do
		assert(#biome.odds == 6 and #biome.caveOdds == 6)
		local got = { 0, 0, 0, 0, 0, 0 }
		for _ = 1, 4000 do
			local seed = Dragon.Roll(random, biome.odds, biome.elements)
			assert(seed <= 2147483646)
			got[Dragon.RarityOf(seed)] += 1
		end
		for i, weight in biome.odds do
			assert(math.abs(got[i] / 40 - weight) < 4, `{biome.name} {i}: {got[i] / 40}% vs {weight}%`)
			assert(weight > 0 or got[i] == 0)
		end
	end
end)

test("merged voxels cover the sculpture exactly", function()
	local Voxel = Loader.Shared("Voxel")
	local CF, V3 = Loader.globals.CFrame, Loader.globals.Vector3
	local a, b = { color = 1, material = 1 }, { color = 2, material = 1 }
	local grid = Voxel.New(1)
	grid:Round(CF.new(), V3.new(13, 9, 11), 2.5, a)
	grid:Block(-2, 0, -9, 2, 3, 0, nil, "cut")
	grid:Block(-9, 2, -9, 9, 2, 9, b, "paint")
	grid:Line(V3.new(0, 4, 0), V3.new(5, 9, 3), 2, b)
	local want, got = 0, 0
	for _ in grid.cells do
		want += 1
	end
	local seen = {}
	local boxes = grid:Boxes()
	for _, box in boxes do
		local low = box.center - box.size / 2 + V3.new(0.5, 0.5, 0.5)
		for x = 0, box.size.X - 1 do
			for y = 0, box.size.Y - 1 do
				for z = 0, box.size.Z - 1 do
					local key = `{low.X + x},{low.Y + y},{low.Z + z}`
					if not seen[key] then
						seen[key] = true
						got += 1
					end
				end
			end
		end
	end
	-- Fully buried cubes may be left out, but nothing may stick out.
	assert(got <= want and got > want * 0.6, `{got} of {want}`)
	assert(#boxes < want / 4, "merging works")
	local mid = V3.new(0, 1, -4)
	for _, box in boxes do
		local off = box.center - mid
		assert(math.abs(off.X) >= box.size.X / 2 or math.abs(off.Y) >= box.size.Y / 2 or math.abs(off.Z) >= box.size.Z / 2, "the cut is still open")
	end
end)

test("500 dragons build with sane shapes", function()
	local most = 0
	for i = 1, 500 do
		local rig = Art.Build(Dragon.FromSeed(Dragon.NewSeed(i % 6 + 1, i * 7717)))
		local parts = rig.model:GetChildren()
		most = math.max(most, #parts)
		assert(#rig.joints >= 8)
		assert(rig.height > 0 and rig.saddle > 0)
		for _, part in parts do
			local p, s = part.CFrame.Position, part.Size
			assert(p.Magnitude < 60 and p == p, part.Name)
			assert(s.X < 25 and s.Y < 25 and s.Z < 25 and s == s, part.Name)
			assert(part.ClassName == "Part" and not part:FindFirstChildOfClass("SpecialMesh"), "only square blocks")
			assert(p.Y > -1.5, part.Name .. " is underground")
		end
	end
	assert(most < 400, most)
	print("     most parts in one dragon: " .. most)
end)

test("the map has a flat town, every biome, and sea all round", function()
	for seed = 1, 6 do
		local map = WorldMap.New(seed * 1234)
		local biomes = {}
		for i = 1, 8 do
			local spot = WorldMap.LairSpot(i)
			for a = 0, 6 do
				local x, z = spot.X + math.cos(a) * 45, spot.Z + math.sin(a) * 45
				assert(WorldMap.HeightAt(map, x, z) == WorldMap.TownHeight, "lairs sit on flat ground")
			end
		end
		local good = { 0, 0, 0, 0, 0 }
		for x = -1400, 1400, 40 do
			for z = -1400, 1400, 40 do
				local h = WorldMap.HeightAt(map, x, z)
				assert(h == h and h > -60 and h < 330, h)
				local biome = WorldMap.BiomeAt(map, x, z)
				if biome > 0 and WorldMap.IsGoodGround(map, x, z) then
					good[biome] += 1
				end
			end
		end
		for biome, n in good do
			assert(n > 100, `seed {seed}: only {n} good spots in {Config.Biomes[biome].name}`)
		end
		for a = 0, 62 do
			assert(WorldMap.HeightAt(map, math.cos(a / 10) * 1600, math.sin(a / 10) * 1600) < -5, "sea")
		end
		assert(WorldMap.BiomeAt(map, map.volcanoX, map.volcanoZ) == 5, "the volcano is in the volcano biome")
	end
end)

test("lair spots don't overlap", function()
	for i = 1, 8 do
		for j = i + 1, 8 do
			assert((WorldMap.LairSpot(i) - WorldMap.LairSpot(j)).Magnitude > WorldMap.LairRadius * 2 + 20)
		end
	end
end)

test("renting: one renter, right price, right time", function()
	local book = Rentals.New()
	assert(Rentals.List(book, 1, 7, 100, 10))
	assert(not Rentals.Rent(book, 1, 1, 7, 55, 0, 999), "not your own")
	assert(not Rentals.Rent(book, 2, 1, 7, 55, 0, 99), "too poor")
	assert(not Rentals.Rent(book, 2, 1, 7, 55, 0, 999, 50), "price changed")
	local rental = Rentals.Rent(book, 2, 1, 7, 55, 0, 100, 100)
	assert(rental and rental.endsAt == 600)
	assert(not Rentals.Rent(book, 3, 1, 7, 55, 0, 999), "already out")
	assert(not Rentals.List(book, 1, 7, 100, 10), "can't relist while out")
	Rentals.List(book, 1, 8, 100, 5)
	assert(not Rentals.Rent(book, 2, 1, 8, 56, 0, 999), "one at a time")
	assert(not Rentals.RentStable(book, 2, 9, 0, 0, 999), "one at a time, stable too")
	assert(#Rentals.Expire(book, 599) == 0)
	assert(#Rentals.Expire(book, 600) == 1)
	assert(not Rentals.IsOut(book, 1, 7))
	assert(Rentals.Rent(book, 3, 1, 7, 55, 700, 100), "still on offer afterwards")
end)

test("renting: junk prices and times are refused", function()
	local book = Rentals.New()
	for _, price in { 0, -5, 9, 10.5, 0 / 0, math.huge, 1000001, "100", {}, false } :: { any } do
		assert(not Rentals.List(book, 1, 1, price, 5), tostring(price))
	end
	for _, minutes in { 0, -5, 6, 0 / 0, math.huge, "5" } :: { any } do
		assert(not Rentals.List(book, 1, 1, 100, minutes), tostring(minutes))
	end
	assert(not Rentals.List(book, 1, 1, nil, 5) and not Rentals.List(book, 1, 1, 100, nil))
	assert(count(book.offers) == 0)
end)

test("renting: when the owner leaves, the renter keeps their time", function()
	local book = Rentals.New()
	Rentals.List(book, 1, 7, 100, 5)
	Rentals.List(book, 1, 8, 100, 5)
	Rentals.Rent(book, 2, 1, 7, 55, 0, 100)
	Rentals.ForgetOwner(book, 1)
	assert(count(book.offers) == 0)
	assert(Rentals.Of(book, 2).seed == 55)
	assert(not Rentals.IsOut(book, 1, 7), "the owner can rejoin and have it back")
	assert(#Rentals.Expire(book, 300) == 1)
end)

print(passed .. " passed")
