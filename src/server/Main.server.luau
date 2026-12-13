-- Game loop: mine memes -> post them for likes -> upgrade -> rebirth,
-- plus collectible memes from crates and lucky digs.
-- The server owns every number; the client only asks.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Stats = require(Shared.Stats)
local Format = require(Shared.Format)

local DataService = require(script.Parent.DataService)
local Monetization = require(script.Parent.Monetization)
local World = require(script.Parent.World)
local MemeFeed = require(script.Parent.MemeFeed)

-- Remotes
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local StateEvent = Instance.new("RemoteEvent")
StateEvent.Name = "State"
StateEvent.Parent = remotes
local NotifyEvent = Instance.new("RemoteEvent")
NotifyEvent.Name = "Notify"
NotifyEvent.Parent = remotes
local RequestFunction = Instance.new("RemoteFunction")
RequestFunction.Name = "Request"
RequestFunction.Parent = remotes
remotes.Parent = ReplicatedStorage

local world = World.Build()
local pickaxeTemplate = World.MakePickaxe()
local rng = Random.new()

local lastSwing: { [Player]: number } = {}
local lastRequest: { [Player]: number } = {}
local lastFullWarning: { [Player]: number } = {}
local lastSell: { [Player]: number } = {}
local lastHatch: { [Player]: number } = {}
local lastStateRequest: { [Player]: number } = {}

local function featuredName(): string?
	local featured = MemeFeed.Featured()
	return featured and featured.name
end

local function notify(player: Player, text: string, kind: string?)
	NotifyEvent:FireClient(player, text, kind or "info")
end

local function updateTool(player: Player, data)
	local color = (Config.Pickaxes[data.PickaxeLevel] or Config.Pickaxes[1]).color
	for _, container in { player.Character, player:FindFirstChildOfClass("Backpack") } do
		local tool = container and container:FindFirstChild("Pickaxe")
		local head = tool and tool:FindFirstChild("Head")
		if head then
			head.Color = color
		end
	end
end

local function pushState(player: Player)
	local data = DataService.Get(player)
	if not data then
		return
	end
	local passes = Monetization.GetAll(player)

	local leaderstats = player:FindFirstChild("leaderstats")
	if leaderstats then
		leaderstats.Likes.Value = data.Coins
		leaderstats.Rebirths.Value = data.Rebirths
	end

	StateEvent:FireClient(player, {
		Coins = data.Coins,
		Ore = data.Ore,
		TotalOre = data.TotalOre,
		Rebirths = data.Rebirths,
		PickaxeLevel = data.PickaxeLevel,
		BackpackLevel = data.BackpackLevel,
		Collection = data.Collection,
		Passes = passes,
		FeedLive = MemeFeed.IsLive(),
		Capacity = Stats.Capacity(data, passes.MegaBackpack),
		OrePerSwing = Stats.OrePerSwing(data, featuredName()),
		Multiplier = Stats.Multiplier(data, featuredName()),
		Featured = MemeFeed.Featured(),
	})
end

----------------------------------------------------------------------
-- Core actions
----------------------------------------------------------------------
-- Rolls a rarity from a crate's weights (Lucky Crates doubles Dank and Legendary).
local function rollRarity(player: Player, crate): number
	local lucky = Monetization.Has(player, "LuckyHatch")
	local function weight(index)
		return crate.weights[index] * ((lucky and index >= 3) and 2 or 1)
	end
	local total = 0
	for index = 1, #crate.weights do
		total += weight(index)
	end
	local roll = rng:NextNumber() * total
	for index = 1, #crate.weights do
		roll -= weight(index)
		if roll <= 0 then
			return index
		end
	end
	return #crate.weights
end

-- Adds a collectible meme and tells everyone if it's Legendary.
-- Sometimes it's the Meme of the Hour instead of a random one.
local function awardMeme(player: Player, data, crate, verb: string, minRarity: number?)
	local rarityIndex = math.max(rollRarity(player, crate), minRarity or 1)
	local name
	local featured = MemeFeed.Featured()
	if featured and rng:NextNumber() < Config.FeaturedChance then
		name, rarityIndex = featured.name, math.max(featured.rarity, rarityIndex)
	else
		name = MemeFeed.Pick(rarityIndex, player) -- may yield (text filter)
	end
	if not player.Parent then
		return
	end
	local meme = { n = name, r = rarityIndex, c = crate.id }
	table.insert(data.Collection, meme)

	local rarity = Config.Rarities[rarityIndex]
	local percent = math.floor(Stats.MemeBonus(meme, featuredName()) * 100 + 0.5)
	notify(player, string.format('You %s a %s meme: "%s"! (+%d%%)', verb, rarity.name, name, percent), "meme:" .. rarityIndex)
	if name == featuredName() then
		notify(player, "That's the MEME OF THE HOUR! " .. Config.FeaturedBoost .. "x boost while it lasts!", "meme:" .. #Config.Rarities)
	end
	if rarityIndex == #Config.Rarities then
		for _, other in Players:GetPlayers() do
			if other ~= player then
				notify(other, string.format('%s found a LEGENDARY meme: "%s"!', player.DisplayName, name), "meme:" .. rarityIndex)
			end
		end
	end
	pushState(player)
end

local function mine(player: Player)
	local data = DataService.Get(player)
	if not data then
		return
	end
	local capacity = Stats.Capacity(data, Monetization.Has(player, "MegaBackpack"))
	if data.Ore >= capacity then
		local now = os.clock()
		if now - (lastFullWarning[player] or 0) > 4 then
			lastFullWarning[player] = now
			notify(player, "Camera roll full! Go post your memes.", "bad")
		end
		return
	end
	local gain = Stats.OrePerSwing(data, featuredName())
	data.Ore = math.min(capacity, data.Ore + gain)
	data.TotalOre += gain
	pushState(player)

	if #data.Collection < Config.MaxCollection and rng:NextNumber() < Config.DiscoverChance then
		task.spawn(awardMeme, player, data, Config.DigCrateFor(data.PickaxeLevel), "dug up")
	end
end

local function sell(player: Player)
	local data = DataService.Get(player)
	if not data or data.Ore <= 0 then
		return
	end
	local coins = data.Ore * Config.OreValue
	if Monetization.Has(player, "DoubleCoins") then
		coins *= 2
	end
	data.Coins += coins
	data.Ore = 0
	notify(player, "Posted! +" .. Format.Number(coins) .. " likes", "good")
	pushState(player)
end

local function openCrate(player: Player, crateId: string)
	local data = DataService.Get(player)
	local crate = Config.CratesById[crateId]
	if not data or not crate then
		return
	end
	local now = os.clock()
	if now - (lastHatch[player] or 0) < 0.5 then
		return
	end
	lastHatch[player] = now

	if #data.Collection >= Config.MaxCollection then
		notify(player, "Your meme collection is full!", "bad")
		return
	end
	if data.Coins < crate.cost then
		notify(player, "You need " .. Format.Number(crate.cost - data.Coins) .. " more likes.", "bad")
		return
	end
	data.Coins -= crate.cost
	awardMeme(player, data, crate, "unboxed")
end

local actions = {}

function actions.BuyPickaxe(player: Player, data)
	local nextPick = Config.Pickaxes[data.PickaxeLevel + 1]
	if not nextPick then
		return false, "You have the best tool!"
	end
	if data.Coins < nextPick.cost then
		return false, "Not enough likes."
	end
	data.Coins -= nextPick.cost
	data.PickaxeLevel += 1
	updateTool(player, data)
	return true, "Unlocked " .. nextPick.name .. "!"
end

function actions.BuyBackpack(_player: Player, data)
	local nextPack = Config.Backpacks[data.BackpackLevel + 1]
	if not nextPack then
		return false, "You have the most storage!"
	end
	if data.Coins < nextPack.cost then
		return false, "Not enough likes."
	end
	data.Coins -= nextPack.cost
	data.BackpackLevel += 1
	return true, "Unlocked " .. nextPack.name .. "!"
end

function actions.Rebirth(player: Player, data)
	local cost = Config.RebirthCost(data.Rebirths)
	if data.Coins < cost then
		return false, "You need " .. Format.Number(cost) .. " likes to rebirth."
	end
	data.Rebirths += 1
	data.Coins = 0
	data.Ore = 0
	data.PickaxeLevel = 1
	data.BackpackLevel = 1
	updateTool(player, data)
	return true, "Rebirth " .. data.Rebirths .. "! Multiplier is now " .. Format.Multiplier(Config.RebirthMultiplier(data.Rebirths))
end

RequestFunction.OnServerInvoke = function(player: Player, action)
	local now = os.clock()
	if now - (lastRequest[player] or 0) < 0.15 then
		return { ok = false }
	end
	lastRequest[player] = now

	local data = DataService.Get(player)
	local handler = type(action) == "string" and actions[action]
	if not data or not handler then
		return { ok = false }
	end
	local ok, message = handler(player, data)
	pushState(player)
	return { ok = ok, message = message }
end

----------------------------------------------------------------------
-- World hookups
----------------------------------------------------------------------
world.sellPad.Touched:Connect(function(hit)
	local player = Players:GetPlayerFromCharacter(hit.Parent)
	if not player then
		return
	end
	local now = os.clock()
	if now - (lastSell[player] or 0) < 0.5 then
		return
	end
	lastSell[player] = now
	sell(player)
end)

for crateId, prompt in world.cratePrompts do
	prompt.Triggered:Connect(function(player)
		openCrate(player, crateId)
	end)
end

local function giveTool(player: Player, character: Model)
	character:WaitForChild("Humanoid")
	if character:FindFirstChild("Pickaxe") then
		return
	end
	local tool = pickaxeTemplate:Clone()
	tool.Activated:Connect(function()
		local now = os.clock()
		if now - (lastSwing[player] or 0) < Config.SwingCooldown then
			return
		end
		lastSwing[player] = now
		mine(player)
	end)
	tool.Parent = character -- equipped right away
	local data = DataService.Get(player)
	if data then
		updateTool(player, data)
	end
end

----------------------------------------------------------------------
-- Players
----------------------------------------------------------------------
local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character)
		giveTool(player, character)
	end)
	if player.Character then
		task.spawn(giveTool, player, player.Character)
	end

	local data = DataService.Load(player)
	if not data then
		return
	end
	Monetization.LoadPasses(player)

	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	local coins = Instance.new("NumberValue")
	coins.Name = "Likes"
	coins.Parent = leaderstats
	local rebirths = Instance.new("IntValue")
	rebirths.Name = "Rebirths"
	rebirths.Parent = leaderstats
	leaderstats.Parent = player

	updateTool(player, data)
	pushState(player)

	-- First five minutes: a free crate right away, guaranteed Spicy or better.
	if not data.StarterCrateClaimed then
		data.StarterCrateClaimed = true
		task.delay(4, function()
			if player.Parent then
				awardMeme(player, data, Config.CratesById[Config.StarterCrate], "opened your FREE starter crate and found", Config.StarterMinRarity)
			end
		end)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	lastSwing[player] = nil
	lastRequest[player] = nil
	lastFullWarning[player] = nil
	lastSell[player] = nil
	lastHatch[player] = nil
	lastStateRequest[player] = nil
end)

-- A new Meme of the Hour changes everyone's multiplier.
MemeFeed.FeaturedChanged:Connect(function(featured)
	for _, player in Players:GetPlayers() do
		notify(player, 'New MEME OF THE HOUR: "' .. featured.name .. '"! Find it for a ' .. Config.FeaturedBoost .. "x boost.", "meme:" .. featured.rarity)
		pushState(player)
	end
end)

-- The client asks for a fresh state when its UI first loads.
StateEvent.OnServerEvent:Connect(function(player)
	local now = os.clock()
	if now - (lastStateRequest[player] or 0) < 2 then
		return
	end
	lastStateRequest[player] = now
	pushState(player)
end)

----------------------------------------------------------------------
-- Monetization hooks
----------------------------------------------------------------------
Monetization.Init({
	onPassesChanged = function(player)
		notify(player, "Thanks for your support! Pass unlocked.", "good")
		pushState(player)
	end,
	grantProduct = function(player, product)
		local data = DataService.Get(player)
		if product.coins then
			local amount = math.floor(product.coins * Config.RebirthMultiplier(data.Rebirths))
			data.Coins += amount
			notify(player, "+" .. Format.Number(amount) .. " likes. Thank you!", "good")
		end
		pushState(player)
	end,
})

-- Auto Mine game pass
task.spawn(function()
	while true do
		task.wait(1)
		for _, player in Players:GetPlayers() do
			if Monetization.Has(player, "AutoMine") then
				mine(player)
			end
		end
	end
end)
