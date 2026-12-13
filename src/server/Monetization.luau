-- Game passes (one-time) and developer products (repeatable).
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local DataService = require(script.Parent.DataService)

local Monetization = {}

local owned: { [Player]: { [string]: boolean } } = {}
local passKeyById: { [number]: string } = {}
local productById: { [number]: any } = {}

for _, pass in Config.GamePasses do
	if pass.id ~= 0 then
		passKeyById[pass.id] = pass.key
	end
end
for _, product in Config.Products do
	if product.id ~= 0 then
		productById[product.id] = product
	end
end

local callbacks = {
	onPassesChanged = function(_player: Player) end,
	grantProduct = function(_player: Player, _product) end,
}

function Monetization.LoadPasses(player: Player)
	local set = {}
	for _, pass in Config.GamePasses do
		if Config.StudioOwnsAllPasses and RunService:IsStudio() then
			set[pass.key] = true
		elseif pass.id ~= 0 then
			local ok, has = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, pass.id)
			set[pass.key] = ok and has == true
		else
			set[pass.key] = false
		end
	end
	owned[player] = set
end

function Monetization.Has(player: Player, key: string): boolean
	local set = owned[player]
	return set ~= nil and set[key] == true
end

function Monetization.GetAll(player: Player): { [string]: boolean }
	return owned[player] or {}
end

function Monetization.Init(handlers)
	callbacks.onPassesChanged = handlers.onPassesChanged
	callbacks.grantProduct = handlers.grantProduct
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	local key = passKeyById[passId]
	if purchased and key and owned[player] then
		owned[player][key] = true
		callbacks.onPassesChanged(player)
	end
end)

-- Roblox retries this until we return PurchaseGranted, so it must never grant
-- twice. Each PurchaseId is recorded with the reward, and the purchase is only
-- confirmed once ProfileStore has actually saved that record.
MarketplaceService.ProcessReceipt = function(receipt)
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local data = DataService.Get(player)
	while not data and player.Parent == Players do
		task.wait() -- still loading
		data = DataService.Get(player)
	end
	if not data then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local product = productById[receipt.ProductId]
	if not product then
		warn("[Monetization] Unknown product id", receipt.ProductId)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	if not table.find(data.PurchaseHistory, receipt.PurchaseId) then
		local ok, err = pcall(callbacks.grantProduct, player, product)
		if not ok then
			warn("[Monetization] Failed to grant", product.key, err)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		while #data.PurchaseHistory >= 100 do
			table.remove(data.PurchaseHistory, 1)
		end
		table.insert(data.PurchaseHistory, receipt.PurchaseId)
	end

	local saved = DataService.ConfirmSavedAsync(player, function(lastSaved)
		return lastSaved.PurchaseHistory ~= nil and table.find(lastSaved.PurchaseHistory, receipt.PurchaseId) ~= nil
	end)
	return if saved then Enum.ProductPurchaseDecision.PurchaseGranted else Enum.ProductPurchaseDecision.NotProcessedYet
end

Players.PlayerRemoving:Connect(function(player)
	owned[player] = nil
end)

return Monetization
