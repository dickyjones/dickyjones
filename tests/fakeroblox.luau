-- A stand-in for enough of Roblox to run the game's real scripts under Lune,
-- with a virtual clock so minutes pass in a moment. Property names and types
-- are checked against Roblox's own class list, so typos fail here too.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Loader = require("./loader")

local db = roblox.getReflectionDatabase()
local V3, CF = roblox.Vector3, roblox.CFrame

local Fake = { errors = {} :: { string }, now = 1000, strays = {} }

----------------------------------------------------------------------
-- Clock and tasks
----------------------------------------------------------------------
local EPOCH = 1800000000
local queue = {}
local order = 0
local function after(delay, thread, ...)
	order += 1
	table.insert(queue, { at = Fake.now + math.max(delay, 0), order = order, thread = thread, args = table.pack(...) })
end
local function resume(thread, ...)
	if coroutine.status(thread) ~= "suspended" then
		return
	end
	local ok, err = coroutine.resume(thread, ...)
	if not ok then
		table.insert(Fake.errors, tostring(err) .. "\n" .. debug.traceback(thread))
	end
end
local function toThread(f)
	return if type(f) == "thread" then f else coroutine.create(f)
end
local task = {
	wait = function(seconds)
		local began = Fake.now
		after(math.max(seconds or 0, 0.015), coroutine.running())
		coroutine.yield()
		return Fake.now - began
	end,
	spawn = function(f, ...)
		local thread = toThread(f)
		resume(thread, ...)
		return thread
	end,
	defer = function(f, ...)
		after(0, toThread(f), ...)
	end,
	delay = function(seconds, f, ...)
		after(seconds, toThread(f), ...)
	end,
}

----------------------------------------------------------------------
-- Signals
----------------------------------------------------------------------
local Signal = {}
Signal.__index = Signal
local function newSignal()
	return setmetatable({ handlers = {} }, Signal)
end
function Signal:Connect(f)
	local connection = { Connected = true }
	function connection.Disconnect()
		connection.Connected = false
		self.handlers[connection] = nil
	end
	self.handlers[connection] = f
	return connection
end
function Signal:Wait()
	local thread, connection = coroutine.running(), nil
	connection = self:Connect(function(...)
		connection:Disconnect()
		resume(thread, ...)
	end)
	return coroutine.yield()
end
function Signal:Fire(...)
	for _, f in table.clone(self.handlers) do
		resume(coroutine.create(f), ...)
	end
end

----------------------------------------------------------------------
-- Instances
----------------------------------------------------------------------
local raw = setmetatable({}, { __mode = "k" }) -- instance -> its insides
local Methods: { [string]: { [string]: any } } = {}
local Events = {
	Instance = { "ChildAdded", "ChildRemoved", "Destroying" },
	ProximityPrompt = { "Triggered" },
	GuiButton = { "Activated" },
	Humanoid = { "Died" },
	Player = { "CharacterAdded" },
	Players = { "PlayerAdded", "PlayerRemoving" },
	Tool = { "Activated" },
	RemoteEvent = { "OnServerEvent", "OnClientEvent" },
	RunService = { "RenderStepped", "Heartbeat" },
	UserInputService = { "JumpRequest", "InputBegan" },
}
-- Newer than Lune's class list, or not listed there.
local Extra = {
	RemoteFunction = { OnServerInvoke = "Any" },
	Weld = { Part0 = "Ref", Part1 = "Ref" },
	Player = { Character = "Ref", RespawnLocation = "Ref", DisplayName = "String", UserId = "Int64" },
	Players = { LocalPlayer = "Ref" },
	Workspace = { Terrain = "Ref", CurrentCamera = "Ref" },
}
local function ancestry(className)
	local chain = {}
	while className and className ~= "" do
		table.insert(chain, className)
		local class = db:GetClass(className)
		className = class and class.Superclass
	end
	return chain
end
local function findProperty(object, name)
	for _, className in object.chain do
		if Extra[className] and Extra[className][name] then
			return Extra[className][name]
		end
		local property = db:GetClass(className).Properties[name]
		if property then
			return property.Datatype, property
		end
	end
	return nil
end
local NUMBERS = { Float32 = true, Float64 = true, Int32 = true, Int64 = true }
local function checkType(datatype, value, where)
	local kind = typeof(value)
	local ok = true
	if datatype == "Any" then
		ok = true
	elseif datatype == "Ref" then
		ok = value == nil or raw[value] ~= nil
	elseif NUMBERS[datatype] then
		ok = kind == "number" and value == value
	elseif datatype == "Bool" then
		ok = kind == "boolean"
	elseif datatype == "String" or datatype == "Content" or datatype == "ContentId" then
		ok = kind == "string" or kind == "number"
	elseif string.sub(datatype, 1, 5) == "Enum." then
		ok = kind == "EnumItem" and string.find(tostring(value), string.sub(datatype, 6), 1, true) ~= nil
	else
		ok = kind == datatype
	end
	if not ok then
		error(`{where} wants {datatype}, got {kind} ({tostring(value)})`, 4)
	end
	if kind == "Vector3" and (value.X ~= value.X or math.abs(value.X) == math.huge) then
		error(`{where} is not a finite vector`, 4)
	end
end

local function fire(object, name, ...)
	local signal = object.signals[name]
	if signal then
		signal:Fire(...)
	end
end
local tagSignals = {}
local function tagSignal(kind, tag)
	local key = kind .. tag
	tagSignals[key] = tagSignals[key] or newSignal()
	return tagSignals[key]
end
local gameObject
local function inGame(instance)
	while instance do
		if instance == gameObject then
			return true
		end
		instance = raw[instance].parent
	end
	return false
end
local function eachDescendant(instance, f)
	for _, child in raw[instance].children do
		f(child)
		eachDescendant(child, f)
	end
end
local function setParent(instance, parent)
	local object = raw[instance]
	if object.destroyed and parent then
		error(`The Parent property of {object.name} is locked`, 4)
	end
	if object.parent == parent then
		return
	end
	local was = inGame(instance)
	if object.parent then
		local old = raw[object.parent]
		table.remove(old.children, table.find(old.children, instance) :: number)
		fire(old, "ChildRemoved", instance)
	end
	object.parent = parent
	if parent then
		table.insert(raw[parent].children, instance)
		fire(raw[parent], "ChildAdded", instance)
	end
	local is = inGame(instance)
	if was ~= is then
		local function tell(item)
			for tag in raw[item].tags do
				tagSignal(if is then "add" else "remove", tag):Fire(item)
			end
		end
		tell(instance)
		eachDescendant(instance, tell)
	end
end

local function lookup(object, name, tables)
	for _, className in object.chain do
		if tables[className] and tables[className][name] then
			return tables[className][name]
		end
	end
	return nil
end
local function hasEvent(object, name)
	for _, className in object.chain do
		if Events[className] and table.find(Events[className], name) then
			return true
		end
	end
	return false
end

local Meta = {}
function Meta.__index(instance, name)
	local object = raw[instance]
	if name == "Name" then
		return object.name
	elseif name == "ClassName" then
		return object.class
	elseif name == "Parent" then
		return object.parent
	end
	local method = lookup(object, name, Methods)
	if method then
		return method
	end
	if hasEvent(object, name) then
		object.signals[name] = object.signals[name] or newSignal()
		return object.signals[name]
	end
	if object.props[name] ~= nil then
		return object.props[name]
	end
	if name == "Position" and object.props.CFrame then
		return object.props.CFrame.Position
	elseif name == "AbsoluteSize" then
		return roblox.Vector2.new(500, 500)
	end
	if findProperty(object, name) then
		for _, className in object.chain do
			local default = db:GetClass(className).DefaultProperties[name]
			if default ~= nil then
				return default
			end
		end
		return nil
	end
	for _, child in object.children do
		if raw[child].name == name then
			return child
		end
	end
	error(`{name} is not a valid member of {object.class} "{object.name}"`, 2)
end
function Meta.__newindex(instance, name, value)
	local object = raw[instance]
	if name == "Name" then
		object.name = value
		return
	elseif name == "Parent" then
		setParent(instance, value)
		return
	end
	local datatype, property = findProperty(object, name)
	if not datatype then
		error(`{name} is not a valid property of {object.class}`, 2)
	end
	if property and property.Scriptability ~= "ReadWrite" and property.Scriptability ~= "Custom" and not Fake.unlocked then
		error(`{object.class}.{name} can't be set by scripts ({property.Scriptability})`, 2)
	end
	checkType(datatype, value, `{object.class}.{name}`)
	if name == "Position" and object.props.CFrame then
		object.props.CFrame = CF.new(value) * object.props.CFrame.Rotation
		return
	end
	object.props[name] = value
end
function Meta.__tostring(instance)
	return raw[instance].name
end

local function create(className, name)
	local class = db:GetClass(className)
	if not class then
		error("Unknown class " .. tostring(className), 3)
	end
	local instance = setmetatable({}, Meta)
	raw[instance] = { class = className, chain = ancestry(className), name = name or className, props = {}, children = {}, attributes = {}, tags = {}, signals = {}, attributeSignals = {} }
	if table.find(raw[instance].chain, "BasePart") then
		raw[instance].props.CFrame = CF.new()
		raw[instance].props.Size = V3.new(4, 1.2, 2)
	end
	return instance
end
Fake.Create = create

Methods.Instance = {
	IsA = function(self, className)
		return table.find(raw[self].chain, className) ~= nil
	end,
	GetChildren = function(self)
		return table.clone(raw[self].children)
	end,
	GetDescendants = function(self)
		local all = {}
		eachDescendant(self, function(item)
			table.insert(all, item)
		end)
		return all
	end,
	FindFirstChild = function(self, name)
		for _, child in raw[self].children do
			if raw[child].name == name then
				return child
			end
		end
		return nil
	end,
	FindFirstChildOfClass = function(self, className)
		for _, child in raw[self].children do
			if raw[child].class == className then
				return child
			end
		end
		return nil
	end,
	WaitForChild = function(self, name, timeout)
		local began = Fake.now
		while true do
			local child = self:FindFirstChild(name)
			if child then
				return child
			end
			if Fake.now - began > (timeout or 30) then
				if timeout then
					return nil
				end
				error(`Infinite yield waiting for {name} in {raw[self].name}`, 2)
			end
			task.wait(0.05)
		end
	end,
	IsDescendantOf = function(self, other)
		local at = raw[self].parent
		while at do
			if at == other then
				return true
			end
			at = raw[at].parent
		end
		return false
	end,
	GetAttribute = function(self, name)
		return raw[self].attributes[name]
	end,
	SetAttribute = function(self, name, value)
		local kind = typeof(value)
		assert(table.find({ "nil", "number", "string", "boolean", "Vector3", "CFrame", "Color3" }, kind), "bad attribute type " .. kind)
		if raw[self].attributes[name] ~= value then
			raw[self].attributes[name] = value
			local signal = raw[self].attributeSignals[name]
			if signal then
				signal:Fire()
			end
		end
	end,
	GetAttributeChangedSignal = function(self, name)
		raw[self].attributeSignals[name] = raw[self].attributeSignals[name] or newSignal()
		return raw[self].attributeSignals[name]
	end,
	Destroy = function(self)
		local object = raw[self]
		if object.destroyed then
			return
		end
		fire(object, "Destroying")
		setParent(self, nil)
		object.destroyed = true
		for _, child in table.clone(object.children) do
			child:Destroy()
		end
	end,
	Clone = function(self)
		local object = raw[self]
		local copy = create(object.class, object.name)
		raw[copy].props = table.clone(object.props)
		raw[copy].attributes = table.clone(object.attributes)
		raw[copy].tags = table.clone(object.tags)
		for _, child in object.children do
			setParent(child:Clone(), copy)
		end
		return copy
	end,
}
Methods.PVInstance = {
	PivotTo = function(self, cf)
		assert(typeof(cf) == "CFrame", "PivotTo wants a CFrame")
		local parts = {}
		local primary = if raw[self].class == "Model" then self.PrimaryPart or self:FindFirstChild("HumanoidRootPart") else self
		local move = cf * primary.CFrame:Inverse()
		for _, item in { self, table.unpack(self:GetDescendants()) } do
			if item:IsA("BasePart") then
				item.CFrame = move * item.CFrame
			end
		end
		return parts
	end,
}
Methods.Player = {
	Kick = function(self, message)
		Fake.kicked = message
		Fake.Leave(self)
	end,
	LoadCharacterAsync = function(self)
		if self.Character then
			self.Character:Destroy()
		end
		local character = create("Model", self.Name)
		local root = create("Part", "HumanoidRootPart")
		raw[root].props.AssemblyLinearVelocity = V3.new()
		root.Parent = character
		local at = create("Attachment", "RootAttachment")
		at.Parent = root
		local humanoid = create("Humanoid")
		raw[humanoid].props.Health = 100
		raw[humanoid].props.MoveDirection = V3.new()
		raw[humanoid].props.RigType = roblox.Enum.HumanoidRigType.R15
		create("Animator").Parent = humanoid
		humanoid.Parent = character
		root.CFrame = (self.RespawnLocation and self.RespawnLocation.CFrame or CF.new(0, 50, 0)) + V3.new(0, 3, 0)
		character.Parent = Fake.workspace
		raw[self].props.Character = character
		task.wait(0.1)
		fire(raw[self], "CharacterAdded", character)
	end,
}
Methods.Humanoid = { ChangeState = function() end }
Methods.Animator = {
	LoadAnimation = function(_, animation)
		assert(raw[animation].class == "Animation")
		return { Play = function() end, Stop = function() end }
	end,
}
Methods.Sound = { Play = function() end }
Methods.Terrain = {
	WriteVoxels = function(_, region, resolution, materials, occupancy)
		local size = region.Size / resolution
		for _, grid in { materials, occupancy } do
			assert(#grid == size.X and #grid[1] == size.Y and #grid[1][1] == size.Z, "voxel grid doesn't match its region")
		end
		Fake.voxels = (Fake.voxels or 0) + size.X * size.Y * size.Z
	end,
	FillBall = function(_, center, radius, material)
		assert(typeof(center) == "Vector3" and type(radius) == "number" and typeof(material) == "EnumItem")
	end,
	FillBlock = function(_, cf, size, material)
		assert(typeof(cf) == "CFrame" and typeof(size) == "Vector3" and typeof(material) == "EnumItem")
	end,
}

-- Remote arguments are copied, and must survive Roblox's rules.
local function send(value, where)
	if type(value) ~= "table" or raw[value] then
		assert(type(value) ~= "function", where .. ": can't send a function")
		return value
	end
	local copy, strings, count = {}, 0, 0
	for key, item in value do
		copy[key] = send(item, where .. "." .. tostring(key))
		count += 1
		strings += if type(key) == "string" then 1 else 0
	end
	assert(strings == 0 or strings == count, where .. ": mixed keys")
	assert(strings > 0 or #value == count, where .. ": list with holes")
	return copy
end
local localPlayer
Methods.RemoteEvent = {
	FireClient = function(self, player, ...)
		assert(raw[player] and raw[player].class == "Player", "FireClient needs a player")
		local args = table.pack(...)
		for i = 1, args.n do
			args[i] = send(args[i], raw[self].name)
		end
		if Fake.onRemote then
			Fake.onRemote(raw[self].name, player, table.unpack(args, 1, args.n))
		end
		if player == localPlayer then
			fire(raw[self], "OnClientEvent", table.unpack(args, 1, args.n))
		end
	end,
}
Methods.RemoteFunction = {
	InvokeServer = function(self, ...)
		return self.OnServerInvoke(localPlayer, ...)
	end,
}
-- Any player's request, as if from their client.
function Fake.Request(player, ...)
	return Fake.remotes.Request.OnServerInvoke(player, ...)
end

----------------------------------------------------------------------
-- Services
----------------------------------------------------------------------
gameObject = create("DataModel", "Game")
local services = {}
local function service(name)
	if not services[name] then
		services[name] = create(name)
		setParent(services[name], gameObject)
	end
	return services[name]
end
Methods.DataModel = { GetService = function(_, name)
	return service(name)
end }
Fake.workspace = service("Workspace")
raw[Fake.workspace].props.Terrain = create("Terrain")
local camera = create("Camera")
Fake.unlocked = true
camera.ViewportSize = roblox.Vector2.new(1280, 720)
Fake.unlocked = false
camera.CFrame = CF.new(0, 40, 0)
raw[Fake.workspace].props.CurrentCamera = camera
Fake.camera = camera
Methods.Workspace = {
	GetServerTimeNow = function()
		return EPOCH + Fake.now
	end,
	-- The ground is whatever the map says, or the skin of the Spill.
	Raycast = function(_, from, direction)
		local WorldMap = Fake.Shared("WorldMap")
		local y = math.max(0, WorldMap.GroundAt(WorldMap.New(), from.X, from.Z))
		if from.Y >= y and from.Y + direction.Y <= y then
			return { Position = V3.new(from.X, y, from.Z) }
		end
		return nil
	end,
}
Methods.Players = {
	GetPlayers = function(self)
		local all = {}
		for _, child in raw[self].children do
			table.insert(all, child)
		end
		return all
	end,
	GetPlayerByUserId = function(self, id)
		assert(type(id) == "number")
		for _, child in raw[self].children do
			if child.UserId == id then
				return child
			end
		end
		return nil
	end,
}
Methods.CollectionService = {
	AddTag = function(_, instance, tag)
		raw[instance].tags[tag] = true
	end,
	GetTagged = function(_, tag)
		local all = {}
		eachDescendant(gameObject, function(item)
			if raw[item].tags[tag] then
				table.insert(all, item)
			end
		end)
		return all
	end,
	GetInstanceAddedSignal = function(_, tag)
		return tagSignal("add", tag)
	end,
	GetInstanceRemovedSignal = function(_, tag)
		return tagSignal("remove", tag)
	end,
}
Methods.Debris = { AddItem = function(_, item, seconds)
	task.delay(seconds, function()
		item:Destroy()
	end)
end }
Methods.TweenService = { Create = function(_, instance, _, goal)
	return { Play = function()
		for key, value in goal do
			instance[key] = value
		end
	end }
end }
Fake.keys = {}
Methods.UserInputService = {
	IsKeyDown = function(_, key)
		return Fake.keys[key.Name] == true
	end,
	IsGamepadButtonDown = function()
		return false
	end,
}

-- An in-memory ProfileStore.
Fake.saves = {} :: { [string]: any }
Fake.live = {} :: { [number]: any } -- user id -> data in play
local function deepCopy(value)
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, item in value do
		copy[key] = deepCopy(item)
	end
	return copy
end
local ProfileStore = {
	New = function(_, template)
		return {
			StartSessionAsync = function(_, key)
				task.wait(0.3)
				local profile = { Data = Fake.saves[key] or {}, OnSessionEnd = newSignal(), active = true }
				function profile.AddUserId(_, id)
					Fake.live[id] = profile.Data
				end
				function profile.Reconcile()
					for name, value in template do
						if profile.Data[name] == nil then
							profile.Data[name] = deepCopy(value)
						end
					end
				end
				function profile.IsActive()
					return profile.active
				end
				function profile.Save()
					Fake.saves[key] = send(profile.Data, "save") -- saves follow the same rules
				end
				function profile.EndSession()
					profile.Save()
					profile.active = false
					profile.OnSessionEnd:Fire()
				end
				return profile
			end,
		}
	end,
}

----------------------------------------------------------------------
-- Running scripts
----------------------------------------------------------------------
local rng = Loader.Shared("Rng").new(tonumber(require("@lune/process").args[2]) or 20261222)
local Random = { new = function()
	return {
		NextNumber = function(_, low, high)
			return rng:Range(low or 0, high or 1)
		end,
		NextInteger = function(_, low, high)
			return rng:Int(low, high)
		end,
	}
end }
local loaded = {}
local env
local function run(instance)
	local path = raw[instance].path
	local scope = table.clone(env)
	scope.script = instance
	return luau.load(raw[instance].source, { debugName = path, environment = scope, injectGlobals = false })
end
env = {
	math = math, table = table, string = string, coroutine = coroutine, debug = debug, bit32 = bit32, utf8 = utf8,
	assert = assert, error = error, getmetatable = getmetatable, setmetatable = setmetatable, ipairs = ipairs, pairs = pairs,
	next = next, pcall = pcall, xpcall = xpcall, print = print, rawequal = rawequal, rawget = rawget, rawset = rawset,
	select = select, tonumber = tonumber, tostring = tostring, type = type, unpack = unpack,
	game = gameObject,
	workspace = Fake.workspace,
	task = task,
	Random = Random,
	Instance = { new = function(className)
		return create(className)
	end },
	os = { clock = function()
		return Fake.now
	end, time = function()
		return math.floor(EPOCH + Fake.now)
	end },
	require = function(instance)
		assert(raw[instance] and raw[instance].class == "ModuleScript", "require needs a ModuleScript")
		if loaded[instance] == nil then
			loaded[instance] = if raw[instance].name == "ProfileStore" then ProfileStore else run(instance)()
		end
		return loaded[instance]
	end,
	RaycastParams = { new = function()
		return {}
	end },
	TweenInfo = { new = function()
		return {}
	end },
	typeof = function(value)
		return if raw[value] then "Instance" else typeof(value)
	end,
}
for _, name in { "Vector3", "Vector2", "Color3", "Enum", "UDim", "UDim2", "ColorSequence", "NumberSequence", "NumberSequenceKeypoint", "NumberRange", "Region3" } do
	env[name] = (roblox :: any)[name]
end
env.CFrame = Loader.globals.CFrame

local function mountFolder(path, parent)
	for _, name in fs.readDir(path) do
		local full = path .. "/" .. name
		local item
		if fs.isDir(full) then
			item = create("Folder", name)
			mountFolder(full, item)
		else
			local base, class = name:gsub("%.luau$", ""), "ModuleScript"
			if base:find("%.server$") then
				base, class = base:gsub("%.server$", ""), "Script"
			elseif base:find("%.client$") then
				base, class = base:gsub("%.client$", ""), "LocalScript"
			end
			item = create(class, base)
			raw[item].path = full
			-- Read now: Lune's file reads yield, which would escape our clock.
			raw[item].source = fs.readFile(full)
		end
		item.Parent = parent
	end
	return parent
end
local shared = create("Folder", "Shared")
mountFolder("src/shared", shared)
shared.Parent = service("ReplicatedStorage")
local server = create("Folder", "Server")
mountFolder("src/server", server)
server.Parent = service("ServerScriptService")

function Fake.Shared(name)
	return env.require(shared:FindFirstChild(name))
end
function Fake.Module(name)
	return env.require(server:FindFirstChild(name))
end
function Fake.StartServer()
	task.spawn(run(server:FindFirstChild("Main")))
	Fake.remotes = service("ReplicatedStorage"):FindFirstChild("Remotes")
end
-- Runs the real client scripts as this player.
function Fake.StartClient(player)
	localPlayer = player
	raw[service("Players")].props.LocalPlayer = player
	local client = mountFolder("src/client", create("Folder", "Client"))
	for _, item in client:GetChildren() do
		task.spawn(run(item))
	end
end

function Fake.Join(id, name)
	local player = create("Player", name)
	raw[player].props.UserId = id
	raw[player].props.DisplayName = name
	create("Backpack").Parent = player
	create("PlayerGui").Parent = player
	player.Parent = service("Players")
	task.spawn(function()
		fire(raw[service("Players")], "PlayerAdded", player)
	end)
	return player
end
function Fake.Leave(player)
	fire(raw[service("Players")], "PlayerRemoving", player)
	setParent(player, nil)
	if raw[player].props.Character then
		raw[player].props.Character:Destroy()
	end
end
function Fake.Fire(instance, event, ...)
	assert(hasEvent(raw[instance], event), event)
	fire(raw[instance], event, ...)
end
function Fake.SetHidden(instance, name, value)
	raw[instance].props[name] = value
end

-- Lets `seconds` go by.
function Fake.Advance(seconds, frame)
	local finish = Fake.now + seconds
	local runService = raw[service("RunService")]
	frame = frame or if seconds > 10 then 0.5 else 0.1
	while Fake.now < finish - 1e-6 do
		Fake.now += frame
		while true do
			local best
			for index, item in queue do
				if item.at <= Fake.now and (not best or item.at < queue[best].at or (item.at == queue[best].at and item.order < queue[best].order)) then
					best = index
				end
			end
			if not best then
				break
			end
			local item = table.remove(queue, best)
			resume(item.thread, table.unpack(item.args, 1, item.args.n))
		end
		if localPlayer then
			fire(runService, "RenderStepped", frame)
			fire(runService, "Heartbeat", frame)
		end
	end
	if #Fake.errors > 0 then
		error("Script error in the game:\n" .. table.concat(Fake.errors, "\n\n"), 2)
	end
end

return Fake
