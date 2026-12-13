-- Pulls the current top memes from the internet and hands out names by rarity.
--
-- Roblox rules: any text from outside Roblox must go through the text filter
-- before players see it, so every live name is checked with TextService and
-- dropped if the filter changes it. Roblox also can't display images from the
-- web, so only names come from here (pictures: see Config.MemeImages).
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local TextService = game:GetService("TextService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local MemeFeed = {}

-- Used when HTTP requests are off or the site is down. Most popular first.
local FALLBACK = {
	"Doge",
	"Distracted Boyfriend",
	"This Is Fine",
	"Galaxy Brain",
	"Stonks",
	"Two Buttons",
	"Change My Mind",
	"Woman Yelling At Cat",
	"Is This A Pigeon",
	"Hide The Pain",
	"Success Kid",
	"Roll Safe",
	"Mocking Text",
	"Expanding Brain",
	"Monkey Puppet",
	"Bad Luck Brian",
	"Trade Offer",
	"Left Exit 12 Off Ramp",
	"Always Has Been",
	"Disaster Girl",
}

local trusted: { [string]: boolean } = {}
for _, name in FALLBACK do
	trusted[name] = true
end

local filterCache: { [string]: boolean } = {}
local rng = Random.new()

local function rarityForRank(rank: number, total: number): number
	local percent = rank / total * 100
	for index = #Config.Rarities, 1, -1 do
		if percent <= Config.Rarities[index].topRank then
			return index
		end
	end
	return 1
end

local function bucketize(names: { string })
	local buckets = {}
	for index = 1, #Config.Rarities do
		buckets[index] = {}
	end
	for rank, name in names do
		table.insert(buckets[rarityForRank(rank, #names)], name)
	end
	return buckets
end

local fallbackBuckets = bucketize(FALLBACK)
local liveBuckets = nil
local isLive = false

function MemeFeed.IsLive(): boolean
	return isLive
end

function MemeFeed.Refresh()
	local ok, body = pcall(HttpService.GetAsync, HttpService, Config.MemeFeedUrl)
	if not ok then
		warn("[MemeFeed] Couldn't reach the meme feed (is Allow HTTP Requests on?):", body)
		return
	end
	local decoded
	ok, decoded = pcall(HttpService.JSONDecode, HttpService, body)
	if not ok or type(decoded) ~= "table" or not decoded.success or type(decoded.data) ~= "table" then
		warn("[MemeFeed] Unexpected response from the meme feed.")
		return
	end
	local names = {}
	for _, meme in decoded.data.memes or {} do
		if type(meme) == "table" and type(meme.name) == "string" and #meme.name > 0 then
			table.insert(names, string.sub(meme.name, 1, 40))
		end
	end
	if #names >= 20 then
		liveBuckets = bucketize(names)
		isLive = true
	end
end

-- True if this name is safe to show. Yields while the filter runs.
local function passesFilter(name: string, player: Player): boolean
	if trusted[name] then
		return true
	end
	if filterCache[name] ~= nil then
		return filterCache[name]
	end
	local ok, result = pcall(function()
		local filtered = TextService:FilterStringAsync(name, player.UserId, Enum.TextFilterContext.PublicChat)
		return filtered:GetNonChatStringForBroadcastAsync()
	end)
	if not ok then
		return false -- filter unavailable: don't show it, and try again next time
	end
	filterCache[name] = result == name
	return filterCache[name]
end

-- A random meme name of the given rarity, safe to show to everyone.
function MemeFeed.Pick(rarity: number, player: Player): string
	local bucket = liveBuckets and liveBuckets[rarity]
	if bucket and #bucket > 0 then
		for _ = 1, 6 do
			local name = bucket[rng:NextInteger(1, #bucket)]
			if passesFilter(name, player) then
				return name
			end
		end
	end
	local fallback = fallbackBuckets[rarity]
	return fallback[rng:NextInteger(1, #fallback)]
end

----------------------------------------------------------------------
-- Meme of the Hour: each time the feed refreshes, one meme is featured.
-- It shows up more often in crates and digs, and counts triple while featured.
----------------------------------------------------------------------
local featured = nil -- { name: string, rarity: number, endsAt: number }
local pendingRotation = false
local featuredChanged = Instance.new("BindableEvent")
MemeFeed.FeaturedChanged = featuredChanged.Event

function MemeFeed.Featured()
	return featured
end

local function rotateFeatured()
	-- The filter needs a player, so wait for one if the server is empty.
	local anyPlayer = Players:GetPlayers()[1]
	if not anyPlayer then
		pendingRotation = true
		return
	end
	pendingRotation = false
	local rarity = rng:NextInteger(2, 3) -- Spicy or Dank: rare enough to hunt for
	featured = {
		name = MemeFeed.Pick(rarity, anyPlayer),
		rarity = rarity,
		endsAt = workspace:GetServerTimeNow() + Config.MemeFeedRefresh,
	}
	featuredChanged:Fire(featured)
end

Players.PlayerAdded:Connect(function()
	if pendingRotation then
		pendingRotation = false
		task.spawn(rotateFeatured)
	end
end)

task.spawn(function()
	while true do
		MemeFeed.Refresh()
		rotateFeatured()
		task.wait(Config.MemeFeedRefresh)
	end
end)

return MemeFeed
