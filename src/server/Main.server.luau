-- Rent a Dragon: find eggs, hatch one-of-a-kind dragons, fly them, rent them
-- out, and steal everyone else's. The server owns every number; the client
-- only asks.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Dragon = require(Shared.Dragon)
local Format = require(Shared.Format)

local DataService = require(script.Parent.DataService)
local World = require(script.Parent.World)
local Lairs = require(script.Parent.Lairs)
local Eggs = require(script.Parent.Eggs)
local Wild = require(script.Parent.Wild)
local Rentals = require(script.Parent.Rentals)

Players.CharacterAutoLoads = false

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local function remote(className: string, name: string): any
	local r = Instance.new(className)
	r.Name = name
	r.Parent = remotes
	return r
end
local StateEvent = remote("RemoteEvent", "State") -- everything the HUD shows
local NotifyEvent = remote("RemoteEvent", "Notify") -- (text, kind)
local RevealEvent = remote("RemoteEvent", "Reveal") -- (seed, howYouGotIt, isNew)
local RequestFunction = remote("RemoteFunction", "Request") -- (action, ...)
remotes.Parent = ReplicatedStorage

-- Per-player state that isn't saved.
type Loot = { owner: Player, uid: number, seed: number, startedAt: number, from: Vector3 }
type Ride = { seed: number, uid: number? } -- uid is nil on a rental
type Session = {
	egg: Eggs.Egg?,
	loot: Loot?,
	ride: Ride?,
	shieldUntil: number,
	lastBonk: number,
	lastMount: number,
	tokens: number,
	tokensAt: number,
	full: number,
}
local sessions: { [Player]: Session } = {}
local book = Rentals.New()
local stableRefreshAt = os.clock() + Config.StableRefreshSeconds

local pillowTemplate: Tool

----------------------------------------------------------------------
-- Little helpers
----------------------------------------------------------------------
local function notify(player: Player, text: string, kind: string?)
	NotifyEvent:FireClient(player, text, kind or "info")
end

local function broadcast(text: string, kind: string?, except: Player?)
	for player in sessions do
		if player ~= except then
			notify(player, text, kind)
		end
	end
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function humanoidOf(player: Player): Humanoid?
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

local function setOnCharacter(player: Player, name: string, value: any)
	if player.Character then
		player.Character:SetAttribute(name, value)
	end
end

local function isDizzy(player: Player): boolean
	local humanoid = humanoidOf(player)
	return not humanoid or humanoid.Health <= 0 or humanoid:GetAttribute("Dizzy") == true
end

local function levelValue(data: any, key: string): number
	return (Config.Upgrades :: any)[key].values[data.Levels[key]]
end

local function findDragon(data: any, uid: any): (any, number?)
	for index, entry in data.Dragons do
		if entry.u == uid then
			return entry, index
		end
	end
	return nil, nil
end

-- The player running off with this dragon right now, if any.
local function thiefOf(owner: Player, uid: number): Player?
	for player, session in sessions do
		if session.loot and session.loot.owner == owner and session.loot.uid == uid then
			return player
		end
	end
	return nil
end

local function isAway(owner: Player, uid: number): boolean
	return Rentals.IsOut(book, owner.UserId, uid) ~= nil or thiefOf(owner, uid) ~= nil
end

local function incomeOf(player: Player, data: any): number
	local total = 0
	for _, entry in data.Dragons do
		if not isAway(player, entry.u) then
			total += Dragon.FromSeed(entry.s).income
		end
	end
	return total
end

----------------------------------------------------------------------
-- Showing the lair and the HUD
----------------------------------------------------------------------
local function pushState(player: Player)
	local session, data = sessions[player], DataService.Get(player)
	if not session or not data then
		return
	end
	local now = os.time()

	local dragons = {}
	for _, entry in data.Dragons do
		local offer = Rentals.Offer(book, player.UserId, entry.u)
		local out = Rentals.IsOut(book, player.UserId, entry.u)
		table.insert(dragons, {
			uid = entry.u,
			seed = entry.s,
			price = offer and offer.price,
			minutes = offer and offer.minutes,
			outUntil = out and out.endsAt,
			stolen = thiefOf(player, entry.u) ~= nil,
		})
	end
	local eggs = {}
	for _, egg in data.Eggs do
		table.insert(eggs, { look = egg.l, biome = egg.t, readyAt = egg.r }) -- never the seed
	end

	local market = {}
	for _, offer in book.offers do
		local owner = Players:GetPlayerByUserId(offer.ownerId)
		local ownerData = owner and DataService.Get(owner)
		local entry = ownerData and findDragon(ownerData, offer.uid)
		if entry and owner ~= player and not isAway(owner :: Player, offer.uid) then
			table.insert(market, {
				ownerId = offer.ownerId, owner = (owner :: Player).DisplayName, uid = offer.uid,
				seed = entry.s, price = offer.price, minutes = offer.minutes,
			})
		end
	end

	local rental = Rentals.Of(book, player.UserId)
	StateEvent:FireClient(player, {
		now = now,
		coins = data.Coins,
		income = incomeOf(player, data),
		dragons = dragons,
		eggs = eggs,
		levels = table.clone(data.Levels),
		book = data.Book,
		market = market,
		stable = Wild.Stable,
		stableRefreshIn = math.max(0, math.floor(stableRefreshAt - os.clock())),
		rental = rental and { seed = rental.seed, endsAt = rental.endsAt },
		riding = session.ride and { uid = session.ride.uid, seed = session.ride.seed },
		carryingEgg = session.egg ~= nil,
		stealing = session.loot and session.loot.seed,
		shieldFor = math.max(0, math.ceil(session.shieldUntil - os.clock())),
		hatched = data.Hatched,
		stolen = data.Stolen,
	})

	local stats = player:FindFirstChild("leaderstats")
	if stats then
		(stats:FindFirstChild("Dragons") :: IntValue).Value = #data.Dragons;
		(stats:FindFirstChild("Coins") :: StringValue).Value = Format.Number(data.Coins)
	end
end

local function refresh(player: Player)
	local session, data = sessions[player], DataService.Get(player)
	if not session or not data then
		return
	end
	local dragons, eggs = {}, {}
	local hold = levelValue(data, "Locks")
	for _, entry in data.Dragons do
		local riding = session.ride and session.ride.uid == entry.u
		if not riding and not isAway(player, entry.u) then
			local offer = Rentals.Offer(book, player.UserId, entry.u)
			table.insert(dragons, { uid = entry.u, seed = entry.s, price = offer and offer.price, minutes = offer and offer.minutes, hold = hold })
		end
	end
	for _, egg in data.Eggs do
		table.insert(eggs, { look = egg.l, readyAt = egg.r })
	end
	Lairs.Show(player, dragons, eggs)
	pushState(player)
end

----------------------------------------------------------------------
-- Gaining dragons
----------------------------------------------------------------------
-- Ticks off the collection book. Returns whether anything was new.
local function discover(player: Player, data: any, seed: number): boolean
	local traits = Dragon.FromSeed(seed)
	local kind, rarityKey = traits.body .. "_" .. traits.element, "r" .. traits.rarity
	local isNew = not data.Book[kind]
	if isNew or not data.Book[rarityKey] then
		data.Book[kind] = true
		data.Book[rarityKey] = true
		local reward = Config.BookReward[traits.rarity]
		data.Coins += reward
		notify(player, `New in your book: {traits.element} {traits.body}! +{Format.Number(reward)} coins`, "gold")
	end
	return isNew
end

local function addDragon(player: Player, data: any, seed: number, how: string)
	table.insert(data.Dragons, { u = data.NextUid, s = seed })
	data.NextUid += 1
	RevealEvent:FireClient(player, seed, how, discover(player, data, seed))
end

local function hasSpace(data: any): boolean
	return #data.Dragons < levelValue(data, "Space")
end

----------------------------------------------------------------------
-- Riding
----------------------------------------------------------------------
local function dismount(player: Player)
	local session = sessions[player]
	if session and session.ride then
		session.ride = nil
		setOnCharacter(player, "RideSeed", nil)
		refresh(player)
	end
end

-- Returns an error message, or nil if it worked.
local function mount(player: Player, seed: number, uid: number?): string?
	local session = sessions[player]
	if session.loot then
		return "No flying while you're stealing. Run!"
	end
	if isDizzy(player) then
		return "You're too dizzy to ride."
	end
	if os.clock() - session.lastMount < 0.5 then
		return "Hang on a moment."
	end
	session.lastMount = os.clock()
	session.ride = { seed = seed, uid = uid }
	setOnCharacter(player, "RideSeed", seed)
	refresh(player)
	return nil
end

local function rideOwn(player: Player, uid: any): string?
	local data = DataService.Get(player)
	local entry = data and findDragon(data, uid)
	if not entry then
		return "You don't have that dragon."
	end
	if Rentals.IsOut(book, player.UserId, uid) then
		return "That dragon is out on a rental."
	end
	if thiefOf(player, uid) then
		return "Somebody is running off with that dragon!"
	end
	return mount(player, entry.s, uid)
end

----------------------------------------------------------------------
-- Stealing
----------------------------------------------------------------------
-- The stolen dragon goes back. It never left its owner's save.
local function endHeist(thief: Player, toThief: string?, toOwner: string?)
	local session = sessions[thief]
	local loot = session and session.loot
	if not loot then
		return
	end
	session.loot = nil
	setOnCharacter(thief, "LootSeed", nil)
	local humanoid = humanoidOf(thief)
	if humanoid and not humanoid:GetAttribute("Dizzy") then
		humanoid.WalkSpeed = Config.WalkSpeed
	end
	if toThief then
		notify(thief, toThief, "bad")
	end
	if toOwner then
		notify(loot.owner, toOwner, "good")
	end
	refresh(thief)
	refresh(loot.owner)
end

local function steal(thief: Player, owner: Player, uid: number)
	local session, data = sessions[thief], DataService.Get(thief)
	local ownerSession, ownerData = sessions[owner], DataService.Get(owner)
	if not session or not data or not ownerSession or not ownerData or thief == owner or isDizzy(thief) then
		return
	end
	local root, lair = rootOf(thief), Lairs.Of(owner)
	local entry = findDragon(ownerData, uid)
	if not root or not lair or not entry or not Lairs.IsIn(lair, root.Position) then
		return
	end
	local shield = math.ceil(ownerSession.shieldUntil - os.clock())
	if session.loot then
		notify(thief, "One dragon at a time!", "bad")
	elseif session.egg then
		notify(thief, "Your arms are full of egg. Take it home first.", "bad")
	elseif shield > 0 then
		notify(thief, `{owner.DisplayName}'s lair is shielded for {shield}s.`, "bad")
	elseif #ownerData.Dragons <= 1 then
		notify(thief, "That's their only dragon. Leave them that one!", "bad")
	elseif isAway(owner, uid) or (ownerSession.ride and ownerSession.ride.uid == uid) then
		notify(thief, "That dragon isn't here.", "bad")
	elseif not hasSpace(data) then
		notify(thief, "Your lair is full. Make space first.", "bad")
	else
		-- Leave them at least one dragon, however many thieves turn up.
		local taken = 0
		for _, other in sessions do
			if other.loot and other.loot.owner == owner then
				taken += 1
			end
		end
		if #ownerData.Dragons - taken <= 1 then
			notify(thief, "That's the last one left. Leave them that one!", "bad")
			return
		end
		dismount(thief)
		Rentals.Unlist(book, owner.UserId, uid)
		session.loot = { owner = owner, uid = uid, seed = entry.s, startedAt = os.clock(), from = root.Position }
		setOnCharacter(thief, "LootSeed", entry.s)
		local humanoid = humanoidOf(thief)
		if humanoid then
			humanoid.WalkSpeed = Config.ThiefSpeed
		end
		local name = Dragon.FromSeed(entry.s).name
		notify(thief, `You grabbed {name}! Run home!`, "gold")
		notify(owner, `{thief.DisplayName} is stealing {name}! Bonk them!`, "alert")
		refresh(owner)
		refresh(thief)
	end
end

local function deliver(thief: Player, position: Vector3)
	local session, data = sessions[thief], DataService.Get(thief)
	local loot = session.loot :: Loot
	local owner = loot.owner
	local ownerData = DataService.Get(owner)
	local entry, index = nil, nil
	if ownerData then
		entry, index = findDragon(ownerData, loot.uid)
	end
	if not data or not ownerData or not entry or #ownerData.Dragons <= 1 or not hasSpace(data) then
		endHeist(thief, "The dragon wriggled free.", nil)
		return
	end
	-- Nobody runs this fast: it's a cheat, not a heist.
	local flat = (position - loot.from) * Vector3.new(1, 0, 1)
	if os.clock() - loot.startedAt < flat.Magnitude / (Config.ThiefSpeed * 2) then
		endHeist(thief, "The dragon wriggled free.", nil)
		return
	end
	table.remove(ownerData.Dragons, index :: number)
	session.loot = nil
	setOnCharacter(thief, "LootSeed", nil)
	local humanoid = humanoidOf(thief)
	if humanoid then
		humanoid.WalkSpeed = Config.WalkSpeed
	end
	data.Stolen += 1
	addDragon(thief, data, entry.s, "stolen")
	local ownerSession = sessions[owner]
	if ownerSession then
		ownerSession.shieldUntil = os.clock() + Config.ShieldSeconds[ownerData.Levels.Locks]
	end
	local name = Dragon.FromSeed(entry.s).name
	notify(owner, `{thief.DisplayName} got away with {name}. Go and steal it back!`, "alert")
	broadcast(`{thief.DisplayName} stole {name} from {owner.DisplayName}!`, "info", owner)
	refresh(thief)
	refresh(owner)
	task.spawn(DataService.Save, thief)
	task.spawn(DataService.Save, owner)
end

----------------------------------------------------------------------
-- Eggs
----------------------------------------------------------------------
local function dropEgg(player: Player)
	local session, root = sessions[player], rootOf(player)
	local egg = session and session.egg
	if not egg then
		return
	end
	session.egg = nil
	setOnCharacter(player, "EggLook", nil)
	if root then
		Eggs.Drop(egg, root.Position)
	end
end

Eggs.OnPickUp = function(player: Player, egg: Eggs.Egg): boolean
	local session = sessions[player]
	if not session or isDizzy(player) then
		return false
	end
	if session.loot then
		notify(player, "Your arms are full of dragon!", "bad")
		return false
	end
	if session.egg then
		notify(player, "You can only carry one egg. Take it home!", "bad")
		return false
	end
	session.egg = egg
	setOnCharacter(player, "EggLook", egg.l)
	notify(player, "Got an egg! Take it to a nest in your lair.", "gold")
	pushState(player)
	return true
end

local function nestEgg(player: Player)
	local session, data = sessions[player], DataService.Get(player)
	local egg = session.egg
	if not egg or not data then
		return
	end
	if #data.Eggs >= levelValue(data, "Nests") then
		if os.clock() - session.full > 6 then
			session.full = os.clock()
			notify(player, "All your nests are full. Hatch one or buy another nest.", "bad")
		end
		return
	end
	session.egg = nil
	setOnCharacter(player, "EggLook", nil)
	local seconds = Config.Biomes[egg.t].hatchSeconds
	table.insert(data.Eggs, { s = egg.s, l = egg.l, t = egg.t, r = os.time() + seconds })
	notify(player, `Egg on the nest! Ready in {seconds} seconds.`, "good")
	refresh(player)
end

local function hatch(player: Player, index: number)
	local data = DataService.Get(player)
	local egg = data and data.Eggs[index]
	if not egg then
		return
	end
	if os.time() < egg.r then
		notify(player, `Not ready yet: {egg.r - os.time()}s to go.`, "bad")
	elseif not hasSpace(data) then
		notify(player, "Your lair is full. Release a dragon or buy a bigger lair.", "bad")
	else
		table.remove(data.Eggs, index)
		data.Hatched += 1
		addDragon(player, data, egg.s, "hatched")
		local traits = Dragon.FromSeed(egg.s)
		if traits.rarity >= 5 then
			broadcast(`{player.DisplayName} hatched a {Dragon.Rarities[traits.rarity].name} dragon: {traits.name}!`, "gold", player)
		end
		refresh(player)
	end
end

----------------------------------------------------------------------
-- Taming
----------------------------------------------------------------------
Wild.OnTame = function(player: Player, seed: number): boolean
	local session, data = sessions[player], DataService.Get(player)
	if not session or not data or isDizzy(player) then
		return false
	end
	local traits = Dragon.FromSeed(seed)
	local cost, power = Config.TameCost[traits.rarity], Config.TamePower(traits.power)
	if not session.ride then
		notify(player, "Wild dragons only trust dragon riders. Ride up to it!", "bad")
	elseif Dragon.FromSeed(session.ride.seed).power < power then
		notify(player, `It isn't impressed. Ride a dragon with {power} power or more (you could rent one).`, "bad")
	elseif data.Coins < cost then
		notify(player, `You need {Format.Number(cost)} coins to tame this one.`, "bad")
	elseif not hasSpace(data) then
		notify(player, "Your lair is full. Make space first.", "bad")
	else
		data.Coins -= cost
		addDragon(player, data, seed, "tamed")
		refresh(player)
		return true
	end
	return false
end

----------------------------------------------------------------------
-- Renting
----------------------------------------------------------------------
local function rentalOver(rental: Rentals.Rental, message: string)
	local renter = Players:GetPlayerByUserId(rental.renterId)
	local name = Dragon.FromSeed(rental.seed).name
	local session = renter and sessions[renter]
	if renter and session then
		notify(renter, string.format(message, name), "info")
		if session.ride and not session.ride.uid then
			dismount(renter)
		end
		pushState(renter)
	end
	local owner = rental.ownerId and Players:GetPlayerByUserId(rental.ownerId)
	if owner and sessions[owner] then
		notify(owner, `{name} is back from its rental.`, "good")
		refresh(owner)
	end
end

local function startRental(player: Player, rental: Rentals.Rental)
	local name = Dragon.FromSeed(rental.seed).name
	local minutes = math.floor((rental.endsAt - os.time()) / 60 + 0.5)
	-- Hop straight on if they can.
	local problem = mount(player, rental.seed, nil)
	notify(player, if problem then `{name} is yours for {minutes} minutes!` else `You're flying {name} for {minutes} minutes!`, "gold")
	pushState(player)
end

-- Returns an error message, or nil if it worked.
local function rentFromPlayer(renter: Player, ownerId: any, uid: any, expected: any): string?
	local session, data = sessions[renter], DataService.Get(renter)
	if type(ownerId) ~= "number" or type(uid) ~= "number" or (expected ~= nil and type(expected) ~= "number") then
		return "That didn't work."
	end
	local owner = Players:GetPlayerByUserId(ownerId)
	local ownerData = owner and DataService.Get(owner)
	local entry = ownerData and findDragon(ownerData, uid)
	if not session or not data or not owner or not ownerData or not entry then
		return "That dragon isn't for rent any more."
	end
	local ownerSession = sessions[owner]
	if session.loot then
		return "Finish your heist first!"
	end
	if thiefOf(owner, uid) then
		return "That dragon is being stolen!"
	end
	local offer = Rentals.Offer(book, ownerId, uid)
	local rental, message = Rentals.Rent(book, renter.UserId, ownerId, uid, entry.s, os.time(), data.Coins, expected)
	if not rental or not offer then
		return message
	end
	data.Coins -= offer.price
	ownerData.Coins += offer.price
	ownerData.RentEarned += offer.price
	if ownerSession and ownerSession.ride and ownerSession.ride.uid == uid then
		dismount(owner)
	end
	notify(owner, `{renter.DisplayName} rented {Dragon.FromSeed(entry.s).name}: +{Format.Number(offer.price)} coins!`, "gold")
	startRental(renter, rental)
	refresh(owner)
	return nil
end

local function rentFromStable(player: Player, slot: any): string?
	local session, data = sessions[player], DataService.Get(player)
	local offer = type(slot) == "number" and Wild.Stable[slot]
	if not session or not data or not offer then
		return "That stall is empty."
	end
	if session.loot then
		return "Finish your heist first!"
	end
	local rental, message = Rentals.RentStable(book, player.UserId, offer.seed, offer.price, os.time(), data.Coins)
	if not rental then
		return message
	end
	data.Coins -= offer.price
	startRental(player, rental)
	return nil
end

----------------------------------------------------------------------
-- Bonking
----------------------------------------------------------------------
do
	pillowTemplate = Instance.new("Tool")
	pillowTemplate.Name = "Pillow"
	pillowTemplate.ToolTip = "Bonk thieves and egg carriers"
	pillowTemplate.CanBeDropped = false
	pillowTemplate.GripPos = Vector3.new(0, -1.2, 0)
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(2, 3.2, 1)
	handle.Color = Color3.fromRGB(250, 245, 255)
	handle.Material = Enum.Material.Fabric
	handle.CanCollide = false
	handle.Massless = true
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = handle
	handle.Parent = pillowTemplate
end

local function makeDizzy(player: Player)
	local humanoid = humanoidOf(player)
	if not humanoid then
		return
	end
	local jumpHeight, jumpPower = humanoid.JumpHeight, humanoid.JumpPower
	humanoid:SetAttribute("Dizzy", true)
	humanoid.WalkSpeed = 0
	humanoid.JumpHeight = 0
	humanoid.JumpPower = 0
	task.delay(Config.DizzySeconds, function()
		if humanoid.Parent then
			humanoid:SetAttribute("Dizzy", nil)
			humanoid.WalkSpeed = Config.WalkSpeed
			humanoid.JumpHeight = jumpHeight
			humanoid.JumpPower = jumpPower
		end
	end)
end

local function bonk(player: Player, tool: Tool)
	local session, root = sessions[player], rootOf(player)
	if not session or not root or isDizzy(player) or os.clock() - session.lastBonk < Config.PillowCooldown then
		return
	end
	session.lastBonk = os.clock()

	-- The default Animate script plays a swing when it sees this.
	local swing = Instance.new("StringValue")
	swing.Name = "toolanim"
	swing.Value = "Slash"
	swing.Parent = tool
	task.delay(0.5, function()
		swing:Destroy()
	end)

	-- Whoever is closest and roughly in front of us.
	local target, best = nil, math.huge
	for other, otherSession in sessions do
		local otherRoot = rootOf(other)
		if other ~= player and otherRoot and not isDizzy(other) then
			local offset = otherRoot.Position - root.Position
			local distance = offset.Magnitude
			local range = if session.ride or otherSession.ride then Config.RiderPillowRange else Config.PillowRange
			if distance < range and distance < best and (distance < 3 or root.CFrame.LookVector:Dot(offset.Unit) > 0) then
				target, best = other, distance
			end
		end
	end
	if not target then
		return
	end

	local victim = sessions[target]
	local loot, egg = victim.loot, victim.egg
	makeDizzy(target)
	dismount(target)
	dropEgg(target)
	if loot then
		local name = Dragon.FromSeed(loot.seed).name
		endHeist(target, `BONK! {name} got away and flew home.`, `{player.DisplayName} saved {name}!`)
		local data = DataService.Get(player)
		if data then
			data.Coins += Config.BonkReward
		end
		notify(player, `BONK! You stopped a thief: +{Config.BonkReward} coins`, "bonk")
	else
		notify(target, if egg then "BONK! You dropped your egg!" else "BONK! You're dizzy!", "bonked")
		notify(player, if egg then "BONK! They dropped an egg!" else "BONK!", "bonk")
	end
	pushState(target)
	pushState(player)
end

----------------------------------------------------------------------
-- Wiring up prompts
----------------------------------------------------------------------
local function sayIfBad(player: Player, problem: string?)
	if problem then
		notify(player, problem, "bad")
	end
end

Lairs.OnSteal = steal
Lairs.OnHatch = hatch
Lairs.OnRide = function(player, uid)
	if sessions[player] then
		sayIfBad(player, rideOwn(player, uid))
	end
end
Lairs.OnRent = function(player, owner, uid)
	sayIfBad(player, rentFromPlayer(player, owner.UserId, uid, nil))
end
Wild.OnRentStable = function(player, slot)
	sayIfBad(player, rentFromStable(player, slot))
end

----------------------------------------------------------------------
-- Requests from the HUD. Each returns an error message, or nil if it worked.
----------------------------------------------------------------------
local actions: { [string]: (Player, any, any, any) -> string? } = {}

function actions.Ready(player)
	refresh(player)
	return nil
end

function actions.Ride(player, uid)
	return rideOwn(player, uid)
end

function actions.RideRental(player)
	local rental = Rentals.Of(book, player.UserId)
	if not rental then
		return "You don't have a rental."
	end
	return mount(player, rental.seed, nil)
end

function actions.Land(player)
	dismount(player)
	return nil
end

function actions.Hatch(player, index)
	if type(index) == "number" then
		hatch(player, index)
	end
	return nil
end

function actions.Offer(player, uid, price, minutes)
	local data = DataService.Get(player)
	if not findDragon(data, uid) then
		return "You don't have that dragon."
	end
	if thiefOf(player, uid) then
		return "Somebody is running off with that dragon!"
	end
	local ok, message = Rentals.List(book, player.UserId, uid, price, minutes)
	if not ok then
		return message
	end
	refresh(player)
	return nil
end

function actions.Unoffer(player, uid)
	if type(uid) == "number" then
		Rentals.Unlist(book, player.UserId, uid)
		refresh(player)
	end
	return nil
end

function actions.RentPlayer(player, ownerId, uid, expected)
	return rentFromPlayer(player, ownerId, uid, expected)
end

function actions.RentStable(player, slot, seed)
	local offer = type(slot) == "number" and Wild.Stable[slot]
	if offer and offer.seed ~= seed then
		return "The stable just changed its dragons. Have another look!"
	end
	return rentFromStable(player, slot)
end

function actions.GiveBack(player)
	local rental = Rentals.End(book, player.UserId)
	if rental then
		rentalOver(rental, "You gave %s back.")
	end
	return nil
end

function actions.Release(player, uid)
	local session, data = sessions[player], DataService.Get(player)
	local entry, index = findDragon(data, uid)
	if not entry then
		return "You don't have that dragon."
	end
	if #data.Dragons <= 1 then
		return "You can't release your last dragon."
	end
	if isAway(player, uid) then
		return "That dragon isn't home."
	end
	if session.ride and session.ride.uid == uid then
		return "Hop off it first!"
	end
	Rentals.Unlist(book, player.UserId, uid)
	table.remove(data.Dragons, index :: number)
	local value = Config.ReleaseValue(Dragon.FromSeed(entry.s).income)
	data.Coins += value
	notify(player, `{Dragon.FromSeed(entry.s).name} flew off and left you {Format.Number(value)} coins.`, "good")
	refresh(player)
	return nil
end

function actions.Upgrade(player, key)
	local data = DataService.Get(player)
	local upgrade = type(key) == "string" and (Config.Upgrades :: any)[key]
	if not upgrade then
		return "That didn't work."
	end
	local level = data.Levels[key]
	local cost = upgrade.cost[level + 1]
	if not cost then
		return "That's as good as it gets!"
	end
	if data.Coins < cost then
		return `You need {Format.Number(cost)} coins.`
	end
	data.Coins -= cost
	data.Levels[key] = level + 1
	notify(player, `{upgrade.name}: now {upgrade.values[level + 1]} {upgrade.unit}!`, "good")
	refresh(player)
	return nil
end

function actions.GoHome(player)
	local session, lair, root = sessions[player], Lairs.Of(player), rootOf(player)
	if session.loot then
		return "Thieves have to run home!"
	end
	if session.egg then
		return "You have to carry the egg home yourself!"
	end
	if lair and root and player.Character then
		dismount(player)
		player.Character:PivotTo(lair.spawn.CFrame + Vector3.new(0, 4, 0))
	end
	return nil
end

RequestFunction.OnServerInvoke = function(player: Player, action: any, a: any, b: any, c: any)
	local session = sessions[player]
	if not session or not DataService.Get(player) or type(action) ~= "string" then
		return "Still loading. Try again in a second."
	end
	-- At most 6 requests a second, with bursts of 12.
	local now = os.clock()
	session.tokens = math.min(12, session.tokens + (now - session.tokensAt) * 6)
	session.tokensAt = now
	if session.tokens < 1 then
		return "Slow down a little!"
	end
	session.tokens -= 1
	local run = actions[action]
	return if run then run(player, a, b, c) else "That didn't work."
end

----------------------------------------------------------------------
-- Players coming and going
----------------------------------------------------------------------
-- Whatever they were holding is dropped: they died, or they're leaving.
local function letGo(player: Player)
	endHeist(player, "The dragon flew home.", "Your dragon got away and flew home!")
	dropEgg(player)
	dismount(player)
end

local function onCharacter(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if not humanoid then
		return
	end
	humanoid.WalkSpeed = Config.WalkSpeed
	pillowTemplate:Clone().Parent = player:WaitForChild("Backpack")
	local handled = false
	local function died()
		if handled then
			return
		end
		handled = true
		letGo(player)
		task.delay(3, function()
			if player.Parent and sessions[player] and player.Character == character then
				player:LoadCharacterAsync()
			end
		end)
	end
	humanoid.Died:Connect(died)
	character.ChildAdded:Connect(function(child)
		if child:IsA("Tool") and not child:GetAttribute("Wired") then
			child:SetAttribute("Wired", true)
			child.Activated:Connect(function()
				bonk(player, child)
			end)
		end
	end)
end

local ready = false

local function onJoin(player: Player)
	while not ready do
		task.wait(0.2)
	end
	local lair = Lairs.Claim(player)
	if not lair then
		player:Kick("Every lair is taken on this server. Please join another one!")
		return
	end
	local data = DataService.Load(player)
	if not data then
		Lairs.Release(player)
		return
	end

	local now = os.time()
	if not data.Started then
		data.Started = true
		data.Coins = Config.StartCoins
	end
	-- Everyone always has a dragon, or an egg about to become one.
	if #data.Dragons == 0 and #data.Eggs == 0 then
		local egg = Eggs.New(1)
		egg.s = Dragon.NewSeed(2, Eggs.Random(0, Dragon.MaxBase))
		table.insert(data.Eggs, { s = egg.s, l = egg.l, t = egg.t, r = now + 8 })
	end

	sessions[player] = {
		shieldUntil = os.clock() + Config.JoinShieldSeconds,
		lastBonk = 0, lastMount = 0, tokens = 12, tokensAt = os.clock(), full = 0,
	}

	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local dragons = Instance.new("IntValue")
	dragons.Name = "Dragons"
	dragons.Parent = stats
	local coins = Instance.new("StringValue")
	coins.Name = "Coins"
	coins.Parent = stats
	stats.Parent = player

	if data.LastSeen > 0 then
		local away = math.clamp(now - data.LastSeen, 0, Config.OfflineHours * 3600)
		local earned = math.floor(incomeOf(player, data) * away * Config.OfflineRate)
		if earned > 0 and away > 60 then
			data.Coins += earned
			notify(player, `Your dragons made {Format.Number(earned)} coins while you were away!`, "gold")
		end
	end

	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	player:LoadCharacterAsync()
	refresh(player)
end

local function onLeave(player: Player)
	local data = DataService.Get(player)
	if sessions[player] then
		letGo(player)
		-- Anyone mid-heist on this player loses the dragon back to them.
		for thief, session in sessions do
			if session.loot and session.loot.owner == player then
				endHeist(thief, `{player.DisplayName} left, and took the dragon with them.`, nil)
			end
		end
		local rental = Rentals.End(book, player.UserId)
		sessions[player] = nil
		if rental then
			rentalOver(rental, "")
		end
		Rentals.ForgetOwner(book, player.UserId)
	end
	if data then
		data.LastSeen = os.time()
	end
	Lairs.Release(player)
	DataService.Close(player)
end

Players.PlayerAdded:Connect(onJoin)
Players.PlayerRemoving:Connect(onLeave)
for _, player in Players:GetPlayers() do
	task.spawn(onJoin, player)
end

----------------------------------------------------------------------
-- Build the world, then run
----------------------------------------------------------------------
World.Init()
Lairs.Init()
Eggs.Init()
Wild.Init()
ready = true

-- Quick loop: has anybody made it home?
task.spawn(function()
	while true do
		task.wait(0.2)
		for player, session in sessions do
			if session.egg or session.loot then
				local root, lair = rootOf(player), Lairs.Of(player)
				if root and lair and Lairs.IsIn(lair, root.Position) and not isDizzy(player) then
					if session.loot then
						deliver(player, root.Position)
					else
						nestEgg(player)
					end
				elseif session.loot and os.clock() - session.loot.startedAt > Config.HeistSeconds then
					endHeist(player, "Too slow! The dragon wriggled free.", "Your dragon wriggled free and flew home!")
				end
			end
		end
		Wild.Step()
	end
end)

-- Slow loop: income, rentals and HUD.
while true do
	task.wait(1)
	local now = os.time()
	for _, rental in Rentals.Expire(book, now) do
		rentalOver(rental, "Time's up! %s flew home.")
	end
	for _, rental in book.rentals do
		if not rental.warned and rental.endsAt - now <= 30 then
			rental.warned = true
			local renter = Players:GetPlayerByUserId(rental.renterId)
			if renter then
				notify(renter, "Your rental goes home in 30 seconds!", "alert")
			end
		end
	end
	if os.clock() >= stableRefreshAt then
		stableRefreshAt = os.clock() + Config.StableRefreshSeconds
		Wild.RefreshStable()
	end
	for player in sessions do
		local data = DataService.Get(player)
		if data then
			data.Coins += incomeOf(player, data)
			pushState(player)
		end
	end
end
