-- Builds the whole world: lighting, the house, its interior, grounds and the
-- studio barn. Call World.build() once on server start.

local Lighting = game:GetService("Lighting")

local Kit = require(script.Parent.Kit)
local Places = require(script.Parent.Places)
local House = require(script.House)
local Interior = require(script.Interior)
local Grounds = require(script.Grounds)
local Studio = require(script.Studio)
local Decor = require(script.Decor)

local World = {}

World.Studio = Studio

local function atmosphere()
	-- Technology = Future is set in default.project.json (it can't be set from a script).
	Lighting.ClockTime = 16.3 -- warm late-afternoon light
	Lighting.GeographicLatitude = 41.7
	Lighting.Brightness = 3.4
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1
	Lighting.OutdoorAmbient = Color3.fromRGB(140, 128, 150)
	Lighting.Ambient = Color3.fromRGB(80, 70, 90)
	Lighting.GlobalShadows = true

	local function ensure(className: string, name: string, parent: Instance): any
		local existing = parent:FindFirstChild(name)
		if existing then
			return existing
		end
		local inst = Instance.new(className)
		inst.Name = name
		inst.Parent = parent
		return inst
	end

	local atmo = ensure("Atmosphere", "Atmosphere", Lighting)
	atmo.Density = 0.24
	atmo.Offset = 0.12
	atmo.Color = Color3.fromRGB(210, 222, 250)
	atmo.Decay = Color3.fromRGB(150, 110, 160) -- a pink-violet horizon
	atmo.Glare = 0.9
	atmo.Haze = 0.8

	local sky = ensure("Sky", "Sky", Lighting)
	sky.SunAngularSize = 14
	sky.MoonAngularSize = 9
	sky.StarCount = 3000

	local bloom = ensure("BloomEffect", "Bloom", Lighting)
	bloom.Intensity = 0.8
	bloom.Size = 28
	bloom.Threshold = 1.2

	local rays = ensure("SunRaysEffect", "SunRays", Lighting)
	rays.Intensity = 0.16
	rays.Spread = 0.7

	local cc = ensure("ColorCorrectionEffect", "Grade", Lighting)
	cc.Saturation = 0.28
	cc.Contrast = 0.12
	cc.Brightness = 0.02
	cc.TintColor = Color3.fromRGB(255, 244, 232)

	local dof = ensure("DepthOfFieldEffect", "DepthOfField", Lighting)
	dof.FarIntensity = 0.12
	dof.FocusDistance = 80
	dof.InFocusRadius = 70
	dof.NearIntensity = 0

	local clouds = ensure("Clouds", "Clouds", workspace.Terrain)
	clouds.Cover = 0.55
	clouds.Density = 0.55
	clouds.Color = Color3.fromRGB(255, 246, 240)

	-- Punchier terrain colours
	local t = workspace.Terrain
	pcall(function()
		t:SetMaterialColor(Enum.Material.Grass, Color3.fromRGB(86, 168, 56))
		t:SetMaterialColor(Enum.Material.Mud, Color3.fromRGB(110, 80, 55))
		t:SetMaterialColor(Enum.Material.LeafyGrass, Color3.fromRGB(70, 150, 50))
	end)
end

local function lobby(parent: Instance)
	-- The lobby is the TV studio: players arrive at the back of the audience
	-- area in the barn, facing the stage. (The gate sign stays out front.)
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "FrontGateSpawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(6, 0.2, 6)
	spawn.Position = Vector3.new(20, 0.6, -134)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Duration = 0
	spawn.Neutral = true
	spawn.Parent = parent
	Places.add("lobby", CFrame.lookAt(Vector3.new(20, 0.8, -136), Vector3.new(20, 0.8, -170)), Vector3.new(12, 1, 6), true)

	-- Hanging wooden sign at the gate
	local post = Kit.part({ Name = "SignPost", Size = Vector3.new(0.6, 9, 0.6), Position = Vector3.new(-9, 4.5, 74), Color = Color3.fromRGB(245, 244, 238), Material = Enum.Material.Wood, Parent = parent })
	Kit.part({ Name = "SignArm", Size = Vector3.new(5, 0.4, 0.4), Position = Vector3.new(-11.2, 8.6, 74), Color = Color3.fromRGB(245, 244, 238), Material = Enum.Material.Wood, Parent = parent })
	local board = Kit.part({ Name = "Sign", Size = Vector3.new(4.6, 2.6, 0.3), Position = Vector3.new(-11.4, 6.8, 74), Color = Color3.fromRGB(40, 55, 75), Material = Enum.Material.Wood, Parent = parent })
	Kit.surfaceText(board, "TASKGAMES\nest. today", Enum.NormalId.Front, Color3.fromRGB(230, 190, 90), Enum.Font.Merriweather)
	Kit.surfaceText(board, "TASKGAMES\nest. today", Enum.NormalId.Back, Color3.fromRGB(230, 190, 90), Enum.Font.Merriweather)
	return post
end

function World.build()
	atmosphere()
	local root = Instance.new("Folder")
	root.Name = "TaskgamesWorld"
	root.Parent = workspace
	Grounds.build(root)
	House.build(root)
	Interior.build(root)
	Decor.wallpaper(root)
	Decor.flagpole(root, Vector3.new(22, 0.2, 40), Vector3.new(1, 0, 0))
	Studio.build(root)
	lobby(root)
	return root
end

return World
