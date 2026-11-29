-- The studio: a big red barn behind the house where tasks are judged.
-- Inside: the Taskman's throne and Pip's desk on the left, contestants'
-- armchairs on the right, a huge screen in the middle and audience benches.

local RunService = game:GetService("RunService")

local Kit = require(script.Parent.Parent.Kit)
local Places = require(script.Parent.Parent.Places)
local Building = require(script.Parent.Building)
local Furniture = require(script.Parent.Furniture)

local part = Kit.part

local Studio = {}

local RED = Color3.fromRGB(196, 36, 40)
local WHITE = Color3.fromRGB(245, 244, 238)
local GOLD = Color3.fromRGB(214, 170, 70)

local CX, CZ = 20, -160 -- barn centre
local HALF_W, HALF_L = 23, 32 -- half width (x) and half length (z)
local WALL_H = 16
local FLOOR_Y = 0.5

local screenTitle: TextLabel? = nil
local screenBody: TextLabel? = nil
local seatLabels: { { name: TextLabel, points: TextLabel } } = {}
local seatChairs: { Model } = {}
local seatInfo: { { cf: CFrame, fabric: Color3, parent: Instance, style: string } } = {}
local npcs: { [string]: Model } = {}
local npcHome: { [string]: Instance } = {}
local hostSeat: Seat? = nil
local pipSpot: CFrame? = nil
local ledParts: { BasePart } = {}
local washLights: { SpotLight } = {}

local function gambrel(parent: Instance)
	-- Profile across X: eave (23,16) -> knee (14,27) -> ridge (0,32)
	local profile = { { HALF_W + 1.2, WALL_H - 0.9 }, { 14, 27 }, { 0, 32.4 } }
	local length = HALF_L * 2 + 3
	for _, side in { 1, -1 } do
		for i = 1, 2 do
			local p1 = Vector3.new(CX + side * profile[i][1], profile[i][2], CZ)
			local p2 = Vector3.new(CX + side * profile[i + 1][1], profile[i + 1][2], CZ)
			local d = p2 - p1
			local n = Vector3.new(side * math.abs(d.Y), math.abs(d.X), 0).Unit
			local cf = CFrame.fromMatrix((p1 + p2) / 2 + n * 0.45, Vector3.zAxis, n)
			part({ Name = "BarnRoof", Size = Vector3.new(length, 0.9, d.Magnitude + 0.6), CFrame = cf, Color = Color3.fromRGB(70, 72, 76), Material = Enum.Material.CorrodedMetal, Parent = parent })
		end
	end
	part({ Name = "BarnRidge", Size = Vector3.new(1.4, 0.6, length), Position = Vector3.new(CX, 33.3, CZ), Color = Color3.fromRGB(60, 60, 64), Material = Enum.Material.Metal, Parent = parent })
	-- Gable ends (front and back)
	for _, z in { CZ + HALF_L, CZ - HALF_L } do
		local face = z > CZ and 0.5 or -0.5
		part({ Name = "GableMid", Size = Vector3.new(28, 11, 1), Position = Vector3.new(CX, WALL_H + 5.5, z - face), Color = RED, Material = Enum.Material.Wood, Parent = parent })
		for _, side in { 1, -1 } do
			local w = Instance.new("WedgePart")
			w.Anchored = true
			w.Size = Vector3.new(1, 11, 9)
			w.CFrame = CFrame.new(CX + side * 18.5, WALL_H + 5.5, z - face) * CFrame.Angles(0, side == 1 and math.rad(-90) or math.rad(90), 0)
			w.Color = RED
			w.Material = Enum.Material.Wood
			w.Parent = parent
		end
		Kit.triangle(parent, CFrame.new(CX, 27, z - face), 28, 5.4, 1, { Name = "GableTop", Color = RED, Material = Enum.Material.Wood })
	end
	-- Hay-loft door on the front gable, white X-braced
	local loft = Vector3.new(CX, WALL_H + 5, CZ + HALF_L + 0.2)
	part({ Name = "LoftDoor", Size = Vector3.new(7, 7, 0.3), Position = loft, Color = RED, Material = Enum.Material.Wood, Parent = parent })
	part({ Name = "LoftTrim", Size = Vector3.new(7.6, 7.6, 0.2), Position = loft - Vector3.new(0, 0, 0.1), Color = WHITE, Parent = parent })
	for _, a in { 45, -45 } do
		part({ Name = "LoftBrace", Size = Vector3.new(0.5, 9.4, 0.15), CFrame = CFrame.new(loft + Vector3.new(0, 0, 0.2)) * CFrame.Angles(0, 0, math.rad(a)), Color = WHITE, CanCollide = false, Parent = parent })
	end
end

local function slidingDoors(parent: Instance)
	local z = CZ + HALF_L + 0.6
	part({ Name = "DoorTrack", Size = Vector3.new(40, 0.5, 0.5), Position = Vector3.new(CX, 14.6, z + 0.2), Color = Color3.fromRGB(40, 40, 40), Material = Enum.Material.Metal, Parent = parent })
	for _, side in { -1, 1 } do
		local center = Vector3.new(CX + side * 13.5, 7.2, z)
		part({ Name = "BarnDoor", Size = Vector3.new(9, 14, 0.4), Position = center, Color = RED, Material = Enum.Material.Wood, Parent = parent })
		for _, edge in { { 0, 6.7, 9, 0.6 }, { 0, -6.7, 9, 0.6 }, { 4.2, 0, 0.6, 14 }, { -4.2, 0, 0.6, 14 } } do
			part({ Name = "DoorTrim", Size = Vector3.new(edge[3], edge[4], 0.2), Position = center + Vector3.new(edge[1], edge[2], 0.25), Color = WHITE, CanCollide = false, Parent = parent })
		end
		for _, a in { 57, -57 } do
			part({ Name = "DoorBrace", Size = Vector3.new(0.6, 15, 0.15), CFrame = CFrame.new(center + Vector3.new(0, 0, 0.3)) * CFrame.Angles(0, 0, math.rad(a)), Color = WHITE, CanCollide = false, Parent = parent })
		end
	end
	-- Lantern sconces either side of the opening
	for _, side in { -1, 1 } do
		local l = part({ Name = "BarnLantern", Size = Vector3.new(1, 1.6, 1), Position = Vector3.new(CX + side * 10, 12, z + 0.6), Color = Color3.fromRGB(30, 30, 30), Material = Enum.Material.Metal, Parent = parent })
		Kit.light(l, "PointLight", { Range = 16, Brightness = 1, Color = Color3.fromRGB(255, 210, 150) })
	end
	local sign = part({ Name = "StudioSign", Size = Vector3.new(16, 3, 0.4), Position = Vector3.new(CX, 15.6, z + 0.5), Color = Color3.fromRGB(30, 28, 32), Parent = parent })
	Kit.surfaceText(sign, "TASKGAMES STUDIO", Enum.NormalId.Front, GOLD)
end

local function taskmanNPC(parent: Instance, cf: CFrame): Model
	-- A large man in a navy three-piece suit and red bow tie, silver hair,
	-- big moustache, sitting in his throne with his arms folded.
	local m = Instance.new("Model")
	m.Name = "TaskmanNPC"
	local suit = Color3.fromRGB(30, 40, 70)
	local skin = Color3.fromRGB(232, 190, 160)
	local function b(name, size, offset, color, material)
		return part({ Name = name, Size = size, CFrame = cf * CFrame.new(offset), Color = color, Material = material or Enum.Material.Fabric, CanCollide = false, Parent = m })
	end
	b("Legs", Vector3.new(3, 1.4, 3.4), Vector3.new(0, 3.2, -1.2), suit)
	b("Shins", Vector3.new(3, 3, 1.4), Vector3.new(0, 1.6, -3), suit)
	b("Boots", Vector3.new(3.2, 0.8, 2), Vector3.new(0, 0.4, -3.4), Color3.fromRGB(80, 45, 25), Enum.Material.Leather)
	b("Torso", Vector3.new(4.2, 4.6, 2.4), Vector3.new(0, 6.2, 0.4), suit)
	b("Vest", Vector3.new(2, 3.6, 0.2), Vector3.new(0, 6.4, -0.9), Color3.fromRGB(110, 100, 90))
	b("Shirt", Vector3.new(0.8, 3.6, 0.21), Vector3.new(0, 6.6, -0.95), Color3.new(1, 1, 1))
	b("BowTie", Vector3.new(1.4, 0.6, 0.3), Vector3.new(0, 8.1, -1.05), Color3.fromRGB(190, 30, 35), Enum.Material.SmoothPlastic)
	b("FoldedArms", Vector3.new(4.6, 1.2, 1.4), Vector3.new(0, 5.8, -1.4), suit)
	b("HandL", Vector3.new(1, 1, 1), Vector3.new(-1.9, 5.8, -2), skin, Enum.Material.SmoothPlastic)
	b("HandR", Vector3.new(1, 1, 1), Vector3.new(1.9, 5.8, -2), skin, Enum.Material.SmoothPlastic)
	local head = b("Head", Vector3.new(2.4, 2.8, 2.4), Vector3.new(0, 9.9, 0.2), skin, Enum.Material.SmoothPlastic)
	b("Hair", Vector3.new(2.6, 1, 2.6), Vector3.new(0, 11.5, 0.4), Color3.fromRGB(205, 205, 210), Enum.Material.Sand)
	b("Quiff", Vector3.new(1.6, 0.7, 1.2), Vector3.new(0.3, 12, -0.6), Color3.fromRGB(205, 205, 210), Enum.Material.Sand)
	b("Moustache", Vector3.new(1.8, 0.45, 0.3), Vector3.new(0, 9.4, -1.05), Color3.fromRGB(200, 200, 205), Enum.Material.Sand)
	for _, x in { -0.55, 0.55 } do
		b("Eye", Vector3.new(0.35, 0.35, 0.1), Vector3.new(x, 10.3, -1.02), Color3.fromRGB(25, 25, 30), Enum.Material.SmoothPlastic)
		b("Brow", Vector3.new(0.7, 0.22, 0.12), Vector3.new(x, 10.75, -1.04), Color3.fromRGB(60, 60, 65), Enum.Material.SmoothPlastic)
	end
	m.PrimaryPart = head
	m.Parent = parent
	Kit.billboard(head, "THE TASKMAN", Vector3.new(0, 3.2, 0), GOLD, 90)
	return m
end

local function pipNPC(parent: Instance, base: Vector3): Model
	local m = Instance.new("Model")
	m.Name = "PipNPC"
	local body = Kit.cylinder({ Name = "Body", Color = Color3.fromRGB(90, 170, 220), Material = Enum.Material.Metal, CanCollide = false, Parent = m }, base, 3.4, 2.6)
	Kit.ball({ Name = "Head", Color = Color3.fromRGB(220, 225, 235), Material = Enum.Material.Metal, CanCollide = false, Parent = m }, base + Vector3.new(0, 4.4, 0), 2.3)
	Kit.ball({ Name = "Eye", Color = Color3.fromRGB(80, 255, 200), Material = Enum.Material.Neon, CanCollide = false, Parent = m }, base + Vector3.new(0, 4.6, 1), 0.8)
	part({ Name = "Antenna", Size = Vector3.new(0.18, 1.2, 0.18), Position = base + Vector3.new(0, 6.1, 0), Color = Color3.fromRGB(60, 60, 60), CanCollide = false, Parent = m })
	Kit.ball({ Name = "AntennaTip", Color = Color3.fromRGB(255, 80, 80), Material = Enum.Material.Neon, CanCollide = false, Parent = m }, base + Vector3.new(0, 6.8, 0), 0.5)
	part({ Name = "Clipboard", Size = Vector3.new(1.4, 1.9, 0.15), CFrame = CFrame.new(base + Vector3.new(1.4, 2.4, 1)) * CFrame.Angles(math.rad(-20), 0, 0), Color = Color3.fromRGB(150, 110, 70), Material = Enum.Material.Wood, CanCollide = false, Parent = m })
	m.PrimaryPart = body
	m.Parent = parent
	Kit.billboard(body, "PIP", Vector3.new(0, 6.5, 0), Color3.fromRGB(150, 230, 255), 90)
	return m
end

local function interior(parent: Instance)
	-- Floor
	part({ Name = "StudioFloor", Size = Vector3.new(HALF_W * 2 - 1, 0.5, HALF_L * 2 - 1), Position = Vector3.new(CX, 0.25, CZ), Color = Color3.fromRGB(120, 85, 55), Material = Enum.Material.WoodPlanks, Parent = parent })
	-- Stage across the back half
	local stageY = FLOOR_Y + 1.5
	part({ Name = "Stage", Size = Vector3.new(HALF_W * 2 - 2, 1.5, 24), Position = Vector3.new(CX, FLOOR_Y + 0.75, CZ - 18), Color = Color3.fromRGB(40, 30, 40), Material = Enum.Material.Carpet, Parent = parent })
	part({ Name = "StageEdge", Size = Vector3.new(HALF_W * 2 - 2, 0.4, 0.6), Position = Vector3.new(CX, stageY - 0.1, CZ - 6), Color = GOLD, Material = Enum.Material.Metal, Parent = parent })
	-- LED strip along the stage front (colours cycle; see startShow)
	local segments = 28
	local width = HALF_W * 2 - 2
	for i = 0, segments - 1 do
		local led = part({ Name = "StageLED", Size = Vector3.new(width / segments - 0.15, 0.35, 0.2), Position = Vector3.new(CX - width / 2 + (i + 0.5) * width / segments, stageY - 0.75, CZ - 5.75), Color = Color3.fromHSV(i / segments, 0.8, 1), Material = Enum.Material.Neon, CanCollide = false, Parent = parent })
		table.insert(ledParts, led)
	end
	for i = 0, 2 do
		part({ Name = "StageStep", Size = Vector3.new(8, 0.5, 1.2), Position = Vector3.new(CX + (i - 1) * 16, FLOOR_Y + 0.25, CZ - 5.4), Color = Color3.fromRGB(40, 30, 40), Material = Enum.Material.Carpet, Parent = parent })
	end

	-- The big screen on the back wall
	local screen = part({ Name = "StudioScreen", Size = Vector3.new(24, 13, 0.4), Position = Vector3.new(CX, stageY + 9.5, CZ - HALF_L + 1.2), Color = Color3.fromRGB(10, 10, 14), Parent = parent })
	part({ Name = "ScreenFrame", Size = Vector3.new(25, 14, 0.3), Position = screen.Position - Vector3.new(0, 0, 0.2), Color = GOLD, Material = Enum.Material.Metal, Parent = parent })
	-- Glowing neon rim round the screen
	for _, edge in { { 0, 7.25, 25.6, 0.4 }, { 0, -7.25, 25.6, 0.4 }, { 12.75, 0, 0.4, 14.9 }, { -12.75, 0, 0.4, 14.9 } } do
		local rim = part({ Name = "ScreenRim", Size = Vector3.new(edge[3], edge[4], 0.3), Position = screen.Position + Vector3.new(edge[1], edge[2], 0.05), Color = Color3.fromRGB(255, 92, 200), Material = Enum.Material.Neon, CanCollide = false, Parent = parent })
		table.insert(ledParts, rim)
	end
	-- Coloured wash lights from the back corners
	for _, w in { { -18, Color3.fromRGB(255, 70, 170) }, { 18, Color3.fromRGB(60, 150, 255) } } do
		local can = part({ Name = "WashLight", Size = Vector3.new(1.4, 1.4, 1.8), CFrame = CFrame.lookAt(Vector3.new(CX + w[1], WALL_H - 1.5, CZ - HALF_L + 3), Vector3.new(CX, stageY, CZ - 14)), Color = Color3.fromRGB(25, 25, 25), Material = Enum.Material.Metal, Parent = parent })
		local light = Kit.light(can, "SpotLight", { Range = 40, Brightness = 3, Angle = 55, Face = Enum.NormalId.Front, Color = w[2], Shadows = false }) :: SpotLight
		table.insert(washLights, light)
	end
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.LightInfluence = 0
	gui.Brightness = 1.5
	gui.Parent = screen
	-- Broadcast frame: deep ink gradient, a lower band, brass rules and the monogram
	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BorderSizePixel = 0
	bg.BackgroundColor3 = Color3.new(1, 1, 1)
	bg.Parent = gui
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(46, 20, 30)), ColorSequenceKeypoint.new(0.55, Color3.fromRGB(18, 16, 26)), ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 10, 16)) })
	grad.Rotation = 90
	grad.Parent = bg
	for _, y in { 0.3, 0.315 } do
		local r = Instance.new("Frame")
		r.BorderSizePixel = 0
		r.Position = UDim2.fromScale(0.05, y)
		r.Size = UDim2.new(0.9, 0, 0, y == 0.3 and 4 or 2)
		r.BackgroundColor3 = GOLD
		r.BackgroundTransparency = y == 0.3 and 0 or 0.6
		r.Parent = gui
	end
	local inset = Instance.new("Frame")
	inset.BackgroundTransparency = 1
	inset.Position = UDim2.fromOffset(12, 12)
	inset.Size = UDim2.new(1, -24, 1, -24)
	inset.Parent = gui
	local insetStroke = Instance.new("UIStroke")
	insetStroke.Color = GOLD
	insetStroke.Transparency = 0.55
	insetStroke.Thickness = 2
	insetStroke.Parent = inset
	local title = Instance.new("TextLabel")
	title.Position = UDim2.fromScale(0.05, 0.04)
	title.Size = UDim2.fromScale(0.9, 0.24)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.Oswald
	title.TextScaled = true
	title.TextColor3 = GOLD
	title.Text = "TASKGAMES"
	title.Parent = gui
	local body = Instance.new("TextLabel")
	body.Position = UDim2.fromScale(0.07, 0.36)
	body.Size = UDim2.fromScale(0.86, 0.56)
	body.BackgroundTransparency = 1
	body.Font = Enum.Font.Merriweather
	body.TextScaled = true
	body.TextWrapped = true
	body.TextColor3 = Color3.new(1, 1, 1)
	body.Text = "Next episode soon."
	body.Parent = gui
	screenTitle, screenBody = title, body

	-- Taskman's throne on a dais (left), Pip's stool and desk beside it
	local throneBase = Vector3.new(CX - 15, stageY, CZ - 20)
	part({ Name = "Dais", Size = Vector3.new(8, 1, 7), Position = throneBase + Vector3.new(0, 0.5, 0), Color = Color3.fromRGB(110, 25, 35), Material = Enum.Material.Carpet, Parent = parent })
	local tb = throneBase + Vector3.new(0, 1, 0)
	local facing = CFrame.lookAt(tb, tb + Vector3.new(0.6, 0, 1))
	local leather = Color3.fromRGB(130, 30, 30)
	local hostThrone = Studio.throne(parent, facing, { name = "TaskmanThrone", scale = 1.15, body = leather, bodyMat = Enum.Material.Leather, trim = GOLD, trimMat = Enum.Material.Metal, cushion = Color3.fromRGB(150, 36, 40), jewels = true })
	local throneSeat = hostThrone:FindFirstChildOfClass("Seat") :: Seat
	throneSeat.Name = "HostSeat"
	Places.add("seat_host", facing * CFrame.new(0, 4.4, -0.4), Vector3.new(4, 1, 4), true)
	npcs.Taskman = taskmanNPC(parent, facing * CFrame.new(0, 3.4, -0.4))
	npcHome.Taskman = parent
	hostSeat = throneSeat

	local pipBase = Vector3.new(CX - 6, stageY, CZ - 18)
	Furniture.table(parent, CFrame.lookAt(pipBase + Vector3.new(0, 0, -1.6), pipBase + Vector3.new(0.5, 0, 4)), 4, 2, 3, WHITE)
	part({ Name = "DeskBell", Shape = Enum.PartType.Ball, Size = Vector3.new(0.8, 0.8, 0.8), Position = pipBase + Vector3.new(0.8, 3.3, -1.6), Color = GOLD, Material = Enum.Material.Metal, Parent = parent })
	Places.add("seat_pip", CFrame.lookAt(pipBase + Vector3.new(0, 3, 0.6), pipBase + Vector3.new(0.5, 3, 6)), Vector3.new(3, 1, 3), true)
	npcs.Pip = pipNPC(parent, pipBase + Vector3.new(0, 0, 0.8))
	npcHome.Pip = parent
	pipSpot = CFrame.lookAt(pipBase + Vector3.new(0, 3, 0.8), pipBase + Vector3.new(0.5, 3, 6))

	-- Contestants' armchairs (right), each with a nameplate and a score
	local fabric = { Color3.fromRGB(40, 70, 110), Color3.fromRGB(50, 100, 70), Color3.fromRGB(120, 60, 100), Color3.fromRGB(150, 100, 40), Color3.fromRGB(110, 40, 40), Color3.fromRGB(60, 60, 60) }
	for i = 1, 6 do
		local x = CX + 2 + (i - 1) * 4.6
		local base = Vector3.new(x, stageY, CZ - 20)
		local cf = CFrame.lookAt(base, base + Vector3.new(-0.15, 0, 1))
		seatChairs[i] = Furniture.armchair(parent, cf, fabric[i])
		seatInfo[i] = { cf = cf, fabric = fabric[i], parent = parent, style = "armchair" }
		local plate = part({ Name = "Nameplate", Size = Vector3.new(3.6, 1, 0.3), CFrame = cf * CFrame.new(0, 0.6, -2.1), Color = Color3.fromRGB(30, 28, 32), Parent = parent })
		local nameLabel = Kit.surfaceText(plate, "", Enum.NormalId.Front, GOLD)
		local scoreHolder = part({ Name = "ScoreAnchor", Size = Vector3.new(0.2, 0.2, 0.2), CFrame = cf * CFrame.new(0, 7.5, 0), Transparency = 1, CanCollide = false, Parent = parent })
		local pointsLabel = Kit.billboard(scoreHolder, "", Vector3.new(0, 0, 0), Color3.new(1, 1, 1), 120)
		seatLabels[i] = { name = nameLabel, points = pointsLabel }
		Places.add("seat_" .. i, cf * CFrame.new(0, 3, -0.2), Vector3.new(3, 1, 3), true)
	end

	-- Audience benches facing the stage
	for row = 0, 2 do
		for _, side in { -1, 1 } do
			local z = CZ + 6 + row * 6
			part({ Name = "Bench", Size = Vector3.new(16, 0.5, 2), Position = Vector3.new(CX + side * 10, FLOOR_Y + 1.8, z), Color = Color3.fromRGB(110, 80, 55), Material = Enum.Material.Wood, Parent = parent })
			part({ Name = "BenchBack", Size = Vector3.new(16, 2, 0.4), Position = Vector3.new(CX + side * 10, FLOOR_Y + 3, z + 1), Color = Color3.fromRGB(110, 80, 55), Material = Enum.Material.Wood, Parent = parent })
			part({ Name = "BenchBase", Size = Vector3.new(15, 1.6, 1.4), Position = Vector3.new(CX + side * 10, FLOOR_Y + 0.8, z), Color = Color3.fromRGB(90, 65, 45), Material = Enum.Material.Wood, Parent = parent })
		end
	end
	Places.add("audience", CFrame.new(CX, FLOOR_Y + 3, CZ + 12), Vector3.new(36, 1, 14), true)
	Places.add("studio", CFrame.new(CX, stageY, CZ - 12), Vector3.new(30, 1, 8), true)

	-- Hay bales and lanterns for atmosphere
	for i = 0, 5 do
		local side = i % 2 == 0 and -1 or 1
		part({ Name = "HayBale", Size = Vector3.new(4, 2.4, 2.6), Position = Vector3.new(CX + side * (HALF_W - 3), FLOOR_Y + 1.2 + math.floor(i / 2) % 2 * 2.4, CZ + 20 - math.floor(i / 2) * 3), Color = Color3.fromRGB(215, 185, 100), Material = Enum.Material.Fabric, Parent = parent })
	end

	-- Rafters with string lights
	for z = CZ - HALF_L + 4, CZ + HALF_L - 4, 8 do
		part({ Name = "TieBeam", Size = Vector3.new(HALF_W * 2 - 1, 1, 1), Position = Vector3.new(CX, WALL_H - 0.5, z), Color = Color3.fromRGB(90, 60, 40), Material = Enum.Material.Wood, Parent = parent })
	end
	for _, side in { -1, 1 } do
		for i = 0, 24 do
			local z = CZ - HALF_L + 3 + i * 2.5
			local x = CX + side * 8
			local bulb = part({ Name = "StringLight", Shape = Enum.PartType.Ball, Size = Vector3.new(0.45, 0.45, 0.45), Position = Vector3.new(x, WALL_H - 1.6 - math.abs(math.sin(i * 0.65)) * 1.2, z), Color = Color3.fromRGB(255, 220, 160), Material = Enum.Material.Neon, CanCollide = false, Parent = parent })
			if i % 5 == 0 then
				Kit.light(bulb, "PointLight", { Range = 18, Brightness = 1, Color = Color3.fromRGB(255, 210, 160), Shadows = i % 10 == 0 })
			end
		end
	end
	-- Spotlights on the stage
	for _, x in { CX - 15, CX, CX + 14 } do
		local can = part({ Name = "Spotlight", Size = Vector3.new(1.4, 1.4, 2), CFrame = CFrame.lookAt(Vector3.new(x, WALL_H - 1.2, CZ - 4), Vector3.new(x, stageY, CZ - 20)), Color = Color3.fromRGB(25, 25, 25), Material = Enum.Material.Metal, Parent = parent })
		Kit.light(can, "SpotLight", { Range = 34, Brightness = 2.2, Angle = 40, Face = Enum.NormalId.Front, Color = Color3.fromRGB(255, 240, 220), Shadows = true })
	end
end

-- Slowly cycle the LED colours and wash lights: a gentle chase, not a strobe.
local function startShow()
	local t = 0
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.1 then
			return
		end
		t += acc
		acc = 0
		local n = #ledParts
		for i, led in ledParts do
			led.Color = Color3.fromHSV(((i / n) + t * 0.08) % 1, 0.75, 1)
		end
		for i, light in washLights do
			light.Color = Color3.fromHSV((t * 0.05 + i * 0.5) % 1, 0.7, 1)
		end
	end)
end

function Studio.build(parent: Instance)
	local barn = Instance.new("Model")
	barn.Name = "StudioBarn"
	barn.Parent = parent

	local y = FLOOR_Y
	local x0, x1 = CX - HALF_W, CX + HALF_W
	local z0, z1 = CZ - HALF_L, CZ + HALF_L
	part({ Name = "BarnFoundation", Size = Vector3.new(HALF_W * 2 + 0.6, 0.6, HALF_L * 2 + 0.6), Position = Vector3.new(CX, 0.2, CZ), Color = Color3.fromRGB(140, 135, 128), Material = Enum.Material.Concrete, Parent = barn })
	local opts = { style = "batten", color = RED, interior = Color3.fromRGB(150, 110, 75) }
	Building.wall(barn, Vector3.new(x0, y, z1), Vector3.new(x1, y, z1), WALL_H, {
		{ along = HALF_W, y = 0, w = 18, h = 14, kind = "opening" },
	}, opts)
	Building.wall(barn, Vector3.new(x1, y, z0), Vector3.new(x0, y, z0), WALL_H, {}, opts)
	local sideWindows = {}
	for i = 0, 3 do
		table.insert(sideWindows, { along = 10 + i * 15, y = 6, w = 4, h = 5, kind = "window", shutters = false, grid = { 2, 2 } })
	end
	Building.wall(barn, Vector3.new(x0, y, z0), Vector3.new(x0, y, z1), WALL_H, sideWindows, opts)
	Building.wall(barn, Vector3.new(x1, y, z1), Vector3.new(x1, y, z0), WALL_H, sideWindows, opts)
	gambrel(barn)
	slidingDoors(barn)
	interior(barn)
	startShow()
	Places.add("barn_yard", CFrame.new(CX, 0.3, CZ + HALF_L + 14), Vector3.new(44, 1, 16), false)
	return barn
end

function Studio.setScreen(title: string, body: string)
	if screenTitle and screenBody then
		screenTitle.Text = title
		screenBody.Text = body
	end
end

-- `gold` = the contestant owns the Golden Seat pass.
-- Chair styles (Season Pass "cool chairs" and shop chairs). Each returns a Model.
local CHAIRS: { [string]: (Instance, CFrame, Color3) -> Model } = {}

local function chairModel(parent: Instance, name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

local function fab(m: Model, size: Vector3, cf: CFrame, color: Color3, shape: Enum.PartType?)
	return part({ Name = "Upholstery", Shape = shape or Enum.PartType.Block, Size = size, CFrame = cf, Color = color, Material = Enum.Material.Fabric, Parent = m })
end

local BALL, CYL = Enum.PartType.Ball, Enum.PartType.Cylinder
local DARK_WOOD = Color3.fromRGB(62, 40, 26)
local BRASS = Color3.fromRGB(200, 160, 80)

-- A tufted wingback armchair: turned legs, piped cushion, rolled arms,
-- wings, button-tufted back and a row of brass nailheads.
CHAIRS.armchair = function(parent, cf, color)
	local m = chairModel(parent, "WingbackChair")
	local piping = color:Lerp(Color3.new(0, 0, 0), 0.35)
	for _, x in { -1.75, 1.75 } do
		for _, z in { -1.5, 1.5 } do
			part({ Name = "Leg", Shape = CYL, Size = Vector3.new(0.9, 0.38, 0.38), CFrame = cf * CFrame.new(x, 0.45, z) * CFrame.Angles(0, 0, math.rad(90)), Color = DARK_WOOD, Material = Enum.Material.Wood, Parent = m })
			part({ Name = "LegCap", Shape = BALL, Size = Vector3.new(0.34, 0.34, 0.34), CFrame = cf * CFrame.new(x, 0.08, z), Color = BRASS, Material = Enum.Material.Metal, Parent = m })
		end
	end
	fab(m, Vector3.new(4.1, 1.1, 3.7), cf * CFrame.new(0, 1.45, 0), color) -- seat base
	part({ Name = "Skirt", Size = Vector3.new(4.15, 0.12, 3.75), CFrame = cf * CFrame.new(0, 0.92, 0), Color = piping, Material = Enum.Material.Fabric, Parent = m })
	fab(m, Vector3.new(3.1, 0.55, 3.1), cf * CFrame.new(0, 2.25, -0.25), color) -- cushion
	part({ Name = "Piping", Size = Vector3.new(3.15, 0.1, 3.15), CFrame = cf * CFrame.new(0, 2.52, -0.25), Color = piping, Material = Enum.Material.Fabric, Parent = m })
	-- back, slightly reclined, with a rounded crown
	local back = cf * CFrame.new(0, 4.4, 1.55) * CFrame.Angles(math.rad(-8), 0, 0)
	fab(m, Vector3.new(3.4, 4.4, 0.8), back, color)
	fab(m, Vector3.new(1.0, 3.4, 3.4), back * CFrame.new(0, 2.1, 0) * CFrame.Angles(0, math.rad(90), 0), color, CYL)
	for row = 0, 2 do
		for col = -1, 1 do
			if (row + col) % 2 == 0 then
				part({ Name = "Tuft", Shape = BALL, Size = Vector3.new(0.2, 0.2, 0.2), CFrame = back * CFrame.new(col * 0.9, -1.2 + row * 1.1, -0.42), Color = piping, Material = Enum.Material.Fabric, Parent = m })
			end
		end
	end
	-- wings and rolled arms
	for _, side in { -1, 1 } do
		fab(m, Vector3.new(0.5, 2.6, 2.0), cf * CFrame.new(side * 1.9, 4.6, 0.9) * CFrame.Angles(0, side * math.rad(-12), 0), color)
		fab(m, Vector3.new(0.6, 1.3, 3.5), cf * CFrame.new(side * 1.85, 2.7, -0.1), color)
		fab(m, Vector3.new(3.5, 0.85, 0.85), cf * CFrame.new(side * 1.9, 3.4, -0.1) * CFrame.Angles(0, math.rad(90), 0), color, CYL)
		for i = 0, 5 do
			part({ Name = "Nailhead", Shape = BALL, Size = Vector3.new(0.14, 0.14, 0.14), CFrame = cf * CFrame.new(side * 1.85, 2.2 + i * 0.2, -1.88), Color = BRASS, Material = Enum.Material.Metal, Parent = m })
		end
	end
	local seat = Instance.new("Seat")
	seat.Anchored = true
	seat.Transparency = 1
	seat.Size = Vector3.new(2.8, 0.2, 2.6)
	seat.CFrame = cf * CFrame.new(0, 2.55, -0.25)
	seat.Parent = m
	return m
end

-- Thrones. o = { name, scale, body, bodyMat, trim, trimMat, cushion, jewels }
function Studio.throne(parent: Instance, cf: CFrame, o: { [string]: any }): Model
	local s = o.scale or 1
	local m = chairModel(parent, o.name or "Throne")
	local function at(x: number, y: number, z: number): CFrame
		return cf * CFrame.new(x * s, y * s, z * s)
	end
	local function box(name: string, size: Vector3, c: CFrame, color: Color3, mat: Enum.Material, shape: Enum.PartType?)
		return part({ Name = name, Shape = shape or Enum.PartType.Block, Size = size * s, CFrame = c, Color = color, Material = mat, Parent = m })
	end
	local spin = CFrame.Angles(0, math.rad(90), 0)
	box("ThronePlinth", Vector3.new(5.2, 0.5, 4.8), at(0, 0.25, 0), o.trim, o.trimMat)
	for _, x in { -2.05, 2.05 } do
		for _, z in { -1.85, 1.85 } do
			box("ThroneFoot", Vector3.new(0.95, 0.95, 0.95), at(x, 0.8, z), o.trim, o.trimMat, BALL)
		end
	end
	box("ThroneBase", Vector3.new(4.4, 1.7, 4.2), at(0, 1.55, 0), o.body, o.bodyMat)
	box("ThroneApron", Vector3.new(4.6, 0.3, 0.3), at(0, 0.85, -2.15), o.trim, o.trimMat)
	box("Upholstery", Vector3.new(3.4, 0.6, 3.3), at(0, 2.7, -0.25), o.cushion, Enum.Material.Fabric)
	box("ThroneBack", Vector3.new(4.4, 6.6, 0.8), at(0, 5.4, 1.9), o.body, o.bodyMat)
	box("Upholstery", Vector3.new(3.2, 5.0, 0.3), at(0, 5.2, 1.42), o.cushion, Enum.Material.Fabric)
	for row = 0, 2 do
		for col = -1, 1 do
			box("Tuft", Vector3.new(0.22, 0.22, 0.22), at(col * 0.9, 3.9 + row * 1.2, 1.25), o.trim, o.trimMat, BALL)
		end
	end
	-- arched crest with a medallion
	box("ThroneCrest", Vector3.new(4.8, 1.0, 1.0), at(0, 8.9, 1.9), o.trim, o.trimMat)
	box("ThroneArch", Vector3.new(0.9, 3.0, 3.0), at(0, 9.3, 1.9) * spin, o.trim, o.trimMat, CYL)
	box("ThroneMedallion", Vector3.new(0.3, 1.6, 1.6), at(0, 9.4, 1.4) * spin, o.body, o.bodyMat, CYL)
	for _, x in { -2.3, 2.3 } do
		box("ThronePost", Vector3.new(0.6, 8.6, 0.6), at(x, 4.6, 1.9), o.trim, o.trimMat)
		box("Finial", Vector3.new(0.85, 0.85, 0.85), at(x, 9.3, 1.9), o.trim, o.trimMat, BALL)
		-- arms: panel, a rolled top, a ball on the end
		box("ThroneArm", Vector3.new(0.7, 1.4, 3.6), at(x * 0.87, 3.35, -0.1), o.body, o.bodyMat)
		box("ArmRoll", Vector3.new(3.8, 0.8, 0.8), at(x * 0.87, 4.15, -0.1) * spin, o.body, o.bodyMat, CYL)
		box("ArmKnob", Vector3.new(0.9, 0.9, 0.9), at(x * 0.87, 4.15, -2.05), o.trim, o.trimMat, BALL)
	end
	if o.jewels then
		for i, col in { Color3.fromRGB(230, 40, 70), Color3.fromRGB(60, 140, 255), Color3.fromRGB(40, 220, 120) } do
			box("Jewel", Vector3.new(0.42, 0.42, 0.25), at(-1.3 + (i - 1) * 1.3, 8.9, 1.33) * CFrame.Angles(0, 0, math.rad(45)), col, Enum.Material.Neon)
		end
	end
	if o.plaque then
		local plaque = box("ThronePlaque", Vector3.new(2.4, 0.7, 0.12), at(0, 1.7, -2.16), Color3.fromRGB(30, 28, 32), Enum.Material.SmoothPlastic)
		Kit.surfaceText(plaque, o.plaque, Enum.NormalId.Front, GOLD)
	end
	local seat = Instance.new("Seat")
	seat.Anchored = true
	seat.Transparency = 1
	seat.Size = Vector3.new(3.2, 0.3, 3) * s
	seat.CFrame = at(0, 3.05, -0.25)
	seat.Parent = m
	return m
end

-- GOLD / STAR pass: a golden throne with red velvet.
CHAIRS.gold_throne = function(parent, cf, color)
	local m = Studio.throne(parent, cf, { name = "GoldenThrone", scale = 0.82, body = GOLD, bodyMat = Enum.Material.Foil, trim = Color3.fromRGB(255, 215, 110), trimMat = Enum.Material.Metal, cushion = Color3.fromRGB(150, 20, 40), jewels = true })
	local glow = m:FindFirstChild("ThroneArch") :: BasePart?
	if glow then
		Kit.light(glow, "PointLight", { Range = 9, Brightness = 0.6, Color = Color3.fromRGB(255, 210, 120), Shadows = false })
	end
	return m
end

-- The #1 player on the MOST GAME WINS board: a replica of the Taskman's own throne.
CHAIRS.taskman_throne = function(parent, cf, color)
	return Studio.throne(parent, cf, { name = "TaskmanThroneReplica", scale = 0.82, body = Color3.fromRGB(130, 30, 30), bodyMat = Enum.Material.Leather, trim = GOLD, trimMat = Enum.Material.Metal, cushion = Color3.fromRGB(150, 36, 40), jewels = true, plaque = "No.1" })
end

CHAIRS.recliner = function(parent, cf, color)
	local m = chairModel(parent, "Recliner")
	local leather = Enum.Material.Leather
	part({ Name = "Upholstery", Size = Vector3.new(4.2, 1.8, 3.6), CFrame = cf * CFrame.new(0, 0.9, 0), Color = color, Material = leather, Parent = m })
	part({ Name = "Upholstery", Size = Vector3.new(4.2, 3.6, 1.2), CFrame = cf * CFrame.new(0, 2.8, 1.6) * CFrame.Angles(math.rad(-15), 0, 0), Color = color, Material = leather, Parent = m })
	part({ Name = "Upholstery", Size = Vector3.new(3, 0.6, 2.4), CFrame = cf * CFrame.new(0, 1.1, -2.6), Color = color, Material = leather, Parent = m })
	for _, x in { -1.9, 1.9 } do
		part({ Name = "Upholstery", Size = Vector3.new(0.8, 1.2, 3.6), CFrame = cf * CFrame.new(x, 2.2, 0), Color = color, Material = leather, Parent = m })
	end
	local seat = Instance.new("Seat")
	seat.Anchored = true
	seat.Size = Vector3.new(3, 0.4, 2.8)
	seat.CFrame = cf * CFrame.new(0, 1.9, -0.2)
	seat.Color = color
	seat.Material = leather
	seat.Parent = m
	return m
end

CHAIRS.rocking = function(parent, cf, color)
	local m = chairModel(parent, "RockingChair")
	local wood = Color3.fromRGB(150, 105, 65)
	for _, x in { -1.3, 1.3 } do
		part({ Name = "Rocker", Size = Vector3.new(0.3, 0.3, 4.4), CFrame = cf * CFrame.new(x, 0.3, 0) * CFrame.Angles(math.rad(4), 0, 0), Color = wood, Material = Enum.Material.Wood, Parent = m })
		for _, z in { -1.1, 1.1 } do
			part({ Name = "Leg", Size = Vector3.new(0.25, 1.8, 0.25), CFrame = cf * CFrame.new(x, 1.3, z), Color = wood, Material = Enum.Material.Wood, Parent = m })
		end
		part({ Name = "Post", Size = Vector3.new(0.25, 4.6, 0.25), CFrame = cf * CFrame.new(x, 4.3, 1.2) * CFrame.Angles(math.rad(-10), 0, 0), Color = wood, Material = Enum.Material.Wood, Parent = m })
	end
	for i = 0, 4 do
		part({ Name = "Spindle", Size = Vector3.new(0.18, 3.6, 0.18), CFrame = cf * CFrame.new(-1 + i * 0.5, 4.2, 1.25) * CFrame.Angles(math.rad(-10), 0, 0), Color = wood, Material = Enum.Material.Wood, Parent = m })
	end
	part({ Name = "TopRail", Size = Vector3.new(2.9, 0.35, 0.35), CFrame = cf * CFrame.new(0, 6.3, 1.55), Color = wood, Material = Enum.Material.Wood, Parent = m })
	fab(m, Vector3.new(2.6, 0.35, 2.4), cf * CFrame.new(0, 2.35, 0), color)
	local seat = Instance.new("Seat")
	seat.Anchored = true
	seat.Size = Vector3.new(2.6, 0.3, 2.4)
	seat.CFrame = cf * CFrame.new(0, 2.2, 0)
	seat.Color = wood
	seat.Parent = m
	return m
end

CHAIRS.lawn = function(parent, cf, color)
	local m = chairModel(parent, "LawnChair")
	local metal = Color3.fromRGB(200, 200, 205)
	for _, x in { -1.4, 1.4 } do
		part({ Name = "Frame", Size = Vector3.new(0.2, 0.2, 3.4), CFrame = cf * CFrame.new(x, 1.4, -0.2), Color = metal, Material = Enum.Material.Metal, Parent = m })
		part({ Name = "Frame", Size = Vector3.new(0.2, 4.2, 0.2), CFrame = cf * CFrame.new(x, 3.2, 1.4) * CFrame.Angles(math.rad(-15), 0, 0), Color = metal, Material = Enum.Material.Metal, Parent = m })
		part({ Name = "Frame", Size = Vector3.new(0.2, 1.4, 0.2), CFrame = cf * CFrame.new(x, 0.7, -1.6), Color = metal, Material = Enum.Material.Metal, Parent = m })
	end
	-- Striped webbing in the chosen colour and white
	for i = 0, 7 do
		fab(m, Vector3.new(2.7, 0.08, 0.4), cf * CFrame.new(0, 1.45, -1.6 + i * 0.42), i % 2 == 0 and color or Color3.new(1, 1, 1))
		fab(m, Vector3.new(2.7, 0.45, 0.08), cf * CFrame.new(0, 1.7 + i * 0.48, 1.5 + i * 0.13) * CFrame.Angles(math.rad(-15), 0, 0), i % 2 == 0 and color or Color3.new(1, 1, 1))
	end
	local seat = Instance.new("Seat")
	seat.Anchored = true
	seat.Transparency = 1
	seat.Size = Vector3.new(2.6, 0.2, 2.6)
	seat.CFrame = cf * CFrame.new(0, 1.5, -0.2)
	seat.Parent = m
	return m
end

CHAIRS.hay = function(parent, cf, color)
	local m = chairModel(parent, "HayBaleSeat")
	part({ Name = "Hay", Size = Vector3.new(4, 2.2, 2.8), CFrame = cf * CFrame.new(0, 1.1, 0), Color = Color3.fromRGB(215, 185, 100), Material = Enum.Material.Fabric, Parent = m })
	part({ Name = "Hay", Size = Vector3.new(4, 2.2, 1.4), CFrame = cf * CFrame.new(0, 3.3, 0.9), Color = Color3.fromRGB(205, 175, 90), Material = Enum.Material.Fabric, Parent = m })
	for _, x in { -1, 1 } do
		part({ Name = "Twine", Size = Vector3.new(0.12, 2.25, 2.85), CFrame = cf * CFrame.new(x, 1.1, 0), Color = Color3.fromRGB(150, 110, 60), Material = Enum.Material.Fabric, Parent = m })
	end
	fab(m, Vector3.new(3.2, 0.15, 2), cf * CFrame.new(0, 2.28, -0.3), color) -- a gingham blanket
	local seat = Instance.new("Seat")
	seat.Anchored = true
	seat.Transparency = 1
	seat.Size = Vector3.new(3, 0.2, 1.8)
	seat.CFrame = cf * CFrame.new(0, 2.3, -0.3)
	seat.Parent = m
	return m
end

CHAIRS.beanbag = function(parent, cf, color)
	local m = chairModel(parent, "Beanbag")
	fab(m, Vector3.new(4.6, 4.6, 4.6), cf * CFrame.new(0, 1.4, 0.2), color, Enum.PartType.Ball)
	fab(m, Vector3.new(3.6, 3.6, 3.6), cf * CFrame.new(0, 2.6, 1.2), color, Enum.PartType.Ball)
	local seat = Instance.new("Seat")
	seat.Anchored = true
	seat.Transparency = 1
	seat.Size = Vector3.new(2.6, 0.2, 2.4)
	seat.CFrame = cf * CFrame.new(0, 2.5, -0.4)
	seat.Parent = m
	return m
end

Studio.ChairStyles = {}
for k in CHAIRS do
	table.insert(Studio.ChairStyles, k)
end

-- look = { style = chair style, color = Color3?, gold = bool } (see Cosmetics.seatLook)
function Studio.setSeat(index: number, name: string, points: number?, look: { [string]: any }?)
	local l = look or {}
	local s = seatLabels[index]
	if s then
		s.name.Text = (l.champion and "No.1 " or (l.gold and "\u{2605} " or "")) .. name
		s.name.TextColor3 = (l.gold or l.champion) and GOLD or Color3.new(1, 1, 1)
		s.points.Text = points and (tostring(points) .. " pts") or ""
	end
	local info = seatInfo[index]
	if not info then
		return
	end
	local wanted = l.style or "armchair"
	if l.champion then
		wanted = "taskman_throne"
	elseif l.gold then
		wanted = "gold_throne"
	end
	local style = CHAIRS[wanted] and wanted or "armchair"
	local color = l.color or info.fabric
	if style ~= info.style or not seatChairs[index] or seatChairs[index]:GetAttribute("Color") ~= color:ToHex() then
		if seatChairs[index] then
			seatChairs[index]:Destroy()
		end
		local chair = CHAIRS[style](info.parent, info.cf, color)
		chair:SetAttribute("Color", color:ToHex())
		seatChairs[index] = chair
		info.style = style
	end
end

function Studio.clearSeats()
	for i = 1, #seatLabels do
		Studio.setSeat(i, "", nil)
	end
end

-- Show or hide the AI host/assistant figures (hidden when a player has the role).
-- Show or hide the AI host/assistant (hidden when a player has the role).
function Studio.showNPC(role: string, visible: boolean)
	local m = npcs[role]
	if not m then
		return
	end
	m.Parent = visible and npcHome[role] or game:GetService("ServerStorage")
end

-- Replace the stand-in figures with real Roblox avatars (built from catalog
-- items; see Systems/Avatars). Keeps the stand-ins if the catalog is unreachable.
function Studio.useAvatars()
	local Avatars = require(script.Parent.Parent.Systems.Avatars)
	local taskman = Avatars.makeNPC(Avatars.Taskman, "The Taskman")
	if taskman and hostSeat then
		local old = npcs.Taskman
		taskman.Parent = old and old.Parent or npcHome.Taskman
		if old then
			old:Destroy()
		end
		npcs.Taskman = taskman
		Avatars.seat(taskman, hostSeat :: Seat)
	end
	local pip = Avatars.makeNPC(Avatars.Pip, "Pip")
	if pip and pipSpot then
		local old = npcs.Pip
		pip.Parent = old and old.Parent or npcHome.Pip
		if old then
			old:Destroy()
		end
		npcs.Pip = pip
		Avatars.stand(pip, pipSpot :: CFrame)
		local board = Avatars.hold(pip, { Name = "Clipboard", Size = Vector3.new(1.3, 0.12, 1.8), Color = Color3.fromRGB(150, 110, 70), Material = Enum.Material.Wood })
		if board then
			Kit.part({ Name = "Paper", Size = Vector3.new(1.1, 0.02, 1.5), CFrame = board.CFrame * CFrame.new(0, 0.07, 0.05), Color = Color3.new(1, 1, 1), Anchored = false, CanCollide = false, Massless = true, Parent = pip })
			Kit.weld(board, pip:FindFirstChild("Paper") :: BasePart)
		end
	end
end

return Studio
