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

-- A two-tone grade per task mechanic: deep, printed-ink colours so each
-- transition feels different without turning into a rainbow.
local function c(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
Transitions.KindColors = {
	Write = { c(150, 42, 52), c(196, 120, 52) },
	Draw = { c(92, 58, 132), c(168, 70, 98) },
	Build = { c(34, 92, 128), c(42, 126, 110) },
	Guess = { c(184, 132, 40), c(150, 70, 40) },
	Quiz = { c(38, 70, 132), c(92, 58, 132) },
	Timing = { c(30, 104, 112), c(38, 70, 132) },
	Collect = { c(176, 136, 46), c(66, 122, 70) },
	Deliver = { c(66, 122, 70), c(34, 92, 128) },
	Throw = { c(166, 52, 44), c(190, 120, 48) },
	Stack = { c(184, 98, 40), c(150, 42, 66) },
	Race = { c(160, 40, 56), c(92, 58, 132) },
	Find = { c(36, 110, 96), c(176, 136, 46) },
	Roll = { c(184, 98, 40), c(176, 136, 46) },
	Arrange = { c(92, 58, 132), c(34, 92, 128) },
	Claim = { c(150, 52, 100), c(36, 110, 96) },
	Endure = { c(150, 40, 40), c(176, 136, 46) },
	Hide = { c(30, 40, 82), c(80, 54, 120) },
	Fill = { c(30, 96, 140), c(30, 120, 128) },
}
local DEFAULT = { c(140, 40, 50), c(70, 48, 110) }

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
	local f = make("Frame", { Name = "Transition", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 50, Parent = gui })
	-- film grain over the whole wipe, like a broadcast ident
	make("ImageLabel", { Name = "Grain", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = Theme.image(Theme.Textures.Grain), ImageTransparency = 0.9, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(160, 160), ZIndex = 60, Parent = f })
	return f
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
		ColorSequenceKeypoint.new(0, Color3.fromRGB(22, 20, 32)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(120, 28, 44)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(176, 120, 48)),
	}), Rotation = 30, Parent = bg })
	tween(bg, 0.35, { BackgroundTransparency = 0 })
	sunburst(root, Color3.new(1, 1, 1), 18)
	local title = label({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.9, 0.22), Font = Theme.Title, TextScaled = true, TextColor3 = Color3.fromRGB(244, 226, 170), TextStrokeTransparency = 0.35, TextStrokeColor3 = Color3.fromRGB(20, 14, 18), Text = data.title or "TASKGAMES", ZIndex = 53, Parent = root })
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
	local title = label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.44), Size = UDim2.fromScale(0.85, 0.16), Font = Theme.Title, TextScaled = true, TextColor3 = Color3.fromRGB(246, 232, 190), TextStrokeTransparency = 0.35, TextStrokeColor3 = Color3.fromRGB(20, 14, 18), Text = string.upper(data.title or ""), ZIndex = 53, Parent = root })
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
		gradient(bar, Color3.fromRGB(150, 36, 44), Color3.fromRGB(70, 16, 26), 90)
		task.delay(i * 0.04, function()
			tween(bar, 0.4, { Position = UDim2.fromScale((i - 1) / n, 0) }, Enum.EasingStyle.Back)
		end)
		bars[i] = bar
	end
	local title = label({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(0.8, 0.15), Font = Theme.Title, TextScaled = true, TextColor3 = Color3.fromRGB(244, 226, 170), TextStrokeTransparency = 0.35, TextStrokeColor3 = Color3.fromRGB(20, 14, 18), Text = data.title or "BACK TO THE STUDIO", ZIndex = 53, Parent = root })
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
	gradient(bg, Color3.fromRGB(196, 150, 70), Color3.fromRGB(110, 34, 40), 60)
	tween(bg, 0.4, { BackgroundTransparency = 0.05 })
	sunburst(root, Color3.fromRGB(255, 236, 190), 24)
	label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromScale(0.6, 0.1), Font = Theme.Title, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), Text = "TONIGHT'S CHAMPION", ZIndex = 53, Parent = root })
	local name = label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.9, 0.2), Font = Theme.Title, TextScaled = true, TextColor3 = Color3.fromRGB(246, 238, 220), TextStrokeTransparency = 0.35, TextStrokeColor3 = Color3.fromRGB(20, 14, 18), Text = data.title or "", ZIndex = 53, Parent = root })
	slam(name, 0.35)
	-- Confetti rain
	local palette = { Color3.fromRGB(214, 178, 96), Color3.fromRGB(242, 234, 219), Color3.fromRGB(160, 42, 46), Color3.fromRGB(236, 206, 130), Color3.fromRGB(62, 120, 172), Color3.new(1, 1, 1) }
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
