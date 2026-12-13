-- Balloon Heist: click and build pumps to make balloons, tie them to your
-- island so it floats higher, tame monsters that boost everything you make,
-- and steal (and defend) balloons and monsters.
-- The server owns every number; the client only asks.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Format = require(Shared.Format)

local DataService = require(script.Parent.DataService)
local Monetization = require(script.Parent.Monetization)
local Islands = require(script.Parent.Islands)
local Flight = require(script.Parent.Flight)
local Field = require(script.Parent.Field)
local Crates = require(script.Parent.Crates)
local Monsters = require(script.Parent.Monsters)

Players.RespawnTime = 2

-- Remotes
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local function remote(className: string, name: string)
	local r = Instance.new(className)
	r.Name = name
	r.Parent = remotes
	return r
end
local StateEvent = remote("RemoteEvent", "State")
local NotifyEvent = remote("RemoteEvent", "Notify")
local RevealEvent = remote("RemoteEvent", "Reveal")
local ClickEvent = remote("RemoteEvent", "Click")
local RequestFunction = remote("RemoteFunction", "Request")
remotes.Parent = ReplicatedStorage

Islands.Init()
Field.Init()
Monsters.Init()

-- Per-player session state (not saved).
local sessions: { [Player]: any } = {}

local function notify(player: Player, text: string, kind: string?)
	NotifyEvent:FireClient(player, text, kind or "info")
end

local function broadcast(except: Player?, text: string, kind: string?)
	for _, other in Players:GetPlayers() do
		if other ~= except then
			notify(other, text, kind)
		end
	end
end

----------------------------------------------------------------------
-- Derived numbers
----------------------------------------------------------------------
local function stolenTotal(session): number
	local total = 0
	for _, n in session.stolen do
		total += n
	end
	return total
end

local function isThief(session): boolean
	return stolenTotal(session) > 0 or session.carryMonster ~= nil
end

local function capacity(player: Player, data): number
	return Config.Capacity(data.HandsLevel, Monetization.Has(player, "BigHands"))
end

local function multiplier(data): number
	return Config.MonsterMultiplier(data.Monsters)
end

-- Balloons per second from pumps, with monsters and passes.
local function production(player: Player, data): number
	return Config.BaseProduction(data.Producers) * (Monetization.Has(player, "MegaPump") and 2 or 1) * multiplier(data)
end

local function clickPower(data): number
	return Config.ClickPower(data.ClickLevel) * multiplier(data)
end

local function coinsPerSecond(player: Player, data): number
	return data.Balloons * Config.CoinsPerBalloonPerSecond * (Monetization.Has(player, "DoubleCoins") and 2 or 1)
end

local function defenseValue(data, key: string): number
	return Config.DefenseByKey[key].value(data.Defense[key] or 1)
end

----------------------------------------------------------------------
-- Island + state sync
----------------------------------------------------------------------
local function refreshIsland(player: Player)
	local data, session = DataService.Get(player), sessions[player]
	if not data or not session or not session.plot then
		return
	end
	local plot = session.plot
	Islands.Update(plot, data.Balloons, data.EquippedSkin, Format.Number(production(player, data)) .. " balloons / sec")
	local hold = defenseValue(data, "Lock")
	if plot.stealPrompt then
		plot.stealPrompt.HoldDuration = hold
	end
	Monsters.SetIslandMonsters(plot, player.UserId, data.Monsters, hold)
end

local function pushState(player: Player)
	local data, session = DataService.Get(player), sessions[player]
	if not data or not session then
		return
	end
	local leaderstats = player:FindFirstChild("leaderstats")
	if leaderstats then
		leaderstats.Balloons.Value = math.floor(data.Balloons)
		leaderstats.Coins.Value = math.floor(data.Coins)
	end
	local owned = {}
	for skinId in data.Skins do
		table.insert(owned, skinId)
	end
	local wilds = {}
	for _, wild in Islands.Wild() do
		table.insert(wilds, { index = wild.index, name = wild.name, tier = wild.tier })
	end
	local plots = {}
	for _, plot in Islands.All() do
		if plot.owner and plot.owner ~= player then
			table.insert(plots, { index = plot.index, name = plot.owner.DisplayName })
		end
	end
	StateEvent:FireClient(player, {
		Coins = math.floor(data.Coins),
		CoinsPerSecond = coinsPerSecond(player, data),
		Balloons = math.floor(data.Balloons),
		Production = production(player, data),
		ClickPower = clickPower(data),
		ClickLevel = data.ClickLevel,
		Multiplier = multiplier(data),
		Producers = data.Producers,
		Height = math.floor(Config.PlotBaseHeight + Config.IslandLift(data.Balloons)),
		Carry = session.carry,
		Stolen = stolenTotal(session),
		CarryMonster = session.carryMonster and session.carryMonster.s,
		Capacity = capacity(player, data),
		HandsLevel = data.HandsLevel,
		PenLevel = data.PenLevel,
		PenCapacity = Config.PenCapacity(data.PenLevel),
		Monsters = data.Monsters,
		Defense = data.Defense,
		Passes = Monetization.GetAll(player),
		Skins = owned,
		EquippedSkin = data.EquippedSkin,
		CratesSincePity = data.CratesSincePity,
		ShopOffers = data.ShopOffers,
		FreeReroll = data.FreeRerollDay ~= Crates.Today(),
		CratesRestricted = Crates.IsRestricted(player),
		Heists = data.Heists,
		Bonks = data.Bonks,
		Tamed = data.Tamed,
		PlotIndex = session.plot and session.plot.index,
		Wilds = wilds,
		Plots = plots,
	})
end

----------------------------------------------------------------------
-- Carrying balloons (and stolen monsters)
----------------------------------------------------------------------
local function updateCarryVisual(player: Player)
	local session, data = sessions[player], DataService.Get(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not session or not data or not root then
		return
	end
	-- Clients draw the carried monster from this attribute.
	character:SetAttribute("CarryMonster", session.carryMonster and session.carryMonster.s or nil)

	local old = character:FindFirstChild("CarryBundle")
	if old then
		old:Destroy()
	end
	local thief = isThief(session)
	if session.carry <= 0 and not thief then
		return
	end
	local bundle = Instance.new("Model")
	bundle.Name = "CarryBundle"
	local count = if session.carry > 0 then math.clamp(math.ceil(session.carry / math.max(1, capacity(player, data) / 6)), 1, 6) else 1
	for i = 1, count do
		local color, material = Config.SkinLook(data.EquippedSkin, i, count)
		local balloon = Islands.MakeBalloon(color, 2.6, material)
		balloon.Anchored = false
		balloon.Massless = true
		balloon.Transparency = if session.carry > 0 then 0 else 1
		local angle = i / count * math.pi * 2
		balloon.CFrame = root.CFrame * CFrame.new(math.cos(angle) * 1.6, 5.5 + (i % 2) * 0.8, math.sin(angle) * 1.6)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = balloon
		weld.Parent = balloon
		balloon.Parent = bundle
		if i == 1 then
			local gui = Instance.new("BillboardGui")
			gui.Size = UDim2.fromOffset(200, 36)
			gui.StudsOffset = Vector3.new(0, 3, 0)
			gui.AlwaysOnTop = thief -- thieves are visible through walls
			gui.MaxDistance = 400
			local label = Instance.new("TextLabel")
			label.BackgroundTransparency = 1
			label.Size = UDim2.fromScale(1, 1)
			label.Font = Enum.Font.FredokaOne
			label.TextScaled = true
			label.TextStrokeTransparency = 0
			local parts = {}
			if session.carry > 0 then
				table.insert(parts, Format.Number(session.carry) .. " balloons")
			end
			if session.carryMonster then
				local species = Config.MonstersById[session.carryMonster.s]
				table.insert(parts, species and species.name or "a monster")
			end
			label.Text = (thief and "THIEF! " or "") .. table.concat(parts, " + ")
			label.TextColor3 = thief and Color3.fromRGB(255, 80, 80) or Color3.new(1, 1, 1)
			label.Parent = gui
			gui.Parent = balloon
		end
	end
	bundle.Parent = character
end

local function addMonster(data, speciesId: string)
	table.insert(data.Monsters, { id = data.NextMonsterId, s = speciesId })
	data.NextMonsterId += 1
end

-- Drops everything being carried. Stolen balloons and monsters go back to their owners.
local function dropCarry(player: Player): (number, number, boolean)
	local session = sessions[player]
	if not session or (session.carry <= 0 and not session.carryMonster) then
		return 0, 0, false
	end
	local stolen = 0
	for userId, n in session.stolen do
		stolen += n
		local owner = Players:GetPlayerByUserId(userId)
		local ownerData = owner and DataService.Get(owner)
		if ownerData then
			ownerData.Balloons += n
			notify(owner, Format.Number(n) .. " stolen balloons floated back to your island!", "good")
			refreshIsland(owner)
			pushState(owner)
		end
	end
	local hadMonster = session.carryMonster ~= nil
	if hadMonster then
		local owner = Players:GetPlayerByUserId(session.carryMonster.from)
		local ownerData = owner and DataService.Get(owner)
		if ownerData then
			addMonster(ownerData, session.carryMonster.s)
			local species = Config.MonstersById[session.carryMonster.s]
			notify(owner, "Your " .. (species and species.name or "monster") .. " ran back home!", "good")
			refreshIsland(owner)
			pushState(owner)
		end
		session.carryMonster = nil
	end
	local total = session.carry
	session.carry = 0
	session.stolen = {}
	updateCarryVisual(player)
	pushState(player)
	return total, stolen, hadMonster
end

Field.OnGrab = function(player: Player, value: number): boolean
	local session, data = sessions[player], DataService.Get(player)
	if not session or not data or Flight.IsFlying(player) then
		return false
	end
	local room = capacity(player, data) - session.carry
	if room <= 0 then
		local now = os.clock()
		if now - session.lastFullWarning > 4 then
			session.lastFullWarning = now
			notify(player, "Your hands are full! Fly home and tie them to your post.", "bad")
		end
		return false
	end
	session.carry += math.min(room, value)
	if value >= Config.GoldenMultiplier then
		notify(player, "Golden balloon! +" .. value, "gold")
	end
	notify(player, "", "pop")
	updateCarryVisual(player)
	pushState(player)
	return true
end

local function tie(player: Player)
	local session, data = sessions[player], DataService.Get(player)
	if not session or not data then
		return
	end
	if session.carryMonster then
		if #data.Monsters >= Config.PenCapacity(data.PenLevel) then
			notify(player, "Your pen is full! Upgrade it or release a monster first.", "bad")
		else
			local species = Config.MonstersById[session.carryMonster.s]
			addMonster(data, session.carryMonster.s)
			data.Heists += 1
			session.carryMonster = nil
			notify(player, "MONSTER HEIST! " .. (species and species.name or "A monster") .. " lives on your island now!", "gold")
		end
	end
	if session.carry > 0 then
		local total, stolen = session.carry, stolenTotal(session)
		data.Balloons += total
		data.Coins += total
		data.BestBalloons = math.max(data.BestBalloons, data.Balloons)
		if stolen > 0 then
			data.Heists += 1
			notify(player, "HEIST COMPLETE! You kept " .. Format.Number(stolen) .. " stolen balloons!", "gold")
		else
			notify(player, "+" .. Format.Number(total) .. " balloons tied! Your island rises.", "good")
		end
		session.carry = 0
		session.stolen = {}
	end
	updateCarryVisual(player)
	refreshIsland(player)
	pushState(player)
end

-- Shared checks before anyone robs an island. Returns the owner's data, or nil.
local function canRob(thief: Player, plot)
	local owner = plot.owner
	local ownerData = owner and DataService.Get(owner)
	if not ownerData or owner == thief then
		return nil
	end
	if ownerData.Balloons < Config.StealMinBalloons then
		notify(thief, "This island is too small to rob. Let it grow first!", "bad")
		return nil
	end
	local now = os.clock()
	if now < plot.shieldUntil then
		notify(thief, "This island has a bubble shield for " .. math.ceil(plot.shieldUntil - now) .. "s.", "bad")
		return nil
	end
	return ownerData
end

local function steal(thief: Player, plot)
	local session, data = sessions[thief], DataService.Get(thief)
	local ownerData = canRob(thief, plot)
	if not session or not data or not ownerData then
		return
	end
	local owner = plot.owner
	local room = capacity(thief, data) - session.carry
	if room <= 0 then
		notify(thief, "Your hands are full!", "bad")
		return
	end
	local share = defenseValue(ownerData, "Vault")
	local amount = math.min(room, math.max(1, math.floor(ownerData.Balloons * share)))
	ownerData.Balloons -= amount
	session.carry += amount
	session.stolen[owner.UserId] = (session.stolen[owner.UserId] or 0) + amount
	plot.shieldUntil = os.clock() + defenseValue(ownerData, "Bubble")

	notify(thief, "You grabbed " .. Format.Number(amount) .. " balloons! Get home before you get bonked!", "gold")
	notify(owner, thief.DisplayName .. " stole " .. Format.Number(amount) .. " of your balloons! Bonk them with your pillow!", "alert")
	updateCarryVisual(thief)
	refreshIsland(owner)
	pushState(thief)
	pushState(owner)
end

----------------------------------------------------------------------
-- Monsters: tame and steal
----------------------------------------------------------------------
Monsters.Handlers.tame = function(player: Player, slot)
	local data = DataService.Get(player)
	local speciesId = slot.speciesId
	local species = speciesId and Config.MonstersById[speciesId]
	if not data or not slot.anchor or not species then
		return
	end
	if #data.Monsters >= Config.PenCapacity(data.PenLevel) then
		notify(player, "Your pen is full! Upgrade it in Defense, or release a monster.", "bad")
		return
	end
	local cost = Config.TameCost[species.rarity]
	if data.Coins < cost then
		notify(player, "You need " .. Format.Number(cost - data.Coins) .. " more coins to tame the " .. species.name .. ".", "bad")
		return
	end
	data.Coins -= cost
	addMonster(data, speciesId)
	data.Tamed += 1
	Monsters.ClearWild(slot)
	local rarity = Config.Rarities[species.rarity]
	notify(player, "You tamed a " .. rarity.name .. " " .. species.name .. "! Everything you make is now +" .. math.floor(species.bonus * 100) .. "%", "tame:" .. species.rarity)
	if species.rarity >= 4 then
		broadcast(player, player.DisplayName .. " tamed a " .. rarity.name .. " " .. species.name .. "!", "gold")
	end
	refreshIsland(player)
	pushState(player)
end

Monsters.Handlers.steal = function(thief: Player, plot, monsterId: number)
	local session = sessions[thief]
	local ownerData = canRob(thief, plot)
	if not session or not ownerData then
		return
	end
	if session.carryMonster then
		notify(thief, "You can only carry one monster at a time!", "bad")
		return
	end
	local index = nil
	for i, monster in ownerData.Monsters do
		if monster.id == monsterId then
			index = i
		end
	end
	if not index then
		return
	end
	local monster = table.remove(ownerData.Monsters, index)
	local owner = plot.owner
	session.carryMonster = { s = monster.s, from = owner.UserId }
	plot.shieldUntil = os.clock() + defenseValue(ownerData, "Bubble")

	local species = Config.MonstersById[monster.s]
	local name = species and species.name or "monster"
	notify(thief, "You grabbed the " .. name .. "! Get it home before you get bonked!", "gold")
	notify(owner, thief.DisplayName .. " stole your " .. name .. "! Bonk them to bring it back!", "alert")
	updateCarryVisual(thief)
	refreshIsland(owner)
	pushState(thief)
	pushState(owner)
end

----------------------------------------------------------------------
-- Pillow
----------------------------------------------------------------------
local pillowTemplate = Instance.new("Tool")
pillowTemplate.Name = "Pillow"
pillowTemplate.CanBeDropped = false
pillowTemplate.ToolTip = "Bonk thieves to make them drop what they stole"
do
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(1, 2.6, 1.6)
	handle.Material = Enum.Material.Fabric
	handle.Color = Color3.fromRGB(250, 245, 255)
	handle.CanCollide = false
	handle.Massless = true
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = handle
	handle.Parent = pillowTemplate
end

local function setDizzy(humanoid: Humanoid, seconds: number)
	humanoid:SetAttribute("Dizzy", true)
	local walk, jumpHeight, jumpPower = humanoid.WalkSpeed, humanoid.JumpHeight, humanoid.JumpPower
	humanoid.WalkSpeed = 0
	humanoid.JumpHeight = 0
	humanoid.JumpPower = 0
	task.delay(seconds, function()
		if humanoid.Parent then
			humanoid:SetAttribute("Dizzy", nil)
			humanoid.WalkSpeed = walk
			humanoid.JumpHeight = jumpHeight
			humanoid.JumpPower = jumpPower
		end
	end)
end

local function bonk(player: Player, tool: Tool)
	local session = sessions[player]
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not session or not root or not humanoid or humanoid:GetAttribute("Dizzy") then
		return
	end
	local now = os.clock()
	if now - session.lastBonk < Config.PillowCooldown then
		return
	end
	session.lastBonk = now

	-- The default Animate script plays a swing when it sees this.
	local anim = Instance.new("StringValue")
	anim.Name = "toolanim"
	anim.Value = "Slash"
	anim.Parent = tool
	task.delay(0.5, function()
		anim:Destroy()
	end)

	-- Hit the closest player in front of us.
	local best, bestDistance = nil, Config.PillowRange
	for _, other in Players:GetPlayers() do
		local otherRoot = other ~= player and other.Character and other.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if otherRoot and not Flight.IsFlying(other) then
			local offset = otherRoot.Position - root.Position
			local distance = offset.Magnitude
			if distance < bestDistance and root.CFrame.LookVector:Dot(offset.Unit) > 0.2 then
				best, bestDistance = other, distance
			end
		end
	end
	if not best then
		return
	end
	local targetHumanoid = best.Character:FindFirstChildOfClass("Humanoid")
	if not targetHumanoid or targetHumanoid:GetAttribute("Dizzy") then
		return
	end
	setDizzy(targetHumanoid, Config.DizzySeconds)
	local dropped, stolen, hadMonster = dropCarry(best)
	local lost = {}
	if dropped > 0 then
		table.insert(lost, Format.Number(dropped) .. " balloons")
	end
	if hadMonster then
		table.insert(lost, "a monster")
	end
	notify(best, "BONK! " .. (#lost > 0 and ("You dropped " .. table.concat(lost, " and ") .. ".") or "You're dizzy!"), "bonked")
	if stolen > 0 or hadMonster then
		local data = DataService.Get(player)
		local reward = stolen + (hadMonster and 100 or 0)
		if data then
			data.Bonks += 1
			data.Coins += reward
		end
		notify(player, "BONK! You stopped a thief: +" .. Format.Number(reward) .. " coins", "bonk")
	else
		notify(player, "BONK!", "bonk")
	end
	pushState(player)
end

----------------------------------------------------------------------
-- Travel
----------------------------------------------------------------------
local function homeCFrame(player: Player): CFrame
	local session = sessions[player]
	if session and session.plot and session.plot.model then
		return Islands.LandingCFrame(session.plot)
	end
	return Islands.HubLandingCFrame()
end

local function flyTo(player: Player, getTarget: () -> CFrame)
	local session = sessions[player]
	if not session or Flight.IsFlying(player) or os.clock() - session.lastArrive < 2 then
		return false
	end
	return Flight.Fly(player, getTarget, function()
		session.lastArrive = os.clock()
	end)
end

Islands.Handlers.hubPad = function(player, plot)
	flyTo(player, function()
		return if plot.model then Islands.LandingCFrame(plot) else Islands.HubLandingCFrame()
	end)
end

local function toHub(player)
	local landing = Islands.HubLandingCFrame()
	flyTo(player, function()
		return landing
	end)
end
Islands.Handlers.islandPad = toHub
Islands.Handlers.wildPad = toHub

Islands.Handlers.cloudSea = function(player)
	local session = sessions[player]
	local character = player.Character
	if not session or not character or os.clock() - session.lastFall < 1 then
		return
	end
	session.lastFall = os.clock()
	local dropped, _, hadMonster = dropCarry(player)
	character:PivotTo(homeCFrame(player))
	notify(player, "Whoops, you fell!" .. ((dropped > 0 or hadMonster) and " You dropped what you were carrying." or ""), "bad")
end

----------------------------------------------------------------------
-- Clicking the big PUMP! button (rate-limited on the server)
----------------------------------------------------------------------
ClickEvent.OnServerEvent:Connect(function(player)
	local session, data = sessions[player], DataService.Get(player)
	if not session or not data then
		return
	end
	local now = os.clock()
	local max = Config.MaxClicksPerSecond
	session.clickTokens = math.min(max, session.clickTokens + (now - session.lastClick) * max)
	session.lastClick = now
	if session.clickTokens < 1 then
		return -- faster than any human: ignored
	end
	session.clickTokens -= 1
	data.Balloons += clickPower(data)
	data.BestBalloons = math.max(data.BestBalloons, data.Balloons)
	session.clicked = true
end)

----------------------------------------------------------------------
-- Requests from the client
----------------------------------------------------------------------
local actions = {}

function actions.BuyProducer(_player, data, producerId)
	local producer = nil
	for _, p in Config.Producers do
		if p.id == producerId then
			producer = p
		end
	end
	if not producer then
		return false
	end
	local owned = data.Producers[producer.id] or 0
	local cost = Config.ProducerCost(producer, owned)
	if data.Coins < cost then
		return false, "Not enough coins."
	end
	data.Coins -= cost
	data.Producers[producer.id] = owned + 1
	return true, "Bought a " .. producer.name .. "!"
end

function actions.BuyClick(_player, data)
	if data.ClickLevel >= Config.MaxClickLevel then
		return false, "Your pumping arm is maxed out!"
	end
	local cost = Config.ClickUpgradeCost(data.ClickLevel)
	if data.Coins < cost then
		return false, "Not enough coins."
	end
	data.Coins -= cost
	data.ClickLevel += 1
	return true, "Click Power doubled!"
end

function actions.BuyHands(_player, data)
	local nextHands = Config.Hands[data.HandsLevel + 1]
	if not nextHands then
		return false, "You can't carry any more!"
	end
	if data.Coins < nextHands.cost then
		return false, "Not enough coins."
	end
	data.Coins -= nextHands.cost
	data.HandsLevel += 1
	return true, "Upgraded to the " .. nextHands.name .. "!"
end

function actions.BuyPen(_player, data)
	local nextPen = Config.Pens[data.PenLevel + 1]
	if not nextPen then
		return false, "Your pen is as big as it gets!"
	end
	if data.Coins < nextPen.cost then
		return false, "Not enough coins."
	end
	data.Coins -= nextPen.cost
	data.PenLevel += 1
	return true, "Upgraded to the " .. nextPen.name .. "!"
end

function actions.BuyDefense(player, data, key)
	local defense = type(key) == "string" and Config.DefenseByKey[key]
	if not defense then
		return false
	end
	local level = data.Defense[key] or 1
	local cost = defense.costs[level + 1]
	if not cost then
		return false, "Your " .. defense.name .. " is maxed out!"
	end
	if data.Coins < cost then
		return false, "Not enough coins."
	end
	data.Coins -= cost
	data.Defense[key] = level + 1
	refreshIsland(player)
	return true, defense.name .. " upgraded!"
end

function actions.ReleaseMonster(player, data, monsterId)
	if type(monsterId) ~= "number" then
		return false
	end
	for i, monster in data.Monsters do
		if monster.id == monsterId then
			table.remove(data.Monsters, i)
			refreshIsland(player)
			local species = Config.MonstersById[monster.s]
			return true, "Bye bye, " .. (species and species.name or "monster") .. "! It flew back to the wild."
		end
	end
	return false
end

function actions.GoHome(player, _data)
	local session = sessions[player]
	if isThief(session) then
		return false, "Thieves can't fly straight home! Use a To Hub pad, then your launcher."
	end
	local now = os.clock()
	if now - session.lastHome < Config.HomeCooldown then
		return false, "Wait " .. math.ceil(Config.HomeCooldown - (now - session.lastHome)) .. "s to fly home again."
	end
	session.lastHome = now
	flyTo(player, function()
		return homeCFrame(player)
	end)
	return true
end

function actions.Travel(player, _data, target)
	local session = sessions[player]
	if type(target) ~= "table" or type(target.index) ~= "number" then
		return false
	end
	if isThief(session) then
		return false, "Thieves can't use Travel! Use a To Hub pad, then your launcher."
	end
	local now = os.clock()
	if now - session.lastTravel < Config.TravelCooldown then
		return false, "Wait " .. math.ceil(Config.TravelCooldown - (now - session.lastTravel)) .. "s to travel again."
	end
	local getTarget
	if target.kind == "wild" then
		local wild = Islands.Wild()[target.index]
		if not wild then
			return false
		end
		getTarget = function()
			return Islands.WildLandingCFrame(wild)
		end
	elseif target.kind == "plot" then
		local plot = Islands.All()[target.index]
		if not plot or not plot.owner then
			return false
		end
		getTarget = function()
			return if plot.model then Islands.LandingCFrame(plot) else Islands.HubLandingCFrame()
		end
	elseif target.kind == "hub" then
		local landing = Islands.HubLandingCFrame()
		getTarget = function()
			return landing
		end
	else
		return false
	end
	session.lastTravel = now
	flyTo(player, getTarget)
	return true
end

local function revealCrate(player: Player, data)
	local skinId, rarity, isNew, refund = Crates.Open(data)
	RevealEvent:FireClient(player, skinId, rarity, isNew, refund)
	if rarity >= 4 then
		local skin = Config.SkinsById[skinId]
		broadcast(player, player.DisplayName .. " unboxed a " .. Config.Rarities[rarity].name .. " " .. skin.name .. " skin!", "gold")
	end
end

function actions.OpenCrate(player, data)
	if Crates.IsRestricted(player) then
		return false, "Mystery Crates aren't available where you live. Try the Daily Shop!"
	end
	if data.Coins < Config.CrateCoinCost then
		return false, "You need " .. Format.Number(Config.CrateCoinCost) .. " coins."
	end
	data.Coins -= Config.CrateCoinCost
	revealCrate(player, data)
	return true
end

function actions.EquipSkin(player, data, skinId)
	if type(skinId) ~= "string" or not data.Skins[skinId] or not Config.SkinsById[skinId] then
		return false
	end
	data.EquippedSkin = skinId
	refreshIsland(player)
	updateCarryVisual(player)
	return true, "Equipped " .. Config.SkinsById[skinId].name .. "!"
end

function actions.RerollShop(_player, data)
	local today = Crates.Today()
	if data.FreeRerollDay ~= today then
		data.FreeRerollDay = today
	elseif data.Coins >= Config.ShopRerollCost then
		data.Coins -= Config.ShopRerollCost
	else
		return false, "Rerolls cost " .. Config.ShopRerollCost .. " coins."
	end
	Crates.RerollShop(data)
	return true, "New skins in the shop!"
end

function actions.BuyOffer(_player, data, index)
	if type(index) ~= "number" then
		return false
	end
	local skinId = data.ShopOffers[index]
	if not skinId or not Config.SkinsById[skinId] then
		return false
	end
	if data.Skins[skinId] then
		return false, "You already own this skin."
	end
	local price = Crates.ShopPrice(skinId)
	if data.Coins < price then
		return false, "Not enough coins."
	end
	data.Coins -= price
	data.Skins[skinId] = true
	return true, "You bought " .. Config.SkinsById[skinId].name .. "! Equip it in Skins."
end

RequestFunction.OnServerInvoke = function(player: Player, action, arg)
	local session = sessions[player]
	local data = DataService.Get(player)
	local handler = type(action) == "string" and actions[action]
	if not session or not data or not handler then
		return { ok = false }
	end
	local now = os.clock()
	if now - session.lastRequest < 0.1 then
		return { ok = false }
	end
	session.lastRequest = now
	local ok, message = handler(player, data, arg)
	pushState(player)
	return { ok = ok, message = message }
end

-- The client asks for a fresh state when its UI first loads.
StateEvent.OnServerEvent:Connect(function(player)
	local session = sessions[player]
	if session and os.clock() - session.lastStateRequest > 2 then
		session.lastStateRequest = os.clock()
		pushState(player)
	end
end)

----------------------------------------------------------------------
-- Players
----------------------------------------------------------------------
local function onCharacter(player: Player, character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not root then
		return
	end
	task.wait() -- let the spawn finish before moving them
	character:PivotTo(homeCFrame(player))

	local backpack = player:WaitForChild("Backpack", 10)
	if backpack and not backpack:FindFirstChild("Pillow") and not character:FindFirstChild("Pillow") then
		local pillow = pillowTemplate:Clone()
		pillow.Activated:Connect(function()
			bonk(player, pillow)
		end)
		pillow.Parent = backpack
	end
	-- Falling or resetting drops what you're carrying.
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Died:Connect(function()
			dropCarry(player)
		end)
	end
end

local function onPlayerAdded(player: Player)
	sessions[player] = {
		plot = nil,
		carry = 0,
		stolen = {},
		carryMonster = nil,
		lastBonk = 0,
		lastHome = -100,
		lastTravel = -100,
		lastArrive = 0,
		lastFall = 0,
		lastRequest = 0,
		lastStateRequest = 0,
		lastFullWarning = 0,
		lastStealAlert = 0,
		clickTokens = Config.MaxClicksPerSecond,
		lastClick = os.clock(),
		clicked = false,
		productionProgress = 0,
	}
	local session = sessions[player]

	local data = DataService.Load(player)
	if not data or not player.Parent then
		return
	end
	Monetization.LoadPasses(player)
	task.spawn(Crates.LoadPolicy, player)
	Crates.EnsureShop(data)

	local plot = Islands.Claim(player)
	if not plot then
		player:Kick("This server is full. Please join another one!")
		return
	end
	session.plot = plot
	plot.monsterKey = nil

	plot.tiePrompt.Triggered:Connect(function(who)
		if who == player then
			tie(player)
		end
	end)
	plot.stealPrompt.Triggered:Connect(function(who)
		if who ~= player then
			steal(who, plot)
		end
	end)
	plot.stealPrompt.PromptButtonHoldBegan:Connect(function(who)
		local now = os.clock()
		if who ~= player and now - session.lastStealAlert > 5 then
			session.lastStealAlert = now
			notify(player, who.DisplayName .. " is trying to rob your island! Go bonk them!", "alert")
		end
	end)

	-- Pumps kept going (at half speed) while they were away.
	if data.LastSeen > 0 then
		local away = math.clamp(os.time() - data.LastSeen, 0, Config.OfflineCapSeconds)
		local made = math.floor(production(player, data) * away * Config.OfflineRate)
		if made > 0 then
			data.Balloons += made
			task.delay(3, notify, player, "While you were away, your pumps made " .. Format.Number(made) .. " balloons!", "gold")
		end
	end
	data.LastSeen = os.time()

	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	local balloons = Instance.new("NumberValue")
	balloons.Name = "Balloons"
	balloons.Parent = leaderstats
	local coins = Instance.new("NumberValue")
	coins.Name = "Coins"
	coins.Parent = leaderstats
	leaderstats.Parent = player

	refreshIsland(player)
	pushState(player)

	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	if player.Character then
		task.spawn(onCharacter, player, player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	-- Anything a thief was carrying goes back to its owners.
	dropCarry(player)
	Islands.Release(player)
	Crates.Forget(player)
	sessions[player] = nil
end)

----------------------------------------------------------------------
-- Every second: pumps make balloons, balloons make coins.
----------------------------------------------------------------------
task.spawn(function()
	while true do
		task.wait(1)
		for player, session in sessions do
			local data = DataService.Get(player)
			if data and session.plot then
				session.productionProgress += production(player, data)
				local made = math.floor(session.productionProgress)
				if made > 0 then
					session.productionProgress -= made
					data.Balloons += made
					data.BestBalloons = math.max(data.BestBalloons, data.Balloons)
				end
				data.Coins += coinsPerSecond(player, data)
				data.LastSeen = os.time()
				session.clicked = false
				refreshIsland(player)
				pushState(player)
			end
		end
	end
end)

----------------------------------------------------------------------
-- Robux
----------------------------------------------------------------------
Monetization.Init({
	onPassesChanged = function(player)
		notify(player, "Thanks for your support! Pass unlocked.", "good")
		refreshIsland(player)
		pushState(player)
	end,
	grantProduct = function(player, product)
		local data = DataService.Get(player)
		if product.coins then
			local amount = math.floor(math.max(product.coins, coinsPerSecond(player, data) * 60 * product.minutes))
			data.Coins += amount
			notify(player, "+" .. Format.Number(amount) .. " coins. Thank you!", "good")
		elseif product.crate then
			revealCrate(player, data)
		elseif product.reroll then
			Crates.RerollShop(data)
			notify(player, "New skins in the Daily Shop!", "good")
		end
		pushState(player)
	end,
})
