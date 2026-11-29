-- The task card: real paper stock, typewritten rules, a printed border and a
-- wax seal. FLIP to read the back.
-- Notes found in hiding places are pinned underneath.

local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)

local make, label = Theme.make, Theme.label

local Card = {}

local card: Frame
local inner: Frame
local sideLabel: TextLabel
local titleLabel: TextLabel
local bodyLabel: TextLabel
local footer: TextLabel
local flipButton: TextButton
local reopen: TextButton
local notesFrame: Frame
local data: { [string]: any }? = nil
local showingBack = false
local notes: { { text: string, where: string } } = {}

local PLACE_NAMES = {
	living_room = "the living room", dining_room = "the dining room", front_hall = "the front hall", study = "the study",
	kitchen = "the kitchen", attic = "the attic", sunroom = "the sunroom", mudroom = "the mudroom", garage = "the garage",
	front_lawn = "the front lawn", front_porch = "the front porch", driveway = "the driveway", street = "the street",
	back_patio = "the back patio", vegetable_garden = "the vegetable garden", shed_yard = "the garden shed",
	pond = "the pond", orchard = "the orchard", back_lawn = "the back lawn", back_field = "the back field", barn_yard = "the barn yard",
	studio = "the studio stage",
}

local function render()
	if not data then
		return
	end
	if showingBack then
		sideLabel.Text = "BACK OF CARD"
		titleLabel.Text = ""
		local back = data.back or ""
		if back == "" then
			bodyLabel.Text = "(This side is blank.)"
			bodyLabel.TextColor3 = Color3.fromRGB(160, 140, 120)
		else
			bodyLabel.Text = back
			bodyLabel.TextColor3 = Theme.Ink
		end
		flipButton.Text = "FLIP TO FRONT"
	else
		sideLabel.Text = "TASK"
		titleLabel.Text = data.title or ""
		bodyLabel.Text = data.front or ""
		bodyLabel.TextColor3 = Theme.Ink
		flipButton.Text = "FLIP CARD"
	end
	local t = tonumber(data.duration) or 0
	if t > 0 then
		footer.Text = string.upper(string.format("Location: %s    Time limit: %d:%02d", PLACE_NAMES[data.place] or "the house", math.floor(t / 60), t % 60))
	else
		footer.Text = string.upper("Location: " .. (PLACE_NAMES[data.place] or "the house"))
	end
end

local function flip()
	local scale = inner:FindFirstChildOfClass("UIScale")
	local tween = TweenService:Create(card, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = UDim2.new(0, 4, card.Size.Y.Scale, card.Size.Y.Offset) })
	local full = card.Size
	tween:Play()
	tween.Completed:Wait()
	showingBack = not showingBack
	render()
	TweenService:Create(card, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = full }):Play()
	local _ = scale
end

local function renderNotes()
	Theme.clear(notesFrame, true)
	for i, n in notes do
		-- a scrap of yellow notepaper, slightly askew, pinned on
		local sticky = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Color3.fromRGB(248, 228, 140), Rotation = (i % 2 == 0) and 1.2 or -1.4, LayoutOrder = i, Parent = notesFrame }, {
			Theme.corner(1),
			Theme.stroke(Color3.fromRGB(150, 120, 50), 1, 0.6),
			make("UIPadding", { PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }),
		})
		Theme.texture(sticky, Theme.Textures.AgedPaper, { transparency = 0.7, tile = 160 })
		make("Frame", { Name = "Pin", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, -8), Size = UDim2.fromOffset(12, 12), BackgroundColor3 = Theme.Red, ZIndex = 3, Parent = sticky }, { Theme.corner(6), Theme.stroke(Color3.fromRGB(60, 10, 10), 1, 0.3) })
		label({ Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Font = Theme.Hand, TextSize = 19, TextColor3 = Color3.fromRGB(40, 40, 90), TextXAlignment = Enum.TextXAlignment.Left, Text = "Found " .. n.where .. ":\n" .. n.text, Parent = sticky })
	end
	notesFrame.Visible = #notes > 0
end

-- A red wax seal with the monogram, edged with little drips.
local function waxSeal(parent: Instance)
	local seal = make("Frame", { Name = "WaxSeal", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 6, 0, -8), Size = UDim2.fromOffset(58, 58), BackgroundTransparency = 1, ZIndex = 3, Parent = parent })
	for i = 0, 9 do
		local a = i / 10 * math.pi * 2
		make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, math.cos(a) * 24, 0.5, math.sin(a) * 24), Size = UDim2.fromOffset(16, 16), BackgroundColor3 = Color3.fromRGB(128, 22, 30), Rotation = i * 23, ZIndex = 3, Parent = seal }, { Theme.corner(8) })
	end
	local disc = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(50, 50), BackgroundColor3 = Color3.fromRGB(150, 28, 36), ZIndex = 4, Parent = seal }, { Theme.corner(25) })
	make("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(255, 200, 200), Color3.fromRGB(150, 150, 150)), Rotation = 60, Parent = disc })
	make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(38, 38), BackgroundTransparency = 1, ZIndex = 5, Parent = disc }, { Theme.corner(19), Theme.stroke(Color3.fromRGB(90, 10, 16), 1.5, 0.2) })
	label({ Size = UDim2.fromScale(1, 1), Font = Theme.Serif, TextSize = 17, TextColor3 = Color3.fromRGB(95, 12, 18), Text = "TG", ZIndex = 6, Parent = disc })
end

function Card.init(gui: ScreenGui)
	-- Card stock: a thin brass edge round real paper
	card = make("Frame", {
		Name = "TaskCard",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.46),
		Size = UDim2.fromOffset(580, 400),
		BackgroundColor3 = Theme.GoldDeep,
		Visible = false,
		ClipsDescendants = false,
		Parent = gui,
	}, { Theme.corner(4), Theme.stroke(Color3.fromRGB(60, 40, 20), 1, 0.3) })
	inner = make("Frame", { Name = "Inner", Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), BackgroundColor3 = Theme.Cream, ClipsDescendants = true, Parent = card }, { Theme.corner(2), make("UIPadding", { PaddingTop = UDim.new(0, 22), PaddingBottom = UDim.new(0, 18), PaddingLeft = UDim.new(0, 28), PaddingRight = UDim.new(0, 28) }) })
	local paper = Theme.texture(inner, Theme.Textures.Paper, { stretch = true })
	paper.Position = UDim2.fromOffset(-28, -22)
	paper.Size = UDim2.new(1, 56, 1, 40)
	-- printed double rule just inside the edge
	make("Frame", { Name = "PrintedBorder", Position = UDim2.fromOffset(-18, -12), Size = UDim2.new(1, 36, 1, 22), BackgroundTransparency = 1, ZIndex = 1, Parent = inner }, { Theme.stroke(Color3.fromRGB(150, 40, 46), 1, 0.35) })
	make("Frame", { Name = "PrintedBorder", Position = UDim2.fromOffset(-14, -8), Size = UDim2.new(1, 28, 1, 14), BackgroundTransparency = 1, ZIndex = 1, Parent = inner }, { Theme.stroke(Color3.fromRGB(150, 40, 46), 1, 0.7) })
	waxSeal(card)

	sideLabel = label({ Size = UDim2.new(1, -60, 0, 18), Font = Theme.Title, TextSize = 15, TextColor3 = Color3.fromRGB(150, 40, 46), TextXAlignment = Enum.TextXAlignment.Left, Text = "TASK", Parent = inner })
	titleLabel = label({ Position = UDim2.fromOffset(0, 20), Size = UDim2.new(1, -60, 0, 40), Font = Theme.Serif, TextSize = 28, TextColor3 = Theme.Ink, TextXAlignment = Enum.TextXAlignment.Left, Text = "", Parent = inner })
	Theme.rule(inner, UDim2.fromOffset(0, 64), UDim2.new(1, 0, 0, 1), Color3.fromRGB(150, 40, 46), 0.4)
	bodyLabel = label({ Position = UDim2.fromOffset(0, 76), Size = UDim2.new(1, 0, 1, -150), Font = Theme.Type, TextSize = 19, LineHeight = 1.12, TextColor3 = Theme.Ink, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = "", Parent = inner })
	Theme.rule(inner, UDim2.new(0, 0, 1, -66), UDim2.new(1, 0, 0, 1), Color3.fromRGB(150, 40, 46), 0.6)
	footer = label({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -44), Size = UDim2.new(1, 0, 0, 18), Font = Theme.Mono, TextSize = 12, TextColor3 = Color3.fromRGB(120, 90, 70), TextXAlignment = Enum.TextXAlignment.Left, Text = "", Parent = inner })
	flipButton = Theme.button({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromOffset(160, 36), Text = "FLIP CARD", BackgroundColor3 = Color3.fromRGB(46, 40, 48), Parent = inner })
	local close = Theme.button({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.fromOffset(130, 36), Text = "GOT IT", Parent = inner })
	flipButton.Activated:Connect(flip)
	close.Activated:Connect(function()
		card.Visible = false
		reopen.Visible = data ~= nil
	end)

	reopen = Theme.button({ Name = "ReopenCard", AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromOffset(12, 122), Size = UDim2.fromOffset(156, 38), Text = "TASK CARD", BackgroundColor3 = Color3.fromRGB(232, 222, 200), TextColor3 = Theme.Ink, Visible = false, Parent = gui })
	reopen.Activated:Connect(function()
		if data then
			Theme.pop(card)
		end
	end)

	notesFrame = make("Frame", { Name = "FoundNotes", Position = UDim2.fromOffset(14, 176), Size = UDim2.fromOffset(250, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Visible = false, Parent = gui }, { Theme.list(14) })
end

function Card.show(d: { [string]: any })
	data = d
	showingBack = false
	table.clear(notes)
	renderNotes()
	render()
	Theme.pop(card)
	reopen.Visible = true
end

function Card.addNote(text: string, where: string)
	table.insert(notes, { text = text, where = where })
	renderNotes()
end

function Card.hide()
	data = nil
	card.Visible = false
	reopen.Visible = false
	table.clear(notes)
	renderNotes()
end

return Card
