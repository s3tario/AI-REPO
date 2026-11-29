-- Task input panels driven by the server's "TaskInput" event:
--   text, number, draw, quiz, button, kick, build, close.
-- Unsent text/number/drawing answers are submitted automatically on close.

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Net = require(ReplicatedStorage:WaitForChild("Shared").Net)
local Theme = require(script.Parent.Theme)

local make, label = Theme.make, Theme.label
local player = Players.LocalPlayer

local Inputs = {}

local gui: ScreenGui
local panel: Frame
local current: string? = nil
local pendingSubmit: (() -> ())? = nil
local cleanup: { () -> () } = {}

local function submit(payload: any)
	Net.TaskAction:FireServer("Submit", payload)
end

local function close(autoSubmit: boolean)
	if autoSubmit and pendingSubmit then
		pendingSubmit()
	end
	pendingSubmit = nil
	for _, fn in cleanup do
		fn()
	end
	table.clear(cleanup)
	Theme.clear(panel, true)
	panel.Visible = false
	current = nil
end

local function frame(size: UDim2, title: string): Frame
	Theme.clear(panel, true)
	panel.Size = size
	local heading = label({ Size = UDim2.new(1, 0, 0, 28), Font = Theme.Title, TextSize = 22, TextColor3 = Theme.Gold, Text = string.upper(title), Parent = panel })
	heading.Name = "Heading"
	local body = make("Frame", { Name = "Body", Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 1, -34), BackgroundTransparency = 1, Parent = panel })
	Theme.pop(panel)
	return body
end

local function textMode(spec)
	local body = frame(UDim2.fromOffset(520, 230), "YOUR ANSWER")
	local maxLength = spec.maxLength or 150
	local box = make("TextBox", { Size = UDim2.new(1, 0, 1, -50), BackgroundColor3 = Theme.Cream, TextColor3 = Theme.Ink, Font = Theme.Serif, TextSize = 18, TextWrapped = true, MultiLine = true, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, PlaceholderText = spec.placeholder or "Type here...", Text = "", Parent = body }, { Theme.corner(2), Theme.stroke(Theme.GoldDeep, 1, 0.3), Theme.pad(8) })
	local counter = label({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromOffset(200, 40), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Theme.Muted, Text = "0 / " .. maxLength, Parent = body })
	local send = Theme.button({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.fromOffset(140, 40), Text = "SUBMIT", Parent = body })
	local lastSent = nil
	box:GetPropertyChangedSignal("Text"):Connect(function()
		if #box.Text > maxLength then
			box.Text = string.sub(box.Text, 1, maxLength)
		end
		counter.Text = #box.Text .. " / " .. maxLength
	end)
	local function go()
		if box.Text ~= "" and box.Text ~= lastSent then
			lastSent = box.Text
			submit({ text = box.Text })
			send.Text = "UPDATE"
		end
	end
	send.Activated:Connect(go)
	pendingSubmit = go
end

local function numberMode(spec)
	local body = frame(UDim2.fromOffset(380, 150), spec.prompt or "YOUR GUESS")
	local box = make("TextBox", { Size = UDim2.new(1, -150, 0, 48), BackgroundColor3 = Theme.Cream, TextColor3 = Theme.Ink, Font = Theme.Mono, TextSize = 28, ClearTextOnFocus = false, PlaceholderText = "0", Text = "", Parent = body }, { Theme.corner(2), Theme.stroke(Theme.GoldDeep, 1, 0.3) })
	local send = Theme.button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(140, 48), Text = "SUBMIT", Parent = body })
	local note = label({ Position = UDim2.fromOffset(0, 56), Size = UDim2.new(1, 0, 0, 40), TextColor3 = Theme.Muted, TextSize = 14, Text = "You can change your guess until time is up.", Parent = body })
	local lastSent = nil
	box:GetPropertyChangedSignal("Text"):Connect(function()
		local cleaned = string.gsub(box.Text, "[^%d%.%-]", "")
		if cleaned ~= box.Text then
			box.Text = cleaned
		end
	end)
	local function go()
		local v = tonumber(box.Text)
		if v and v ~= lastSent then
			lastSent = v
			submit({ value = v })
			note.Text = "Locked in: " .. tostring(v)
		end
	end
	send.Activated:Connect(go)
	box.FocusLost:Connect(function(enter)
		if enter then
			go()
		end
	end)
	pendingSubmit = go
end

local function drawMode(spec)
	local size = spec.size or 24
	local palette = spec.palette or {}
	local body = frame(UDim2.fromOffset(560, 470), "PAINT")
	local pixels = table.create(size * size, "0")
	local cells: { Frame } = {}
	local brush = "1"
	local painting = false
	local canvas = make("Frame", { Size = UDim2.fromOffset(400, 400), BackgroundColor3 = Color3.new(1, 1, 1), Parent = body }, { Theme.stroke(Theme.Gold, 2) })
	local cellSize = 400 / size
	local function paint(i: number)
		pixels[i] = brush
		local hex = palette[tonumber(brush)]
		cells[i].BackgroundColor3 = hex and Color3.fromHex(hex) or Color3.new(1, 1, 1)
	end
	for y = 0, size - 1 do
		for x = 0, size - 1 do
			local i = y * size + x + 1
			local cell = make("Frame", { BorderSizePixel = 0, Position = UDim2.fromOffset(x * cellSize, y * cellSize), Size = UDim2.fromOffset(math.ceil(cellSize), math.ceil(cellSize)), BackgroundColor3 = Color3.new(1, 1, 1), Active = true, Parent = canvas })
			cells[i] = cell
			cell.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					painting = true
					paint(i)
				end
			end)
			cell.MouseEnter:Connect(function()
				if painting then
					paint(i)
				end
			end)
		end
	end
	-- Touch dragging: map the touch position to a cell
	local moveConn = UserInputService.InputChanged:Connect(function(input)
		if painting and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement) then
			local rel = Vector2.new(input.Position.X, input.Position.Y) - canvas.AbsolutePosition
			local x, y = math.floor(rel.X / canvas.AbsoluteSize.X * size), math.floor(rel.Y / canvas.AbsoluteSize.Y * size)
			if x >= 0 and y >= 0 and x < size and y < size then
				paint(y * size + x + 1)
			end
		end
	end)
	local endConn = UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			painting = false
		end
	end)
	table.insert(cleanup, function()
		moveConn:Disconnect()
		endConn:Disconnect()
	end)

	local tools = make("Frame", { Position = UDim2.fromOffset(412, 0), Size = UDim2.new(1, -412, 1, 0), BackgroundTransparency = 1, Parent = body }, { make("UIGridLayout", { CellSize = UDim2.fromOffset(60, 40), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })
	local swatches = {}
	local function select(b: string)
		brush = b
		for key, s in swatches do
			s.BorderSizePixel = key == b and 3 or 0
		end
	end
	for i, hex in palette do
		local s = make("TextButton", { Text = "", BackgroundColor3 = Color3.fromHex(hex), BorderColor3 = Theme.Gold, LayoutOrder = i, Parent = tools })
		swatches[tostring(i)] = s
		s.Activated:Connect(function()
			select(tostring(i))
		end)
	end
	local eraser = make("TextButton", { Text = "ERASE", Font = Theme.Bold, TextSize = 12, BackgroundColor3 = Color3.new(1, 1, 1), BorderColor3 = Theme.Gold, LayoutOrder = 20, Parent = tools })
	swatches["0"] = eraser
	eraser.Activated:Connect(function()
		select("0")
	end)
	local clear = Theme.button({ Text = "CLEAR", TextSize = 14, BackgroundColor3 = Theme.PanelLight, LayoutOrder = 21, Parent = tools })
	clear.Activated:Connect(function()
		for i in pixels do
			pixels[i] = "0"
			cells[i].BackgroundColor3 = Color3.new(1, 1, 1)
		end
	end)
	local send = Theme.button({ Text = "SUBMIT", TextSize = 14, LayoutOrder = 22, Parent = tools })
	select("1")
	local function go()
		submit({ pixels = table.concat(pixels) })
		send.Text = "SENT"
		task.delay(1.2, function()
			if send.Parent then
				send.Text = "UPDATE"
			end
		end)
	end
	send.Activated:Connect(go)
	pendingSubmit = go
end

local function quizMode(spec)
	local qs = spec.questions or {}
	local body = frame(UDim2.fromOffset(600, 480), "QUIZ")
	local scroll = make("ScrollingFrame", { Size = UDim2.new(1, 0, 1, -52), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = body }, { Theme.list(10) })
	local answers = {}
	for i, q in qs do
		local block = make("Frame", { Size = UDim2.new(1, -10, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Theme.PanelLight, LayoutOrder = i, Parent = scroll }, { Theme.corner(3), Theme.stroke(Theme.Line, 1, 0.4), Theme.pad(8), Theme.list(6) })
		label({ Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Font = Theme.Bold, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, Text = i .. ". " .. q.q, LayoutOrder = 0, Parent = block })
		local row = make("Frame", { Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, LayoutOrder = 1, Parent = block }, { make("UIGridLayout", { CellSize = UDim2.new(0.25, -6, 0, 34), CellPadding = UDim2.fromOffset(6, 0) }) })
		local buttons = {}
		for j, opt in q.options or {} do
			local b = make("TextButton", { Text = tostring(opt), Font = Theme.Body, TextSize = 14, TextWrapped = true, AutoButtonColor = false, BackgroundColor3 = Theme.Navy, TextColor3 = Theme.White, Parent = row }, { Theme.corner(3), Theme.stroke(Theme.Gold, 1, 0.65) })
			buttons[j] = b
			b.Activated:Connect(function()
				answers[i] = j
				for k, other in buttons do
					other.BackgroundColor3 = k == j and Theme.Gold or Theme.Navy
					other.TextColor3 = k == j and Theme.Navy or Theme.White
				end
			end)
		end
	end
	local send = Theme.button({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.fromOffset(200, 44), Text = "LOCK IN ANSWERS", Parent = body })
	local done = false
	local function go()
		if done then
			return
		end
		done = true
		submit({ answers = answers })
		send.Text = "LOCKED IN"
		send.AutoButtonColor = false
		send.BackgroundColor3 = Theme.PanelLight
	end
	send.Activated:Connect(go)
	pendingSubmit = go
end

local function buttonMode(spec)
	local body = frame(UDim2.fromOffset(300, 200), "WHEN YOU'RE READY")
	local b = Theme.button({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(220, 110), TextSize = 40, Text = spec.label or "NOW!", Parent = body })
	b.Activated:Connect(function()
		Net.TaskAction:FireServer("Button")
		b.Text = "PRESSED"
		b.AutoButtonColor = false
		b.BackgroundColor3 = Theme.PanelLight
	end)
end

local function kickMode()
	local body = frame(UDim2.fromOffset(300, 150), "KICK")
	local barBack = make("Frame", { Size = UDim2.new(1, 0, 0, 18), BackgroundColor3 = Theme.PanelLight, Parent = body }, { Theme.corner(2) })
	local bar = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Theme.Gold, Parent = barBack }, { Theme.corner(2) })
	local b = Theme.button({ Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, 0, 0, 60), TextSize = 28, Text = "HOLD TO KICK (K)", Parent = body })
	local charging, started = false, 0
	local function power(): number
		local t = (os.clock() - started) % 2
		return t < 1 and t or 2 - t -- ping-pong 0..1..0
	end
	local function begin()
		charging = true
		started = os.clock()
	end
	local function release()
		if charging then
			charging = false
			Net.TaskAction:FireServer("Kick", { power = power() })
			bar.Size = UDim2.fromScale(0, 1)
		end
	end
	b.MouseButton1Down:Connect(begin)
	b.MouseButton1Up:Connect(release)
	b.MouseLeave:Connect(release)
	ContextActionService:BindAction("TaskgamesKick", function(_, state)
		if state == Enum.UserInputState.Begin then
			begin()
		elseif state == Enum.UserInputState.End then
			release()
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.K, Enum.KeyCode.ButtonR2)
	local conn = RunService.RenderStepped:Connect(function()
		if charging then
			bar.Size = UDim2.fromScale(power(), 1)
		end
	end)
	table.insert(cleanup, function()
		ContextActionService:UnbindAction("TaskgamesKick")
		conn:Disconnect()
	end)
end

local function buildMode(spec)
	local body = frame(UDim2.fromOffset(640, 128), "BUILD")
	panel.Position = UDim2.new(0.5, 0, 1, -16)
	panel.AnchorPoint = Vector2.new(0.5, 1)
	local palette = spec.palette or {}
	local state = { shape = 1, size = 2, color = 1, rot = 0, remove = false }
	local row = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = body }, { Theme.list(6, true) })
	local function group(names: { string }, key: string, width: number)
		local buttons = {}
		for i, n in names do
			local b = make("TextButton", { Size = UDim2.fromOffset(width, 34), Text = n, Font = Theme.Title, TextSize = 13, BackgroundColor3 = Theme.Navy, TextColor3 = Theme.White, LayoutOrder = #row:GetChildren(), Parent = row }, { Theme.corner(3), Theme.stroke(Theme.Gold, 1, 0.65) })
			buttons[i] = b
			b.Activated:Connect(function()
				state[key] = i
				for j, o in buttons do
					o.BackgroundColor3 = j == i and Theme.Gold or Theme.Navy
					o.TextColor3 = j == i and Theme.Navy or Theme.White
				end
			end)
		end
		buttons[state[key]].BackgroundColor3 = Theme.Gold
		buttons[state[key]].TextColor3 = Theme.Navy
	end
	group({ "Block", "Wedge", "Ball", "Tube" }, "shape", 52)
	group({ "S", "M", "L" }, "size", 30)
	local swatches = {}
	for i, hex in palette do
		local s = make("TextButton", { Size = UDim2.fromOffset(28, 34), Text = "", BackgroundColor3 = Color3.fromHex(hex), BorderColor3 = Theme.White, BorderSizePixel = i == 1 and 3 or 0, LayoutOrder = 100 + i, Parent = row })
		swatches[i] = s
		s.Activated:Connect(function()
			state.color = i
			for j, o in swatches do
				o.BorderSizePixel = j == i and 3 or 0
			end
		end)
	end
	local rot = make("TextButton", { Size = UDim2.fromOffset(54, 34), Text = "ROT (R)", Font = Theme.Bold, TextSize = 11, BackgroundColor3 = Theme.Navy, TextColor3 = Theme.White, LayoutOrder = 200, Parent = row }, { Theme.corner(3), Theme.stroke(Theme.Gold, 1, 0.65) })
	local rem = make("TextButton", { Size = UDim2.fromOffset(64, 34), Text = "REMOVE", Font = Theme.Bold, TextSize = 11, BackgroundColor3 = Theme.Navy, TextColor3 = Theme.White, LayoutOrder = 201, Parent = row }, { Theme.corner(6) })
	rot.Activated:Connect(function()
		state.rot = (state.rot + 1) % 4
	end)
	rem.Activated:Connect(function()
		state.remove = not state.remove
		rem.BackgroundColor3 = state.remove and Theme.Red or Theme.Navy
	end)
	local help = label({ Size = UDim2.new(1, 0, 0, 16), TextSize = 12, TextColor3 = Theme.Muted, Text = "Click your plot to place. Right-click (or REMOVE) to take a piece away.", Parent = panel })
	help.Position = UDim2.new(0, 0, 1, -14)

	local camera = workspace.CurrentCamera
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local function aim(pos: Vector2): RaycastResult?
		params.FilterDescendantsInstances = { player.Character :: Instance }
		local ray = camera:ViewportPointToRay(pos.X, pos.Y)
		return workspace:Raycast(ray.Origin, ray.Direction * 250, params)
	end
	local conn = UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.R then
			state.rot = (state.rot + 1) % 4
			return
		end
		local isPrimary = input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
		local isSecondary = input.UserInputType == Enum.UserInputType.MouseButton2
		if not (isPrimary or isSecondary) then
			return
		end
		local pos = UserInputService:GetMouseLocation()
		if input.UserInputType == Enum.UserInputType.Touch then
			local inset = GuiService:GetGuiInset()
			pos = Vector2.new(input.Position.X, input.Position.Y) + inset
		end
		local hit = aim(pos)
		if not hit then
			return
		end
		if isSecondary or state.remove then
			if hit.Instance.Name == "Built" then
				Net.TaskAction:FireServer("Remove", { part = hit.Instance })
			end
		elseif hit.Instance.Name == "Built" or hit.Instance.Name == "BuildPlot" then
			Net.TaskAction:FireServer("Place", { pos = hit.Position + hit.Normal * 0.05, shape = state.shape, color = state.color, size = state.size, rot = state.rot })
		end
	end)
	table.insert(cleanup, function()
		conn:Disconnect()
		panel.Position = UDim2.new(0.5, 0, 1, -150)
		panel.AnchorPoint = Vector2.new(0.5, 1)
	end)
end

function Inputs.init(screen: ScreenGui)
	gui = screen
	panel = make("Frame", { Name = "TaskInput", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -150), Size = UDim2.fromOffset(500, 220), BackgroundColor3 = Theme.Panel, BackgroundTransparency = 0.05, Visible = false, Parent = gui }, { Theme.corner(5), Theme.stroke(Color3.new(0, 0, 0), 2, 0.25), Theme.pad(14) })
	Theme.surface(panel, { corner = 5 })
	Theme.brackets(panel, 6, 12)
end

function Inputs.handle(spec: { [string]: any })
	local mode = spec.mode
	if mode == "close" then
		if current then
			close(true)
		end
		return
	end
	if current then
		close(false)
	end
	current = mode
	if mode == "text" then
		textMode(spec)
	elseif mode == "number" then
		numberMode(spec)
	elseif mode == "draw" then
		drawMode(spec)
	elseif mode == "quiz" then
		quizMode(spec)
	elseif mode == "button" then
		buttonMode(spec)
	elseif mode == "kick" then
		kickMode()
	elseif mode == "build" then
		buildMode(spec)
	end
end

return Inputs
