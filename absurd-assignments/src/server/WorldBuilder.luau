-- Builds the lobby ("The Hall of Assessment"), the host, the assistant and
-- the champion crown. Everything is made from plain parts so the project
-- needs no uploaded assets.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local ArenaKit = require(script.Parent.ArenaKit)

local part = ArenaKit.part

local WorldBuilder = {}

local lobbySpawnCFrame: CFrame = CFrame.new(Config.LobbyOrigin + Vector3.new(0, 4, 30))
local championLabel: TextLabel? = nil
local hostEyes: { BasePart } = {}

local STONE = Color3.fromRGB(120, 116, 128)
local DARK_STONE = Color3.fromRGB(70, 66, 80)
local GOLD = Color3.fromRGB(230, 180, 60)
local VELVET = Color3.fromRGB(120, 30, 50)

local function buildHost(parent: Instance, base: Vector3)
	-- The Assessor: a towering stone judge with glowing eyes and a tall wig of
	-- office, sitting on a plinth. Deliberately abstract and original.
	local model = Instance.new("Model")
	model.Name = "TheAssessor"

	part({ Name = "Plinth", Size = Vector3.new(26, 6, 20), Position = base + Vector3.new(0, 3, 0), Color = DARK_STONE, Material = Enum.Material.Slate, Parent = model })
	part({ Name = "Body", Size = Vector3.new(16, 18, 10), Position = base + Vector3.new(0, 15, 0), Color = STONE, Material = Enum.Material.Slate, Parent = model })
	part({ Name = "Collar", Size = Vector3.new(18, 2, 11), Position = base + Vector3.new(0, 24.5, 0), Color = GOLD, Material = Enum.Material.Metal, Parent = model })
	local head = part({ Name = "Head", Size = Vector3.new(11, 11, 10), Position = base + Vector3.new(0, 31, 0), Color = STONE, Material = Enum.Material.Slate, Parent = model })
	-- Stacked "wig of office": three rounded tiers
	for i = 1, 3 do
		part({
			Name = "Wig" .. i,
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(3, 14 - i * 2.2, 14 - i * 2.2),
			CFrame = CFrame.new(base + Vector3.new(0, 34.5 + i * 3, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = Color3.fromRGB(235, 232, 225),
			Material = Enum.Material.Fabric,
			Parent = model,
		})
	end
	-- Eyes (towards +Z, i.e. facing the lobby)
	for _, x in { -2.4, 2.4 } do
		local eye = part({
			Name = "Eye",
			Size = Vector3.new(2, 1.2, 0.4),
			Position = base + Vector3.new(x, 32, 5.1),
			Color = Color3.fromRGB(255, 220, 90),
			Material = Enum.Material.Neon,
			Parent = model,
		})
		table.insert(hostEyes, eye)
	end
	-- One raised eyebrow: permanently unimpressed
	part({ Name = "Brow", Size = Vector3.new(3, 0.6, 0.6), CFrame = CFrame.new(base + Vector3.new(-2.4, 33.6, 5.2)) * CFrame.Angles(0, 0, math.rad(12)), Color = DARK_STONE, Parent = model })
	part({ Name = "Brow", Size = Vector3.new(3, 0.6, 0.6), Position = base + Vector3.new(2.4, 33.3, 5.2), Color = DARK_STONE, Parent = model })
	part({ Name = "Mouth", Size = Vector3.new(4.5, 0.6, 0.4), Position = base + Vector3.new(0, 28.5, 5.1), Color = DARK_STONE, Parent = model })
	-- Gavel resting on the plinth
	part({ Name = "GavelHead", Shape = Enum.PartType.Cylinder, Size = Vector3.new(4, 2, 2), Position = base + Vector3.new(9, 7, 6), Color = Color3.fromRGB(110, 70, 40), Material = Enum.Material.Wood, Parent = model })
	part({ Name = "GavelHandle", Size = Vector3.new(0.6, 0.6, 5), Position = base + Vector3.new(9, 7, 8.5), Color = Color3.fromRGB(140, 95, 55), Material = Enum.Material.Wood, Parent = model })

	model.PrimaryPart = head
	model.Parent = parent
	ArenaKit.billboard(head, Config.HostName:upper(), Vector3.new(0, 16, 0), GOLD)
	return model
end

local function buildAssistant(parent: Instance, base: Vector3)
	-- Pip: a small, earnest robot holding a clipboard.
	local model = Instance.new("Model")
	model.Name = "Pip"
	local body = part({ Name = "Body", Shape = Enum.PartType.Cylinder, Size = Vector3.new(4, 3, 3), CFrame = CFrame.new(base + Vector3.new(0, 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(90, 170, 220), Material = Enum.Material.Metal, Parent = model })
	part({ Name = "Head", Shape = Enum.PartType.Ball, Size = Vector3.new(2.6, 2.6, 2.6), Position = base + Vector3.new(0, 5, 0), Color = Color3.fromRGB(220, 225, 235), Material = Enum.Material.Metal, Parent = model })
	part({ Name = "Eye", Shape = Enum.PartType.Ball, Size = Vector3.new(0.9, 0.9, 0.9), Position = base + Vector3.new(0, 5.2, 1.1), Color = Color3.fromRGB(80, 255, 200), Material = Enum.Material.Neon, Parent = model })
	part({ Name = "Antenna", Size = Vector3.new(0.2, 1.4, 0.2), Position = base + Vector3.new(0, 6.9, 0), Color = Color3.fromRGB(60, 60, 60), Parent = model })
	part({ Name = "AntennaTip", Shape = Enum.PartType.Ball, Size = Vector3.new(0.6, 0.6, 0.6), Position = base + Vector3.new(0, 7.7, 0), Color = Color3.fromRGB(255, 80, 80), Material = Enum.Material.Neon, Parent = model })
	part({ Name = "Clipboard", Size = Vector3.new(1.6, 2.2, 0.2), CFrame = CFrame.new(base + Vector3.new(1.6, 2.6, 1.2)) * CFrame.Angles(math.rad(-20), 0, 0), Color = Color3.fromRGB(150, 110, 70), Material = Enum.Material.Wood, Parent = model })
	part({ Name = "Paper", Size = Vector3.new(1.3, 1.8, 0.05), CFrame = CFrame.new(base + Vector3.new(1.6, 2.6, 1.33)) * CFrame.Angles(math.rad(-20), 0, 0), Color = Color3.new(1, 1, 1), Parent = model })
	model.PrimaryPart = body
	model.Parent = parent
	ArenaKit.billboard(body, Config.AssistantName .. " (assistant)", Vector3.new(0, 6.5, 0), Color3.fromRGB(150, 230, 255))
	return model
end

function WorldBuilder.buildLobby()
	Lighting.ClockTime = 14.5
	Lighting.Brightness = 2
	Lighting.OutdoorAmbient = Color3.fromRGB(140, 130, 150)

	local o = Config.LobbyOrigin
	local lobby = Instance.new("Folder")
	lobby.Name = "Lobby"
	lobby.Parent = workspace

	-- Floor: checkerboard of two warm tones
	local tileSize = 14
	for x = -5, 4 do
		for z = -5, 4 do
			local even = (x + z) % 2 == 0
			part({
				Name = "Floor",
				Size = Vector3.new(tileSize, 2, tileSize),
				Position = o + Vector3.new(x * tileSize + tileSize / 2, -1, z * tileSize + tileSize / 2),
				Color = even and Color3.fromRGB(200, 170, 120) or Color3.fromRGB(165, 130, 90),
				Material = Enum.Material.WoodPlanks,
				Parent = lobby,
			})
		end
	end

	-- Walls
	local half = tileSize * 5
	local wallColor = Color3.fromRGB(95, 40, 55)
	part({ Name = "Wall", Size = Vector3.new(half * 2, 30, 2), Position = o + Vector3.new(0, 15, -half - 1), Color = wallColor, Material = Enum.Material.Fabric, Parent = lobby })
	part({ Name = "Wall", Size = Vector3.new(half * 2, 30, 2), Position = o + Vector3.new(0, 15, half + 1), Color = wallColor, Material = Enum.Material.Fabric, Parent = lobby })
	part({ Name = "Wall", Size = Vector3.new(2, 30, half * 2), Position = o + Vector3.new(-half - 1, 15, 0), Color = wallColor, Material = Enum.Material.Fabric, Parent = lobby })
	part({ Name = "Wall", Size = Vector3.new(2, 30, half * 2), Position = o + Vector3.new(half + 1, 15, 0), Color = wallColor, Material = Enum.Material.Fabric, Parent = lobby })

	-- Red carpet up to the stage
	part({ Name = "Carpet", Size = Vector3.new(12, 0.2, 80), Position = o + Vector3.new(0, 0.1, 5), Color = VELVET, Material = Enum.Material.Fabric, Parent = lobby })

	-- Stage
	part({ Name = "Stage", Size = Vector3.new(60, 3, 22), Position = o + Vector3.new(0, 1.5, -half + 11), Color = DARK_STONE, Material = Enum.Material.Marble, Parent = lobby })
	buildHost(lobby, o + Vector3.new(0, 3, -half + 9))
	buildAssistant(lobby, o + Vector3.new(14, 3, -half + 16))

	-- Title sign above the host
	local sign = part({ Name = "TitleSign", Size = Vector3.new(70, 10, 1), Position = o + Vector3.new(0, 52, -half + 0.5), Color = VELVET, Material = Enum.Material.Fabric, Parent = lobby })
	ArenaKit.surfaceText(sign, Config.GameName, Enum.NormalId.Back, GOLD)

	-- Champion board on the side wall
	local board = part({ Name = "ChampionBoard", Size = Vector3.new(1, 12, 30), Position = o + Vector3.new(half - 0.5, 10, 0), Color = Color3.fromRGB(30, 30, 40), Parent = lobby })
	championLabel = ArenaKit.surfaceText(board, "LAST CHAMPION\n(nobody yet)", Enum.NormalId.Left, GOLD)

	-- How-to-play board on the other wall
	local rules = part({ Name = "RulesBoard", Size = Vector3.new(1, 14, 34), Position = o + Vector3.new(-half + 0.5, 10, 0), Color = Color3.fromRGB(30, 30, 40), Parent = lobby })
	ArenaKit.surfaceText(
		rules,
		"HOW IT WORKS\nThe Assessor sets ridiculous assignments.\nRead the scroll. Do the thing.\nPlaces earn Merits. Most Merits wins the crown.",
		Enum.NormalId.Right,
		Color3.new(1, 1, 1)
	)

	-- Spawn
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "LobbySpawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.Position = o + Vector3.new(0, 0.5, 30)
	spawn.Color = GOLD
	spawn.Material = Enum.Material.Neon
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Duration = 0
	spawn.Neutral = true
	spawn.Parent = lobby
	lobbySpawnCFrame = CFrame.new(spawn.Position + Vector3.new(0, 4, 0))

	-- Benches for waiting contestants
	for i = -2, 2 do
		if i ~= 0 then
			local seat = Instance.new("Seat")
			seat.Anchored = true
			seat.Size = Vector3.new(6, 1, 2)
			seat.Position = o + Vector3.new(i * 14, 1.5, 45)
			seat.Color = Color3.fromRGB(110, 70, 40)
			seat.Material = Enum.Material.Wood
			seat.Parent = lobby
		end
	end

	return lobby
end

-- A spot in the lobby for player `index` of `count`, spread across the floor.
function WorldBuilder.lobbySpot(index: number, count: number): CFrame
	local spread = math.min(count, 10)
	local col = (index - 1) % spread
	local row = math.floor((index - 1) / spread)
	local x = (col - (spread - 1) / 2) * 6
	local base = lobbySpawnCFrame.Position + Vector3.new(x, 0, -row * 6 - 8)
	return CFrame.lookAt(base, base + Vector3.new(0, 0, -1))
end

function WorldBuilder.lobbySpawn(): CFrame
	return lobbySpawnCFrame
end

function WorldBuilder.setChampionText(text: string)
	if championLabel then
		championLabel.Text = text
	end
end

-- Make the host's eyes flash; used when it speaks.
function WorldBuilder.flashHostEyes()
	for _, eye in hostEyes do
		task.spawn(function()
			local original = eye.Color
			for _ = 1, 3 do
				eye.Color = Color3.fromRGB(255, 255, 255)
				task.wait(0.08)
				eye.Color = original
				task.wait(0.08)
			end
		end)
	end
end

-- A simple golden crown welded to a player's head.
function WorldBuilder.giveCrown(player: Player)
	local character = player.Character
	local head = character and character:FindFirstChild("Head") :: BasePart?
	if not (character and head) then
		return
	end
	local existing = character:FindFirstChild("ChampionCrown")
	if existing then
		existing:Destroy()
	end

	local crown = Instance.new("Model")
	crown.Name = "ChampionCrown"
	local band = part({
		Name = "Band",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.6, 1.6, 1.6),
		CFrame = head.CFrame * CFrame.new(0, head.Size.Y / 2 + 0.3, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = GOLD,
		Material = Enum.Material.Metal,
		Anchored = false,
		CanCollide = false,
		Massless = true,
		Parent = crown,
	})
	for i = 0, 4 do
		local angle = i / 5 * math.pi * 2
		local spike = part({
			Name = "Spike",
			Size = Vector3.new(0.3, 0.6, 0.3),
			CFrame = head.CFrame * CFrame.new(math.cos(angle) * 0.7, head.Size.Y / 2 + 0.85, math.sin(angle) * 0.7),
			Color = GOLD,
			Material = Enum.Material.Neon,
			Anchored = false,
			CanCollide = false,
			Massless = true,
			Parent = crown,
		})
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = band
		weld.Part1 = spike
		weld.Parent = spike
	end
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = head
	weld.Part1 = band
	weld.Parent = band
	crown.Parent = character
end

return WorldBuilder
