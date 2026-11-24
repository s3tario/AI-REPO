-- Always-on HUD: status bar with timer, task hint line, countdown splash,
-- host speech bubble and toasts.

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)

local make, label = Theme.make, Theme.label

local Hud = {}

local gui: ScreenGui
local statusText: TextLabel
local timerText: TextLabel
local hint: TextLabel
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
	local bar = make("Frame", {
		Name = "Status",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.fromOffset(460, 46),
		BackgroundColor3 = Theme.Navy,
		BackgroundTransparency = 0.1,
		Parent = gui,
	}, { Theme.corner(14), Theme.stroke(Theme.Gold, 2) })
	statusText = label({ Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -110, 1, 0), Font = Theme.Title, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, Text = "TASKGAMES", Parent = bar })
	timerText = label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 0), Size = UDim2.new(0, 84, 1, 0), Font = Theme.Title, TextSize = 26, TextColor3 = Theme.Gold, TextXAlignment = Enum.TextXAlignment.Right, Text = "", Parent = bar })

	roleBadge = label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 58), Size = UDim2.fromOffset(260, 22), Font = Theme.Bold, TextSize = 14, TextColor3 = Theme.Gold, Text = "", Parent = gui })

	hint = label({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -130),
		Size = UDim2.fromOffset(620, 34),
		BackgroundColor3 = Theme.Navy,
		BackgroundTransparency = 0.25,
		Font = Theme.Bold,
		TextSize = 17,
		Text = "",
		Visible = false,
		Parent = gui,
	})
	Theme.corner(10).Parent = hint

	splash = label({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.38), Size = UDim2.fromOffset(800, 160), Font = Theme.Title, TextSize = 110, TextColor3 = Theme.Gold, TextStrokeTransparency = 0, TextStrokeColor3 = Theme.Red, Visible = false, Parent = gui })

	speech = make("Frame", { Name = "Speech", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -20), Size = UDim2.new(0.62, 0, 0, 98), BackgroundColor3 = Theme.Navy, BackgroundTransparency = 0.05, Visible = false, Parent = gui }, { Theme.corner(16), Theme.stroke(Theme.Gold, 2), Theme.pad(12) })
	make("UISizeConstraint", { MinSize = Vector2.new(320, 0), MaxSize = Vector2.new(760, 200), Parent = speech })
	speechName = label({ Size = UDim2.new(1, 0, 0, 20), Font = Theme.Title, TextSize = 18, TextColor3 = Theme.Gold, TextXAlignment = Enum.TextXAlignment.Left, Text = "", Parent = speech })
	speechText = label({ Position = UDim2.fromOffset(0, 24), Size = UDim2.new(1, 0, 1, -24), TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = "", Parent = speech })

	toasts = make("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -170), Size = UDim2.fromOffset(330, 320), BackgroundTransparency = 1, Parent = gui }, {
		make("UIListLayout", { Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Bottom, HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder }),
	})

	RunService.RenderStepped:Connect(function()
		if hideTimer then
			timerText.Text = "??"
			timerText.TextColor3 = Theme.Gold
		elseif endsAt then
			local left = math.max(0, endsAt - workspace:GetServerTimeNow())
			timerText.Text = string.format("%d:%02d", math.floor(left / 60), math.floor(left % 60))
			timerText.TextColor3 = left <= 10 and Color3.fromRGB(255, 100, 100) or Theme.Gold
		else
			timerText.Text = ""
		end
	end)
end

function Hud.status(text: string, ends: number?, hidden: boolean?)
	statusText.Text = text
	endsAt = ends
	hideTimer = hidden == true
end

function Hud.hint(text: string)
	hint.Text = text
	hint.Visible = text ~= ""
end

function Hud.role(text: string)
	roleBadge.Text = text
end

function Hud.splash(text: string, seconds: number, size: number?)
	splash.Text = text
	splash.TextSize = size or 110
	Theme.pop(splash)
	task.delay(seconds, function()
		if splash.Text == text then
			splash.Visible = false
		end
	end)
end

function Hud.speak(name: string, text: string)
	speechToken += 1
	local token = speechToken
	speechName.Text = name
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
	local frame = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Theme.Navy, BackgroundTransparency = 0.1, LayoutOrder = toastOrder, Parent = toasts }, { Theme.corner(10), Theme.stroke(color or Theme.Gold, 1), Theme.pad(9) })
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
