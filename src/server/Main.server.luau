-- Game loop: mine -> sell -> upgrade -> rebirth, plus egg hatching.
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
		leaderstats.Coins.Value = data.Coins
		leaderstats.Rebirths.Value = data.Rebirths
	end

	StateEvent:FireClient(player, {
		Coins = data.Coins,
		Ore = data.Ore,
		TotalOre = data.TotalOre,
		Rebirths = data.Rebirths,
		PickaxeLevel = data.PickaxeLevel,
		BackpackLevel = data.BackpackLevel,
		Pets = data.Pets,
		Passes = passes,
		Capacity = Stats.Capacity(data, passes.MegaBackpack),
		OrePerSwing = Stats.OrePerSwing(data),
		Multiplier = Stats.Multiplier(data),
	})
end

----------------------------------------------------------------------
-- Core actions
----------------------------------------------------------------------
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
			notify(player, "Backpack full! Go sell your ore.", "bad")
		end
		return
	end
	local gain = Stats.OrePerSwing(data)
	data.Ore = math.min(capacity, data.Ore + gain)
	data.TotalOre += gain
	pushState(player)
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
	notify(player, "+" .. Format.Number(coins) .. " coins", "good")
	pushState(player)
end

local function hatch(player: Player, eggId: string)
	local data = DataService.Get(player)
	local egg = Config.EggsById[eggId]
	if not data or not egg then
		return
	end
	local now = os.clock()
	if now - (lastHatch[player] or 0) < 0.5 then
		return
	end
	lastHatch[player] = now

	if #data.Pets >= Config.MaxPets then
		notify(player, "Your pet inventory is full!", "bad")
		return
	end
	if data.Coins < egg.cost then
		notify(player, "You need " .. Format.Number(egg.cost - data.Coins) .. " more coins.", "bad")
		return
	end
	data.Coins -= egg.cost

	local lucky = Monetization.Has(player, "LuckyHatch")
	local total = 0
	for _, pet in egg.pets do
		total += pet.weight * ((lucky and pet.rarity >= 3) and 2 or 1)
	end
	local roll = rng:NextNumber() * total
	local result = egg.pets[#egg.pets]
	for _, pet in egg.pets do
		roll -= pet.weight * ((lucky and pet.rarity >= 3) and 2 or 1)
		if roll <= 0 then
			result = pet
			break
		end
	end

	table.insert(data.Pets, result.name)
	local rarity = Config.Rarities[result.rarity]
	notify(player, "You hatched a " .. rarity.name .. " " .. result.name .. "! (+" .. math.floor(result.bonus * 100 + 0.5) .. "%)", "pet:" .. result.rarity)
	if result.rarity == #Config.Rarities then
		for _, other in Players:GetPlayers() do
			if other ~= player then
				notify(other, player.DisplayName .. " hatched a LEGENDARY " .. result.name .. "!", "pet:" .. result.rarity)
			end
		end
	end
	pushState(player)
end

local actions = {}

function actions.BuyPickaxe(player: Player, data)
	local nextPick = Config.Pickaxes[data.PickaxeLevel + 1]
	if not nextPick then
		return false, "You have the best pickaxe!"
	end
	if data.Coins < nextPick.cost then
		return false, "Not enough coins."
	end
	data.Coins -= nextPick.cost
	data.PickaxeLevel += 1
	updateTool(player, data)
	return true, "Unlocked " .. nextPick.name .. "!"
end

function actions.BuyBackpack(_player: Player, data)
	local nextPack = Config.Backpacks[data.BackpackLevel + 1]
	if not nextPack then
		return false, "You have the biggest backpack!"
	end
	if data.Coins < nextPack.cost then
		return false, "Not enough coins."
	end
	data.Coins -= nextPack.cost
	data.BackpackLevel += 1
	return true, "Unlocked " .. nextPack.name .. "!"
end

function actions.Rebirth(player: Player, data)
	local cost = Config.RebirthCost(data.Rebirths)
	if data.Coins < cost then
		return false, "You need " .. Format.Number(cost) .. " coins to rebirth."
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

for eggId, prompt in world.eggPrompts do
	prompt.Triggered:Connect(function(player)
		hatch(player, eggId)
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
	coins.Name = "Coins"
	coins.Parent = leaderstats
	local rebirths = Instance.new("IntValue")
	rebirths.Name = "Rebirths"
	rebirths.Parent = leaderstats
	leaderstats.Parent = player

	updateTool(player, data)
	pushState(player)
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
end)

-- The client asks for a fresh state when its UI first loads.
StateEvent.OnServerEvent:Connect(function(player)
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
			notify(player, "+" .. Format.Number(amount) .. " coins. Thank you!", "good")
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
