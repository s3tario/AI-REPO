-- Replays: field tasks are played solo and filmed. Back in the studio each
-- contestant's run is played back, person by person, before the Taskman
-- rates the task.
--
--   * record(players)  samples every contestant's position while a task runs
--   * snapshot(folder) keeps a copy of the task's set so the replay has props
--   * ghost(track)     an avatar wearing the contestant's outfit; clients move
--                      it along the recorded path (UI/Replay.luau)
--   * solo(players)    contestants can't bump into each other during a task
--                      (clients also fade everyone else out, see UI/Replay)

local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Kit = require(script.Parent.Parent.Kit)

local Replay = {}

Replay.STEP = 0.2 -- seconds between samples
Replay.GROUP = "SoloContestants"

local groupReady = false
local function ensureGroup()
	if groupReady then
		return
	end
	groupReady = true
	pcall(function()
		PhysicsService:RegisterCollisionGroup(Replay.GROUP)
		PhysicsService:CollisionGroupSetCollidable(Replay.GROUP, Replay.GROUP, false)
	end)
end

local function setGroup(character: Model?, group: string)
	if not character then
		return
	end
	for _, d in character:GetDescendants() do
		if d:IsA("BasePart") then
			d.CollisionGroup = group
		end
	end
end

-- Solo mode on/off for these players' characters.
function Replay.solo(players: { Player }, on: boolean)
	ensureGroup()
	for _, p in players do
		pcall(setGroup, p.Character, on and Replay.GROUP or "Default")
	end
end

export type Track = { frames: { number }, description: HumanoidDescription?, length: number }

-- Start filming. Returns a stop() function that returns player -> Track.
function Replay.record(players: { Player }): () -> { [Player]: Track }
	local tracks: { [Player]: Track } = {}
	for _, p in players do
		local desc = nil
		local humanoid = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			pcall(function()
				desc = humanoid:GetAppliedDescription()
			end)
		end
		tracks[p] = { frames = {}, description = desc, length = 0 }
	end
	local started = os.clock()
	local nextSample = 0
	local conn = RunService.Heartbeat:Connect(function()
		local t = os.clock() - started
		if t < nextSample then
			return
		end
		nextSample = t + Replay.STEP
		for p, track in tracks do
			local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				local cf = root.CFrame
				local look = cf.LookVector
				local f = track.frames
				-- t, x, y, z, yaw (rounded to keep the remote payload small)
				table.insert(f, math.floor(t * 100) / 100)
				table.insert(f, math.floor(cf.X * 10) / 10)
				table.insert(f, math.floor(cf.Y * 10) / 10)
				table.insert(f, math.floor(cf.Z * 10) / 10)
				table.insert(f, math.floor(math.atan2(-look.X, -look.Z) * 100) / 100)
				track.length = t
			end
		end
	end)
	return function()
		conn:Disconnect()
		return tracks
	end
end

-- A frozen copy of the task's set (props, card table, plates...), kept in
-- ServerStorage until its replay.
function Replay.snapshot(folder: Instance?): Instance?
	if not folder then
		return nil
	end
	local ok, copy = pcall(function()
		local was = folder.Archivable
		folder.Archivable = true
		local c = folder:Clone()
		folder.Archivable = was
		return c
	end)
	if not ok or not copy then
		return nil
	end
	copy.Name = "ReplaySet"
	for _, d in copy:GetDescendants() do
		if d:IsA("ProximityPrompt") or d:IsA("ClickDetector") or d:IsA("BaseScript") or d:IsA("Sound") or d:IsA("BillboardGui") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanTouch = false
		end
	end
	copy.Parent = ServerStorage
	return copy
end

local function fallbackGhost(name: string): Model
	-- No avatar service (Studio offline, etc.): a simple mannequin.
	local m = Instance.new("Model")
	m.Name = name
	local root = Kit.part({ Name = "HumanoidRootPart", Size = Vector3.new(2, 2, 1), Transparency = 1, CanCollide = false, Parent = m })
	local torso = Kit.part({ Name = "Torso", Size = Vector3.new(2, 2, 1), CFrame = root.CFrame, Color = Color3.fromRGB(90, 140, 255), Material = Enum.Material.SmoothPlastic, CanCollide = false, Anchored = false, Parent = m })
	local head = Kit.part({ Name = "Head", Shape = Enum.PartType.Ball, Size = Vector3.new(1.3, 1.3, 1.3), CFrame = root.CFrame * CFrame.new(0, 1.65, 0), Color = Color3.fromRGB(240, 200, 160), CanCollide = false, Anchored = false, Parent = m })
	local legs = Kit.part({ Name = "Legs", Size = Vector3.new(2, 2, 1), CFrame = root.CFrame * CFrame.new(0, -2, 0), Color = Color3.fromRGB(40, 50, 80), CanCollide = false, Anchored = false, Parent = m })
	Kit.weld(root, torso)
	Kit.weld(root, head)
	Kit.weld(root, legs)
	local h = Instance.new("Humanoid")
	h.DisplayName = name
	h.Parent = m
	m.PrimaryPart = root
	return m
end

local folder: Folder? = nil
local function replayFolder(): Folder
	if folder and folder.Parent then
		return folder
	end
	local f = Instance.new("Folder")
	f.Name = "Replays"
	f.Parent = workspace
	folder = f
	return f
end

-- The ghost actor for one track, standing at the first frame.
function Replay.ghost(track: Track, name: string): Model
	local model: Model? = nil
	if track.description then
		local ok, m = pcall(function()
			return Players:CreateHumanoidModelFromDescription(track.description, Enum.HumanoidRigType.R15)
		end)
		if ok and m then
			model = m
			local animate = m:FindFirstChild("Animate")
			if animate then
				animate:Destroy()
			end
		end
	end
	local m = model or fallbackGhost(name)
	m.Name = "Replay_" .. name
	local humanoid = m:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayName = name
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	end
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CanTouch = false
		end
	end
	local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		root.Anchored = true
	end
	local f = track.frames
	if #f >= 5 then
		m:PivotTo(CFrame.new(f[2], f[3], f[4]) * CFrame.Angles(0, f[5], 0))
	end
	m.Parent = replayFolder()
	return m
end

function Replay.clear()
	if folder then
		folder:ClearAllChildren()
	end
end

return Replay
