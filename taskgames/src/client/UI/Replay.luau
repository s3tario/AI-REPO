-- Studio replays, the prize reveal card, and solo mode.
--   Replay {ghost, frames, speed, seconds, name, title} | {close}
--     The server creates a ghost avatar; this moves it along the recorded
--     path locally (smooth, no network jitter) and films it with a TV-style
--     camera under a letterboxed "REPLAY" overlay.
--   PrizeReveal {name, item, value, onBoard, question, seconds} | {close}
--   Solo {on, ids}: during field tasks, everyone else fades to a faint ghost.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)
local make = Theme.make
local label = Theme.label

local Replay = {}

local player = Players.LocalPlayer
local gui: ScreenGui
local overlay: Frame
local nameLabel: TextLabel
local titleLabel: TextLabel
local dot: Frame
local prizeCard: Frame
local prizeName: TextLabel
local prizeItem: TextLabel
local prizeValue: TextLabel
local prizeBadge: Frame
local prizeQuestion: TextLabel

local WALK = "rbxassetid://507777826" -- R15Walk (Roblox)
local IDLE = "rbxassetid://507766388" -- R15Idle (Roblox)

local playing: { conn: RBXScriptConnection?, tracks: { AnimationTrack } }? = nil
local soloIds: { [number]: boolean } = {}
local soloConn: RBXScriptConnection? = nil

function Replay.init(screen: ScreenGui)
	gui = screen
	overlay = make("Frame", { Name = "ReplayOverlay", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 40, Parent = gui })
	for _, top in { true, false } do
		make("Frame", {
			AnchorPoint = Vector2.new(0, top and 0 or 1),
			Position = UDim2.fromScale(0, top and 0 or 1),
			Size = UDim2.new(1, 0, 0.11, 0),
			BackgroundColor3 = Color3.new(0, 0, 0),
			BorderSizePixel = 0,
			ZIndex = 40,
			Parent = overlay,
		})
	end
	dot = make("Frame", { Position = UDim2.new(0, 28, 0.035, 0), Size = UDim2.fromOffset(18, 18), BackgroundColor3 = Color3.fromRGB(255, 40, 60), ZIndex = 41, Parent = overlay }, { Theme.corner(9) })
	label({ Position = UDim2.new(0, 54, 0.025, 0), Size = UDim2.fromOffset(200, 34), Font = Theme.Title, TextSize = 30, TextXAlignment = Enum.TextXAlignment.Left, Text = "REPLAY", ZIndex = 41, Parent = overlay })
	titleLabel = label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -28, 0.025, 0), Size = UDim2.fromOffset(420, 34), Font = Theme.Title, TextSize = 24, TextColor3 = Theme.Gold, TextXAlignment = Enum.TextXAlignment.Right, Text = "", ZIndex = 41, Parent = overlay })
	local plate = make("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 28, 0.86, 0), Size = UDim2.fromOffset(0, 54), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Theme.Panel, BackgroundTransparency = 0.05, ZIndex = 41, Parent = overlay }, { Theme.corner(10), Theme.stroke(Theme.Gold, 2), Theme.pad(10) })
	make("UIGradient", { Color = ColorSequence.new(Theme.PanelLight, Theme.Panel), Rotation = 90, Parent = plate })
	nameLabel = label({ Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.Title, TextSize = 30, TextWrapped = false, Text = "", ZIndex = 42, Parent = plate })

	-- Prize reveal: a big cream card with the item and its value
	prizeCard = make("Frame", { Name = "PrizeReveal", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromOffset(560, 330), BackgroundColor3 = Theme.Cream, Visible = false, ZIndex = 30, Parent = gui }, { Theme.corner(18), Theme.stroke(Theme.Gold, 4) })
	prizeQuestion = label({ Position = UDim2.fromOffset(24, 16), Size = UDim2.new(1, -48, 0, 44), Font = Theme.Serif, TextSize = 16, TextColor3 = Theme.Ink, Text = "", ZIndex = 31, Parent = prizeCard })
	prizeName = label({ Position = UDim2.fromOffset(24, 66), Size = UDim2.new(1, -48, 0, 34), Font = Theme.Title, TextSize = 26, TextColor3 = Color3.fromRGB(150, 40, 70), Text = "", ZIndex = 31, Parent = prizeCard })
	prizeItem = label({ Position = UDim2.fromOffset(24, 104), Size = UDim2.new(1, -48, 0, 90), Font = Theme.Title, TextScaled = true, TextColor3 = Theme.Ink, Text = "", ZIndex = 31, Parent = prizeCard })
	prizeBadge = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 206), Size = UDim2.fromOffset(240, 100), BackgroundColor3 = Theme.Gold, ZIndex = 31, Parent = prizeCard }, { Theme.corner(50), Theme.stroke(Color3.fromRGB(150, 100, 20), 3) })
	prizeValue = label({ Size = UDim2.fromScale(1, 1), Font = Theme.Title, TextScaled = true, TextColor3 = Theme.Ink, Text = "", ZIndex = 32, Parent = prizeBadge })
	make("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16), Parent = prizeValue })
end

---------------------------------------------------------------------------
-- Replays
---------------------------------------------------------------------------

local function stopReplay()
	if playing then
		if playing.conn then
			playing.conn:Disconnect()
		end
		for _, t in playing.tracks do
			pcall(function()
				t:Stop()
			end)
		end
		playing = nil
	end
	overlay.Visible = false
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Custom
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		camera.CameraSubject = humanoid
	end
end

local function loadTrack(model: Model, id: string): AnimationTrack?
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return nil
	end
	local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator", humanoid)
	local anim = Instance.new("Animation")
	anim.AnimationId = id
	local ok, track = pcall(function()
		return (animator :: Animator):LoadAnimation(anim)
	end)
	if ok and track then
		track.Looped = true
		return track
	end
	return nil
end

-- frames: flat { t, x, y, z, yaw, t, x, ... }
local function sample(frames: { number }, t: number): (CFrame, number)
	local n = #frames // 5
	if n == 0 then
		return CFrame.new(), 0
	end
	local i = 1
	-- frames are evenly spaced, so jump close and walk
	while i < n and frames[(i * 5) + 1] <= t do
		i += 1
	end
	local a = (i - 1) * 5
	local b = math.min(i, n - 1) * 5
	local t0, t1 = frames[a + 1], frames[b + 1]
	local alpha = t1 > t0 and math.clamp((t - t0) / (t1 - t0), 0, 1) or 0
	local p0 = Vector3.new(frames[a + 2], frames[a + 3], frames[a + 4])
	local p1 = Vector3.new(frames[b + 2], frames[b + 3], frames[b + 4])
	local y0, y1 = frames[a + 5], frames[b + 5]
	local dy = (y1 - y0 + math.pi) % (2 * math.pi) - math.pi
	local pos = p0:Lerp(p1, alpha)
	local speed = t1 > t0 and (Vector3.new(p1.X - p0.X, 0, p1.Z - p0.Z)).Magnitude / (t1 - t0) or 0
	return CFrame.new(pos) * CFrame.Angles(0, y0 + dy * alpha, 0), speed
end

function Replay.play(d: { [string]: any })
	stopReplay()
	if d.close then
		return
	end
	local ghost = d.ghost :: Model?
	local frames = d.frames :: { number }?
	if not (ghost and frames and #frames >= 10) then
		return
	end
	local root = ghost:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	overlay.Visible = true
	nameLabel.Text = string.upper(d.name or "")
	titleLabel.Text = d.title or ""
	local walk = loadTrack(ghost, WALK)
	local idle = loadTrack(ghost, IDLE)
	local tracks = {}
	if walk then
		table.insert(tracks, walk)
	end
	if idle then
		table.insert(tracks, idle)
		idle:Play()
	end
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	local speed = d.speed or 1
	local started = os.clock()
	local camPos: Vector3? = nil
	local walking = false
	local state = { conn = nil :: RBXScriptConnection?, tracks = tracks }
	playing = state
	state.conn = RunService.RenderStepped:Connect(function(dt)
		local t = (os.clock() - started) * speed
		local cf, v = sample(frames, t)
		-- the root sits about 3 studs above the floor, like the original character
		ghost:PivotTo(cf)
		local moving = v > 1.5
		if moving ~= walking and walk and idle then
			walking = moving
			if moving then
				idle:Stop(0.2)
				walk:Play(0.2)
			else
				walk:Stop(0.2)
				idle:Play(0.2)
			end
		end
		if walk and walking then
			walk:AdjustSpeed(math.clamp(v / 14, 0.6, 2.5))
		end
		-- TV camera: behind and above, gently drifting after the ghost
		local want = cf.Position - cf.LookVector * 13 + Vector3.new(0, 7, 0)
		camPos = camPos and camPos:Lerp(want, math.clamp(dt * 2.5, 0, 1)) or want
		camera.CFrame = CFrame.lookAt(camPos :: Vector3, cf.Position + Vector3.new(0, 1, 0))
		dot.BackgroundTransparency = (math.floor(os.clock() * 2) % 2 == 0) and 0 or 0.7
	end)
	task.delay((d.seconds or 8) + 1, function()
		if playing == state then
			stopReplay()
		end
	end)
end

---------------------------------------------------------------------------
-- Prize reveal
---------------------------------------------------------------------------

local revealToken = 0
function Replay.prize(d: { [string]: any })
	revealToken += 1
	local token = revealToken
	if d.close then
		prizeCard.Visible = false
		return
	end
	prizeQuestion.Text = d.question or ""
	prizeName.Text = string.upper(d.name or "") .. " BROUGHT IN..."
	prizeItem.Text = (d.item and d.item ~= "") and d.item or "...nothing at all"
	prizeBadge.Visible = false
	Theme.pop(prizeCard)
	task.delay(math.max(1, (d.seconds or 4) * 0.45), function()
		if token ~= revealToken then
			return
		end
		prizeBadge.Visible = true
		if d.onBoard then
			prizeBadge.BackgroundColor3 = Theme.Gold
			prizeValue.Text = "WORTH " .. tostring(d.value)
		else
			prizeBadge.BackgroundColor3 = Color3.fromRGB(200, 200, 210)
			prizeValue.Text = "NOT ON THE BOARD"
		end
		local scale = prizeBadge:FindFirstChildOfClass("UIScale") or make("UIScale", { Parent = prizeBadge })
		scale.Scale = 1.6
		TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end)
end

---------------------------------------------------------------------------
-- Solo mode
---------------------------------------------------------------------------

local function fade(character: Model?, amount: number)
	if not character then
		return
	end
	for _, d in character:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			(d :: any).LocalTransparencyModifier = amount
		end
	end
end

function Replay.solo(d: { [string]: any })
	table.clear(soloIds)
	if soloConn then
		soloConn:Disconnect()
		soloConn = nil
	end
	if d.on then
		for _, id in d.ids or {} do
			if id ~= player.UserId then
				soloIds[id] = true
			end
		end
		soloConn = RunService.RenderStepped:Connect(function()
			for _, p in Players:GetPlayers() do
				if soloIds[p.UserId] then
					fade(p.Character, 0.85)
				end
			end
		end)
	else
		for _, p in Players:GetPlayers() do
			if p ~= player then
				fade(p.Character, 0)
			end
		end
	end
end

return Replay
