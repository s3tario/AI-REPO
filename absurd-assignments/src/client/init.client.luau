-- Absurd Assignments: client UI and input.
-- Builds every screen in code: status bar, assignment scroll, countdown,
-- host speech, results, episode standings, toasts and the Drop button.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)

local player = Players.LocalPlayer

local PARCHMENT = Color3.fromRGB(246, 234, 204)
local INK = Color3.fromRGB(62, 42, 30)
local GOLD = Color3.fromRGB(230, 180, 60)
local VELVET = Color3.fromRGB(110, 28, 48)
local PANEL = Color3.fromRGB(28, 24, 36)

---------------------------------------------------------------------------
-- Tiny UI helpers
---------------------------------------------------------------------------

local function make(className: string, props: { [string]: any }, children: { Instance }?): any
	local inst = Instance.new(className)
	local parent = props.Parent
	for key, value in props do
		if key ~= "Parent" then
			(inst :: any)[key] = value
		end
	end
	if children then
		for _, child in children do
			child.Parent = inst
		end
	end
	inst.Parent = parent
	return inst
end

local function corner(radius: number): UICorner
	return make("UICorner", { CornerRadius = UDim.new(0, radius) })
end

local function stroke(color: Color3, thickness: number): UIStroke
	return make("UIStroke", { Color = color, Thickness = thickness, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

local function padding(px: number): UIPadding
	return make("UIPadding", {
		PaddingTop = UDim.new(0, px),
		PaddingBottom = UDim.new(0, px),
		PaddingLeft = UDim.new(0, px),
		PaddingRight = UDim.new(0, px),
	})
end

local function label(props: { [string]: any }): TextLabel
	local defaults = {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		TextColor3 = Color3.new(1, 1, 1),
		TextWrapped = true,
		TextScaled = false,
		TextSize = 18,
	}
	for key, value in props do
		defaults[key] = value
	end
	return make("TextLabel", defaults)
end

local function fadeIn(frame: GuiObject)
	frame.Visible = true
	local scale = frame:FindFirstChildOfClass("UIScale") or make("UIScale", { Parent = frame })
	scale.Scale = 0.85
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

---------------------------------------------------------------------------
-- Screen
---------------------------------------------------------------------------

local gui = make("ScreenGui", {
	Name = "AbsurdUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})

-- Status bar (top centre)
local statusBar = make("Frame", {
	Name = "Status",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 8),
	Size = UDim2.fromOffset(440, 44),
	BackgroundColor3 = PANEL,
	BackgroundTransparency = 0.15,
	Parent = gui,
}, { corner(12), stroke(GOLD, 2) })
local statusText = label({
	Size = UDim2.new(1, -90, 1, 0),
	Position = UDim2.fromOffset(14, 0),
	Font = Enum.Font.FredokaOne,
	TextSize = 20,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd,
	TextWrapped = false,
	Text = Config.GameName,
	Parent = statusBar,
})
local timerText = label({
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -12, 0, 0),
	Size = UDim2.new(0, 72, 1, 0),
	Font = Enum.Font.FredokaOne,
	TextSize = 24,
	TextColor3 = GOLD,
	TextXAlignment = Enum.TextXAlignment.Right,
	Text = "",
	Parent = statusBar,
})

-- Assignment scroll (centre)
local scroll = make("Frame", {
	Name = "Scroll",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.45),
	Size = UDim2.fromOffset(520, 340),
	BackgroundColor3 = PARCHMENT,
	Visible = false,
	Parent = gui,
}, { corner(10), stroke(Color3.fromRGB(150, 110, 60), 4), padding(22) })
make("UISizeConstraint", { MaxSize = Vector2.new(560, 380), Parent = scroll })
-- Wooden rollers on the top and bottom edge, so it reads as a scroll.
for _, y in { 0, 1 } do
	make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, y, y == 0 and -22 or 22),
		Size = UDim2.new(1, 60, 0, 18),
		BackgroundColor3 = Color3.fromRGB(120, 75, 40),
		Parent = scroll,
	}, { corner(9) })
end
local scrollHeader = label({
	Size = UDim2.new(1, 0, 0, 20),
	Font = Enum.Font.GothamBold,
	TextSize = 14,
	TextColor3 = Color3.fromRGB(140, 100, 60),
	Text = "",
	Parent = scroll,
})
local scrollTitle = label({
	Position = UDim2.fromOffset(0, 22),
	Size = UDim2.new(1, 0, 0, 44),
	Font = Enum.Font.FredokaOne,
	TextSize = 34,
	TextColor3 = VELVET,
	Text = "",
	Parent = scroll,
})
local scrollBrief = label({
	Position = UDim2.fromOffset(0, 76),
	Size = UDim2.new(1, 0, 1, -104),
	Font = Enum.Font.Merriweather,
	TextSize = 18,
	TextColor3 = INK,
	TextYAlignment = Enum.TextYAlignment.Top,
	Text = "",
	Parent = scroll,
})
local scrollBarBack = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.fromScale(0.5, 1),
	Size = UDim2.new(1, 0, 0, 8),
	BackgroundColor3 = Color3.fromRGB(210, 190, 150),
	Parent = scroll,
}, { corner(4) })
local scrollBar = make("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = VELVET,
	Parent = scrollBarBack,
}, { corner(4) })

-- Mini scroll (corner reminder while the task runs)
local mini = make("TextButton", {
	Name = "MiniScroll",
	AnchorPoint = Vector2.new(0, 0),
	Position = UDim2.fromOffset(12, 64),
	Size = UDim2.fromOffset(280, 120),
	BackgroundColor3 = PARCHMENT,
	BackgroundTransparency = 0.05,
	AutoButtonColor = false,
	Text = "",
	Visible = false,
	Parent = gui,
}, { corner(8), stroke(Color3.fromRGB(150, 110, 60), 2), padding(10) })
local miniTitle = label({
	Size = UDim2.new(1, 0, 0, 20),
	Font = Enum.Font.FredokaOne,
	TextSize = 18,
	TextColor3 = VELVET,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "",
	Parent = mini,
})
local miniBrief = label({
	Position = UDim2.fromOffset(0, 22),
	Size = UDim2.new(1, 0, 1, -22),
	Font = Enum.Font.Gotham,
	TextSize = 12,
	TextColor3 = INK,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	Text = "",
	Parent = mini,
})
local miniExpanded = true
mini.Activated:Connect(function()
	miniExpanded = not miniExpanded
	miniBrief.Visible = miniExpanded
	mini.Size = miniExpanded and UDim2.fromOffset(280, 120) or UDim2.fromOffset(280, 40)
end)

-- Big countdown / splash text
local splash = label({
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.4),
	Size = UDim2.fromOffset(600, 160),
	Font = Enum.Font.FredokaOne,
	TextSize = 110,
	TextColor3 = GOLD,
	TextStrokeTransparency = 0,
	TextStrokeColor3 = VELVET,
	Text = "",
	Visible = false,
	Parent = gui,
})

-- Host speech bubble (bottom centre)
local speech = make("Frame", {
	Name = "HostSpeech",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -24),
	Size = UDim2.new(0.6, 0, 0, 96),
	BackgroundColor3 = PANEL,
	BackgroundTransparency = 0.08,
	Visible = false,
	Parent = gui,
}, { corner(14), stroke(GOLD, 2), padding(12) })
make("UISizeConstraint", { MinSize = Vector2.new(300, 0), MaxSize = Vector2.new(720, 200), Parent = speech })
local speechName = label({
	Size = UDim2.new(1, 0, 0, 20),
	Font = Enum.Font.FredokaOne,
	TextSize = 18,
	TextColor3 = GOLD,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = Config.HostName,
	Parent = speech,
})
local speechText = label({
	Position = UDim2.fromOffset(0, 22),
	Size = UDim2.new(1, 0, 1, -22),
	Font = Enum.Font.GothamMedium,
	TextSize = 17,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	Text = "",
	Parent = speech,
})

-- Results / standings panel (centre-right)
local results = make("Frame", {
	Name = "Results",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.45),
	Size = UDim2.fromOffset(520, 380),
	BackgroundColor3 = PANEL,
	BackgroundTransparency = 0.05,
	Visible = false,
	Parent = gui,
}, { corner(14), stroke(GOLD, 3), padding(16) })
make("UISizeConstraint", { MaxSize = Vector2.new(560, 440), Parent = results })
local resultsTitle = label({
	Size = UDim2.new(1, 0, 0, 34),
	Font = Enum.Font.FredokaOne,
	TextSize = 28,
	TextColor3 = GOLD,
	Text = "",
	Parent = results,
})
local resultsList = make("ScrollingFrame", {
	Position = UDim2.fromOffset(0, 42),
	Size = UDim2.new(1, 0, 1, -82),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	Parent = results,
}, { make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })
local resultsFooter = label({
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.fromScale(0, 1),
	Size = UDim2.new(1, 0, 0, 36),
	Font = Enum.Font.GothamMedium,
	TextSize = 14,
	TextColor3 = Color3.fromRGB(255, 220, 150),
	Text = "",
	Parent = results,
})

-- Toasts (bottom right)
local toastHolder = make("Frame", {
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -12, 1, -140),
	Size = UDim2.fromOffset(320, 300),
	BackgroundTransparency = 1,
	Parent = gui,
}, {
	make("UIListLayout", {
		Padding = UDim.new(0, 6),
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})

-- Drop button (shown while carrying a crate)
local dropButton = make("TextButton", {
	Name = "Drop",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -24, 1, -90),
	Size = UDim2.fromOffset(150, 56),
	BackgroundColor3 = VELVET,
	Font = Enum.Font.FredokaOne,
	TextSize = 24,
	TextColor3 = Color3.new(1, 1, 1),
	Text = "DROP (F)",
	Visible = false,
	Parent = gui,
}, { corner(12), stroke(GOLD, 2) })

---------------------------------------------------------------------------
-- Behaviour
---------------------------------------------------------------------------

local timerEndsAt: number? = nil
local timerHidden = false
local speechToken = 0
local resultsToken = 0
local toastOrder = 0

RunService.RenderStepped:Connect(function()
	if timerEndsAt and not timerHidden then
		local remaining = math.max(0, timerEndsAt - workspace:GetServerTimeNow())
		timerText.Text = string.format("%d:%02d", math.floor(remaining / 60), math.floor(remaining % 60))
		timerText.TextColor3 = remaining <= 10 and Color3.fromRGB(255, 90, 90) or GOLD
	elseif timerHidden then
		timerText.Text = "??"
		timerText.TextColor3 = GOLD
	else
		timerText.Text = ""
	end
end)

local function toast(text: string)
	toastOrder += 1
	local frame = make("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = PANEL,
		BackgroundTransparency = 0.1,
		LayoutOrder = toastOrder,
		Parent = toastHolder,
	}, { corner(8), stroke(GOLD, 1), padding(8) })
	local text_ = label({
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = text,
		Parent = frame,
	})
	task.delay(4, function()
		local info = TweenInfo.new(0.4)
		TweenService:Create(frame, info, { BackgroundTransparency = 1 }):Play()
		TweenService:Create(text_, info, { TextTransparency = 1 }):Play()
		task.wait(0.45)
		frame:Destroy()
	end)
	-- Keep the stack short.
	local children = {}
	for _, child in toastHolder:GetChildren() do
		if child:IsA("Frame") then
			table.insert(children, child)
		end
	end
	if #children > 5 then
		table.sort(children, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		children[1]:Destroy()
	end
end

local function showSplash(text: string, duration: number, size: number?)
	splash.Text = text
	splash.TextSize = size or 110
	fadeIn(splash)
	task.delay(duration, function()
		if splash.Text == text then
			splash.Visible = false
		end
	end)
end

local function hostSays(speaker: string, text: string)
	speechToken += 1
	local token = speechToken
	speechName.Text = speaker
	speechText.Text = ""
	fadeIn(speech)
	-- Typewriter effect.
	task.spawn(function()
		for i = 1, #text do
			if token ~= speechToken then
				return
			end
			speechText.Text = string.sub(text, 1, i)
			task.wait(0.018)
		end
	end)
	task.delay(math.max(6, #text * 0.06), function()
		if token == speechToken then
			speech.Visible = false
		end
	end)
end

local function clearList()
	for _, child in resultsList:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
end

local function placeText(place: number?): string
	if not place then
		return "-"
	end
	local suffix = "th"
	local mod100 = place % 100
	if mod100 < 11 or mod100 > 13 then
		local mod10 = place % 10
		suffix = mod10 == 1 and "st" or mod10 == 2 and "nd" or mod10 == 3 and "rd" or "th"
	end
	return place .. suffix
end

local function addRow(order: number, place: number?, name: string, detail: string, right: string, highlight: boolean)
	local row = make("Frame", {
		Size = UDim2.new(1, -8, 0, 44),
		BackgroundColor3 = highlight and Color3.fromRGB(70, 55, 30) or Color3.fromRGB(45, 40, 58),
		LayoutOrder = order,
		Parent = resultsList,
	}, { corner(8) })
	label({
		Position = UDim2.fromOffset(8, 0),
		Size = UDim2.new(0, 46, 1, 0),
		Font = Enum.Font.FredokaOne,
		TextSize = 20,
		TextColor3 = place == 1 and GOLD or Color3.new(1, 1, 1),
		Text = placeText(place),
		Parent = row,
	})
	label({
		Position = UDim2.fromOffset(60, 2),
		Size = UDim2.new(1, -150, 0, 22),
		Font = Enum.Font.GothamBold,
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextWrapped = false,
		Text = name,
		Parent = row,
	})
	label({
		Position = UDim2.fromOffset(60, 22),
		Size = UDim2.new(1, -150, 0, 18),
		Font = Enum.Font.Gotham,
		TextSize = 13,
		TextColor3 = Color3.fromRGB(200, 200, 210),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextWrapped = false,
		Text = detail,
		Parent = row,
	})
	label({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 0),
		Size = UDim2.new(0, 84, 1, 0),
		Font = Enum.Font.FredokaOne,
		TextSize = 18,
		TextColor3 = GOLD,
		TextXAlignment = Enum.TextXAlignment.Right,
		Text = right,
		Parent = row,
	})
end

local function showPanel(seconds: number)
	resultsToken += 1
	local token = resultsToken
	fadeIn(results)
	task.delay(seconds, function()
		if token == resultsToken then
			results.Visible = false
		end
	end)
end

local handlers = {}

function handlers.Status(data)
	statusText.Text = data.text or ""
	timerEndsAt = data.endsAt
	timerHidden = data.hideTimer == true
end

function handlers.Toast(data)
	toast(data.text or "")
end

function handlers.HostSays(data)
	hostSays(data.speaker or Config.HostName, data.text or "")
end

function handlers.TaskIntro(data)
	results.Visible = false
	speech.Visible = false
	scrollHeader.Text = string.format("ASSIGNMENT %d OF %d", data.index, data.total)
	scrollTitle.Text = data.title
	scrollBrief.Text = data.brief
	miniTitle.Text = data.title
	miniBrief.Text = data.brief
	mini.Visible = false
	fadeIn(scroll)
	scrollBar.Size = UDim2.fromScale(1, 1)
	TweenService:Create(scrollBar, TweenInfo.new(data.seconds, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(0, 1) }):Play()
	task.delay(data.seconds, function()
		scroll.Visible = false
		mini.Visible = true
	end)
end

function handlers.Countdown(data)
	if data.n > 0 then
		showSplash(tostring(data.n), 0.9)
	else
		showSplash("GO!", 1)
	end
end

function handlers.TimeUp()
	showSplash("TIME!", 1.6, 90)
	mini.Visible = false
end

function handlers.Results(data)
	mini.Visible = false
	clearList()
	resultsTitle.Text = data.title
	for i, row in data.rows do
		local isMe = row.name == player.DisplayName
		local merits = row.merits > 0 and ("+" .. row.merits) or "0"
		addRow(i, row.place, row.name, row.valueText, merits, isMe)
	end
	if data.whim then
		resultsFooter.Text = string.format("Whim bonus: %s gets +%d %s.", data.whim.name, data.whim.merits, data.whim.reason)
	else
		resultsFooter.Text = "No whim bonus this time. The Assessor is in a mood."
	end
	showPanel(data.seconds or Config.ResultsSeconds)
end

function handlers.EpisodeEnd(data)
	mini.Visible = false
	clearList()
	resultsTitle.Text = "FINAL STANDINGS"
	for i, row in data.rows do
		local champion = table.find(data.champions, row.name) ~= nil
		addRow(i, row.place, (champion and "👑 " or "") .. row.name, champion and "Champion of Absurdity" or "", row.merits .. " M", row.name == player.DisplayName)
	end
	resultsFooter.Text = "Lifetime wins are on the leaderboard. The crown stays on until someone takes it."
	showPanel(data.seconds or Config.EpisodeEndSeconds)
	if #data.champions > 0 then
		showSplash(table.concat(data.champions, " & ") .. " WINS!", 3, 64)
	end
end

Net.GameEvent.OnClientEvent:Connect(function(kind: string, data)
	local handler = handlers[kind]
	if handler then
		handler(data or {})
	end
end)

---------------------------------------------------------------------------
-- Task input: Drop (crates) and Aim (throwing tools)
---------------------------------------------------------------------------

local function sendDrop()
	if player:GetAttribute("Carrying") then
		Net.TaskAction:FireServer("Drop")
	end
end

dropButton.Activated:Connect(sendDrop)

local function onCarryingChanged()
	local carrying = player:GetAttribute("Carrying") == true
	dropButton.Visible = carrying
	if carrying then
		ContextActionService:BindAction("AbsurdDrop", function(_, state)
			if state == Enum.UserInputState.Begin then
				sendDrop()
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.KeyCode.F, Enum.KeyCode.ButtonX)
	else
		ContextActionService:UnbindAction("AbsurdDrop")
	end
end
player:GetAttributeChangedSignal("Carrying"):Connect(onCarryingChanged)
onCarryingChanged()

local mouse = player:GetMouse()

local function watchTool(tool: Instance)
	if not tool:IsA("Tool") or not tool:GetAttribute("AimTool") then
		return
	end
	tool.Activated:Connect(function()
		local character = player.Character
		mouse.TargetFilter = character
		Net.TaskAction:FireServer("Aim", mouse.Hit.Position)
	end)
end

-- Tools arrive in the Backpack; watch each one once.
local watched: { [Instance]: boolean } = {}
local function watchOnce(child: Instance)
	if not watched[child] and child:IsA("Tool") then
		watched[child] = true
		watchTool(child)
		child.Destroying:Connect(function()
			watched[child] = nil
		end)
	end
end

local function hookContainers()
	local backpack = player:WaitForChild("Backpack")
	backpack.ChildAdded:Connect(watchOnce)
	for _, child in backpack:GetChildren() do
		watchOnce(child)
	end
	local character = player.Character
	if character then
		character.ChildAdded:Connect(watchOnce)
		for _, child in character:GetChildren() do
			watchOnce(child)
		end
	end
end

player.CharacterAdded:Connect(function()
	-- A fresh Backpack comes with each character.
	task.wait(0.1)
	hookContainers()
end)
if player.Character then
	hookContainers()
end
