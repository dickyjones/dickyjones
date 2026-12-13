-- Mystery Crates (random cosmetic skins) and the Daily Shop (rerollable).
--
-- Paid random items on Roblox must show their odds before purchase (the UI
-- does) and must be hidden for players where they're restricted by law;
-- PolicyService tells us who those players are.
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local Crates = {}

local rng = Random.new()
local restricted: { [Player]: boolean } = {}

-- Skins that can drop (the free starter skin can't).
local poolByRarity: { [number]: { string } } = {}
for _, skin in Config.Skins do
	if skin.id ~= "Party" then
		poolByRarity[skin.rarity] = poolByRarity[skin.rarity] or {}
		table.insert(poolByRarity[skin.rarity], skin.id)
	end
end

function Crates.LoadPolicy(player: Player)
	local ok, info = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, player)
	-- If we can't tell, play it safe and hide crates.
	restricted[player] = not ok or info == nil or info.ArePaidRandomItemsRestricted == true
end

function Crates.IsRestricted(player: Player): boolean
	return restricted[player] ~= false
end

function Crates.Forget(player: Player)
	restricted[player] = nil
end

local function rollRarity(minRarity: number): number
	local total = 0
	for index, rarity in Config.Rarities do
		if index >= minRarity then
			total += rarity.odds
		end
	end
	local roll = rng:NextNumber() * total
	for index, rarity in Config.Rarities do
		if index >= minRarity then
			roll -= rarity.odds
			if roll <= 0 then
				return index
			end
		end
	end
	return #Config.Rarities
end

-- Opens one crate. Returns the skin id, its rarity, whether it's new, and
-- the coin refund if it was a duplicate.
function Crates.Open(data): (string, number, boolean, number)
	data.CratesSincePity += 1
	local minRarity = if data.CratesSincePity >= Config.CratePity then 3 else 1
	local rarity = rollRarity(minRarity)
	if rarity >= 3 then
		data.CratesSincePity = 0
	end
	local pool = poolByRarity[rarity]
	local skinId = pool[rng:NextInteger(1, #pool)]
	if data.Skins[skinId] then
		local refund = Config.Rarities[rarity].refund
		data.Coins += refund
		return skinId, rarity, false, refund
	end
	data.Skins[skinId] = true
	return skinId, rarity, true, 0
end

function Crates.Today(): number
	return os.time() // 86400
end

-- New Daily Shop offers, preferring skins the player doesn't own yet.
function Crates.RerollShop(data)
	local unowned, owned = {}, {}
	for _, skin in Config.Skins do
		if skin.id ~= "Party" then
			table.insert(if data.Skins[skin.id] then owned else unowned, skin.id)
		end
	end
	local offers = {}
	for _ = 1, Config.ShopOffers do
		local source = if #unowned > 0 then unowned else owned
		if #source == 0 then
			break
		end
		local pick = table.remove(source, rng:NextInteger(1, #source))
		table.insert(offers, pick)
	end
	data.ShopOffers = offers
end

function Crates.EnsureShop(data)
	local today = Crates.Today()
	if data.ShopDay ~= today then
		data.ShopDay = today
		Crates.RerollShop(data)
	end
end

function Crates.ShopPrice(skinId: string): number
	local skin = Config.SkinsById[skinId]
	return Config.Rarities[skin.rarity].shopPrice
end

return Crates
