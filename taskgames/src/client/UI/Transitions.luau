-- Full-screen transition screens. The server sends a "Transition" event a
-- moment before it teleports anyone, so the wipe covers the jump.
--
--   episode  : sunburst title card ("TASKGAMES", tonight's Taskman)
--   task     : two diagonal panels slam together with the task number + title
--   studio   : staggered barn-red blinds, "BACK TO THE STUDIO"
--   timeup   : white flash + camera shake
--   champion : gold rays, the winner's name, confetti rain

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)

local make, label = Theme.make, Theme.label
local player = Players.LocalPlayer

local Transitions = {}

local gui: ScreenGui
local token = 0

-- Bright colour per task mechanic so every transition feels different.
Transitions.KindColors = {
	Write = { Color3.fromRGB(255, 92, 141), Color3.fromRGB(255, 176, 59) },
	Draw = { Color3.fromRGB(162, 89, 255), Color3.fromRGB(255, 92, 200) },
	Build = { Color3.fromRGB(0, 184, 255), Color3.fromRGB(0, 230, 170) },
	Guess = { Color3.fromRGB(255, 200, 0), Color3.fromRGB(255, 120, 40) },
	Quiz = { Color3.fromRGB(60, 120, 255), Color3.fromRGB(162, 89, 255) },
	Timing = { Color3.fromRGB(0, 200, 200), Color3.fromRGB(60, 120, 255) },
	Collect = { Color3.fromRGB(255, 205, 40), Color3.fromRGB(80, 220, 90) },
	Deliver = { Color3.fromRGB(80, 220, 90), Color3.fromRGB(0, 184, 255) },
	Throw = { Color3.fromRGB(255, 70, 70), Color3.fromRGB(255, 176, 59) },
	Stack = { Color3.fromRGB(255, 140, 40), Color3.fromRGB(255, 70, 110) },
	Race = { Color3.fromRGB(255, 60, 90), Color3.fromRGB(162, 89, 255) },
	Find = { Color3.fromRGB(0, 200, 160), Color3.fromRGB(255, 205, 40) },
	Roll = { Color3.fromRGB(255, 120, 40), Color3.fromRGB(255, 205, 40) },
	Arrange = { Color3.fromRGB(162, 89, 255), Color3.fromRGB(0, 184, 255) },
	Claim = { Color3.fromRGB(255, 92, 200), Color3.fromRGB(0, 230, 170) },
	Endure = { Color3.fromRGB(255, 70, 70), Color3.fromRGB(255, 205, 40) },
	Hide = { Color3.fromRGB(40, 60, 140), Color3.fromRGB(162, 89, 255) },
	Fill = { Color3.fromRGB(0, 160, 255), Color3.fromRGB(0, 230, 230) },
}
local DEFAULT = { Color3.fromRGB(255, 92, 141), Color3.fromRGB(162, 89, 255) }

local function tween(inst: Instance, seconds: number, goals: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): Tween?
	if not inst.Parent then
		return nil -- its transition was already replaced
	end
	local t = TweenService:Create(inst, TweenInfo.new(seconds, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), goals)
	t:Play()
	return t
end

local function gradient(parent: Instance, a: Color3, b: Color3, rotation: number?)
	return make("UIGradient", { Color = ColorSequence.new(a, b), Rotation = rotation or 45, Parent = parent })
end

-- A fresh full-screen layer for one transition.
local function layer(): Frame
	return make("Frame", { Name = "Transition", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 50, Parent = gui })
end

local blur: BlurEffect? = nil
local function setBlur(size: number, seconds: number)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	if not blur or not blur.Parent then
		blur = Instance.new("BlurEffect")
		blur.Size = 0
		blur.Parent = cam
	end
	tween(blur :: BlurEffect, seconds, { Size = size })
end

-- Spinning sunburst of thin rays behind a title.
local function sunburst(parent: Instance, color: Color3, rays: number): Frame
	local holder = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(2400, 2400), BackgroundTransparency = 1, ZIndex = 51, Parent = parent })
	for i = 0, rays - 1 do
		make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(0, 90, 1, 0),
			Rotation = i * (180 / rays),
			BackgroundColor3 = color,
			BackgroundTransparency = 0.82,
			BorderSizePixel = 0,
			ZIndex = 51,
			Parent = holder,
		})
	end
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		if not holder.Parent then
			conn:Disconnect()
			return
		end
		holder.Rotation += dt * 12
	end)
	return holder
end

local function slam(text: TextLabel, delay: number)
	local scale = make("UIScale", { Scale = 3, Parent = text })
	text.TextTransparency = 1
	task.delay(delay, function()
		tween(scale, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
		tween(text, 0.25, { TextTransparency = 0 })
	end)
end

local function finish(root: Frame, my: number, seconds: number, out: () -> ())
	task.delay(seconds, function()
		if my == token then
			out()
		end
		task.wait(0.7)
		root:Destroy()
	end)
end

---------------------------------------------------------------------------

local function episode(data: { [string]: any })
	local root = layer()
	local bg = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, ZIndex = 50, Parent = root })
	make("UIGradient", { Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(110, 40, 220)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 60, 140)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 170, 40)),
	}), Rotation = 30, Parent = bg })
	tween(bg, 0.35, { BackgroundTransparency = 0 })
	sunburst(root, Color3.new(1, 1, 1), 18)
	local title = label({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.9, 0.22), Font = Theme.Title, TextScaled = true, TextColor3 = Color3.fromRGB(255, 225, 90), TextStrokeTransparency = 0, TextStrokeColor3 = Color3.fromRGB(80, 20, 90), Text = data.title or "TASKGAMES", ZIndex = 53, Parent = root })
	slam(title, 0.2)
	local sub = label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.56, 0), Size = UDim2.fromScale(0.8, 0.07), Font = Theme.Title, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), TextTransparency = 1, Text = data.subtitle or "", ZIndex = 53, Parent = root })
	task.delay(0.6, function()
		tween(sub, 0.4, { TextTransparency = 0 })
	end)
	setBlur(20, 0.4)
	return root, function()
		tween(root, 0.6, { Position = UDim2.fromScale(0, -1.1) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		setBlur(0, 0.6)
	end
end

local function taskWipe(data: { [string]: any })
	local root = layer()
	local colors = Transitions.KindColors[data.mechanic] or DEFAULT
	local panels = {}
	for i, side in { -1, 1 } do
		local p = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5 + side * 1.4, 0.5 + (i == 1 and -0.26 or 0.26)),
			Size = UDim2.fromScale(1.8, 0.62),
			Rotation = -8,
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			ZIndex = 51,
			Parent = root,
		})
		gradient(p, colors[i], colors[3 - i], 0)
		-- racing stripes
		for s = 0, 3 do
			make("Frame", { Position = UDim2.fromScale(0, i == 1 and (0.06 + s * 0.05) or (0.74 + s * 0.05)), Size = UDim2.new(1, 0, 0, 6), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.6, BorderSizePixel = 0, ZIndex = 52, Parent = p })
		end
		tween(p, 0.45, { Position = UDim2.fromScale(0.5, 0.5 + (i == 1 and -0.26 or 0.26)) })
		panels[i] = p
	end
	local top = label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.7, 0.08), Font = Theme.Title, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), Text = data.label or string.format("TASK %d OF %d", data.index or 1, data.total or 5), ZIndex = 53, Parent = root })
	slam(top, 0.3)
	local title = label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.44), Size = UDim2.fromScale(0.85, 0.16), Font = Theme.Title, TextScaled = true, TextColor3 = Color3.fromRGB(255, 240, 120), TextStrokeTransparency = 0, TextStrokeColor3 = Color3.fromRGB(40, 20, 60), Text = string.upper(data.title or ""), ZIndex = 53, Parent = root })
	slam(title, 0.45)
	setBlur(14, 0.4)
	return root, function()
		for i, p in panels do
			local side = i == 1 and 1 or -1
			tween(p, 0.5, { Position = UDim2.fromScale(0.5 + side * 1.5, p.Position.Y.Scale) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		end
		tween(top, 0.3, { TextTransparency = 1 })
		tween(title, 0.3, { TextTransparency = 1, TextStrokeTransparency = 1 })
		setBlur(0, 0.5)
	end
end

local function studio(data: { [string]: any })
	local root = layer()
	local bars = {}
	local n = 8
	for i = 1, n do
		local bar = make("Frame", {
			Position = UDim2.fromScale((i - 1) / n, -1),
			Size = UDim2.new(1 / n, 2, 1, 0),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			ZIndex = 51,
			Parent = root,
		})
		gradient(bar, Color3.fromRGB(220, 40, 50), Color3.fromRGB(140, 20, 40), 90)
		task.delay(i * 0.04, function()
			tween(bar, 0.4, { Position = UDim2.fromScale((i - 1) / n, 0) }, Enum.EasingStyle.Back)
		end)
		bars[i] = bar
	end
	local title = label({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(0.8, 0.15), Font = Theme.Title, TextScaled = true, TextColor3 = Color3.fromRGB(255, 225, 90), TextStrokeTransparency = 0, TextStrokeColor3 = Color3.fromRGB(70, 10, 20), Text = data.title or "BACK TO THE STUDIO", ZIndex = 53, Parent = root })
	slam(title, 0.4)
	local sub = label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.54), Size = UDim2.fromScale(0.7, 0.06), Font = Theme.Title, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), Text = data.subtitle or "", ZIndex = 53, Parent = root })
	setBlur(16, 0.4)
	return root, function()
		for i, bar in bars do
			task.delay((n - i) * 0.035, function()
				tween(bar, 0.4, { Position = UDim2.fromScale((i - 1) / n, 1.05) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
			end)
		end
		tween(title, 0.25, { TextTransparency = 1, TextStrokeTransparency = 1 })
		tween(sub, 0.25, { TextTransparency = 1 })
		setBlur(0, 0.6)
	end
end

local function timeUp()
	local root = layer()
	local flash = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.1, ZIndex = 51, Parent = root })
	tween(flash, 0.6, { BackgroundTransparency = 1 })
	-- Shake the camera a little
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		task.spawn(function()
			for i = 1, 10 do
				local s = (10 - i) * 0.05
				humanoid.CameraOffset = Vector3.new(math.random() * s - s / 2, math.random() * s - s / 2, 0)
				task.wait(0.03)
			end
			humanoid.CameraOffset = Vector3.zero
		end)
	end
	return root, function() end
end

local function champion(data: { [string]: any })
	local root = layer()
	local bg = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, ZIndex = 50, Parent = root })
	gradient(bg, Color3.fromRGB(255, 190, 30), Color3.fromRGB(255, 90, 60), 60)
	tween(bg, 0.4, { BackgroundTransparency = 0.05 })
	sunburst(root, Color3.fromRGB(255, 250, 200), 24)
	label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromScale(0.6, 0.1), Font = Theme.Title, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), Text = "\u{1F451} TONIGHT'S CHAMPION \u{1F451}", ZIndex = 53, Parent = root })
	local name = label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.9, 0.2), Font = Theme.Title, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0, TextStrokeColor3 = Color3.fromRGB(120, 40, 20), Text = data.title or "", ZIndex = 53, Parent = root })
	slam(name, 0.35)
	-- Confetti rain
	local palette = { Color3.fromRGB(255, 70, 110), Color3.fromRGB(60, 140, 255), Color3.fromRGB(80, 220, 90), Color3.fromRGB(255, 240, 80), Color3.fromRGB(170, 90, 255), Color3.new(1, 1, 1) }
	for i = 1, 70 do
		local x = math.random()
		local bit = make("Frame", {
			Position = UDim2.fromScale(x, -0.05 - math.random() * 0.3),
			Size = UDim2.fromOffset(math.random(8, 14), math.random(14, 22)),
			Rotation = math.random(0, 360),
			BackgroundColor3 = palette[(i % #palette) + 1],
			BorderSizePixel = 0,
			ZIndex = 54,
			Parent = root,
		})
		tween(bit, 2 + math.random() * 1.6, { Position = UDim2.fromScale(x + (math.random() - 0.5) * 0.2, 1.1), Rotation = bit.Rotation + math.random(-540, 540) }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
	end
	setBlur(12, 0.4)
	return root, function()
		tween(root, 0.7, { Position = UDim2.fromScale(0, 1.1) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		setBlur(0, 0.6)
	end
end

local BUILDERS = { episode = episode, task = taskWipe, studio = studio, timeup = timeUp, champion = champion }

function Transitions.init(screen: ScreenGui)
	gui = screen
end

-- data.kind picks the transition; data.seconds is how long it stays up.
function Transitions.play(data: { [string]: any })
	local build = BUILDERS[data.kind]
	if not build then
		return
	end
	token += 1
	local my = token
	-- only one transition at a time
	for _, c in gui:GetChildren() do
		if c.Name == "Transition" then
			c:Destroy()
		end
	end
	local root, out = build(data)
	finish(root, my, data.seconds or 2, out)
end

return Transitions
