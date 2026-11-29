-- Always-on HUD, styled like broadcast graphics:
--   * status strip (top centre): monogram, what's happening, a recessed
--     clock that turns signal-red and pulses in the last ten seconds
--   * hint line (task progress), countdown splash
--   * lower third for whoever is speaking (name plate + text)
--   * toasts with a coloured edge (bottom right)

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)

local make, label = Theme.make, Theme.label

local Hud = {}

local gui: ScreenGui
local statusText: TextLabel
local timerBox: Frame
local timerText: TextLabel
local hint: Frame
local hintText: TextLabel
local splash: TextLabel
local speech: Frame
local speechName: TextLabel
local speechText: TextLabel
local toasts: Frame
local roleBadge: TextLabel

local endsAt: number? = nil
local hideTimer = false
local speechToken = 0
local toastOrder = 0

function Hud.init(screen: ScreenGui)
	gui = screen
	-- Status strip
	local bar = make("Frame", {
		Name = "Status",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.fromOffset(500, 50),
		BackgroundColor3 = Theme.Panel,
		BackgroundTransparency = 0.04,
		Parent = gui,
	}, { Theme.corner(4), Theme.stroke(Color3.new(0, 0, 0), 1, 0.3) })
	Theme.surface(bar, { corner = 4, hairline = false })
	Theme.rule(bar, UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 2), Theme.Gold, 0.1)
	Theme.monogram(bar, 34, { Position = UDim2.new(0, 9, 0.5, 1) })
	statusText = label({ Position = UDim2.fromOffset(52, 1), Size = UDim2.new(1, -160, 1, 0), Font = Theme.Title, TextSize = 21, TextColor3 = Theme.Cream, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, Text = "TASKGAMES", Parent = bar })
	timerBox = make("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 1), Size = UDim2.fromOffset(92, 36), BackgroundColor3 = Color3.fromRGB(10, 10, 14), Parent = bar }, { Theme.corner(3), Theme.stroke(Theme.Gold, 1, 0.55) })
	timerText = label({ Size = UDim2.fromScale(1, 1), Font = Theme.Mono, TextSize = 24, TextColor3 = Theme.Gold, Text = "", Parent = timerBox })

	roleBadge = label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 62), Size = UDim2.fromOffset(320, 20), Font = Theme.Title, TextSize = 15, TextColor3 = Theme.Gold, Text = "", Parent = gui })

	-- Hint line: dark strip with brass ends
	hint = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -132), Size = UDim2.fromOffset(640, 36), BackgroundColor3 = Theme.Panel, BackgroundTransparency = 0.15, Visible = false, Parent = gui }, { Theme.corner(3) })
	Theme.rule(hint, UDim2.fromOffset(0, 0), UDim2.new(0, 3, 1, 0), Theme.Gold)
	Theme.rule(hint, UDim2.new(1, -3, 0, 0), UDim2.new(0, 3, 1, 0), Theme.Gold)
	hintText = label({ Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -28, 1, 0), Font = Theme.Title, TextSize = 18, TextColor3 = Theme.Cream, Text = "", Parent = hint })

	splash = label({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.38), Size = UDim2.fromOffset(900, 170), Font = Theme.Title, TextSize = 120, TextColor3 = Theme.Cream, TextStrokeTransparency = 0.2, TextStrokeColor3 = Color3.fromRGB(20, 12, 14), Visible = false, Parent = gui })
	make("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(255, 240, 200), Theme.Gold), Rotation = 90, Parent = splash })

	-- Lower third
	speech = make("Frame", { Name = "Speech", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -22), Size = UDim2.new(0.6, 0, 0, 92), BackgroundTransparency = 1, Visible = false, Parent = gui })
	make("UISizeConstraint", { MinSize = Vector2.new(360, 0), MaxSize = Vector2.new(780, 200), Parent = speech })
	local plate = make("Frame", { Name = "NamePlate", Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Theme.Red, ZIndex = 2, Parent = speech }, {
		Theme.corner(2),
		make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 14) }),
	})
	speechName = label({ Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.Title, TextSize = 18, TextColor3 = Theme.White, TextWrapped = false, Text = "", ZIndex = 3, Parent = plate })
	local strip = make("Frame", { Name = "Strip", Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 1, -26), BackgroundColor3 = Theme.Panel, BackgroundTransparency = 0.04, Parent = speech }, { Theme.corner(3) })
	Theme.surface(strip, { corner = 3, hairline = false })
	Theme.rule(strip, UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 2), Theme.Gold, 0.1)
	speechText = label({ Position = UDim2.fromOffset(16, 12), Size = UDim2.new(1, -32, 1, -18), Font = Theme.Body, TextSize = 18, TextColor3 = Theme.White, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = "", Parent = strip })

	toasts = make("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -170), Size = UDim2.fromOffset(330, 320), BackgroundTransparency = 1, Parent = gui }, {
		make("UIListLayout", { Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Bottom, HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder }),
	})

	local lastPulse = -1
	RunService.RenderStepped:Connect(function()
		if hideTimer then
			timerText.Text = "--:--"
			timerText.TextColor3 = Theme.Muted
		elseif endsAt then
			local left = math.max(0, endsAt - workspace:GetServerTimeNow())
			timerText.Text = string.format("%d:%02d", math.floor(left / 60), math.floor(left % 60))
			local urgent = left <= 10 and left > 0
			timerText.TextColor3 = urgent and Theme.Signal or Theme.Gold
			local whole = math.floor(left)
			if urgent and whole ~= lastPulse then
				lastPulse = whole
				timerText.TextSize = 30
				TweenService:Create(timerText, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { TextSize = 24 }):Play()
			end
		else
			timerText.Text = ""
		end
		timerBox.Visible = timerText.Text ~= ""
	end)
end

function Hud.status(text: string, ends: number?, hidden: boolean?)
	statusText.Text = string.upper(text)
	endsAt = ends
	hideTimer = hidden == true
end

function Hud.hint(text: string)
	hintText.Text = text
	hint.Visible = text ~= ""
end

function Hud.role(text: string)
	roleBadge.Text = string.upper(text)
end

function Hud.splash(text: string, seconds: number, size: number?)
	splash.Text = string.upper(text)
	splash.TextSize = size or 120
	Theme.pop(splash)
	task.delay(seconds, function()
		if splash.Text == string.upper(text) then
			splash.Visible = false
		end
	end)
end

function Hud.speak(name: string, text: string)
	speechToken += 1
	local token = speechToken
	speechName.Text = string.upper(name)
	speechText.Text = ""
	Theme.pop(speech)
	task.spawn(function()
		for i = 1, #text do
			if token ~= speechToken then
				return
			end
			speechText.Text = string.sub(text, 1, i)
			task.wait(0.016)
		end
	end)
	task.delay(math.max(6, #text * 0.065), function()
		if token == speechToken then
			speech.Visible = false
		end
	end)
end

function Hud.toast(text: string, color: Color3?)
	toastOrder += 1
	-- the coloured edge is a hard stop in the background gradient
	local accent = color or Theme.Gold
	local frame = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.06, LayoutOrder = toastOrder, Parent = toasts }, {
		Theme.corner(3),
		Theme.stroke(Color3.new(0, 0, 0), 1, 0.4),
		make("UIPadding", { PaddingTop = UDim.new(0, 9), PaddingBottom = UDim.new(0, 9), PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 10) }),
		make("UIGradient", { Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, accent),
			ColorSequenceKeypoint.new(0.013, accent),
			ColorSequenceKeypoint.new(0.014, Theme.Panel),
			ColorSequenceKeypoint.new(1, Theme.Navy),
		}) }),
	})
	local t = label({ Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, Text = text, Parent = frame })
	task.delay(4.5, function()
		local info = TweenInfo.new(0.4)
		TweenService:Create(frame, info, { BackgroundTransparency = 1 }):Play()
		TweenService:Create(t, info, { TextTransparency = 1 }):Play()
		task.wait(0.45)
		frame:Destroy()
	end)
	local frames = {}
	for _, c in toasts:GetChildren() do
		if c:IsA("Frame") then
			table.insert(frames, c)
		end
	end
	if #frames > 5 then
		table.sort(frames, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		frames[1]:Destroy()
	end
end

return Hud
