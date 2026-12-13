-- Balloon Heist: grab balloons, tie them to your island so it floats higher,
-- steal from other islands, and bonk thieves with your pillow.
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
local RequestFunction = remote("RemoteFunction", "Request")
remotes.Parent = ReplicatedStorage

Islands.Init()
Field.Init()

-- Per-player session state (not saved).
local sessions: { [Player]: any } = {}

local function notify(player: Player, text: string, kind: string?)
	NotifyEvent:FireClient(player, text, kind or "info")
end

local function stolenTotal(session): number
	local total = 0
	for _, n in session.stolen do
		total += n
	end
	return total
end

local function capacity(player: Player, data): number
	return Config.Capacity(data.HandsLevel, Monetization.Has(player, "BigHands"))
end

local function pumpRate(player: Player, data): number
	return Config.PumpRate(data.PumpLevel, Monetization.Has(player, "MegaPump"))
end

local function refreshIsland(player: Player)
	local data, session = DataService.Get(player), sessions[player]
	if data and session and session.plot then
		local pump = Config.Pumps[data.PumpLevel]
		Islands.Update(session.plot, data.Balloons, data.EquippedSkin, pump.name .. "\n+" .. pumpRate(player, data) .. " / min")
	end
end

local function pushState(player: Player)
	local data, session = DataService.Get(player), sessions[player]
	if not data or not session then
		return
	end
	local leaderstats = player:FindFirstChild("leaderstats")
	if leaderstats then
		leaderstats.Balloons.Value = data.Balloons
		leaderstats.Coins.Value = math.floor(data.Coins)
	end
	local owned = {}
	for skinId in data.Skins do
		table.insert(owned, skinId)
	end
	StateEvent:FireClient(player, {
		Coins = math.floor(data.Coins),
		Balloons = data.Balloons,
		Height = math.floor(Config.PlotBaseHeight + Config.IslandLift(data.Balloons)),
		Carry = session.carry,
		Stolen = stolenTotal(session),
		Capacity = capacity(player, data),
		PumpLevel = data.PumpLevel,
		HandsLevel = data.HandsLevel,
		PumpRate = pumpRate(player, data),
		Passes = Monetization.GetAll(player),
		Skins = owned,
		EquippedSkin = data.EquippedSkin,
		CratesSincePity = data.CratesSincePity,
		ShopOffers = data.ShopOffers,
		FreeReroll = data.FreeRerollDay ~= Crates.Today(),
		CratesRestricted = Crates.IsRestricted(player),
		Heists = data.Heists,
		Bonks = data.Bonks,
		PlotIndex = session.plot and session.plot.index,
	})
end

----------------------------------------------------------------------
-- Carrying balloons
----------------------------------------------------------------------
local function updateCarryVisual(player: Player)
	local session, data = sessions[player], DataService.Get(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not session or not data or not root then
		return
	end
	local old = character:FindFirstChild("CarryBundle")
	if old then
		old:Destroy()
	end
	if session.carry <= 0 then
		return
	end
	local bundle = Instance.new("Model")
	bundle.Name = "CarryBundle"
	local count = math.clamp(math.ceil(session.carry / math.max(1, capacity(player, data) / 6)), 1, 6)
	local thief = stolenTotal(session) > 0
	for i = 1, count do
		local color, material = Config.SkinLook(data.EquippedSkin, i, count)
		local balloon = Islands.MakeBalloon(color, 2.6, material)
		balloon.Anchored = false
		balloon.Massless = true
		local angle = i / count * math.pi * 2
		balloon.CFrame = root.CFrame * CFrame.new(math.cos(angle) * 1.6, 5.5 + (i % 2) * 0.8, math.sin(angle) * 1.6)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = balloon
		weld.Parent = balloon
		balloon.Parent = bundle
		if i == 1 then
			local gui = Instance.new("BillboardGui")
			gui.Size = UDim2.fromOffset(160, 36)
			gui.StudsOffset = Vector3.new(0, 3, 0)
			gui.AlwaysOnTop = thief -- thieves are visible through walls
			gui.MaxDistance = 300
			local label = Instance.new("TextLabel")
			label.BackgroundTransparency = 1
			label.Size = UDim2.fromScale(1, 1)
			label.Font = Enum.Font.FredokaOne
			label.TextScaled = true
			label.TextStrokeTransparency = 0
			label.Text = (thief and "THIEF! " or "") .. session.carry .. " balloons"
			label.TextColor3 = thief and Color3.fromRGB(255, 80, 80) or Color3.new(1, 1, 1)
			label.Parent = gui
			gui.Parent = balloon
		end
	end
	bundle.Parent = character
end

-- Drops everything being carried. Stolen balloons float back to their owners.
local function dropCarry(player: Player): (number, number)
	local session = sessions[player]
	if not session or session.carry <= 0 then
		return 0, 0
	end
	local stolen = 0
	for userId, n in session.stolen do
		stolen += n
		local owner = Players:GetPlayerByUserId(userId)
		local ownerData = owner and DataService.Get(owner)
		if ownerData then
			ownerData.Balloons += n
			notify(owner, n .. " stolen balloons floated back to your island!", "good")
			refreshIsland(owner)
			pushState(owner)
		end
	end
	local total = session.carry
	session.carry = 0
	session.stolen = {}
	updateCarryVisual(player)
	pushState(player)
	return total, stolen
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
	if value > 1 then
		notify(player, "Golden balloon! +" .. value, "gold")
	end
	notify(player, "", "pop")
	updateCarryVisual(player)
	pushState(player)
	return true
end

local function tie(player: Player)
	local session, data = sessions[player], DataService.Get(player)
	if not session or not data or session.carry <= 0 then
		return
	end
	local total, stolen = session.carry, stolenTotal(session)
	data.Balloons += total
	data.Coins += total
	data.BestBalloons = math.max(data.BestBalloons, data.Balloons)
	if stolen > 0 then
		data.Heists += 1
		notify(player, "HEIST COMPLETE! You kept " .. stolen .. " stolen balloons!", "gold")
	else
		notify(player, "+" .. total .. " balloons tied! Your island rises.", "good")
	end
	session.carry = 0
	session.stolen = {}
	updateCarryVisual(player)
	refreshIsland(player)
	pushState(player)
end

local function steal(thief: Player, plot)
	local session, data = sessions[thief], DataService.Get(thief)
	local owner = plot.owner
	local ownerData = owner and DataService.Get(owner)
	if not session or not data or not ownerData or owner == thief then
		return
	end
	if ownerData.Balloons < Config.StealMinBalloons then
		notify(thief, "This island is too small to rob. Let it grow first!", "bad")
		return
	end
	local now = os.clock()
	if now < plot.shieldUntil then
		notify(thief, "This island was just robbed. Try again in " .. math.ceil(plot.shieldUntil - now) .. "s.", "bad")
		return
	end
	local room = capacity(thief, data) - session.carry
	if room <= 0 then
		notify(thief, "Your hands are full!", "bad")
		return
	end
	local amount = math.min(room, math.max(1, math.floor(ownerData.Balloons * Config.StealFraction)))
	ownerData.Balloons -= amount
	session.carry += amount
	session.stolen[owner.UserId] = (session.stolen[owner.UserId] or 0) + amount
	plot.shieldUntil = now + Config.StealShieldSeconds

	notify(thief, "You grabbed " .. amount .. " balloons! Get home before you get bonked!", "gold")
	notify(owner, thief.DisplayName .. " stole " .. amount .. " of your balloons! Bonk them with your pillow!", "alert")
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
pillowTemplate.ToolTip = "Bonk thieves to make them drop your balloons"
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
	local dropped, stolen = dropCarry(best)
	notify(best, "BONK! " .. (dropped > 0 and ("You dropped " .. dropped .. " balloons.") or "You're dizzy!"), "bonked")
	if stolen > 0 then
		local data = DataService.Get(player)
		if data then
			data.Bonks += 1
			data.Coins += stolen
		end
		notify(player, "BONK! You stopped a thief: +" .. stolen .. " coins", "bonk")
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
		return
	end
	Flight.Fly(player, getTarget, function()
		session.lastArrive = os.clock()
	end)
end

Islands.Handlers.hubPad = function(player, plot)
	flyTo(player, function()
		return if plot.model then Islands.LandingCFrame(plot) else Islands.HubLandingCFrame()
	end)
end

Islands.Handlers.islandPad = function(player, _plot)
	local landing = Islands.HubLandingCFrame()
	flyTo(player, function()
		return landing
	end)
end

Islands.Handlers.cloudSea = function(player)
	local session = sessions[player]
	local character = player.Character
	if not session or not character or os.clock() - session.lastFall < 1 then
		return
	end
	session.lastFall = os.clock()
	local dropped = dropCarry(player)
	character:PivotTo(homeCFrame(player))
	notify(player, "Whoops, you fell!" .. (dropped > 0 and " You dropped your balloons." or ""), "bad")
end

----------------------------------------------------------------------
-- Requests from the client
----------------------------------------------------------------------
local actions = {}

function actions.BuyPump(_player, data)
	local nextPump = Config.Pumps[data.PumpLevel + 1]
	if not nextPump then
		return false, "You have the best pump!"
	end
	if data.Coins < nextPump.cost then
		return false, "Not enough coins."
	end
	data.Coins -= nextPump.cost
	data.PumpLevel += 1
	return true, "Upgraded to the " .. nextPump.name .. "!"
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

function actions.GoHome(player, _data)
	local session = sessions[player]
	if stolenTotal(session) > 0 then
		return false, "Thieves can't fly straight home! Use the island's pad, then a launcher."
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

local function revealCrate(player: Player, data)
	local skinId, rarity, isNew, refund = Crates.Open(data)
	RevealEvent:FireClient(player, skinId, rarity, isNew, refund)
	if rarity >= 4 then
		local skin = Config.SkinsById[skinId]
		for _, other in Players:GetPlayers() do
			if other ~= player then
				notify(other, player.DisplayName .. " unboxed a " .. Config.Rarities[rarity].name .. " " .. skin.name .. " skin!", "gold")
			end
		end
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
	if now - session.lastRequest < 0.15 then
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
		lastBonk = 0,
		lastHome = -100,
		lastArrive = 0,
		lastFall = 0,
		lastRequest = 0,
		lastStateRequest = 0,
		lastFullWarning = 0,
		lastStealAlert = 0,
		pumpProgress = 0,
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
			notify(player, who.DisplayName .. " is trying to steal your balloons! Go bonk them!", "alert")
		end
	end)

	-- Pump kept going (at half speed) while they were away.
	if data.LastSeen > 0 then
		local away = math.clamp(os.time() - data.LastSeen, 0, Config.OfflineCapSeconds)
		local made = math.floor(pumpRate(player, data) / 60 * away * Config.OfflineRate)
		if made > 0 then
			data.Balloons += made
			task.delay(3, notify, player, "While you were away, your pump made " .. Format.Number(made) .. " balloons!", "gold")
		end
	end
	data.LastSeen = os.time()

	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	local balloons = Instance.new("IntValue")
	balloons.Name = "Balloons"
	balloons.Parent = leaderstats
	local coins = Instance.new("IntValue")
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
				session.pumpProgress += pumpRate(player, data) / 60
				local made = math.floor(session.pumpProgress)
				if made > 0 then
					session.pumpProgress -= made
					data.Balloons += made
					data.BestBalloons = math.max(data.BestBalloons, data.Balloons)
				end
				local coinRate = Config.CoinsPerBalloonPerSecond * (Monetization.Has(player, "DoubleCoins") and 2 or 1)
				data.Coins += data.Balloons * coinRate
				data.LastSeen = os.time()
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
			local amount = product.coins * data.PumpLevel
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
