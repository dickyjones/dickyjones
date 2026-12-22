-- The whole interface, built in code so it lives in git. Restyle it here.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Dragon = require(Shared:WaitForChild("Dragon"))
local DragonArt = require(Shared:WaitForChild("DragonArt"))
local DragonAnim = require(Shared:WaitForChild("DragonAnim"))
local Format = require(Shared:WaitForChild("Format"))
local WorldMap = require(Shared:WaitForChild("WorldMap"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local StateEvent = Remotes:WaitForChild("State")
local NotifyEvent = Remotes:WaitForChild("Notify")
local RevealEvent = Remotes:WaitForChild("Reveal")
local RequestFunction = Remotes:WaitForChild("Request")

local RGB = Color3.fromRGB
local COLORS = {
	panel = RGB(52, 42, 74),
	card = RGB(74, 61, 102),
	stroke = RGB(28, 21, 44),
	text = RGB(255, 255, 255),
	muted = RGB(208, 198, 228),
	gold = RGB(255, 210, 70),
	good = RGB(86, 196, 116),
	bad = RGB(232, 84, 84),
	accent = RGB(242, 128, 62),
	blue = RGB(76, 146, 226),
	disabled = RGB(112, 104, 130),
}
local FONT = Enum.Font.FredokaOne

----------------------------------------------------------------------
-- Helpers
----------------------------------------------------------------------
local function make(className: string, props: { [string]: any }?, children: { Instance }?): any
	local inst = Instance.new(className)
	for key, value in props or {} do
		if key ~= "Parent" then
			(inst :: any)[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = inst
	end
	if props and props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

local function corner(radius: number?)
	return make("UICorner", { CornerRadius = UDim.new(0, radius or 10) })
end

local function outline(thickness: number?)
	return make("UIStroke", { Color = COLORS.stroke, Thickness = thickness or 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

local function label(props: { [string]: any }): TextLabel
	local all: { [string]: any } = {
		BackgroundTransparency = 1, Font = FONT, TextColor3 = COLORS.text, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left,
	}
	for key, value in props do
		all[key] = value
	end
	return make("TextLabel", all, { make("UIStroke", { Color = COLORS.stroke, Thickness = 1.5 }) })
end

local function button(props: { [string]: any }, onClick: () -> ()): TextButton
	local all: { [string]: any } = { BackgroundColor3 = COLORS.accent, Font = FONT, TextColor3 = COLORS.text, TextSize = 20 }
	for key, value in props do
		all[key] = value
	end
	local b = make("TextButton", all, {
		corner(10),
		outline(3),
		make("UIStroke", { Name = "TextStroke", Color = COLORS.stroke, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }),
	})
	b.Activated:Connect(onClick)
	return b
end

local gui = make("ScreenGui", {
	Name = "HUD", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = player:WaitForChild("PlayerGui"),
})

-- Top-level pieces shrink on small (phone) screens.
local screenScale = 1
local scales: { [Instance]: UIScale } = {}
local function scaled(inst: GuiObject): any
	scales[inst] = make("UIScale", { Scale = screenScale, Parent = inst })
	return inst
end

local function pop(inst: GuiObject)
	local scale = scales[inst] or inst:FindFirstChildOfClass("UIScale") or make("UIScale", { Parent = inst })
	local goal = if scales[inst] then screenScale else 1
	scale.Scale = goal * 0.85
	TweenService:Create(scale, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Scale = goal }):Play()
end

-- A dragon in a little window. Returns the frame and a function that redraws
-- it, turned by `yaw`, at time `t`.
local function portrait(parent: Instance, props: { [string]: any }, seed: number): (ViewportFrame, (number, number) -> ())
	local view = make("ViewportFrame", {
		BackgroundColor3 = COLORS.stroke, Ambient = RGB(170, 165, 185), LightColor = RGB(255, 250, 240),
		LightDirection = Vector3.new(-0.5, -1, 0.7), Parent = parent,
	}, { corner(10) })
	for key, value in props do
		(view :: any)[key] = value
	end
	local rig = DragonArt.Build(Dragon.FromSeed(seed), 1)
	rig.model.Parent = view
	local camera = make("Camera", { FieldOfView = 30, Parent = view })
	view.CurrentCamera = camera
	local reach = math.max(rig.length, 13) * 1.55
	local middle = Vector3.new(0, rig.height + 1, 0)
	local function draw(yaw: number, t: number)
		DragonAnim.Pose(rig, t, "idle")
		local direction = Vector3.new(math.sin(yaw), 0.28, -math.cos(yaw)).Unit
		camera.CFrame = CFrame.lookAt(middle + direction * reach, middle)
	end
	draw(0.75, 0)
	return view, draw
end

----------------------------------------------------------------------
-- Talking to the server
----------------------------------------------------------------------
type State = any
local state: State = nil
local clockOffset = 0 -- server os.time() minus our clock

local function serverNow(): number
	return os.clock() + clockOffset
end

----------------------------------------------------------------------
-- Toasts
----------------------------------------------------------------------
local toasts = scaled(make("Frame", {
	AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -188), Size = UDim2.fromOffset(640, 220), BackgroundTransparency = 1, Parent = gui,
}, {
	make("UIListLayout", {
		VerticalAlignment = Enum.VerticalAlignment.Bottom, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder,
	}),
}))
local TOAST_COLORS: { [string]: Color3 } = {
	good = RGB(140, 240, 160), bad = RGB(255, 150, 140), gold = COLORS.gold, alert = RGB(255, 90, 90),
	bonk = RGB(160, 225, 255), bonked = RGB(255, 180, 100),
}
local live: { TextLabel } = {}
local toastCount = 0

local function toast(text: string, kind: string?)
	toastCount += 1
	local loud = kind == "alert"
	local item = label({
		Size = UDim2.fromOffset(640, if loud then 34 else 28), TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = true,
		TextSize = if loud then 28 else 22, TextColor3 = TOAST_COLORS[kind or ""] or COLORS.text, Text = text, LayoutOrder = toastCount, Parent = toasts,
	})
	pop(item)
	table.insert(live, item)
	if #live > 5 then
		(table.remove(live, 1) :: TextLabel):Destroy()
	end
	task.delay(if loud then 5 else 3.5, function()
		if item.Parent then
			TweenService:Create(item, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
			TweenService:Create(item:FindFirstChildOfClass("UIStroke") :: UIStroke, TweenInfo.new(0.4), { Transparency = 1 }):Play()
			task.wait(0.4)
			local index = table.find(live, item)
			if index then
				table.remove(live, index)
			end
			item:Destroy()
		end
	end)
end

NotifyEvent.OnClientEvent:Connect(toast)

-- Runs an action; shows what went wrong, if anything. Returns true if it worked.
local function ask(action: string, ...: any): boolean
	local ok, problem = pcall(RequestFunction.InvokeServer, RequestFunction, action, ...)
	if not ok then
		toast("Something went wrong. Try again!", "bad")
		return false
	end
	if problem then
		toast(problem, "bad")
		return false
	end
	return true
end

----------------------------------------------------------------------
-- HUD: coins, region, what to do next, ride buttons
----------------------------------------------------------------------
local purse = scaled(make("Frame", {
	Position = UDim2.fromOffset(14, 14), Size = UDim2.fromOffset(230, 72), BackgroundColor3 = COLORS.panel, Parent = gui,
}, { corner(14), outline(4) }))
local coinsText = label({ Position = UDim2.fromOffset(14, 6), Size = UDim2.new(1, -20, 0, 36), TextSize = 32, TextColor3 = COLORS.gold, Text = "...", Parent = purse })
local incomeText = label({ Position = UDim2.fromOffset(14, 42), Size = UDim2.new(1, -20, 0, 22), TextSize = 18, TextColor3 = COLORS.muted, Text = "coins", Parent = purse })

local compass = scaled(make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(560, 74), BackgroundTransparency = 1, Parent = gui,
}))
local regionText = label({ Size = UDim2.new(1, 0, 0, 34), TextSize = 30, TextXAlignment = Enum.TextXAlignment.Center, Text = "", Parent = compass })
local hintText = label({ Position = UDim2.fromOffset(0, 36), Size = UDim2.new(1, 0, 0, 26), TextSize = 20, TextWrapped = true, TextColor3 = COLORS.gold, TextXAlignment = Enum.TextXAlignment.Center, Text = "Loading the island...", Parent = compass })

local bottom = scaled(make("Frame", {
	AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -76), Size = UDim2.fromOffset(500, 54), BackgroundTransparency = 1, Parent = gui,
}, {
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder,
	}),
}))
local statusText = scaled(label({
	AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -150), Size = UDim2.fromOffset(600, 26), TextSize = 20,
	TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = RGB(190, 225, 255), Text = "", Parent = gui,
}))

local lastRidden: number? = nil
local rideButton = button({ LayoutOrder = 1, Size = UDim2.fromOffset(170, 50), Text = "Ride", TextSize = 24, Visible = false, Parent = bottom }, function()
	if not state then
		return
	end
	if state.riding then
		ask("Land")
	elseif state.rental then
		ask("RideRental")
	else
		-- The one they rode last, or their fastest.
		local best, bestSpeed = nil, -1
		for _, dragon in state.dragons do
			if not dragon.outUntil and not dragon.stolen then
				local speed = if dragon.uid == lastRidden then math.huge else Dragon.FromSeed(dragon.seed).speed
				if speed > bestSpeed then
					best, bestSpeed = dragon.uid, speed
				end
			end
		end
		if best then
			ask("Ride", best)
		end
	end
end)
local giveBackButton = button({ LayoutOrder = 2, Size = UDim2.fromOffset(130, 50), Text = "Give back", BackgroundColor3 = COLORS.blue, Visible = false, Parent = bottom }, function()
	ask("GiveBack")
end)
local homeButton = button({ LayoutOrder = 3, Size = UDim2.fromOffset(110, 50), Text = "Go home", BackgroundColor3 = COLORS.blue, Visible = false, Parent = bottom }, function()
	ask("GoHome")
end)

----------------------------------------------------------------------
-- Panels
----------------------------------------------------------------------
local panels: { [string]: Frame } = {}
local openName: string? = nil
local renderPanel: { [string]: (State) -> () } = {}

local function show(name: string?)
	openName = if openName == name then nil else name
	for key, panel in panels do
		panel.Visible = key == openName
	end
	if openName and panels[openName] then
		pop(panels[openName])
		if state then
			renderPanel[openName](state)
		end
	end
end

local function newPanel(name: string, title: string): Frame
	local panel = scaled(make("Frame", {
		Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromOffset(620, 460),
		BackgroundColor3 = COLORS.panel, Visible = false, ZIndex = 5, Parent = gui,
	}, { corner(18), outline(5) }))
	label({ Position = UDim2.fromOffset(20, 10), Size = UDim2.new(1, -90, 0, 42), TextSize = 32, Text = title, Parent = panel })
	button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 12), Size = UDim2.fromOffset(42, 42), BackgroundColor3 = COLORS.bad, Text = "X", Parent = panel }, function()
		show(nil)
	end)
	panels[name] = panel
	return make("Frame", { Position = UDim2.fromOffset(16, 62), Size = UDim2.new(1, -32, 1, -78), BackgroundTransparency = 1, Parent = panel })
end

local function list(parent: Instance, props: { [string]: any }?): ScrollingFrame
	local frame = make("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 8,
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = parent,
	}, { make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
	for key, value in props or {} do
		(frame :: any)[key] = value
	end
	return frame
end

type Card = { frame: Frame, title: TextLabel, kind: TextLabel, detail: TextLabel }

-- A row with a dragon's picture, name and stats. Buttons go on the right.
local function dragonCard(parent: Instance, seed: number, order: number): Card
	local traits = Dragon.FromSeed(seed)
	local rarity = Dragon.Rarities[traits.rarity]
	local frame = make("Frame", { Size = UDim2.new(1, -14, 0, 112), BackgroundColor3 = COLORS.card, LayoutOrder = order, Parent = parent }, {
		corner(12),
		make("UIStroke", { Color = rarity.color, Thickness = 2 }),
	})
	portrait(frame, { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(118, 96) }, seed)
	local title = label({ Position = UDim2.fromOffset(136, 6), Size = UDim2.new(1, -300, 0, 26), TextSize = 21, TextTruncate = Enum.TextTruncate.AtEnd, Text = traits.name, Parent = frame })
	local kind = label({ Position = UDim2.fromOffset(136, 32), Size = UDim2.new(1, -300, 0, 22), TextSize = 17, TextColor3 = rarity.color, Text = `{rarity.name} {traits.element} {traits.body}`, Parent = frame })
	local detail = label({
		Position = UDim2.fromOffset(136, 56), Size = UDim2.new(1, -300, 0, 50), TextSize = 16, TextColor3 = COLORS.muted, TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top, Text = `Speed {traits.speed}  Power {traits.power}\n+{Format.Number(traits.income)} coins/s`, Parent = frame,
	})
	return { frame = frame, title = title, kind = kind, detail = detail }
end

local function setButton(b: TextButton, text: string, color: Color3)
	b.Text = text
	b.BackgroundColor3 = color
end

-- Dragons ---------------------------------------------------------------
do
	local content = newPanel("Dragons", "My dragons")
	local rows = list(content)
	local empty = label({ Size = UDim2.new(1, -14, 0, 60), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = COLORS.muted, Text = "No dragons yet. Hatch the egg in your lair!", Parent = rows })

	-- Setting a rental price.
	local offerFrame = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = COLORS.panel, Visible = false, ZIndex = 3, Parent = content })
	local offerTitle = label({ Size = UDim2.new(1, 0, 0, 32), TextSize = 24, TextXAlignment = Enum.TextXAlignment.Center, Text = "", Parent = offerFrame })
	local offerUid, offerPrice, offerMinutes = 0, 100, 5
	local priceText = label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 74), Size = UDim2.fromOffset(240, 44), TextSize = 36, TextColor3 = COLORS.gold, TextXAlignment = Enum.TextXAlignment.Center, Text = "", Parent = offerFrame })
	local minuteButtons: { [number]: TextButton } = {}
	local function drawOffer()
		priceText.Text = Format.Number(offerPrice) .. " coins"
		for minutes, b in minuteButtons do
			b.BackgroundColor3 = if minutes == offerMinutes then COLORS.good else COLORS.disabled
		end
	end
	-- Steps through friendly numbers: 10, 20, 50, 100, 200, 500...
	local function stepPrice(direction: number)
		local steps = {}
		local n = Config.MinRent
		while n <= Config.MaxRent do
			for _, times in { 1, 2, 5 } do
				if n * times <= Config.MaxRent then
					table.insert(steps, n * times)
				end
			end
			n *= 10
		end
		local index = table.find(steps, offerPrice) or 1
		offerPrice = steps[math.clamp(index + direction, 1, #steps)]
		drawOffer()
	end
	button({ Position = UDim2.new(0.5, -190, 0, 72), Size = UDim2.fromOffset(56, 48), Text = "-", TextSize = 32, Parent = offerFrame }, function()
		stepPrice(-1)
	end)
	button({ Position = UDim2.new(0.5, 134, 0, 72), Size = UDim2.fromOffset(56, 48), Text = "+", TextSize = 32, Parent = offerFrame }, function()
		stepPrice(1)
	end)
	for i, minutes in Config.RentMinutes do
		minuteButtons[minutes] = button({ Position = UDim2.new(0.5, -190 + (i - 1) * 130, 0, 148), Size = UDim2.fromOffset(120, 46), Text = minutes .. " min", Parent = offerFrame }, function()
			offerMinutes = minutes
			drawOffer()
		end)
	end
	label({
		Position = UDim2.fromOffset(0, 212), Size = UDim2.new(1, 0, 0, 50), TextSize = 17, TextWrapped = true, TextColor3 = COLORS.muted, TextXAlignment = Enum.TextXAlignment.Center,
		Text = "It flies home by itself when time's up. Nobody can steal it while it's rented, but it won't earn coins either.", Parent = offerFrame,
	})
	button({ Position = UDim2.new(0.5, -190, 0, 284), Size = UDim2.fromOffset(180, 52), BackgroundColor3 = COLORS.disabled, Text = "Cancel", Parent = offerFrame }, function()
		offerFrame.Visible = false
	end)
	button({ Position = UDim2.new(0.5, 10, 0, 284), Size = UDim2.fromOffset(180, 52), BackgroundColor3 = COLORS.good, Text = "Put up for rent", Parent = offerFrame }, function()
		if ask("Offer", offerUid, offerPrice, offerMinutes) then
			offerFrame.Visible = false
			toast("Up for rent! Everyone on the server can see it.", "good")
		end
	end)

	type Row = { card: Card, ride: TextButton, rent: TextButton, release: TextButton, stats: string }
	local shown: { [number]: Row } = {}

	renderPanel.Dragons = function(s)
		empty.Visible = #s.dragons == 0
		local seen = {}
		for order, dragon in s.dragons do
			local uid = dragon.uid
			seen[uid] = true
			local row = shown[uid]
			if not row then
				local card = dragonCard(rows, dragon.seed, order)
				local traits = Dragon.FromSeed(dragon.seed)
				local new = { card = card, stats = card.detail.Text } :: any
				new.ride = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 8), Size = UDim2.fromOffset(140, 30), TextSize = 18, Text = "Ride", Parent = card.frame }, function()
					if state.riding and state.riding.uid == uid then
						ask("Land")
					elseif ask("Ride", uid) then
						lastRidden = uid
						show(nil)
					end
				end)
				new.rent = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 42), Size = UDim2.fromOffset(140, 30), TextSize = 18, Text = "Rent out", Parent = card.frame }, function()
					for _, current in state.dragons do
						if current.uid == uid and current.price then
							ask("Unoffer", uid)
							return
						end
					end
					offerUid = uid
					offerPrice = 100
					offerTitle.Text = "Rent out " .. traits.name
					offerFrame.Visible = true
					drawOffer()
				end)
				local sure = 0
				new.release = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 76), Size = UDim2.fromOffset(140, 28), TextSize = 16, BackgroundColor3 = COLORS.disabled, Text = "Release", Parent = card.frame }, function()
					if os.clock() - sure > 3 then
						sure = os.clock()
						setButton(new.release, `Sure? +{Format.Number(Config.ReleaseValue(traits.income))}`, COLORS.bad)
						task.delay(3, function()
							if new.release.Parent then
								setButton(new.release, "Release", COLORS.disabled)
							end
						end)
					else
						ask("Release", uid)
					end
				end)
				row = new
				shown[uid] = new
			end
			row.card.frame.LayoutOrder = order
			local riding = s.riding and s.riding.uid == uid
			setButton(row.ride, if riding then "Get off" else "Ride", if dragon.outUntil or dragon.stolen then COLORS.disabled else COLORS.accent)
			setButton(row.rent, if dragon.price then "Stop renting" else "Rent out", if dragon.price then COLORS.bad else COLORS.blue)
			if dragon.stolen then
				row.card.detail.Text = "BEING STOLEN! Go and bonk them!"
				row.card.detail.TextColor3 = RGB(255, 120, 110)
			elseif dragon.outUntil then
				row.card.detail.Text = `Rented out. Home in {Format.Time(dragon.outUntil - serverNow())}`
				row.card.detail.TextColor3 = COLORS.gold
			elseif dragon.price then
				row.card.detail.Text = `{row.stats}\nFor rent: {Format.Number(dragon.price)} for {dragon.minutes} min`
				row.card.detail.TextColor3 = RGB(150, 245, 170)
			else
				row.card.detail.Text = row.stats
				row.card.detail.TextColor3 = COLORS.muted
			end
		end
		for uid, row in shown do
			if not seen[uid] then
				row.card.frame:Destroy()
				shown[uid] = nil
			end
		end
	end
end

-- Rent ------------------------------------------------------------------
do
	local content = newPanel("Rent", "Rent a dragon")
	local rows = list(content)
	local stableTitle = label({ LayoutOrder = 1000, Size = UDim2.new(1, -14, 0, 28), TextSize = 22, Text = "", Parent = rows })
	label({ LayoutOrder = 0, Size = UDim2.new(1, -14, 0, 28), TextSize = 22, Text = "From other players", Parent = rows })
	local nobody = label({ LayoutOrder = 1, Size = UDim2.new(1, -14, 0, 44), TextSize = 17, TextWrapped = true, TextColor3 = COLORS.muted, Text = "Nobody is renting one out right now. Try the stable, or rent out one of yours!", Parent = rows })
	type Row = { card: Card, rent: TextButton }
	local shown: { [string]: Row } = {}

	local function row(id: string, seed: number, order: number, detail: string, price: number, onRent: () -> ()): Row
		local item = shown[id]
		if not item then
			local card = dragonCard(rows, seed, order)
			local traits = Dragon.FromSeed(seed)
			card.detail.Text = `Speed {traits.speed}  Power {traits.power}\n{detail}`
			item = {
				card = card,
				rent = button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(140, 50), TextSize = 19, Text = "", Parent = card.frame }, onRent),
			}
			shown[id] = item
		end
		item.card.frame.LayoutOrder = order
		setButton(item.rent, Format.Number(price) .. " coins", if state.coins >= price and not state.rental then COLORS.good else COLORS.disabled)
		return item
	end

	renderPanel.Rent = function(s)
		local seen = {}
		nobody.Visible = #s.market == 0
		for order, offer in s.market do
			local id = `{offer.ownerId}/{offer.uid}/{offer.price}/{offer.minutes}`
			seen[id] = true
			row(id, offer.seed, order + 1, `{offer.owner}, {offer.minutes} min`, offer.price, function()
				if ask("RentPlayer", offer.ownerId, offer.uid, offer.price) then
					show(nil)
				end
			end)
		end
		stableTitle.Text = `From the town stable (new ones in {Format.Time(s.stableRefreshIn)})`
		for slot, offer in s.stable do
			local id = "stable/" .. offer.seed
			seen[id] = true
			row(id, offer.seed, 1000 + slot, `Stable, {Config.StableMinutes} min`, offer.price, function()
				if ask("RentStable", slot, offer.seed) then
					show(nil)
				end
			end)
		end
		for id, item in shown do
			if not seen[id] then
				item.card.frame:Destroy()
				shown[id] = nil
			end
		end
	end
end

-- Lair ------------------------------------------------------------------
do
	local content = newPanel("Lair", "My lair")
	local rows = list(content)
	local rowsByKey: { [string]: { detail: TextLabel, buy: TextButton } } = {}
	for key, upgrade in Config.Upgrades do
		local card = make("Frame", { Size = UDim2.new(1, -14, 0, 86), BackgroundColor3 = COLORS.card, LayoutOrder = upgrade.order, Parent = rows }, { corner(12) })
		label({ Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -200, 0, 30), TextSize = 24, Text = upgrade.name, Parent = card })
		rowsByKey[key] = {
			detail = label({ Position = UDim2.fromOffset(16, 44), Size = UDim2.new(1, -200, 0, 30), TextSize = 18, TextColor3 = COLORS.muted, Text = "", Parent = card }),
			buy = button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(160, 50), Text = "", Parent = card }, function()
				ask("Upgrade", key)
			end),
		}
	end
	label({
		LayoutOrder = 10, Size = UDim2.new(1, -14, 0, 70), TextSize = 17, TextWrapped = true, TextColor3 = COLORS.muted,
		Text = "Better locks also keep your shield up for longer after somebody steals from you. Your last dragon can never be stolen.", Parent = rows,
	})
	renderPanel.Lair = function(s)
		for key, row in rowsByKey do
			local upgrade = Config.Upgrades[key]
			local level = s.levels[key]
			local cost = upgrade.cost[level + 1]
			if cost then
				row.detail.Text = `{upgrade.values[level]} {upgrade.unit}. Next: {upgrade.values[level + 1]}`
				setButton(row.buy, Format.Number(cost) .. " coins", if s.coins >= cost then COLORS.good else COLORS.disabled)
			else
				row.detail.Text = `{upgrade.values[level]} {upgrade.unit}`
				setButton(row.buy, "Maxed out!", COLORS.disabled)
			end
		end
	end
end

-- Book ------------------------------------------------------------------
do
	local content = newPanel("Book", "Dragon book")
	local progress = label({ Size = UDim2.new(1, 0, 0, 26), TextSize = 19, TextColor3 = COLORS.gold, Text = "", Parent = content })
	local rarities: { TextLabel } = {}
	for i, rarity in Dragon.Rarities do
		rarities[i] = label({
			Position = UDim2.new((i - 1) / 6, 2, 0, 30), Size = UDim2.new(1 / 6, -4, 0, 28), BackgroundTransparency = 0, BackgroundColor3 = COLORS.card,
			TextSize = 15, TextXAlignment = Enum.TextXAlignment.Center, Text = rarity.name, Parent = content,
		})
		corner(8).Parent = rarities[i]
	end
	-- Bodies across, elements down.
	local grid = make("Frame", { Position = UDim2.fromOffset(0, 66), Size = UDim2.new(1, 0, 1, -66), BackgroundTransparency = 1, Parent = content })
	local columns, rowCount = #Dragon.Bodies + 1, #Dragon.Elements + 1
	local cells: { [string]: { frame: Frame, tick: TextLabel, color: Color3 } } = {}
	local function cell(column: number, row: number, props: { [string]: any }): TextLabel
		local all: { [string]: any } = {
			Position = UDim2.new((column - 1) / columns, 2, (row - 1) / rowCount, 2), Size = UDim2.new(1 / columns, -4, 1 / rowCount, -4),
			TextSize = 16, TextXAlignment = Enum.TextXAlignment.Center, Parent = grid,
		}
		for key, value in props do
			all[key] = value
		end
		return label(all)
	end
	for c, body in Dragon.Bodies do
		cell(c + 1, 1, { Text = body })
	end
	for r, element in Dragon.Elements do
		local color = Color3.fromHSV((element.hue[1] + element.hue[2]) / 2 % 360 / 360, element.sat[2], math.max(0.5, element.val[2]))
		cell(1, r + 1, { Text = element.id, TextColor3 = color:Lerp(Color3.new(1, 1, 1), 0.35) })
		for c, body in Dragon.Bodies do
			local box = cell(c + 1, r + 1, { Text = "?", BackgroundTransparency = 0, BackgroundColor3 = COLORS.card, TextColor3 = COLORS.disabled })
			corner(8).Parent = box
			cells[body .. "_" .. element.id] = { frame = box :: any, tick = box, color = color }
		end
	end
	renderPanel.Book = function(s)
		local found, total = 0, 0
		for key, item in cells do
			total += 1
			if s.book[key] then
				found += 1
				item.frame.BackgroundColor3 = item.color
				item.tick.Text = "Found"
				item.tick.TextColor3 = COLORS.text
			end
		end
		for i, chip in rarities do
			chip.BackgroundColor3 = if s.book["r" .. i] then Dragon.Rarities[i].color:Lerp(COLORS.stroke, 0.35) else COLORS.card
			chip.TextColor3 = if s.book["r" .. i] then COLORS.text else COLORS.disabled
		end
		progress.Text = `{found} of {total} kinds found.  Hatched: {s.hatched}  Stolen: {s.stolen}`
	end
end

----------------------------------------------------------------------
-- Side menu
----------------------------------------------------------------------
local menu = scaled(make("Frame", {
	AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0), Size = UDim2.fromOffset(120, 236), BackgroundTransparency = 1, Parent = gui,
}, { make("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }) }))
for i, item in { { "Dragons", COLORS.accent }, { "Rent", COLORS.good }, { "Lair", COLORS.blue }, { "Book", RGB(170, 110, 220) } } :: { { any } } do
	button({ LayoutOrder = i, Size = UDim2.fromOffset(118, 50), BackgroundColor3 = item[2], Text = item[1], TextSize = 22, Parent = menu }, function()
		show(item[1])
	end)
end

----------------------------------------------------------------------
-- Reveal: the big moment when you get a dragon
----------------------------------------------------------------------
local HOW: { [string]: string } = { hatched = "Your egg hatched!", tamed = "You tamed a wild dragon!", stolen = "You stole a dragon!" }
local reveals: { { seed: number, how: string, isNew: boolean } } = {}
local revealing = false

local function reveal(item: { seed: number, how: string, isNew: boolean })
	local traits = Dragon.FromSeed(item.seed)
	local rarity = Dragon.Rarities[traits.rarity]
	local shade = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = RGB(20, 12, 34), BackgroundTransparency = 0.35, ZIndex = 20, Parent = gui })
	local card = scaled(make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromOffset(520, 480), BackgroundColor3 = COLORS.panel, ZIndex = 21, Parent = gui,
	}, { corner(22), make("UIStroke", { Color = rarity.color, Thickness = 6 }) }))
	local centred = Enum.TextXAlignment.Center
	label({ Position = UDim2.fromOffset(0, 12), Size = UDim2.new(1, 0, 0, 30), TextSize = 24, TextXAlignment = centred, Text = HOW[item.how] or "A new dragon!", Parent = card })
	local _, draw = portrait(card, { Position = UDim2.fromOffset(40, 50), Size = UDim2.new(1, -80, 0, 262), BackgroundColor3 = rarity.color:Lerp(COLORS.stroke, 0.72) }, item.seed)
	label({ Position = UDim2.fromOffset(10, 318), Size = UDim2.new(1, -20, 0, 36), TextSize = 30, TextScaled = #traits.name > 26, TextXAlignment = centred, Text = traits.name, Parent = card })
	label({ Position = UDim2.fromOffset(0, 354), Size = UDim2.new(1, 0, 0, 26), TextSize = 22, TextXAlignment = centred, TextColor3 = rarity.color, Text = `{rarity.name} {traits.element} {traits.body}{if item.isNew then "  NEW!" else ""}`, Parent = card })
	label({ Position = UDim2.fromOffset(0, 382), Size = UDim2.new(1, 0, 0, 24), TextSize = 18, TextXAlignment = centred, TextColor3 = COLORS.muted, Text = `Speed {traits.speed}   Power {traits.power}   +{Format.Number(traits.income)} coins/s`, Parent = card })
	local done = false
	button({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(200, 48), BackgroundColor3 = COLORS.good, Text = "Hooray!", TextSize = 24, Parent = card }, function()
		done = true
	end)
	pop(card)
	local began = os.clock()
	while not done and os.clock() - began < 12 do
		local t = os.clock() - began
		draw(0.75 + t * 0.7, t)
		RunService.RenderStepped:Wait()
	end
	scales[card] = nil
	card:Destroy()
	shade:Destroy()
end

RevealEvent.OnClientEvent:Connect(function(seed, how, isNew)
	table.insert(reveals, { seed = seed, how = how, isNew = isNew })
	if revealing then
		return
	end
	revealing = true
	while #reveals > 0 do
		reveal(table.remove(reveals, 1) :: any)
	end
	revealing = false
end)

----------------------------------------------------------------------
-- Drawing the state
----------------------------------------------------------------------
-- One line that always says what to do next.
local function nextStep(s: State): string
	if s.stealing then
		return "RUN! Get the dragon back to your lair!"
	elseif s.carryingEgg then
		return "Carry the egg home. Follow the glowing trail!"
	end
	local now = serverNow()
	for _, egg in s.eggs do
		if egg.readyAt <= now then
			return "An egg is ready! Hatch it in your lair."
		end
	end
	if #s.dragons == 0 then
		return "Your first egg is nearly ready. Stand by the nest!"
	elseif not s.riding and s.hatched <= 1 then
		return "Press Ride and go exploring for eggs!"
	elseif #s.eggs == 0 then
		return "Look for twinkling eggs. The farther out, the rarer!"
	elseif #s.dragons >= Config.Upgrades.Space.values[s.levels.Space] then
		return "Your lair is full. Rent one out, release one, or get a bigger lair."
	end
	return ""
end

local function drawHud()
	local s = state
	coinsText.Text = Format.Number(s.coins)
	incomeText.Text = `+{Format.Number(s.income)} coins/s`
	hintText.Text = nextStep(s)

	local canRide = #s.dragons > 0 or s.rental ~= nil
	rideButton.Visible = canRide and not s.stealing
	setButton(rideButton, if s.riding then "Land (F)" elseif s.rental then "Ride rental" else "Ride", if s.riding then COLORS.bad else COLORS.accent)
	giveBackButton.Visible = s.rental ~= nil and not s.stealing
	homeButton.Visible = not s.carryingEgg and not s.stealing

	local bits = {}
	if s.rental then
		table.insert(bits, `{Dragon.FromSeed(s.rental.seed).name} goes home in {Format.Time(s.rental.endsAt - serverNow())}`)
	end
	if s.shieldFor > 0 then
		table.insert(bits, `Lair shield: {Format.Time(s.shieldFor)}`)
	end
	statusText.Text = table.concat(bits, "     ")
	if openName then
		renderPanel[openName](s)
	end
end

StateEvent.OnClientEvent:Connect(function(s)
	state = s
	clockOffset = s.now - os.clock()
	drawHud()
end)

-- Region name, and the screen size.
local map: WorldMap.Map? = nil
local region = ""
task.spawn(function()
	while true do
		local camera = workspace.CurrentCamera
		if camera then
			local size = camera.ViewportSize
			local wanted = math.clamp(math.min(size.X / 1150, size.Y / 640), 0.5, 1.25)
			if math.abs(wanted - screenScale) > 0.01 then
				screenScale = wanted
				for _, scale in scales do
					scale.Scale = wanted
				end
			end
		end
		local seed = workspace:GetAttribute("MapSeed")
		if seed and not map then
			map = WorldMap.New(seed)
		end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if map and root then
			local at = root.Position
			local name = "The Sea"
			if WorldMap.HeightAt(map, at.X, at.Z) > -2 then
				local biome = WorldMap.BiomeAt(map, at.X, at.Z)
				name = if biome == 0 then "Town" else Config.Biomes[biome].name
				regionText.TextColor3 = if biome == 0 then COLORS.text else Config.Biomes[biome].color:Lerp(COLORS.text, 0.4)
			end
			if name ~= region then
				region = name
				regionText.Text = name
				pop(regionText)
			end
		end
		task.wait(0.3)
	end
end)

-- The first state may have been sent before this script was listening.
task.spawn(function()
	while not state do
		pcall(RequestFunction.InvokeServer, RequestFunction, "Ready")
		task.wait(1)
	end
end)
