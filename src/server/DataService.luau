-- Player data on ProfileStore (src/server/Packages, Apache-2.0).
-- ProfileStore session-locks each player's data so two servers can't load it
-- at once (which blocks duplication exploits), auto-saves periodically, and
-- saves everything on shutdown. In Studio without API access it falls back
-- to temporary in-memory data.
local Players = game:GetService("Players")

local ProfileStore = require(script.Parent.Packages.ProfileStore)

local STORE_NAME = "BalloonHeist_v2"

local TEMPLATE = {
	Coins = 0,
	Balloons = 10, -- tied to your island (Config.StarterBalloons)
	BestBalloons = 10,
	Producers = {}, -- producer id -> how many you own
	ClickLevel = 1,
	HandsLevel = 1,
	PenLevel = 1,
	Defense = { Lock = 1, Vault = 1, Bubble = 1 },
	Monsters = {}, -- { id = number, s = species id }
	NextMonsterId = 1,
	Heists = 0,
	Bonks = 0,
	Tamed = 0,
	LastSeen = 0, -- os.time(), for offline pump earnings
	Skins = { Party = true },
	EquippedSkin = "Party",
	CratesSincePity = 0,
	ShopDay = 0,
	ShopOffers = {},
	FreeRerollDay = 0,
	PurchaseHistory = {},
}

local DataService = {}

local PlayerStore = ProfileStore.New(STORE_NAME, TEMPLATE)
local profiles: { [Player]: any } = {}

-- Starts the player's session. Returns their data, or nil if they left or
-- were kicked because it couldn't load.
function DataService.Load(player: Player)
	local profile = PlayerStore:StartSessionAsync("u_" .. player.UserId, {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})
	if profile == nil then
		if player.Parent == Players then
			player:Kick("We couldn't load your data. Please rejoin in a moment!")
		end
		return nil
	end

	profile:AddUserId(player.UserId) -- GDPR compliance
	profile:Reconcile() -- fill in fields added to TEMPLATE since they last played

	profile.OnSessionEnd:Connect(function()
		profiles[player] = nil
		if player.Parent == Players then
			-- Another server took the session (e.g. they joined elsewhere).
			player:Kick("Your data was loaded on another server. Please rejoin!")
		end
	end)

	if player.Parent ~= Players then
		profile:EndSession()
		return nil
	end
	profiles[player] = profile
	return profile.Data
end

function DataService.Get(player: Player)
	local profile = profiles[player]
	return profile and profile.Data
end

-- Saves now and yields until `isSaved(lastSavedData)` is true, or the session
-- ends. Used by ProcessReceipt so purchases are only confirmed once stored.
function DataService.ConfirmSavedAsync(player: Player, isSaved: (any) -> boolean): boolean
	local profile = profiles[player]
	if not profile then
		return false
	end
	if profile.LastSavedData and isSaved(profile.LastSavedData) then
		return true
	end
	while profile:IsActive() do
		local before = profile.LastSavedData
		profile:Save()
		if profile.LastSavedData == before then
			profile.OnAfterSave:Wait()
		end
		if profile.LastSavedData and isSaved(profile.LastSavedData) then
			return true
		end
		if profile:IsActive() then
			task.wait(10)
		end
	end
	return false
end

Players.PlayerRemoving:Connect(function(player)
	local profile = profiles[player]
	if profile then
		profile:EndSession() -- final save + releases the session lock
	end
end)

return DataService
