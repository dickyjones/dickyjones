-- A dragon is one number. Everything about it (shape, colours, name, stats)
-- is worked out from that seed, so the save file holds almost nothing and
-- every player sees the same dragon.
local Rng = require(script.Parent.Rng)

local Dragon = {}

Dragon.Rarities = {
	{ name = "Common", color = Color3.fromRGB(205, 215, 225) },
	{ name = "Uncommon", color = Color3.fromRGB(110, 220, 120) },
	{ name = "Rare", color = Color3.fromRGB(80, 165, 255) },
	{ name = "Epic", color = Color3.fromRGB(190, 110, 255) },
	{ name = "Legendary", color = Color3.fromRGB(255, 185, 50) },
	{ name = "Mythic", color = Color3.fromRGB(255, 90, 140) },
}

-- Body plans. DragonArt decides what each one looks like.
Dragon.Bodies = { "Drake", "Wyvern", "Serpent", "Chonk", "Hydra", "Strider" }

-- hue ranges are in degrees and may run past 360.
Dragon.Elements = {
	{ id = "Ember", hue = { 350, 385 }, sat = { 0.7, 0.95 }, val = { 0.6, 0.95 }, accent = { 35, 55 } },
	{ id = "Frost", hue = { 185, 215 }, sat = { 0.15, 0.5 }, val = { 0.85, 1 }, accent = { 190, 230 } },
	{ id = "Moss", hue = { 80, 140 }, sat = { 0.45, 0.8 }, val = { 0.4, 0.8 }, accent = { 40, 70 } },
	{ id = "Stone", hue = { 20, 45 }, sat = { 0.1, 0.4 }, val = { 0.35, 0.7 }, accent = { 15, 40 } },
	{ id = "Storm", hue = { 225, 260 }, sat = { 0.4, 0.75 }, val = { 0.4, 0.85 }, accent = { 50, 62 } },
	{ id = "Tide", hue = { 165, 205 }, sat = { 0.6, 0.95 }, val = { 0.5, 0.9 }, accent = { 5, 30 } },
	{ id = "Shadow", hue = { 255, 310 }, sat = { 0.3, 0.7 }, val = { 0.14, 0.35 }, accent = { 280, 340 } },
	{ id = "Crystal", hue = { 285, 340 }, sat = { 0.35, 0.7 }, val = { 0.8, 1 }, accent = { 170, 200 } },
	{ id = "Sun", hue = { 38, 52 }, sat = { 0.6, 0.9 }, val = { 0.9, 1 }, accent = { 345, 372 } },
}

Dragon.Wings = { "Bat", "Feather", "Petal", "Shard", "Ragged" }
Dragon.Horns = { "Straight", "Swept", "Ram", "Antler", "Unicorn", "Nubs" }
Dragon.Tails = { "Spade", "Club", "Fan", "Fork", "Tuft", "Spikes" }
Dragon.Crests = { "Spikes", "Plates", "Sail", "Mane", "Gems", "Toadstools", "Bare" }
Dragon.Patterns = { "Plain", "Spots", "Bands", "Dapple" }
Dragon.Eyes = { "Round", "Sleepy", "Fierce", "Huge" }

local NAME_START = {
	"Biscuit", "Bram", "Cinder", "Clatter", "Dozer", "Fidget", "Gorse", "Grum", "Hobnail", "Juniper",
	"Kettle", "Lantern", "Marl", "Mizzle", "Nettle", "Oat", "Pickle", "Plum", "Quill", "Rumble",
	"Rook", "Saffron", "Skiff", "Sorrel", "Tansy", "Teasel", "Thimble", "Tumble", "Umber", "Vesper",
	"Whist", "Yarrow", "Zuzu", "Barley", "Copper", "Dapple", "Flint", "Gravy", "Honk", "Inkle",
}
local NAME_END = {
	"back", "bell", "berry", "bough", "claw", "crumb", "dash", "drake", "fang", "foot",
	"gale", "horn", "jaw", "kin", "leaf", "loft", "moth", "nose", "paw", "puff",
	"scale", "shank", "snap", "snout", "spark", "stone", "sworth", "tail", "thorn", "tooth",
	"whisk", "wick", "wing", "wort",
}
local TITLES = {
	"the Late", "the Loud", "the Sideways", "of the Long Nap", "the Uninvited", "who Bit the Moon",
	"the Mostly Asleep", "the Second", "of No Fixed Cave", "the Polite", "who Ate the Map",
	"the Overdue", "the Unreturned", "of the Wrong Mountain", "the Very Tall", "who Remembers",
}

-- Each rarity roughly triples income, and flies faster and stronger.
local INCOME = { 2, 6, 18, 60, 200, 700 }
local SPEED = { 62, 74, 88, 104, 122, 145 }
local POWER = { 10, 22, 38, 56, 76, 100 }

-- Seeds carry their rarity: seed % 6 is rarity - 1. `base` is any whole
-- number from 0 to Dragon.MaxBase.
Dragon.MaxBase = 350000000

function Dragon.NewSeed(rarity: number, base: number): number
	return base * #Dragon.Rarities + (rarity - 1)
end

function Dragon.RarityOf(seed: number): number
	return seed % #Dragon.Rarities + 1
end

export type Traits = {
	seed: number,
	rarity: number,
	name: string,
	body: string,
	element: string,
	elementIndex: number,
	bodyIndex: number,
	wings: string,
	horns: string,
	tail: string,
	crest: string,
	pattern: string,
	eyes: string,
	main: Color3,
	belly: Color3,
	accent: Color3,
	wingColor: Color3,
	eyeColor: Color3,
	size: number,
	neck: number,
	snout: number,
	leg: number,
	girth: number,
	tailLength: number,
	wingSpan: number,
	hornSize: number,
	hornPairs: number,
	crestSize: number,
	headSize: number,
	extraWings: boolean,
	whiskers: boolean,
	glow: boolean,
	halo: boolean,
	detail: number,
	speed: number,
	power: number,
	income: number,
}

local function hsv(rng: Rng.Rng, hue: { number }, sat: { number }, val: { number }): Color3
	return Color3.fromHSV(rng:Range(hue[1], hue[2]) % 360 / 360, rng:Range(sat[1], sat[2]), rng:Range(val[1], val[2]))
end

local cache: { [number]: Traits } = {}
local cached = 0

function Dragon.FromSeed(seed: number): Traits
	if cache[seed] then
		return cache[seed]
	end
	local rng = Rng.new(seed)
	local rarity = Dragon.RarityOf(seed)
	local elementIndex = rng:Int(1, #Dragon.Elements)
	local bodyIndex = rng:Int(1, #Dragon.Bodies)
	local element = Dragon.Elements[elementIndex]

	local name = rng:Pick(NAME_START) .. rng:Pick(NAME_END)
	local title = rng:Pick(TITLES)
	if rarity >= 4 then
		name ..= " " .. title
	end

	local main = hsv(rng, element.hue, element.sat, element.val)
	-- One dragon in eight ignores its element's usual colours.
	if rng:Chance(0.125) then
		main = Color3.fromHSV(rng:Next(), rng:Range(0.4, 0.9), rng:Range(0.5, 1))
	end
	local accent = hsv(rng, element.accent, { 0.6, 0.95 }, { 0.8, 1 })
	local cream = Color3.fromHSV(rng:Range(0.07, 0.15), rng:Range(0.1, 0.4), 1)
	local statRoll = rng:Range(0.85, 1.2)

	local traits: Traits = {
		seed = seed,
		rarity = rarity,
		name = name,
		body = Dragon.Bodies[bodyIndex],
		bodyIndex = bodyIndex,
		element = element.id,
		elementIndex = elementIndex,
		wings = rng:Pick(Dragon.Wings),
		horns = rng:Pick(Dragon.Horns),
		tail = rng:Pick(Dragon.Tails),
		crest = rng:Pick(Dragon.Crests),
		pattern = rng:Pick(Dragon.Patterns),
		eyes = rng:Pick(Dragon.Eyes),
		main = main,
		belly = main:Lerp(cream, rng:Range(0.55, 0.85)),
		accent = accent,
		wingColor = main:Lerp(accent, rng:Range(0.2, 1)),
		eyeColor = Color3.fromHSV(rng:Next(), rng:Range(0.6, 1), 1),
		size = rng:Range(0.85, 1.1) + rarity * 0.05,
		neck = rng:Range(0.6, 1.5),
		snout = rng:Range(0.6, 1.5),
		leg = rng:Range(0.7, 1.35),
		girth = rng:Range(0.8, 1.25),
		tailLength = rng:Range(0.75, 1.4),
		wingSpan = rng:Range(0.85, 1.35),
		hornSize = rng:Range(0.6, 1.2) + rarity * 0.08,
		hornPairs = rng:Weighted({ 6, 2 + rarity, rarity }),
		crestSize = rng:Range(0.7, 1.3) + rarity * 0.05,
		headSize = rng:Range(0.85, 1.25),
		extraWings = rng:Chance((rarity - 1) * 0.1),
		whiskers = rng:Chance(0.35),
		glow = rng:Chance((rarity - 2) * 0.25),
		halo = rarity == 6,
		detail = rng:Int(1, 1000000), -- seeds the small stuff, like where spots go
		speed = math.floor(SPEED[rarity] * rng:Range(0.9, 1.12) + 0.5),
		power = math.floor(POWER[rarity] * rng:Range(0.85, 1.15) + 0.5),
		income = math.max(1, math.floor(INCOME[rarity] * statRoll + 0.5)),
	}

	cached += 1
	if cached > 2000 then
		table.clear(cache)
		cached = 1
	end
	cache[seed] = traits
	return traits
end

-- Rolls a new seed. `odds` are weights per rarity. If `elements` is given,
-- it tries a few times to land on one of them, so snowy places favour frosty
-- dragons without ruling anything out.
function Dragon.Roll(random: (number, number) -> number, odds: { number }, elements: { string }?): number
	local total = 0
	for _, weight in odds do
		total += weight
	end
	local roll = random(1, 1000000) / 1000000 * total
	local rarity = 1
	for index, weight in odds do
		if weight > 0 then
			rarity = index
			roll -= weight
			if roll <= 0 then
				break
			end
		end
	end
	local seed = Dragon.NewSeed(rarity, random(0, Dragon.MaxBase))
	if elements then
		for _ = 1, 4 do
			if table.find(elements, Dragon.FromSeed(seed).element) then
				break
			end
			seed = Dragon.NewSeed(rarity, random(0, Dragon.MaxBase))
		end
	end
	return seed
end

return Dragon
