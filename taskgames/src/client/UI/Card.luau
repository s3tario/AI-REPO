-- The task card: cream card stock with a gold border. FLIP to read the back.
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
			bodyLabel.TextColor3 = Color3.fromRGB(150, 135, 115)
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
	footer.Text = string.format("Location: %s   |   Time limit: %d:%02d", PLACE_NAMES[data.place] or "the house", math.floor(t / 60), t % 60)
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
		local sticky = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Color3.fromRGB(255, 236, 140), LayoutOrder = i, Parent = notesFrame }, { Theme.corner(6), Theme.pad(8) })
		label({ Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Font = Theme.Serif, TextSize = 14, TextColor3 = Theme.Ink, TextXAlignment = Enum.TextXAlignment.Left, Text = "Note found " .. n.where .. ":\n" .. n.text, Parent = sticky })
	end
	notesFrame.Visible = #notes > 0
end

function Card.init(gui: ScreenGui)
	card = make("Frame", {
		Name = "TaskCard",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.46),
		Size = UDim2.fromOffset(560, 380),
		BackgroundColor3 = Theme.Gold,
		Visible = false,
		ClipsDescendants = true,
		Parent = gui,
	}, { Theme.corner(14) })
	inner = make("Frame", { Name = "Inner", Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 1, -12), BackgroundColor3 = Theme.Cream, Parent = card }, { Theme.corner(10), Theme.pad(20) })
	-- Gold star emblem
	local emblem = make("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, -4), Size = UDim2.fromOffset(42, 42), BackgroundColor3 = Theme.Gold, Rotation = 45, Parent = inner }, { Theme.corner(4) })
	make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Gold, Rotation = -45, Parent = emblem })
	label({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Rotation = -45, Font = Theme.Title, TextSize = 16, TextColor3 = Theme.Red, Text = "TG", Parent = emblem })

	sideLabel = label({ Size = UDim2.new(1, -60, 0, 20), Font = Theme.Bold, TextSize = 14, TextColor3 = Theme.Red, TextXAlignment = Enum.TextXAlignment.Left, Text = "TASK", Parent = inner })
	titleLabel = label({ Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, -60, 0, 40), Font = Theme.Title, TextSize = 30, TextColor3 = Theme.Navy, TextXAlignment = Enum.TextXAlignment.Left, Text = "", Parent = inner })
	bodyLabel = label({ Position = UDim2.fromOffset(0, 70), Size = UDim2.new(1, 0, 1, -140), Font = Theme.Serif, TextSize = 19, TextColor3 = Theme.Ink, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = "", Parent = inner })
	footer = label({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -44), Size = UDim2.new(1, 0, 0, 20), Font = Theme.Bold, TextSize = 13, TextColor3 = Color3.fromRGB(130, 100, 70), TextXAlignment = Enum.TextXAlignment.Left, Text = "", Parent = inner })
	flipButton = Theme.button({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromOffset(170, 38), Text = "FLIP CARD", BackgroundColor3 = Theme.Navy, Parent = inner })
	local close = Theme.button({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.fromOffset(130, 38), Text = "GOT IT", Parent = inner })
	flipButton.Activated:Connect(flip)
	close.Activated:Connect(function()
		card.Visible = false
		reopen.Visible = data ~= nil
	end)

	reopen = Theme.button({ Name = "ReopenCard", AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromOffset(12, 120), Size = UDim2.fromOffset(120, 40), Text = "TASK CARD", BackgroundColor3 = Theme.Gold, TextColor3 = Theme.Navy, Visible = false, Parent = gui })
	reopen.Activated:Connect(function()
		if data then
			Theme.pop(card)
		end
	end)

	notesFrame = make("Frame", { Name = "FoundNotes", Position = UDim2.fromOffset(12, 168), Size = UDim2.fromOffset(260, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Visible = false, Parent = gui }, { Theme.list(6) })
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
