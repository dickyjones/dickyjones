-- Derived numbers, shared so the client UI and the server agree.
local Config = require(script.Parent.Config)

local Stats = {}

-- A collected meme is saved as { n = name, r = rarity index, c = crate id }.
function Stats.MemeBonus(meme): number
	local rarity = Config.Rarities[meme.r]
	local crate = Config.CratesById[meme.c] or Config.Crates[1]
	if not rarity then
		return 0
	end
	return rarity.bonus * crate.power
end

-- The collection, best first.
function Stats.SortedCollection(collection)
	local sorted = table.clone(collection)
	table.sort(sorted, function(a, b)
		return Stats.MemeBonus(a) > Stats.MemeBonus(b)
	end)
	return sorted
end

-- The best memes are equipped automatically.
function Stats.CollectionBonus(collection): number
	local sorted = Stats.SortedCollection(collection)
	local total = 0
	for i = 1, math.min(Config.MaxEquippedMemes, #sorted) do
		total += Stats.MemeBonus(sorted[i])
	end
	return total
end

function Stats.Multiplier(data): number
	return (1 + Stats.CollectionBonus(data.Collection)) * Config.RebirthMultiplier(data.Rebirths)
end

function Stats.OrePerSwing(data): number
	local pickaxe = Config.Pickaxes[data.PickaxeLevel] or Config.Pickaxes[1]
	return math.max(1, math.floor(pickaxe.power * Stats.Multiplier(data)))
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
