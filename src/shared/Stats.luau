-- Derived numbers, shared so the client UI and the server agree.
local Config = require(script.Parent.Config)

local Stats = {}

-- Pet bonuses, highest first.
function Stats.SortedPetBonuses(pets: { string }): { number }
	local bonuses = {}
	for _, petName in pets do
		local def = Config.PetsByName[petName]
		if def then
			table.insert(bonuses, def.bonus)
		end
	end
	table.sort(bonuses, function(a, b)
		return a > b
	end)
	return bonuses
end

-- The best pets are equipped automatically.
function Stats.PetBonus(pets: { string }): number
	local bonuses = Stats.SortedPetBonuses(pets)
	local total = 0
	for i = 1, math.min(Config.MaxEquippedPets, #bonuses) do
		total += bonuses[i]
	end
	return total
end

function Stats.Multiplier(data): number
	return (1 + Stats.PetBonus(data.Pets)) * Config.RebirthMultiplier(data.Rebirths)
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
