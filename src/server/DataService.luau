-- Loads and saves player data with DataStoreService.
-- Uses retries, autosave and a BindToClose flush. For a big launch, consider
-- swapping this for ProfileStore, which adds session locking (blocks
-- item-duplication exploits across servers).
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local STORE_NAME = "PlayerData_v1"
local AUTOSAVE_INTERVAL = 90

local TEMPLATE = {
	Coins = 0,
	Ore = 0,
	TotalOre = 0,
	Rebirths = 0,
	PickaxeLevel = 1,
	BackpackLevel = 1,
	Collection = {},
	PurchaseHistory = {},
}

local DataService = {}

local cache: { [Player]: any } = {}

local storeOk, store = pcall(function()
	return DataStoreService:GetDataStore(STORE_NAME)
end)
if not storeOk then
	warn("[DataService] DataStores unavailable; progress will NOT save.", store)
	if RunService:IsStudio() then
		warn("[DataService] Enable it under Game Settings > Security > Enable Studio Access to API Services.")
	end
	store = nil
end

local function deepCopy(value)
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for k, v in value do
		copy[k] = deepCopy(v)
	end
	return copy
end

-- Adds any fields that were added to TEMPLATE since the player last saved.
local function reconcile(data, template)
	for key, value in template do
		if data[key] == nil then
			data[key] = deepCopy(value)
		end
	end
	return data
end

local function withRetries(callback, attempts: number)
	local lastError
	for attempt = 1, attempts do
		local ok, result = pcall(callback)
		if ok then
			return true, result
		end
		lastError = result
		task.wait(attempt)
	end
	return false, lastError
end

local function keyFor(player: Player): string
	return "u_" .. player.UserId
end

function DataService.Load(player: Player)
	if not store then
		cache[player] = deepCopy(TEMPLATE)
		return cache[player]
	end

	local ok, result = withRetries(function()
		return store:GetAsync(keyFor(player))
	end, 3)

	if not ok then
		-- Never hand out blank data on failure: it would overwrite real progress.
		warn("[DataService] Load failed for", player.Name, result)
		player:Kick("We couldn't load your data. Please rejoin in a moment!")
		return nil
	end

	if not player.Parent then
		return nil -- left while loading
	end

	local data = reconcile(type(result) == "table" and result or {}, TEMPLATE)
	cache[player] = data
	return data
end

function DataService.Get(player: Player)
	return cache[player]
end

function DataService.Save(player: Player): boolean
	local data = cache[player]
	if not data then
		return false
	end
	if not store then
		return true
	end
	local ok, err = withRetries(function()
		store:UpdateAsync(keyFor(player), function()
			return data
		end)
	end, 3)
	if not ok then
		warn("[DataService] Save failed for", player.Name, err)
	end
	return ok
end

function DataService.Release(player: Player)
	DataService.Save(player)
	cache[player] = nil
end

Players.PlayerRemoving:Connect(DataService.Release)

task.spawn(function()
	while true do
		task.wait(AUTOSAVE_INTERVAL)
		for player in cache do
			task.spawn(DataService.Save, player)
		end
	end
end)

game:BindToClose(function()
	local pending = 0
	for player in cache do
		pending += 1
		task.spawn(function()
			DataService.Save(player)
			pending -= 1
		end)
	end
	local started = os.clock()
	while pending > 0 and os.clock() - started < 25 do
		task.wait()
	end
end)

return DataService
