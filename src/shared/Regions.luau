-- The ten rooms of the house. Everything about a room that is just a number
-- or a name is here; WorldMap gives each its shape.
--
-- odds are weights for Common, Uncommon, Rare, Epic, Legendary, Mythic.
-- Eggs out in the open use `odds`; the guarded ones in dens use `denOdds`.
local Regions = {}

export type Region = {
	id: string,
	name: string,
	line: string, -- shown under the name when you arrive
	tier: number, -- 1 home, 2 next door, 3 across the Spill, 4 in the air
	x: number,
	z: number,
	rx: number, -- half-width each way
	rz: number,
	square: number, -- 2 is round; higher is boxier
	sky: number?, -- height of the floor, for rooms in the air
	elements: { string }, -- the first is the room's own
	odds: { number },
	denOdds: { number },
	eggs: number,
	wild: number,
	hatch: number, -- seconds
	coin: number, -- what one coin on the ground is worth
	food: string,
	pest: string,
	color: Color3, -- on the map, and for the glow of its eggs
	spots: { [string]: { number } }, -- x, z from the middle, and how much flat ground: see WorldMap
}

local RGB = Color3.fromRGB

local HOME, HOME_DEN = { 70, 24, 5.5, 0.5, 0, 0 }, { 40, 38, 18, 4, 0, 0 }
local NEXT, NEXT_DEN = { 38, 38, 18, 5, 1, 0 }, { 12, 36, 34, 15, 3, 0 }
local FAR, FAR_DEN = { 12, 32, 34, 17, 4.5, 0.5 }, { 0, 14, 40, 32, 12, 2 }
local HIGH, HIGH_DEN = { 6, 26, 36, 23, 7.5, 1.5 }, { 0, 6, 34, 38, 18, 4 }

Regions.List = {
	{
		id = "Lawn", name = "The Lawn", line = "Mown every Tuesday. Nobody has seen who does it.", tier = 1,
		x = 0, z = 0, rx = 1150, rz = 1150, square = 2,
		elements = { "Sun", "Moss", "Tide" }, odds = HOME, denOdds = HOME_DEN, eggs = 16, wild = 6, hatch = 20, coin = 2,
		food = "Cake crumb", pest = "Ant", color = RGB(126, 204, 84),
		spots = { landmark = { 640, 420, 120 }, perch = { -560, 160, 24 }, stand = { 520, -560, 34 }, den1 = { -330, -840, 32 }, den2 = { -820, 560, 32 } },
	},
	{
		id = "Hedge", name = "The Hedge", line = "Keep your left hand on the wall.", tier = 2,
		x = -330, z = 1870, rx = 960, rz = 960, square = 4,
		elements = { "Moss", "Shadow" }, odds = NEXT, denOdds = NEXT_DEN, eggs = 12, wild = 4, hatch = 45, coin = 5,
		food = "Rosehip", pest = "Greenfly", color = RGB(58, 132, 66),
		spots = { landmark = { 0, 40, 110 }, sitter = { -420, 480, 100 }, perch = { 60, -790, 24 }, stand = { 500, -260, 34 }, den1 = { -560, -300, 32 }, den2 = { 420, 560, 32 } },
	},
	{
		id = "Sandpit", name = "The Sandpit", line = "Not a beach. Don't tell it.", tier = 2,
		x = -1560, z = -1260, rx = 760, rz = 760, square = 12,
		elements = { "Sun", "Ember" }, odds = NEXT, denOdds = NEXT_DEN, eggs = 12, wild = 4, hatch = 45, coin = 5,
		food = "Melted lolly", pest = "Sandhopper", color = RGB(240, 206, 132),
		spots = { landmark = { -60, -40, 130 }, sitter = { -430, -420, 100 }, perch = { 600, 560, 24 }, stand = { 420, -330, 34 }, den1 = { -480, 330, 32 }, den2 = { 200, -560, 32 } },
	},
	{
		id = "Rockery", name = "The Rockery", line = "Eleven sorts of rock and one glove.", tier = 2,
		x = 1785, z = -650, rx = 950, rz = 950, square = 2,
		elements = { "Stone", "Storm" }, odds = NEXT, denOdds = NEXT_DEN, eggs = 12, wild = 4, hatch = 60, coin = 6,
		food = "Gobstopper", pest = "Woodlouse", color = RGB(158, 154, 160),
		spots = { landmark = { 40, -60, 110 }, sitter = { 500, -380, 100 }, perch = { -700, 240, 24 }, stand = { -260, -560, 34 }, den1 = { 120, 600, 32 }, den2 = { 640, 300, 32 } },
	},
	{
		id = "Bathtub", name = "The Bathtub", line = "Still warm.", tier = 3,
		x = 2760, z = 2310, rx = 1160, rz = 820, square = 4,
		elements = { "Tide", "Frost" }, odds = FAR, denOdds = FAR_DEN, eggs = 12, wild = 4, hatch = 120, coin = 14,
		food = "Soggy biscuit", pest = "Silverfish", color = RGB(120, 214, 224),
		spots = { landmark = { 60, -40, 150 }, sitter = { 640, 330, 110 }, perch = { -760, -380, 40 }, stand = { -420, 420, 50 }, den1 = { 380, -460, 46 }, den2 = { -60, 500, 46 } },
	},
	{
		id = "Cellar", name = "The Cellar", line = "Mind the trap.", tier = 3,
		x = -3480, z = 1270, rx = 900, rz = 900, square = 14,
		elements = { "Shadow", "Stone" }, odds = FAR, denOdds = FAR_DEN, eggs = 12, wild = 4, hatch = 120, coin = 14,
		food = "Pickled egg", pest = "Earwig", color = RGB(104, 78, 130),
		spots = { landmark = { -40, 60, 140 }, sitter = { -520, -460, 100 }, perch = { 640, -180, 24 }, stand = { 300, 480, 34 }, den1 = { -200, 640, 32 }, den2 = { 420, -600, 32 } },
	},
	{
		id = "Attic", name = "The Attic", line = "Tread on the joists.", tier = 4,
		x = -660, z = 3760, rx = 880, rz = 880, square = 8, sky = 400,
		elements = { "Storm", "Shadow" }, odds = HIGH, denOdds = HIGH_DEN, eggs = 12, wild = 4, hatch = 180, coin = 25,
		food = "Popping candy", pest = "Clothes moth", color = RGB(182, 130, 88),
		spots = { landmark = { -80, 40, 110 }, sitter = { 380, 480, 105 }, perch = { 120, -660, 34 }, stand = { -560, -260, 40 }, den1 = { 520, -200, 36 }, den2 = { -480, 540, 36 } },
	},
	{
		id = "Icebox", name = "The Icebox", line = "Please shut the door.", tier = 3,
		x = 3760, z = -1340, rx = 930, rz = 930, square = 8,
		elements = { "Frost", "Crystal" }, odds = FAR, denOdds = FAR_DEN, eggs = 12, wild = 4, hatch = 120, coin = 16,
		food = "Frozen pea", pest = "Cold snap", color = RGB(206, 234, 252),
		spots = { landmark = { 0, -120, 110 }, sitter = { 480, 460, 100 }, perch = { -700, 60, 24 }, stand = { -260, 560, 34 }, den1 = { -420, -560, 32 }, den2 = { 600, -500, 32 } },
	},
	{
		id = "Chandelier", name = "The Chandelier", line = "Dusted from below.", tier = 4,
		x = -3080, z = -2640, rx = 850, rz = 850, square = 2, sky = 620,
		elements = { "Crystal", "Sun" }, odds = HIGH, denOdds = HIGH_DEN, eggs = 12, wild = 4, hatch = 180, coin = 25,
		food = "Barley sugar", pest = "Lamp fly", color = RGB(240, 198, 104),
		spots = { landmark = { 0, 0, 120 }, sitter = { -480, -480, 105 }, perch = { 480, 480, 44 }, stand = { 0, 372, 46 }, den1 = { -678, 0, 46 }, den2 = { 372, 0, 46 } },
	},
	{
		id = "Stove", name = "The Stove", line = "Two of the rings are on.", tier = 3,
		x = 640, z = -3650, rx = 1010, rz = 860, square = 14,
		elements = { "Ember", "Stone" }, odds = FAR, denOdds = FAR_DEN, eggs = 12, wild = 4, hatch = 150, coin = 18,
		food = "Burnt toast", pest = "Toast weevil", color = RGB(255, 122, 62),
		spots = { landmark = { -440, -380, 120 }, sitter = { 440, -380, 110 }, perch = { 0, 700, 24 }, stand = { 0, 40, 34 }, den1 = { -820, 60, 32 }, den2 = { 800, -20, 32 } },
	},
} :: { Region }

-- The water between the rooms.
Regions.Spill = { name = "The Spill", line = "Somebody knocked a glass over.", color = RGB(74, 160, 200) }

Regions.Town = { name = "Deposit", line = "Dragons let by the hour. No cheques." }

function Regions.ByElement(element: string): number
	for index, region in Regions.List do
		if index > 1 and region.elements[1] == element then
			return index
		end
	end
	return 1
end

return Regions
