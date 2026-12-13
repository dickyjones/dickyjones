-- All UI is built in code so it lives in git. Restyle it here.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Format = require(Shared:WaitForChild("Format"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local StateEvent = Remotes:WaitForChild("State")
local NotifyEvent = Remotes:WaitForChild("Notify")
local RevealEvent = Remotes:WaitForChild("Reveal")
local RequestFunction = Remotes:WaitForChild("Request")

local COLORS = {
	panel = Color3.fromRGB(40, 60, 110),
	card = Color3.fromRGB(60, 85, 145),
	stroke = Color3.fromRGB(20, 30, 60),
	text = Color3.fromRGB(255, 255, 255),
	muted = Color3.fromRGB(200, 215, 245),
	gold = Color3.fromRGB(255, 210, 60),
	balloon = Color3.fromRGB(255, 110, 130),
	good = Color3.fromRGB(80, 210, 120),
	bad = Color3.fromRGB(240, 80, 80),
	robux = Color3.fromRGB(40, 170, 90),
	accent = Color3.fromRGB(255, 140, 60),
	disabled = Color3.fromRGB(110, 115, 135),
}
local FONT = Enum.Font.FredokaOne

----------------------------------------------------------------------
-- Helpers
----------------------------------------------------------------------
local function make(className: string, props, children)
	local inst = Instance.new(className)
	local parent = nil
	for key, value in props or {} do
		if key == "Parent" then
			parent = value
		else
			(inst :: any)[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = inst
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function corner(radius: number?)
	return make("UICorner", { CornerRadius = UDim.new(0, radius or 10) })
end

local function stroke(thickness: number?)
	return make("UIStroke", { Color = COLORS.stroke, Thickness = thickness or 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

local function label(props, children)
	local defaults = {
		BackgroundTransparency = 1,
		Font = FONT,
		TextColor3 = COLORS.text,
		TextSize = 20,
		TextXAlignment = Enum.TextXAlignment.Left,
	}
	for k, v in props do
		defaults[k] = v
	end
	local l = make("TextLabel", defaults, children)
	make("UIStroke", { Color = COLORS.stroke, Thickness = 1.5, Parent = l })
	return l
end

local function button(props, onClick)
	local defaults = { BackgroundColor3 = COLORS.accent, Font = FONT, TextColor3 = COLORS.text, TextSize = 22, AutoButtonColor = true }
	for k, v in props do
		defaults[k] = v
	end
	local b = make("TextButton", defaults, { corner(10), stroke(3) })
	make("UIStroke", { Color = COLORS.stroke, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, Parent = b })
	b.Activated:Connect(onClick)
	return b
end

-- Top-level elements get a UIScale so the UI shrinks on small (phone) screens.
local screenScale = 1
local scaledRoots: { [Instance]: UIScale } = {}
local function scaleRoot(inst: GuiObject)
	scaledRoots[inst] = make("UIScale", { Scale = screenScale, Parent = inst })
	return inst
end

local function pop(inst: GuiObject)
	local target = scaledRoots[inst] and screenScale or 1
	local scale = scaledRoots[inst] or inst:FindFirstChildOfClass("UIScale") or make("UIScale", { Parent = inst })
	scale.Scale = target * 0.85
	TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = target }):Play()
end

local gui = make("ScreenGui", {
	Name = "HUD",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})

local state = nil

local function request(action: string, arg: any?)
	local ok, result = pcall(RequestFunction.InvokeServer, RequestFunction, action, arg)
	return ok and result or nil
end

----------------------------------------------------------------------
-- Toasts
----------------------------------------------------------------------
local toastHolder = scaleRoot(make("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -100),
	Size = UDim2.fromOffset(600, 240),
	BackgroundTransparency = 1,
	Parent = gui,
}, {
	make("UIListLayout", {
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
}))
local toastOrder = 0

local KIND_COLORS = {
	good = COLORS.good,
	bad = COLORS.bad,
	gold = COLORS.gold,
	alert = Color3.fromRGB(255, 90, 90),
	bonk = Color3.fromRGB(150, 220, 255),
	bonked = Color3.fromRGB(255, 170, 90),
}

local function toast(text: string, kind: string?)
	if text == "" then
		return
	end
	toastOrder += 1
	local t = label({
		Size = UDim2.fromOffset(600, kind == "alert" and 36 or 30),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextSize = kind == "alert" and 28 or 24,
		TextColor3 = KIND_COLORS[kind or ""] or COLORS.text,
		TextWrapped = true,
		Text = text,
		LayoutOrder = toastOrder,
		Parent = toastHolder,
	})
	pop(t)
	task.delay(kind == "alert" and 4 or 2.5, function()
		local info = TweenInfo.new(0.4)
		TweenService:Create(t, info, { TextTransparency = 1 }):Play()
		local s = t:FindFirstChildOfClass("UIStroke")
		if s then
			TweenService:Create(s, info, { Transparency = 1 }):Play()
		end
		task.wait(0.45)
		t:Destroy()
	end)
	local items = {}
	for _, child in toastHolder:GetChildren() do
		if child:IsA("TextLabel") then
			table.insert(items, child)
		end
	end
	if #items > 6 then
		table.sort(items, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		items[1]:Destroy()
	end
end

local function say(result)
	if result and result.message then
		toast(result.message, result.ok and "good" or "bad")
	end
end

----------------------------------------------------------------------
-- Stats (top left)
----------------------------------------------------------------------
local statsFrame = scaleRoot(make("Frame", {
	Position = UDim2.fromOffset(12, 12),
	Size = UDim2.fromOffset(290, 140),
	BackgroundColor3 = COLORS.panel,
	BackgroundTransparency = 0.1,
	Parent = gui,
}, { corner(14), stroke(3) }))

local coinsLabel = label({ Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 32), TextSize = 28, TextColor3 = COLORS.gold, Text = "Coins: 0", Parent = statsFrame })
local balloonsLabel = label({ Position = UDim2.fromOffset(14, 42), Size = UDim2.new(1, -28, 0, 24), TextColor3 = COLORS.balloon, Text = "Island: 0 balloons", Parent = statsFrame })
local carryLabel = label({ Position = UDim2.fromOffset(14, 70), Size = UDim2.new(1, -28, 0, 22), TextSize = 18, Text = "Carrying 0 / 10", Parent = statsFrame })
local barBack = make("Frame", { Position = UDim2.fromOffset(14, 96), Size = UDim2.new(1, -28, 0, 14), BackgroundColor3 = COLORS.stroke, Parent = statsFrame }, { corner(7) })
local barFill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = COLORS.balloon, Parent = barBack }, { corner(7) })
local pumpLabel = label({ Position = UDim2.fromOffset(14, 114), Size = UDim2.new(1, -28, 0, 20), TextSize = 16, TextColor3 = COLORS.muted, Text = "", Parent = statsFrame })

local hint = scaleRoot(label({
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 12),
	Size = UDim2.fromOffset(680, 30),
	TextXAlignment = Enum.TextXAlignment.Center,
	TextSize = 22,
	Text = "Grab balloons on the big island, then fly home and tie them to your post!",
	Parent = gui,
}))

----------------------------------------------------------------------
-- Panels
----------------------------------------------------------------------
local panels = {}
local openPanelName: string? = nil

local function createPanel(name: string, title: string)
	local panel = make("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(520, 420),
		BackgroundColor3 = COLORS.panel,
		Visible = false,
		Parent = gui,
	}, { corner(16), stroke(4) })
	scaleRoot(panel)
	label({ Position = UDim2.fromOffset(18, 10), Size = UDim2.new(1, -80, 0, 40), TextSize = 32, Text = title, Parent = panel })
	button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 10),
		Size = UDim2.fromOffset(40, 40),
		BackgroundColor3 = COLORS.bad,
		Text = "X",
		Parent = panel,
	}, function()
		panel.Visible = false
		openPanelName = nil
	end)
	panels[name] = panel
	return make("Frame", { Position = UDim2.fromOffset(14, 60), Size = UDim2.new(1, -28, 1, -74), BackgroundTransparency = 1, Parent = panel })
end

local function togglePanel(name: string)
	for key, panel in panels do
		panel.Visible = (key == name) and openPanelName ~= name
	end
	openPanelName = if openPanelName == name then nil else name
	if openPanelName then
		pop(panels[name])
	end
end

local function scroller(parent: Instance, layout: Instance)
	return make("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ScrollBarThickness = 6,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = parent,
	}, { layout })
end

local function setBuy(b: TextButton, enabled: boolean, text: string, color: Color3?)
	b.Text = text
	b.BackgroundColor3 = enabled and (color or COLORS.good) or COLORS.disabled
end

-- Upgrades --------------------------------------------------------------
local upgradesContent = createPanel("Upgrades", "Upgrades")
make("UIListLayout", { Padding = UDim.new(0, 12), Parent = upgradesContent })

local function upgradeCard(order: number, onBuy)
	local card = make("Frame", { Size = UDim2.new(1, 0, 0, 150), BackgroundColor3 = COLORS.card, LayoutOrder = order, Parent = upgradesContent }, { corner(12) })
	local title = label({ Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 30), TextSize = 24, Parent = card })
	local detail = label({ Position = UDim2.fromOffset(14, 40), Size = UDim2.new(1, -28, 0, 50), TextSize = 18, TextColor3 = COLORS.muted, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Parent = card })
	local buy = button({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -12), Size = UDim2.fromOffset(180, 44), Text = "Buy", Parent = card }, onBuy)
	return title, detail, buy
end

local pumpTitle, pumpDetail, pumpBuy = upgradeCard(1, function()
	say(request("BuyPump"))
end)
local handsTitle, handsDetail, handsBuy = upgradeCard(2, function()
	say(request("BuyHands"))
end)

-- Crates ----------------------------------------------------------------
local cratesContent = createPanel("Crates", "Mystery Crate")
local oddsText = label({ Size = UDim2.new(1, 0, 0, 196), TextScaled = true, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, RichText = true, Parent = cratesContent }, { make("UITextSizeConstraint", { MaxTextSize = 18 }) })
local pityText = label({ Position = UDim2.fromOffset(0, 200), Size = UDim2.new(1, 0, 0, 40), TextSize = 17, TextWrapped = true, TextColor3 = COLORS.muted, TextYAlignment = Enum.TextYAlignment.Top, Parent = cratesContent })
local crateCoinsButton = button({
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 0, 1, -4),
	Size = UDim2.new(0.5, -6, 0, 56),
	Text = "Open: " .. Format.Number(Config.CrateCoinCost) .. " coins",
	Parent = cratesContent,
}, function()
	say(request("OpenCrate"))
end)
local crateProduct = nil
for _, product in Config.Products do
	if product.crate then
		crateProduct = product
	end
end
local crateRobuxButton = button({
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, 0, 1, -4),
	Size = UDim2.new(0.5, -6, 0, 56),
	BackgroundColor3 = COLORS.robux,
	Text = "Open: R$ " .. (crateProduct and crateProduct.price or "?"),
	Parent = cratesContent,
}, function()
	if not crateProduct or crateProduct.id == 0 then
		toast("This product isn't set up yet (add its ID in Config).", "bad")
	else
		MarketplaceService:PromptProductPurchase(player, crateProduct.id)
	end
end)

-- Odds are shown before purchase, as Roblox requires for paid random items.
do
	local lines = { "<b>Every crate has one balloon skin. Odds:</b>" }
	for _, rarity in Config.Rarities do
		local names = {}
		for _, skin in Config.Skins do
			if skin.rarity == table.find(Config.Rarities, rarity) and skin.id ~= "Party" then
				table.insert(names, skin.name)
			end
		end
		table.insert(lines, string.format(
			'<font color="#%s">%s %s%%</font>: %s',
			rarity.color:ToHex(),
			rarity.name,
			tostring(rarity.odds),
			table.concat(names, ", ")
		))
	end
	table.insert(lines, "Odds are before the guarantee below, which only improves them. Duplicates give coins back. Skins are cosmetic only.")
	oddsText.Text = table.concat(lines, "\n")
end

-- Skins -----------------------------------------------------------------
local skinsContent = createPanel("Skins", "Balloon Skins")
local skinsScroll = scroller(skinsContent, make("UIGridLayout", {
	CellSize = UDim2.fromOffset(150, 110),
	CellPadding = UDim2.fromOffset(8, 8),
	SortOrder = Enum.SortOrder.LayoutOrder,
}))
local skinCells = {}
for order, skin in Config.Skins do
	local rarity = Config.Rarities[skin.rarity]
	local cell = make("TextButton", {
		Text = "",
		BackgroundColor3 = COLORS.card,
		LayoutOrder = order,
		AutoButtonColor = true,
		Parent = skinsScroll,
	}, { corner(10) })
	local outline = make("UIStroke", { Color = rarity.color, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = cell })
	-- A little swatch of the skin's colors
	for i = 1, 3 do
		local color = Config.SkinLook(skin.id, i, 3)
		make("Frame", {
			Position = UDim2.new(0, 14 + (i - 1) * 42, 0, 10),
			Size = UDim2.fromOffset(34, 40),
			BackgroundColor3 = color,
			Parent = cell,
		}, { make("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	end
	label({ Position = UDim2.fromOffset(6, 54), Size = UDim2.new(1, -12, 0, 22), TextXAlignment = Enum.TextXAlignment.Center, TextSize = 17, TextColor3 = rarity.color, Text = skin.name, Parent = cell })
	local status = label({ Position = UDim2.fromOffset(6, 80), Size = UDim2.new(1, -12, 0, 20), TextXAlignment = Enum.TextXAlignment.Center, TextSize = 14, Text = "", Parent = cell })
	cell.Activated:Connect(function()
		if state and table.find(state.Skins, skin.id) then
			say(request("EquipSkin", skin.id))
		else
			toast("Get this skin from a Mystery Crate or the Daily Shop.", "bad")
		end
	end)
	skinCells[skin.id] = { cell = cell, status = status, outline = outline }
end

-- Daily Shop ------------------------------------------------------------
local shopContent = createPanel("Shop", "Daily Shop")
make("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = shopContent })
local offerRows = {}
for i = 1, Config.ShopOffers do
	local row = make("Frame", { Size = UDim2.new(1, 0, 0, 70), BackgroundColor3 = COLORS.card, LayoutOrder = i, Parent = shopContent }, { corner(12) })
	local name = label({ Position = UDim2.fromOffset(14, 6), Size = UDim2.new(1, -200, 0, 30), TextSize = 22, Parent = row })
	local rarityLabel = label({ Position = UDim2.fromOffset(14, 38), Size = UDim2.new(1, -200, 0, 22), TextSize = 16, Parent = row })
	local buy = button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(170, 46), Text = "", Parent = row }, function()
		say(request("BuyOffer", i))
	end)
	offerRows[i] = { row = row, name = name, rarity = rarityLabel, buy = buy }
end
local rerollProduct = nil
for _, product in Config.Products do
	if product.reroll then
		rerollProduct = product
	end
end
local rerollRow = make("Frame", { Size = UDim2.new(1, 0, 0, 56), BackgroundTransparency = 1, LayoutOrder = 10, Parent = shopContent })
local rerollButton = button({ Size = UDim2.new(0.5, -6, 1, 0), BackgroundColor3 = Color3.fromRGB(150, 90, 255), Text = "Reroll", Parent = rerollRow }, function()
	say(request("RerollShop"))
end)
button({
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.fromScale(1, 0),
	Size = UDim2.new(0.5, -6, 1, 0),
	BackgroundColor3 = COLORS.robux,
	Text = "Reroll: R$ " .. (rerollProduct and rerollProduct.price or "?"),
	Parent = rerollRow,
}, function()
	if not rerollProduct or rerollProduct.id == 0 then
		toast("This product isn't set up yet (add its ID in Config).", "bad")
	else
		MarketplaceService:PromptProductPurchase(player, rerollProduct.id)
	end
end)

-- Robux store -------------------------------------------------------------
local storeContent = createPanel("Store", "Store")
local storeScroll = scroller(storeContent, make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }))
local passButtons = {}

local function storeRow(order: number, item, infoType: Enum.InfoType, onBuy)
	local row = make("Frame", { Size = UDim2.new(1, -10, 0, 76), BackgroundColor3 = COLORS.card, LayoutOrder = order, Parent = storeScroll }, { corner(12) })
	label({ Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -150, 0, 28), TextSize = 22, Text = item.name, Parent = row })
	label({ Position = UDim2.fromOffset(12, 34), Size = UDim2.new(1, -150, 0, 36), TextSize = 16, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = COLORS.muted, Text = item.description, Parent = row })
	local buy = button({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(120, 44),
		BackgroundColor3 = item.id ~= 0 and COLORS.robux or COLORS.disabled,
		Text = "R$ " .. item.price,
		Parent = row,
	}, onBuy)
	if item.id ~= 0 then
		task.spawn(function()
			local ok, info = pcall(MarketplaceService.GetProductInfo, MarketplaceService, item.id, infoType)
			if ok and info and info.PriceInRobux and buy.Text ~= "Owned" then
				buy.Text = "R$ " .. info.PriceInRobux
			end
		end)
	end
	return buy
end

local order = 0
for _, pass in Config.GamePasses do
	order += 1
	passButtons[pass.key] = storeRow(order, pass, Enum.InfoType.GamePass, function()
		if pass.id == 0 then
			toast("This pass isn't set up yet (add its ID in Config).", "bad")
		elseif not (state and state.Passes[pass.key]) then
			MarketplaceService:PromptGamePassPurchase(player, pass.id)
		end
	end)
end
for _, product in Config.Products do
	if product.coins then
		order += 1
		local item = table.clone(product)
		item.description = product.description .. " (" .. Format.Number(product.coins) .. "+ coins, more with better pumps)"
		storeRow(order, item, Enum.InfoType.Product, function()
			if product.id == 0 then
				toast("This product isn't set up yet (add its ID in Config).", "bad")
			else
				MarketplaceService:PromptProductPurchase(player, product.id)
			end
		end)
	end
end

----------------------------------------------------------------------
-- Side menu
----------------------------------------------------------------------
local menu = scaleRoot(make("Frame", {
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 12, 0.5, 40),
	Size = UDim2.fromOffset(150, 360),
	BackgroundTransparency = 1,
	Parent = gui,
}, { make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) }))

local menuItems = {
	{ text = "Fly Home", color = Color3.fromRGB(255, 90, 110), action = function()
		say(request("GoHome"))
	end },
	{ text = "Upgrades", color = COLORS.accent, panel = "Upgrades" },
	{ text = "Crates", color = Color3.fromRGB(190, 90, 255), panel = "Crates" },
	{ text = "Skins", color = Color3.fromRGB(60, 150, 255), panel = "Skins" },
	{ text = "Daily Shop", color = Color3.fromRGB(255, 180, 40), panel = "Shop" },
	{ text = "R$ Store", color = COLORS.robux, panel = "Store" },
}
local menuButtons = {}
for i, item in menuItems do
	menuButtons[item.panel or item.text] = button({
		Size = UDim2.fromOffset(150, 48),
		BackgroundColor3 = item.color,
		Text = item.text,
		LayoutOrder = i,
		Parent = menu,
	}, function()
		if item.panel then
			togglePanel(item.panel)
		else
			item.action()
		end
	end)
end

----------------------------------------------------------------------
-- Crate reveal popup
----------------------------------------------------------------------
local reveal = scaleRoot(make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.45),
	Size = UDim2.fromOffset(420, 220),
	BackgroundColor3 = COLORS.panel,
	Visible = false,
	ZIndex = 10,
	Parent = gui,
}, { corner(18), stroke(5) }))
local revealRarity = label({ Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 36), TextXAlignment = Enum.TextXAlignment.Center, TextSize = 30, ZIndex = 11, Parent = reveal })
local revealName = label({ Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 0, 56), TextXAlignment = Enum.TextXAlignment.Center, TextSize = 48, ZIndex = 11, Parent = reveal })
local revealNote = label({ Position = UDim2.fromOffset(0, 126), Size = UDim2.new(1, 0, 0, 28), TextXAlignment = Enum.TextXAlignment.Center, TextSize = 20, TextColor3 = COLORS.muted, ZIndex = 11, Parent = reveal })
local revealToken = 0

RevealEvent.OnClientEvent:Connect(function(skinId, rarityIndex, isNew, refund)
	local skin = Config.SkinsById[skinId]
	local rarity = Config.Rarities[rarityIndex]
	if not skin or not rarity then
		return
	end
	revealToken += 1
	local token = revealToken
	reveal.Visible = true
	reveal:FindFirstChildOfClass("UIStroke").Color = rarity.color
	revealRarity.Text = rarity.name .. "!"
	revealRarity.TextColor3 = rarity.color
	revealName.Text = skin.name
	revealName.TextColor3 = rarity.color
	revealNote.Text = if isNew then "New skin! Equip it in Skins." else "Duplicate: +" .. Format.Number(refund) .. " coins"
	pop(reveal)
	task.delay(3, function()
		if token == revealToken then
			reveal.Visible = false
		end
	end)
end)

----------------------------------------------------------------------
-- Render
----------------------------------------------------------------------
local function render(s)
	coinsLabel.Text = "Coins: " .. Format.Number(s.Coins)
	balloonsLabel.Text = "Island: " .. Format.Number(s.Balloons) .. " balloons (" .. s.Height .. " studs up)"
	carryLabel.Text = (s.Stolen > 0 and "Carrying STOLEN " or "Carrying ") .. s.Carry .. " / " .. s.Capacity
	carryLabel.TextColor3 = s.Stolen > 0 and COLORS.bad or COLORS.text
	TweenService:Create(barFill, TweenInfo.new(0.15), { Size = UDim2.fromScale(math.clamp(s.Carry / math.max(1, s.Capacity), 0, 1), 1) }):Play()
	pumpLabel.Text = "Pump: +" .. s.PumpRate .. " balloons / min"

	if s.Heists > 0 or s.Balloons > 150 then
		hint.Visible = false
	elseif s.Carry >= s.Capacity then
		hint.Text = "Hands full! Press Fly Home, then tie your balloons to the post."
	elseif s.Coins >= Config.Hands[2].cost and s.HandsLevel == 1 then
		hint.Text = "Open Upgrades and get a Basket to carry more!"
	end

	-- Upgrades
	local pump, nextPump = Config.Pumps[s.PumpLevel], Config.Pumps[s.PumpLevel + 1]
	pumpTitle.Text = "Pump: " .. pump.name
	if nextPump then
		pumpDetail.Text = "Makes balloons for your island, even while you're away. Next: " .. nextPump.name .. " (" .. pump.rate .. " -> " .. nextPump.rate .. " / min)"
		setBuy(pumpBuy, s.Coins >= nextPump.cost, Format.Number(nextPump.cost) .. " coins")
	else
		pumpDetail.Text = "The best pump there is!"
		setBuy(pumpBuy, false, "MAX")
	end
	local hands, nextHands = Config.Hands[s.HandsLevel], Config.Hands[s.HandsLevel + 1]
	handsTitle.Text = "Carry: " .. hands.name
	if nextHands then
		handsDetail.Text = "How many balloons you can carry at once. Next: " .. nextHands.name .. " (" .. hands.capacity .. " -> " .. nextHands.capacity .. ")"
		setBuy(handsBuy, s.Coins >= nextHands.cost, Format.Number(nextHands.cost) .. " coins")
	else
		handsDetail.Text = "You can carry the most!"
		setBuy(handsBuy, false, "MAX")
	end

	-- Crates (hidden for players where paid random items are restricted)
	menuButtons.Crates.Visible = not s.CratesRestricted
	if s.CratesRestricted and openPanelName == "Crates" then
		togglePanel("Crates")
	end
	setBuy(crateCoinsButton, s.Coins >= Config.CrateCoinCost, "Open: " .. Format.Number(Config.CrateCoinCost) .. " coins", COLORS.accent)
	local untilPity = Config.CratePity - s.CratesSincePity
	pityText.Text = "Epic or better guaranteed within " .. untilPity .. " more crate" .. (untilPity == 1 and "" or "s") .. "."
	crateRobuxButton.Visible = crateProduct ~= nil

	-- Skins
	for skinId, cellInfo in skinCells do
		local owned = table.find(s.Skins, skinId) ~= nil
		cellInfo.cell.BackgroundColor3 = owned and COLORS.card or COLORS.stroke
		cellInfo.status.Text = if s.EquippedSkin == skinId then "EQUIPPED" elseif owned then "Tap to equip" else "Locked"
		cellInfo.status.TextColor3 = s.EquippedSkin == skinId and COLORS.good or COLORS.muted
		cellInfo.outline.Thickness = s.EquippedSkin == skinId and 4 or 2
	end

	-- Daily Shop
	for i, rowInfo in offerRows do
		local skinId = s.ShopOffers[i]
		local skin = skinId and Config.SkinsById[skinId]
		rowInfo.row.Visible = skin ~= nil
		if skin then
			local rarity = Config.Rarities[skin.rarity]
			rowInfo.name.Text = skin.name
			rowInfo.name.TextColor3 = rarity.color
			rowInfo.rarity.Text = rarity.name
			rowInfo.rarity.TextColor3 = rarity.color
			local price = rarity.shopPrice
			if table.find(s.Skins, skinId) then
				setBuy(rowInfo.buy, false, "Owned")
			else
				setBuy(rowInfo.buy, s.Coins >= price, Format.Number(price) .. " coins")
			end
		end
	end
	rerollButton.Text = s.FreeReroll and "Reroll (free today)" or ("Reroll: " .. Config.ShopRerollCost .. " coins")

	-- Store
	for key, b in passButtons do
		if s.Passes[key] then
			b.Text = "Owned"
			b.BackgroundColor3 = COLORS.disabled
		end
	end
end

StateEvent.OnClientEvent:Connect(function(s)
	state = s
	render(s)
end)
NotifyEvent.OnClientEvent:Connect(toast)

local function updateScale()
	local camera = workspace.CurrentCamera
	if camera then
		screenScale = math.clamp(camera.ViewportSize.Y / 850, 0.55, 1.15)
		for _, scale in scaledRoots do
			scale.Scale = screenScale
		end
	end
end
updateScale()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
end

StateEvent:FireServer()
