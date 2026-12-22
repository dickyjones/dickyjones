-- A small seeded random number generator (Park-Miller). Dragons use this
-- instead of Random.new so a seed means the same dragon forever, on every
-- device, and so it can be tested outside Roblox.
local Rng = {}
Rng.__index = Rng

local MODULUS = 2147483647

export type Rng = typeof(setmetatable({} :: { state: number }, Rng))

function Rng.new(seed: number): Rng
	local state = math.floor(math.abs(seed)) % MODULUS
	if state == 0 then
		state = 1
	end
	local self = setmetatable({ state = state }, Rng)
	-- Neighbouring seeds start out alike, so stir a little first.
	for _ = 1, 6 do
		self:Next()
	end
	return self
end

-- 0 <= n < 1
function Rng.Next(self: Rng): number
	self.state = (self.state * 48271) % MODULUS
	return self.state / MODULUS
end

function Rng.Range(self: Rng, low: number, high: number): number
	return low + (high - low) * self:Next()
end

function Rng.Int(self: Rng, low: number, high: number): number
	return low + math.floor(self:Next() * (high - low + 1))
end

function Rng.Chance(self: Rng, chance: number): boolean
	return self:Next() < chance
end

function Rng.Pick<T>(self: Rng, list: { T }): T
	return list[self:Int(1, #list)]
end

-- Returns an index into `weights`, chosen in proportion to its weight.
function Rng.Weighted(self: Rng, weights: { number }): number
	local total = 0
	for _, weight in weights do
		total += weight
	end
	local roll = self:Next() * total
	for index, weight in weights do
		roll -= weight
		if roll < 0 then
			return index
		end
	end
	return #weights
end

return Rng
