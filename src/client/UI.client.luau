-- All UI is built in code so it lives in git. Restyle it here.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Format = require(Shared:WaitForChild("Format"))
local Stats = require(Shared:WaitForChild("Stats"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local StateEvent = Remotes:WaitForChild("State")
local NotifyEvent = Remotes:WaitForChild("Notify")
local RequestFunction = Remotes:WaitForChild("Request")

local COLORS = {
	panel = Color3.fromRGB(34, 28, 48),
	card = Color3.fromRGB(52, 44, 72),
	stroke = Color3.fromRGB(20, 16, 30),
	text = Color3.fromRGB(255, 255, 255),
	muted = Color3.fromRGB(190, 180, 210),
	gold = Color3.fromRGB(255, 205, 60),
	ore = Color3.fromRGB(255, 140, 60),
	good = Color3.fromRGB(70, 200, 110),
	bad = Color3.fromRGB(230, 70, 70),
	robux = Color3.fromRGB(40, 170, 90),
	accent = Color3.fromRGB(255, 120, 50),
	disabled = Color3.fromRGB(90, 85, 100),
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
	return make("UIStroke", {
		Color = COLORS.stroke,
		Thickness = thickness or 3,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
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
	local defaults = {
		BackgroundColor3 = COLORS.accent,
		Font = FONT,
		TextColor3 = COLORS.text,
		TextSize = 22,
		AutoButtonColor = true,
	}
	for k, v in props do
		defaults[k] = v
	end
	local b = make("TextButton", defaults, { corner(10), stroke(3) })
	make("UIStroke", {
		Color = COLORS.stroke,
		Thickness = 1.5,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
		Parent = b,
	})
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

----------------------------------------------------------------------
-- Root
----------------------------------------------------------------------
local gui = make("ScreenGui", {
	Name = "HUD",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})


----------------------------------------------------------------------
-- Stats (top left)
----------------------------------------------------------------------
local statsFrame = scaleRoot(make("Frame", {
	Position = UDim2.fromOffset(12, 12),
	Size = UDim2.fromOffset(280, 136),
	BackgroundColor3 = COLORS.panel,
	BackgroundTransparency = 0.1,
	Parent = gui,
}, { corner(14), stroke(3) }))

local coinsLabel = label({
	Position = UDim2.fromOffset(14, 8),
	Size = UDim2.new(1, -28, 0, 34),
	TextSize = 30,
	TextColor3 = COLORS.gold,
	Text = "Likes: 0",
	Parent = statsFrame,
})
local oreLabel = label({
	Position = UDim2.fromOffset(14, 44),
	Size = UDim2.new(1, -28, 0, 24),
	TextColor3 = COLORS.ore,
	Text = "Memes: 0 / 40",
	Parent = statsFrame,
})
local barBack = make("Frame", {
	Position = UDim2.fromOffset(14, 72),
	Size = UDim2.new(1, -28, 0, 16),
	BackgroundColor3 = COLORS.stroke,
	Parent = statsFrame,
}, { corner(8) })
local barFill = make("Frame", {
	Size = UDim2.fromScale(0, 1),
	BackgroundColor3 = COLORS.ore,
	Parent = barBack,
}, { corner(8) })
local multLabel = label({
	Position = UDim2.fromOffset(14, 96),
	Size = UDim2.new(1, -28, 0, 28),
	TextSize = 18,
	TextColor3 = COLORS.muted,
	Text = "x1 multiplier",
	Parent = statsFrame,
})

local hint = label({
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 12),
	Size = UDim2.fromOffset(600, 30),
	TextXAlignment = Enum.TextXAlignment.Center,
	TextSize = 22,
	Text = "Click to mine memes, then step on the green POST pad!",
	Parent = gui,
})
scaleRoot(hint)

----------------------------------------------------------------------
-- Toasts (bottom center)
----------------------------------------------------------------------
local toastHolder = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -110),
	Size = UDim2.fromOffset(520, 220),
	BackgroundTransparency = 1,
	Parent = gui,
}, {
	make("UIListLayout", {
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})
scaleRoot(toastHolder)
local toastOrder = 0

local function toast(text: string, kind: string?)
	local color = COLORS.text
	if kind == "good" then
		color = COLORS.good
	elseif kind == "bad" then
		color = COLORS.bad
	elseif kind and string.sub(kind, 1, 5) == "meme:" then
		local rarity = Config.Rarities[tonumber(string.sub(kind, 6)) or 1]
		color = rarity and rarity.color or color
	end
	toastOrder += 1
	local t = label({
		Size = UDim2.fromOffset(520, 30),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextSize = 24,
		TextColor3 = color,
		Text = text,
		LayoutOrder = toastOrder,
		Parent = toastHolder,
	})
	pop(t)
	task.delay(2.5, function()
		local fade = TweenService:Create(t, TweenInfo.new(0.5), { TextTransparency = 1 })
		local s = t:FindFirstChildOfClass("UIStroke")
		if s then
			TweenService:Create(s, TweenInfo.new(0.5), { Transparency = 1 }):Play()
		end
		fade:Play()
		fade.Completed:Wait()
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

-- Floating numbers: "+N" at the cursor when memes are mined, "+N Likes" on posting.
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local function floatText(text: string, color: Color3, textSize: number, position: UDim2, rise: number)
	local l = label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = position,
		Size = UDim2.fromOffset(320, textSize + 10),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextSize = textSize,
		TextColor3 = color,
		Text = text,
		Parent = gui,
	})
	pop(l)
	local info = TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(l, info, { Position = position - UDim2.fromOffset(0, rise), TextTransparency = 1 }):Play()
	local outline = l:FindFirstChildOfClass("UIStroke")
	if outline then
		TweenService:Create(outline, info, { Transparency = 1 }):Play()
	end
	task.delay(0.95, function()
		l:Destroy()
	end)
end

local function floatGain(amount: number)
	-- At the cursor on PC; mid-screen on touch devices.
	local position = UDim2.new(0.5, math.random(-60, 60), 0.5, math.random(-20, 20))
	if UserInputService.MouseEnabled then
		local mouse = UserInputService:GetMouseLocation() - GuiService:GetGuiInset()
		position = UDim2.fromOffset(mouse.X + math.random(-20, 20), mouse.Y - 20)
	end
	floatText("+" .. Format.Number(amount), COLORS.ore, 30, position, 70)
end

local function floatLikes(amount: number)
	floatText("+" .. Format.Number(amount) .. " Likes", COLORS.gold, 46, UDim2.fromScale(0.5, 0.42), 110)
end

-- Meme of the Hour banner (top center, under the hint)
local featuredBanner = label({
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 46),
	Size = UDim2.fromOffset(640, 28),
	TextXAlignment = Enum.TextXAlignment.Center,
	TextSize = 22,
	TextColor3 = COLORS.gold,
	Text = "",
	Visible = false,
	Parent = gui,
})
scaleRoot(featuredBanner)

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
		Size = UDim2.fromOffset(500, 400),
		BackgroundColor3 = COLORS.panel,
		Visible = false,
		Parent = gui,
	}, { corner(16), stroke(4) })
	scaleRoot(panel)
	label({
		Position = UDim2.fromOffset(18, 10),
		Size = UDim2.new(1, -80, 0, 40),
		TextSize = 32,
		Text = title,
		Parent = panel,
	})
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
	local content = make("Frame", {
		Position = UDim2.fromOffset(14, 60),
		Size = UDim2.new(1, -28, 1, -74),
		BackgroundTransparency = 1,
		Parent = panel,
	})
	panels[name] = panel
	return content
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

local state = nil

local function request(action: string)
	local ok, result = pcall(RequestFunction.InvokeServer, RequestFunction, action)
	if ok and type(result) == "table" and result.message then
		toast(result.message, result.ok and "good" or "bad")
	end
end

-- Shop
local shopContent = createPanel("Shop", "Upgrades")
make("UIListLayout", { Padding = UDim.new(0, 12), Parent = shopContent })

local function upgradeCard(order: number, onBuy)
	local card = make("Frame", {
		Size = UDim2.new(1, 0, 0, 150),
		BackgroundColor3 = COLORS.card,
		LayoutOrder = order,
		Parent = shopContent,
	}, { corner(12) })
	local title = label({ Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 30), TextSize = 24, Parent = card })
	local detail = label({
		Position = UDim2.fromOffset(14, 40),
		Size = UDim2.new(1, -28, 0, 50),
		TextSize = 18,
		TextColor3 = COLORS.muted,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		Parent = card,
	})
	local buy = button({
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -12, 1, -12),
		Size = UDim2.fromOffset(180, 44),
		Text = "Buy",
		Parent = card,
	}, onBuy)
	return title, detail, buy
end

local pickTitle, pickDetail, pickBuy = upgradeCard(1, function()
	request("BuyPickaxe")
end)
local packTitle, packDetail, packBuy = upgradeCard(2, function()
	request("BuyBackpack")
end)

-- Rebirth
local rebirthContent = createPanel("Rebirth", "Rebirth")
local rebirthText = label({
	Size = UDim2.new(1, 0, 0, 200),
	TextWrapped = true,
	TextYAlignment = Enum.TextYAlignment.Top,
	TextSize = 22,
	Parent = rebirthContent,
})
local rebirthButton = button({
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -6),
	Size = UDim2.fromOffset(260, 56),
	BackgroundColor3 = Color3.fromRGB(150, 80, 255),
	TextSize = 26,
	Text = "Rebirth",
	Parent = rebirthContent,
}, function()
	request("Rebirth")
end)

-- Meme collection
local petsContent = createPanel("Memes", "Meme Collection")
local petsInfo = label({ Size = UDim2.new(1, 0, 0, 24), TextSize = 18, TextColor3 = COLORS.muted, Parent = petsContent })
local petsScroll = make("ScrollingFrame", {
	Position = UDim2.fromOffset(0, 30),
	Size = UDim2.new(1, 0, 1, -30),
	BackgroundTransparency = 1,
	ScrollBarThickness = 6,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	Parent = petsContent,
}, {
	make("UIGridLayout", {
		CellSize = UDim2.fromOffset(140, 130),
		CellPadding = UDim2.fromOffset(8, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})

-- Store (Robux)
local storeContent = createPanel("Store", "Store")
local storeScroll = make("ScrollingFrame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	ScrollBarThickness = 6,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	Parent = storeContent,
}, { make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })

local passButtons = {}

local function storeRow(order: number, item, infoType: Enum.InfoType, onBuy)
	local row = make("Frame", {
		Size = UDim2.new(1, -10, 0, 76),
		BackgroundColor3 = COLORS.card,
		LayoutOrder = order,
		Parent = storeScroll,
	}, { corner(12) })
	label({ Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -150, 0, 28), TextSize = 22, Text = item.name, Parent = row })
	label({
		Position = UDim2.fromOffset(12, 34),
		Size = UDim2.new(1, -150, 0, 36),
		TextSize = 16,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextColor3 = COLORS.muted,
		Text = item.description,
		Parent = row,
	})
	local buy = button({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(120, 44),
		BackgroundColor3 = item.id ~= 0 and COLORS.robux or COLORS.disabled,
		Text = "R$ " .. item.price,
		Parent = row,
	}, onBuy)
	-- Show the real price from Roblox once the item exists.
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
	order += 1
	local item = table.clone(product)
	item.description = product.description .. " (" .. Format.Number(product.coins) .. "+ likes)"
	storeRow(order, item, Enum.InfoType.Product, function()
		if product.id == 0 then
			toast("This product isn't set up yet (add its ID in Config).", "bad")
		else
			MarketplaceService:PromptProductPurchase(player, product.id)
		end
	end)
end

----------------------------------------------------------------------
-- Side menu
----------------------------------------------------------------------
local menu = make("Frame", {
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 12, 0.5, 20),
	Size = UDim2.fromOffset(150, 240),
	BackgroundTransparency = 1,
	Parent = gui,
}, { make("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }) })
scaleRoot(menu)

local menuItems = {
	{ name = "Shop", text = "Upgrades", color = COLORS.accent },
	{ name = "Rebirth", text = "Rebirth", color = Color3.fromRGB(150, 80, 255) },
	{ name = "Memes", text = "Memes", color = Color3.fromRGB(60, 150, 255) },
	{ name = "Store", text = "R$ Store", color = COLORS.robux },
}
for i, item in menuItems do
	button({
		Size = UDim2.fromOffset(150, 50),
		BackgroundColor3 = item.color,
		Text = item.text,
		LayoutOrder = i,
		Parent = menu,
	}, function()
		togglePanel(item.name)
	end)
end

----------------------------------------------------------------------
-- Render
----------------------------------------------------------------------
local function setBuyButton(b: TextButton, canAfford: boolean, text: string)
	b.Text = text
	b.BackgroundColor3 = canAfford and COLORS.good or COLORS.disabled
end

local renderedKey = ""

local function renderCollection(s)
	local featured = s.Featured and s.Featured.name
	local key = #s.Collection .. "|" .. tostring(featured)
	if key == renderedKey then
		return
	end
	renderedKey = key
	for _, child in petsScroll:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	for i, meme in Stats.SortedCollection(s.Collection, featured) do
		local rarity = Config.Rarities[meme.r] or Config.Rarities[1]
		local equipped = i <= Config.MaxEquippedMemes
		local cell = make("Frame", {
			BackgroundColor3 = COLORS.card,
			LayoutOrder = i,
			Parent = petsScroll,
		}, {
			corner(10),
			make("UIStroke", { Color = rarity.color, Thickness = equipped and 3 or 1.5 }),
		})
		local imageId = Config.MemeImages[meme.n]
		local textTop = 6
		if imageId then
			make("ImageLabel", {
				Position = UDim2.fromOffset(6, 6),
				Size = UDim2.new(1, -12, 0, 56),
				BackgroundTransparency = 1,
				ScaleType = Enum.ScaleType.Fit,
				Image = "rbxassetid://" .. imageId,
				Parent = cell,
			})
			textTop = 62
		end
		label({
			Position = UDim2.fromOffset(6, textTop),
			Size = UDim2.new(1, -12, 0, imageId and 24 or 64),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextWrapped = true,
			TextScaled = true,
			TextColor3 = rarity.color,
			Text = '"' .. meme.n .. '"',
			Parent = cell,
		}, { make("UITextSizeConstraint", { MaxTextSize = 18 }) })
		label({
			Position = UDim2.new(0, 6, 1, -50),
			Size = UDim2.new(1, -12, 0, 20),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextSize = 15,
			Text = (meme.n == featured and "HOT " or "") .. rarity.name .. "  +" .. math.floor(Stats.MemeBonus(meme, featured) * 100 + 0.5) .. "%",
			Parent = cell,
		})
		if equipped then
			label({
				Position = UDim2.new(0, 6, 1, -26),
				Size = UDim2.new(1, -12, 0, 18),
				TextXAlignment = Enum.TextXAlignment.Center,
				TextSize = 13,
				TextColor3 = COLORS.good,
				Text = "EQUIPPED",
				Parent = cell,
			})
		end
	end
end

local function render(s)
	coinsLabel.Text = "Likes: " .. Format.Number(s.Coins)
	oreLabel.Text = "Memes: " .. Format.Number(s.Ore) .. " / " .. Format.Number(s.Capacity)
	local fill = math.clamp(s.Ore / math.max(1, s.Capacity), 0, 1)
	TweenService:Create(barFill, TweenInfo.new(0.15), { Size = UDim2.fromScale(fill, 1) }):Play()
	barFill.BackgroundColor3 = fill >= 1 and COLORS.bad or COLORS.ore
	multLabel.Text = Format.Multiplier(s.Multiplier) .. " multiplier  |  " .. s.Rebirths .. " rebirths"

	if s.Rebirths > 0 or s.TotalOre > 2000 then
		hint.Visible = false
	elseif s.Ore >= s.Capacity then
		hint.Text = "Camera roll full! Step on the green POST pad."
	elseif s.Coins >= 100 then
		hint.Text = "Open Upgrades to get a better tool and more storage!"
	end

	-- Shop
	local currentPick = Config.Pickaxes[s.PickaxeLevel]
	local nextPick = Config.Pickaxes[s.PickaxeLevel + 1]
	pickTitle.Text = "Tool: " .. currentPick.name
	if nextPick then
		pickDetail.Text = "Next: " .. nextPick.name .. ", power " .. currentPick.power .. " -> " .. nextPick.power
		setBuyButton(pickBuy, s.Coins >= nextPick.cost, Format.Number(nextPick.cost) .. " likes")
	else
		pickDetail.Text = "Power " .. currentPick.power .. ". You have the best tool!"
		setBuyButton(pickBuy, false, "MAX")
	end

	local currentPack = Config.Backpacks[s.BackpackLevel]
	local nextPack = Config.Backpacks[s.BackpackLevel + 1]
	packTitle.Text = "Storage: " .. currentPack.name
	if nextPack then
		local nextCapacity = Stats.Capacity({ BackpackLevel = s.BackpackLevel + 1 }, s.Passes.MegaBackpack)
		packDetail.Text = "Next: " .. nextPack.name .. ", holds " .. Format.Number(s.Capacity) .. " -> " .. Format.Number(nextCapacity)
		setBuyButton(packBuy, s.Coins >= nextPack.cost, Format.Number(nextPack.cost) .. " likes")
	else
		packDetail.Text = "Holds " .. Format.Number(s.Capacity) .. ". You have the most storage!"
		setBuyButton(packBuy, false, "MAX")
	end

	-- Rebirth
	local cost = Config.RebirthCost(s.Rebirths)
	rebirthText.Text = string.format(
		"Rebirthing resets your likes, memes, tool and storage, but you keep your meme collection.\n\nRebirth multiplier: %s -> %s\n\nCost: %s likes",
		Format.Multiplier(Config.RebirthMultiplier(s.Rebirths)),
		Format.Multiplier(Config.RebirthMultiplier(s.Rebirths + 1)),
		Format.Number(cost)
	)
	setBuyButton(rebirthButton, s.Coins >= cost, "Rebirth")
	if s.Coins >= cost then
		rebirthButton.BackgroundColor3 = Color3.fromRGB(150, 80, 255)
	end

	-- Collection
	petsInfo.Text = string.format(
		"%d / %d memes. Best %d equipped. %s",
		#s.Collection,
		Config.MaxCollection,
		Config.MaxEquippedMemes,
		s.FeedLive and "Live from the internet!" or "Offline meme list."
	)
	renderCollection(s)

	-- Store
	for key, b in passButtons do
		if s.Passes[key] then
			b.Text = "Owned"
			b.BackgroundColor3 = COLORS.disabled
		end
	end
end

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

local last = nil
StateEvent.OnClientEvent:Connect(function(s)
	if last and s.Ore > last.Ore then
		floatGain(s.Ore - last.Ore)
	end
	if last and s.Coins > last.Coins and s.Ore == 0 and last.Ore > 0 then
		floatLikes(s.Coins - last.Coins)
	end
	last = s
	state = s
	render(s)
end)

-- Banner countdown
task.spawn(function()
	while true do
		local featured = state and state.Featured
		if featured then
			local left = math.max(0, math.floor(featured.endsAt - workspace:GetServerTimeNow()))
			featuredBanner.Text = string.format(
				'MEME OF THE HOUR: "%s"  (%dx boost, %d:%02d left)',
				featured.name,
				Config.FeaturedBoost,
				left // 60,
				left % 60
			)
			featuredBanner.Visible = true
		else
			featuredBanner.Visible = false
		end
		task.wait(1)
	end
end)

NotifyEvent.OnClientEvent:Connect(toast)

-- Ask for our state in case the first push happened before this script loaded.
StateEvent:FireServer()
