-- Plays the real game, server and client scripts together, against stand-in
-- Roblox services. There are four separate scenarios; tests/run.sh runs them
-- all at once. Run one: lune run tests/game <solo|thieves|crowd|soak>
local process = require("@lune/process")
local Fake = require("./fakeroblox")
local roblox = require("@lune/roblox")
local V3, CF = roblox.Vector3, roblox.CFrame

local Dragon = Fake.Shared("Dragon")
local Config = Fake.Shared("Config")
local WorldMap = Fake.Shared("WorldMap")

-- The latest HUD state and all messages, per player.
local state, heard, reveals = {}, {}, {}
Fake.onRemote = function(name, player, ...)
	if name == "State" then
		state[player] = ...
	elseif name == "Notify" then
		heard[player] = heard[player] or {}
		table.insert(heard[player], (...))
	elseif name == "Reveal" then
		reveals[player] = { ... }
	end
end
local function said(player, text)
	for _, line in heard[player] or {} do
		if string.find(line, text, 1, true) then
			return true
		end
	end
	return false
end
local function forget()
	table.clear(heard)
end
local function check(value, message)
	if not value then
		local lines = {}
		for player, list in heard do
			table.insert(lines, player.Name .. ": " .. table.concat(list, " | "))
		end
		error((message or "check failed") .. "\n  messages: " .. table.concat(lines, "\n  "), 2)
	end
	return value
end

local scenario = process.args[1] or "solo"
local passed = 0
local function test(where, name, run)
	if not string.find(where, scenario, 1, true) then
		return
	end
	forget()
	Fake.Advance(1.5)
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

local function anchors(tag, filter)
	local found = {}
	for _, anchor in Fake.workspace.World.Anchors:GetChildren() do
		if anchor.Name == tag then
			local match = true
			for key, value in filter do
				match = match and anchor:GetAttribute(key) == value
			end
			if match then
				table.insert(found, anchor)
			end
		end
	end
	return found
end
local function trigger(anchor, promptName, player)
	local prompt = check(anchor.PromptPoint:FindFirstChild(promptName), "no prompt " .. promptName)
	Fake.Fire(prompt, "Triggered", player)
end
local function root(player)
	return player.Character.HumanoidRootPart
end
local function goTo(player, position)
	root(player).CFrame = CF.new(position + V3.new(0, 3, 0))
end
local function lairOf(player)
	return (WorldMap.LairSpot(player:GetAttribute("Lair")))
end
local OUTSIDE = V3.new(0, 16, -60)
-- Test shortcut: change a player's save directly.
local function edit(player, change)
	change(Fake.dataOf(player))
end
local function give(player, rarity, base)
	local seed = Dragon.NewSeed(rarity, base)
	edit(player, function(data)
		table.insert(data.Dragons, { u = data.NextUid, s = seed })
		data.NextUid += 1
	end)
	Fake.Request(player, "Ready")
	Fake.Advance(0.3)
	return seed
end
local function mine(player, seed)
	for _, dragon in state[player].dragons do
		if dragon.seed == seed then
			return dragon
		end
	end
	return nil
end
local function bonk(player, target)
	root(player).CFrame = CF.new(root(target).CFrame.Position + V3.new(0, 0, 5))
	local tool = player.Character:FindFirstChild("Pillow")
	if not tool then
		tool = player.Backpack.Pillow
		tool.Parent = player.Character
	end
	Fake.Fire(tool, "Activated")
end

local ada, ben, cy
Fake.dataOf = function(player)
	return Fake.live[player.UserId]
end

test("thieves crowd soak", "setup: Ada has a dragon and some space", function()
	Fake.StartServer()
	ada = Fake.Join(101, "Ada")
	if scenario == "crowd" then
		Fake.StartClient(ada)
	end
	Fake.Advance(15)
	Fake.Request(ada, "Hatch", 1)
	edit(ada, function(data)
		data.Levels.Space = 2
	end)
	for i = 1, 2 do
		give(ada, 1, i * 1000)
	end
	Fake.Advance(1.2)
	check(#state[ada].dragons == 3)
end)

test("crowd soak", "setup: Ben and Cy too", function()
	ben, cy = Fake.Join(102, "Ben"), Fake.Join(103, "Cy")
	Fake.Advance(15)
	for _, player in { ben, cy } do
		Fake.Request(player, "Hatch", 1)
		give(player, 2, player.UserId)
	end
	Fake.Advance(1.2)
	check(#state[cy].dragons == 2)
	check(Fake.Request(cy, "Offer", state[cy].dragons[1].uid, 10, 5) == nil)
end)

test("solo", "the world builds and a new player gets a lair and an egg", function()
	Fake.StartServer()
	ada = Fake.Join(101, "Ada")
	Fake.StartClient(ada)
	Fake.Advance(60)
	check(#Fake.workspace.World.Ground:GetChildren() > 5000, "ground")
	check(ada:GetAttribute("Lair"), "lair")
	check(state[ada], "HUD state")
	check(#state[ada].eggs == 1 and state[ada].coins == Config.StartCoins, "starter egg")
	check(#anchors("EggAnchor", { Kind = "Wild" }) == 68, "eggs in the world")
	check(#anchors("EggAnchor", { Kind = "Cave" }) == 15, "eggs in caves")
	check(#anchors("DragonAnchor", { Kind = "Wild" }) == 22, "wild dragons")
	check(#anchors("DragonAnchor", { Kind = "Stable" }) == 4, "stable")
end)

test("solo", "the world is all square blocks, with no gaps in the ground", function()
	for _, part in Fake.workspace.World:GetDescendants() do
		if part:IsA("BasePart") then
			check(part.ClassName ~= "WedgePart" and not part:FindFirstChildOfClass("SpecialMesh"), part.Name)
			local _, _, _, a, b, c, d, e, f, g, h, i = part.CFrame:GetComponents()
			for _, n in { a, b, c, d, e, f, g, h, i } do
				check(math.abs(n) < 0.001 or math.abs(n) > 0.999, part.Name .. " is off the grid")
			end
		end
	end
	-- Read the ground back from the blocks themselves.
	local cell, tops, count = WorldMap.Cell, {}, 0
	for _, part in Fake.workspace.World.Ground:GetChildren() do
		local low = part.Position - part.Size / 2
		for x = math.round(low.X / cell), math.round((low.X + part.Size.X) / cell) - 1 do
			for z = math.round(low.Z / cell), math.round((low.Z + part.Size.Z) / cell) - 1 do
				check(not tops[x .. "," .. z], "ground blocks overlap")
				tops[x .. "," .. z] = part.Position.Y + part.Size.Y / 2
				count += 1
			end
		end
	end
	check(count > 30000, count)
	-- Walk out from town, jumping one block at a time.
	local reached, queue, at = { ["0,0"] = true }, { { 0, 0 } }, 1
	while queue[at] do
		local x, z = queue[at][1], queue[at][2]
		at += 1
		for _, step in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			local key = (x + step[1]) .. "," .. (z + step[2])
			if tops[key] and tops[key] > 1 and not reached[key] and math.abs(tops[key] - tops[x .. "," .. z]) <= 4 then
				reached[key] = true
				table.insert(queue, { x + step[1], z + step[2] })
			end
		end
	end
	for _, tag in { "EggAnchor", "DragonAnchor" } do
		for _, anchor in anchors(tag, {}) do
			local kind, p = anchor:GetAttribute("Kind"), anchor.Position
			if kind == "Wild" or kind == "Cave" then
				local key = math.floor(p.X / cell) .. "," .. math.floor(p.Z / cell)
				check(math.abs(tops[key] - p.Y) < 1, `{kind} {tag} is at {p.Y}, ground {tops[key]}`)
				check(kind == "Wild" and tag == "DragonAnchor" or reached[key], `can't walk to a {kind} {tag}`)
			end
		end
	end
end)

test("solo", "every cave has a clear way in", function()
	local solid = {}
	for _, part in Fake.workspace.World:GetDescendants() do
		if part:IsA("BasePart") and part.CanCollide then
			table.insert(solid, part)
		end
	end
	for _, egg in anchors("EggAnchor", { Kind = "Cave" }) do
		local open = 0
		for _, out in { V3.new(1, 0, 0), V3.new(-1, 0, 0), V3.new(0, 0, 1), V3.new(0, 0, -1) } do
			-- A corridor 10 wide and 11 high, from the egg to outside.
			local middle = egg.Position + out * 25 + V3.new(0, 6, 0)
			local size = V3.new(if out.X ~= 0 then 50 else 10, 11, if out.Z ~= 0 then 50 else 10)
			local clear = true
			for _, part in solid do
				local gap = part.Position - middle
				-- Parts turned a quarter swap width and depth.
				local _, _, _, r00 = part.CFrame:GetComponents()
				local turned = math.abs(r00) < 0.5
				local sx, sz = if turned then part.Size.Z else part.Size.X, if turned then part.Size.X else part.Size.Z
				if math.abs(gap.X) < (size.X + sx) / 2 - 0.01 and math.abs(gap.Y) < (size.Y + part.Size.Y) / 2 - 0.01 and math.abs(gap.Z) < (size.Z + sz) / 2 - 0.01 then
					clear = false
					break
				end
			end
			open += if clear then 1 else 0
		end
		check(open == 1, `a cave has {open} ways in`)
	end
end)

test("solo", "clients can't see what's inside an egg", function()
	check(state[ada].eggs[1].seed == nil and state[ada].eggs[1].s == nil)
	for _, anchor in anchors("EggAnchor", {}) do
		check(anchor:GetAttribute("Seed") == nil)
	end
end)

test("solo", "hatching gives a dragon, a reveal and income", function()
	trigger(anchors("EggAnchor", { Kind = "Nest" })[1], "Hatch", ada)
	Fake.Advance(3)
	check(#state[ada].dragons == 1 and #state[ada].eggs == 0)
	check(reveals[ada][1] == state[ada].dragons[1].seed)
	check(state[ada].income > 0 and state[ada].coins > Config.StartCoins)
	check(#Fake.workspace.ClientDragons:GetChildren() > 0, "the client drew something")
end)

test("solo", "riding hides the dragon at home, flies, and lands", function()
	local uid = state[ada].dragons[1].uid
	check(Fake.Request(ada, "Ride", uid) == nil)
	Fake.Advance(0.5)
	check(ada.Character:GetAttribute("RideSeed") == state[ada].dragons[1].seed)
	check(#anchors("DragonAnchor", { Kind = "Lair", OwnerId = 101 }) == 0)
	Fake.SetHidden(ada.Character.Humanoid, "MoveDirection", V3.new(0, 0, -1))
	Fake.Advance(2)
	local push = ada.Character.HumanoidRootPart:FindFirstChildOfClass("LinearVelocity")
	check(push and push.VectorVelocity.Magnitude > 40, "moving")
	Fake.SetHidden(ada.Character.Humanoid, "MoveDirection", V3.new())
	check(Fake.Request(ada, "Land") == nil)
	Fake.Advance(0.5)
	check(not root(ada):FindFirstChildOfClass("LinearVelocity") and ada.Character.Humanoid.PlatformStand == false)
	check(#anchors("DragonAnchor", { Kind = "Lair", OwnerId = 101 }) == 1)
end)

test("solo", "eggs are picked up, carried home and nested; one at a time", function()
	local wild = anchors("EggAnchor", { Kind = "Wild" })
	goTo(ada, OUTSIDE)
	trigger(wild[1], "Take", ada)
	check(ada.Character:GetAttribute("EggLook"))
	trigger(wild[2], "Take", ada)
	check(said(ada, "one egg") and wild[2].Parent, "second egg stays put")
	check(Fake.Request(ada, "GoHome"), "no teleporting home with an egg")
	Fake.Advance(0.5)
	check(#state[ada].eggs == 0)
	goTo(ada, lairOf(ada))
	Fake.Advance(0.5)
	check(#state[ada].eggs == 1 and not ada.Character:GetAttribute("EggLook"))
	Fake.Advance(Config.EggRespawnSeconds + 1)
	check(#anchors("EggAnchor", { Kind = "Wild" }) == 68, "a new egg appears")
end)

test("solo", "full nests and full lairs refuse without losing anything", function()
	edit(ada, function(data)
		data.Eggs[2] = table.clone(data.Eggs[1])
	end)
	goTo(ada, OUTSIDE)
	trigger(anchors("EggAnchor", { Kind = "Wild" })[1], "Take", ada)
	goTo(ada, lairOf(ada))
	Fake.Advance(1)
	check(said(ada, "nests are full") and ada.Character:GetAttribute("EggLook"), "still holding it")
	for i = 1, 3 do
		give(ada, 1, i * 1000)
	end
	Fake.Advance(300)
	check(#state[ada].dragons == 4)
	trigger(anchors("EggAnchor", { Kind = "Nest" })[1], "Hatch", ada)
	check(said(ada, "lair is full") and #state[ada].eggs == 2)
	-- Buying space fixes it.
	edit(ada, function(data)
		data.Coins = 1000
	end)
	check(Fake.Request(ada, "Upgrade", "Space") == nil)
	check(Fake.Request(ada, "Upgrade", "Nonsense") and Fake.Request(ada, "Upgrade", {}))
	trigger(anchors("EggAnchor", { Kind = "Nest" })[1], "Hatch", ada)
	Fake.Advance(1.5)
	check(#state[ada].dragons == 5 and #state[ada].eggs == 2, "hatched, and the carried egg took the nest")
end)

test("thieves", "two more players join; the town stable rents dragons", function()
	ben, cy = Fake.Join(102, "Ben"), Fake.Join(103, "Cy")
	Fake.Advance(15)
	check(state[ben] and state[cy])
	check(ben:GetAttribute("Lair") ~= ada:GetAttribute("Lair") and ben:GetAttribute("Lair") ~= cy:GetAttribute("Lair"))
	local stall = state[ben].stable[1]
	check(Fake.Request(ben, "RentStable", 4, state[ben].stable[4].seed), "too expensive")
	check(Fake.Request(ben, "RentStable", 1, 12345), "stale stall")
	check(Fake.Request(ben, "RentStable", 1, stall.seed) == nil)
	Fake.Advance(0.3)
	check(state[ben].coins == Config.StartCoins - stall.price)
	check(ben.Character:GetAttribute("RideSeed") == stall.seed, "straight into the saddle")
	Fake.Advance(Config.StableMinutes * 60 + 2)
	check(said(ben, "30 seconds") and said(ben, "Time's up"))
	check(not ben.Character:GetAttribute("RideSeed") and not state[ben].rental)
	for _, player in { ben, cy } do
		check(Fake.Request(player, "Hatch", 1) == nil)
	end
	Fake.Advance(1)
	check(#state[ben].dragons == 1 and #state[cy].dragons == 1)
end)

local loot
test("thieves", "renting between players: pays once, goes out, comes back", function()
	loot = give(ada, 4, 777)
	local uid = mine(ada, loot).uid
	for _, price in { -5, 0 / 0, 1e12, "50" } :: { any } do
		check(Fake.Request(ada, "Offer", uid, price, 5), "junk price")
	end
	Fake.Advance(2)
	check(Fake.Request(ada, "Offer", uid, 100, 7), "junk time")
	check(Fake.Request(ben, "Offer", uid, 100, 5), "not Ben's dragon")
	check(Fake.Request(ada, "Offer", uid, 100, 5) == nil)
	for _, player in { ben, cy } do
		edit(player, function(data)
			data.Coins = 500
		end)
	end
	Fake.Advance(1.1)
	check(#state[ben].market == 1 and state[ben].market[1].owner == "Ada" and #state[ada].market == 0)
	local before, bens, cys = Fake.dataOf(ada).Coins, Fake.dataOf(ben).Coins, Fake.dataOf(cy).Coins
	check(Fake.Request(ben, "RentPlayer", 101, uid, 50), "price must match what was shown")
	check(Fake.Request(ben, "RentPlayer", 101, uid, 100) == nil)
	check(Fake.Request(cy, "RentPlayer", 101, uid, 100), "already out")
	check(Fake.dataOf(ada).Coins == before + 100 and Fake.dataOf(ben).Coins == bens - 100 and Fake.dataOf(cy).Coins == cys)
	Fake.Advance(1.1)
	check(mine(ada, loot).outUntil and #state[cy].market == 0)
	check(#anchors("DragonAnchor", { Kind = "Lair", Seed = loot }) == 0, "not in the lair, so it can't be stolen")
	check(Fake.Request(ada, "Ride", uid) and Fake.Request(ada, "Release", uid), "owner has to wait")
	Fake.Advance(300)
	check(not mine(ada, loot).outUntil and said(ada, "back from its rental"))
	check(#anchors("DragonAnchor", { Kind = "Lair", Seed = loot }) == 1)
	check(#state[ben].dragons == 1, "the renter never owned it")
end)

test("thieves", "the shield and last-dragon rules stop thieves", function()
	Fake.Advance(130)
	goTo(cy, lairOf(ben))
	trigger(anchors("DragonAnchor", { Kind = "Lair", OwnerId = 102 })[1], "Steal", cy)
	check(said(cy, "only dragon") and not cy.Character:GetAttribute("LootSeed"))
end)

test("thieves", "a bonked thief drops the dragon and the owner keeps it", function()
	Fake.Request(ada, "Unoffer", mine(ada, loot).uid)
	goTo(cy, lairOf(ada))
	trigger(anchors("DragonAnchor", { Kind = "Lair", Seed = loot })[1], "Steal", cy)
	Fake.Advance(0.3)
	check(cy.Character:GetAttribute("LootSeed") == loot and said(ada, "is stealing"))
	check(cy.Character.Humanoid.WalkSpeed == Config.ThiefSpeed)
	check(Fake.Request(cy, "Ride", state[cy].dragons[1].uid), "thieves can't fly")
	check(Fake.Request(cy, "GoHome"), "or teleport")
	check(#anchors("DragonAnchor", { Kind = "Lair", Seed = loot }) == 0)
	goTo(cy, OUTSIDE)
	bonk(ada, cy)
	Fake.Advance(0.3)
	check(not cy.Character:GetAttribute("LootSeed") and mine(ada, loot) and #state[cy].dragons == 1)
	check(#anchors("DragonAnchor", { Kind = "Lair", Seed = loot }) == 1)
	check(cy.Character.Humanoid.WalkSpeed == 0)
	Fake.Advance(Config.DizzySeconds + 0.5)
	check(cy.Character.Humanoid.WalkSpeed == Config.WalkSpeed)
end)

test("thieves", "thieves who die, cheat, dawdle or leave lose the dragon", function()
	local function grab()
		goTo(cy, lairOf(ada))
		trigger(anchors("DragonAnchor", { Kind = "Lair", Seed = loot })[1], "Steal", cy)
		Fake.Advance(0.3)
		check(cy.Character:GetAttribute("LootSeed") == loot)
	end
	local function returned()
		check(mine(ada, loot) and not mine(ada, loot).stolen and #anchors("DragonAnchor", { Seed = loot }) == 1)
	end
	grab()
	goTo(cy, lairOf(cy)) -- instantly
	Fake.Advance(0.5)
	check(#state[cy].dragons == 1)
	returned()

	grab()
	goTo(cy, OUTSIDE)
	Fake.Advance(Config.HeistSeconds + 2)
	check(not cy.Character:GetAttribute("LootSeed"))
	returned()

	grab()
	local before = cy.Character
	Fake.SetHidden(cy.Character.Humanoid, "Health", 0)
	Fake.Fire(cy.Character.Humanoid, "Died")
	Fake.Advance(5)
	returned()
	check(cy.Character ~= before and not cy.Character:GetAttribute("LootSeed"), "respawned")

	grab()
	Fake.Leave(cy)
	Fake.Advance(1)
	returned()
	cy = Fake.Join(103, "Cy")
	Fake.Advance(3)
	check(#state[cy].dragons == 1, "Cy's save came back")
end)

test("thieves", "a clean getaway moves the dragon exactly once and raises a shield", function()
	local before = #state[ada].dragons
	goTo(cy, lairOf(ada))
	trigger(anchors("DragonAnchor", { Kind = "Lair", Seed = loot })[1], "Steal", cy)
	goTo(cy, OUTSIDE)
	Fake.Advance(40)
	goTo(cy, lairOf(cy))
	Fake.Advance(0.5)
	check(mine(cy, loot) and not mine(ada, loot) and #state[ada].dragons == before - 1)
	check(state[ada].shieldFor > 0 and said(ada, "got away") and said(ben, "stole"))
	Fake.Advance(1)
	local copies = 0
	for _, save in Fake.saves do
		for _, dragon in save.Dragons do
			copies += if dragon.s == loot then 1 else 0
		end
	end
	check(copies == 1, "one copy across all saves, not " .. copies)
	goTo(ben, lairOf(ada))
	trigger(anchors("DragonAnchor", { Kind = "Lair", OwnerId = 101 })[1], "Steal", ben)
	check(said(ben, "shielded"))
end)

test("thieves", "owner leaves mid-heist and mid-rental: nothing is lost", function()
	Fake.Advance(130)
	-- Cy owns the good dragon now, plus their first.
	local first = state[cy].dragons[1].seed
	check(Fake.Request(cy, "Offer", mine(cy, first).uid, 10, 5) == nil)
	check(Fake.Request(ben, "RentPlayer", 103, mine(cy, first).uid) == nil)
	goTo(ada, lairOf(cy))
	trigger(anchors("DragonAnchor", { Kind = "Lair", Seed = loot })[1], "Steal", ada)
	check(ada.Character:GetAttribute("LootSeed") == loot)
	Fake.Leave(cy)
	Fake.Advance(1.2)
	check(not ada.Character:GetAttribute("LootSeed") and said(ada, "left"))
	check(ben.Character:GetAttribute("RideSeed") == first, "Ben paid, so Ben keeps flying")
	cy = Fake.Join(103, "Cy")
	Fake.Advance(3)
	check(mine(cy, first) and mine(cy, loot) and not mine(cy, first).outUntil)
	check(Fake.Request(ben, "GiveBack") == nil)
	Fake.Advance(1.2)
	check(not ben.Character:GetAttribute("RideSeed") and not state[ben].rental)
end)

test("thieves", "a renter leaving sends the dragon home", function()
	local uid = mine(cy, loot).uid
	check(Fake.Request(cy, "Offer", uid, 10, 15) == nil)
	check(Fake.Request(ben, "RentPlayer", 103, uid) == nil)
	Fake.Advance(1.2)
	check(mine(cy, loot).outUntil)
	Fake.Leave(ben)
	Fake.Advance(1.2)
	check(not mine(cy, loot).outUntil)
	ben = Fake.Join(102, "Ben")
	Fake.Advance(3)
end)

test("thieves", "bonking an egg carrier drops the egg for anyone to take", function()
	goTo(ben, OUTSIDE)
	trigger(anchors("EggAnchor", { Kind = "Wild" })[1], "Take", ben)
	bonk(ada, ben)
	local dropped = anchors("EggAnchor", { Kind = "Dropped" })
	check(#dropped == 1 and not ben.Character:GetAttribute("EggLook"))
	trigger(dropped[1], "Take", ben)
	check(#anchors("EggAnchor", { Kind = "Dropped" }) == 1, "too dizzy to grab it back")
	trigger(dropped[1], "Take", ada)
	check(ada.Character:GetAttribute("EggLook") and #anchors("EggAnchor", { Kind = "Dropped" }) == 0)
end)

test("thieves", "taming needs a ride, enough power, coins and space", function()
	Fake.Advance(Config.DizzySeconds)
	local wild
	for _, anchor in anchors("DragonAnchor", { Kind = "Wild" }) do
		if Dragon.RarityOf(anchor:GetAttribute("Seed")) == 1 then
			wild = anchor
		end
	end
	local seed = wild:GetAttribute("Seed")
	edit(ben, function(data)
		data.Coins = 0
	end)
	trigger(wild, "Tame", ben)
	check(said(ben, "only trust"))
	Fake.Advance(3)
	check(Fake.Request(ben, "Ride", state[ben].dragons[1].uid) == nil)
	edit(ben, function(data)
		data.Coins = 0
	end)
	trigger(wild, "Tame", ben)
	check(said(ben, "to tame this one") and wild.Parent)
	edit(ben, function(data)
		data.Coins = 60
	end)
	local prompt = wild.PromptPoint.Tame
	Fake.Fire(prompt, "Triggered", ben)
	Fake.Fire(prompt, "Triggered", ada) -- at the same moment
	Fake.Advance(0.5)
	check(mine(ben, seed) and not wild.Parent and Fake.dataOf(ben).Coins < 200)
	check(not mine(ada, seed), "only one tamer")
end)

test("thieves", "releasing pays out, but never your last dragon", function()
	Fake.Request(ben, "Land")
	Fake.Advance(2)
	check(Fake.Request(ben, "Release", state[ben].dragons[1].uid) == nil)
	Fake.Advance(1.2)
	check(#state[ben].dragons == 1)
	check(Fake.Request(ben, "Release", state[ben].dragons[1].uid))
	check(#state[ben].dragons == 1)
end)

test("crowd", "every panel and button works without errors", function()
	local hud = ada.PlayerGui.HUD
	local pressed = 0
	for _ = 1, 2 do
		for _, item in hud:GetDescendants() do
			if item:IsA("TextButton") and item.Parent then
				Fake.Fire(item, "Activated")
				pressed += 1
				Fake.Advance(0.2)
			end
		end
		Fake.Advance(15)
	end
	check(pressed > 40, "only " .. pressed .. " buttons")
end)

test("crowd", "junk requests are refused", function()
	for _, action in { "Ride", "Offer", "Unoffer", "RentPlayer", "RentStable", "Release", "Upgrade", "Hatch", "Nope" } do
		for _, junk in { 0 / 0, -1, 1.5, math.huge, "x", {}, true } :: { any } do
			Fake.Advance(0.3)
			Fake.Request(cy, action, junk, junk, junk)
		end
	end
	Fake.Request(cy, nil)
	Fake.Request(cy, {})
	check(#state[cy].dragons == 2 and state[cy].coins >= 0)
	local slowed = false
	for _ = 1, 30 do
		slowed = slowed or Fake.Request(cy, "Land") == "Slow down a little!"
	end
	check(slowed, "rate limit")
end)

test("soak", "half an hour of play with a full server", function()
	local extra = {}
	for i = 1, 5 do
		extra[i] = Fake.Join(200 + i, "Extra" .. i)
	end
	Fake.Advance(5)
	Fake.kicked = nil
	local ninth = Fake.Join(300, "Ninth")
	Fake.Advance(2)
	check(Fake.kicked and not ninth.Parent, "a ninth player is turned away politely")
	Fake.Advance(1800, 0.5)
	local before = #anchors("EggAnchor", { Kind = "Wild" })
	check(before == 68, "egg count holds steady: " .. before)
	check(#anchors("DragonAnchor", { Kind = "Wild" }) == 22)
	for _, player in extra do
		Fake.Leave(player)
	end
	Fake.Advance(2)
	check(#anchors("DragonAnchor", { Kind = "Lair", OwnerId = 201 }) == 0)
end)

print(`{scenario}: {passed} passed`)
