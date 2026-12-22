-- Player data on ProfileStore (src/server/Packages, Apache-2.0).
-- ProfileStore session-locks each player's data so two servers can't load it
-- at once (which blocks duplication exploits), auto-saves periodically, and
-- saves everything on shutdown. In Studio without API access it falls back
-- to temporary in-memory data.
local Players = game:GetService("Players")

local ProfileStore = require(script.Parent.Packages.ProfileStore)

local STORE_NAME = "RentADragon_v1"

local TEMPLATE = {
	Coins = 0,
	Dragons = {}, -- { u = id within this save, s = seed }
	NextUid = 1,
	Eggs = {}, -- eggs on your nests: { s = seed, l = look, t = biome, r = os.time() when ready }
	Levels = { Nests = 1, Space = 1, Locks = 1 },
	Book = {}, -- discoveries: "Drake_Ember" or "r3" -> true
	Hatched = 0,
	Stolen = 0,
	RentEarned = 0,
	Started = false, -- has had the starter egg and coins
	LastSeen = 0, -- os.time(), for offline earnings
}

local DataService = {}

local PlayerStore = ProfileStore.New(STORE_NAME, TEMPLATE)
local profiles: { [Player]: any } = {}

-- Starts the player's session. Returns their data, or nil if they left or
-- were kicked because it couldn't load.
function DataService.Load(player: Player): any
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

function DataService.Get(player: Player): any
	local profile = profiles[player]
	return profile and profile.Data
end

-- Saves soon rather than at the next autosave. Used when a dragon changes
-- hands, so both players' saves agree.
function DataService.Save(player: Player)
	local profile = profiles[player]
	if profile and profile:IsActive() then
		profile:Save()
	end
end

-- Final save, and lets another server load this player.
function DataService.Close(player: Player)
	local profile = profiles[player]
	if profile then
		profile:EndSession()
	end
end

return DataService
