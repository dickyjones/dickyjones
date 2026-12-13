-- Derived numbers, shared so the client UI and the server agree.
local Config = require(script.Parent.Config)

local Stats = {}

-- A collected meme is saved as { n = name, r = rarity index, c = crate id }.
-- featuredName is the current Meme of the Hour, which counts extra.
function Stats.MemeBonus(meme, featuredName: string?): number
	local rarity = Config.Rarities[meme.r]
	local crate = Config.CratesById[meme.c] or Config.Crates[1]
	if not rarity then
		return 0
	end
	local bonus = rarity.bonus * crate.power
	if featuredName and meme.n == featuredName then
		bonus *= Config.FeaturedBoost
	end
	return bonus
end

-- The collection, best first.
function Stats.SortedCollection(collection, featuredName: string?)
	local sorted = table.clone(collection)
	table.sort(sorted, function(a, b)
		return Stats.MemeBonus(a, featuredName) > Stats.MemeBonus(b, featuredName)
	end)
	return sorted
end

-- The best memes are equipped automatically.
function Stats.CollectionBonus(collection, featuredName: string?): number
	local sorted = Stats.SortedCollection(collection, featuredName)
	local total = 0
	for i = 1, math.min(Config.MaxEquippedMemes, #sorted) do
		total += Stats.MemeBonus(sorted[i], featuredName)
	end
	return total
end

function Stats.Multiplier(data, featuredName: string?): number
	return (1 + Stats.CollectionBonus(data.Collection, featuredName)) * Config.RebirthMultiplier(data.Rebirths)
end

function Stats.OrePerSwing(data, featuredName: string?): number
	local pickaxe = Config.Pickaxes[data.PickaxeLevel] or Config.Pickaxes[1]
	return math.max(1, math.floor(pickaxe.power * Stats.Multiplier(data, featuredName)))
end

function Stats.Capacity(data, hasMegaBackpack: boolean?): number
	local backpack = Config.Backpacks[data.BackpackLevel] or Config.Backpacks[1]
	local capacity = backpack.capacity
	if hasMegaBackpack then
		capacity *= 3
	end
	return capacity
end

return Stats
