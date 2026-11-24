-- Cosmetic gamepasses, applied to characters on spawn:
--   VIP          gold "VIP" nametag (plus a [VIP] chat tag on the client)
--   MiniPip      a tiny Pip robot that hovers beside you
--   HatRack      pick one of six hats
--   Showboat     gold sparkle trail + confetti when you win a task
--   GoldenSeat   your studio armchair and nameplate turn gold (see Studio)
-- Choices are saved in the player's profile (PlayerData cosmetics).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)

local Kit = require(script.Parent.Parent.Kit)
local PlayerData = require(script.Parent.PlayerData)
local Roles = require(script.Parent.Roles)

local Cosmetics = {}

Cosmetics.Hats = Config.Hats

local GOLD = Color3.fromRGB(230, 185, 70)

local function clear(character: Model, name: string)
	local old = character:FindFirstChild(name)
	if old then
		old:Destroy()
	end
end

-- Build a part welded to `anchor`, positioned relative to it.
local function piece(model: Model, anchor: BasePart, props: { [string]: any }, offset: CFrame): BasePart
	props.Anchored = false
	props.CanCollide = false
	props.Massless = true
	props.CFrame = anchor.CFrame * offset
	props.Parent = model
	local p = Kit.part(props)
	Kit.weld(anchor, p)
	return p
end

local HAT_BUILDERS: { [string]: (Model, BasePart, number) -> () } = {
	cowboy = function(m, head, top)
		local brown = Color3.fromRGB(120, 80, 45)
		piece(m, head, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.15, 3.4, 3.4), Color = brown, Material = Enum.Material.Leather }, CFrame.new(0, top + 0.05, 0) * CFrame.Angles(0, 0, math.rad(90)))
		piece(m, head, { Size = Vector3.new(1.5, 0.9, 1.3), Color = brown, Material = Enum.Material.Leather }, CFrame.new(0, top + 0.5, 0))
		piece(m, head, { Size = Vector3.new(1.55, 0.18, 1.35), Color = Color3.fromRGB(40, 30, 25), Material = Enum.Material.Fabric }, CFrame.new(0, top + 0.2, 0))
	end,
	top_hat = function(m, head, top)
		local black = Color3.fromRGB(25, 25, 28)
		piece(m, head, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, 2.3, 2.3), Color = black, Material = Enum.Material.Fabric }, CFrame.new(0, top + 0.05, 0) * CFrame.Angles(0, 0, math.rad(90)))
		piece(m, head, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.6, 1.4, 1.4), Color = black, Material = Enum.Material.Fabric }, CFrame.new(0, top + 0.85, 0) * CFrame.Angles(0, 0, math.rad(90)))
		piece(m, head, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.25, 1.42, 1.42), Color = Color3.fromRGB(170, 30, 40), Material = Enum.Material.Fabric }, CFrame.new(0, top + 0.25, 0) * CFrame.Angles(0, 0, math.rad(90)))
	end,
	cap = function(m, head, top)
		local red = Color3.fromRGB(190, 35, 40)
		piece(m, head, { Shape = Enum.PartType.Ball, Size = Vector3.new(1.5, 1.5, 1.5), Color = red, Material = Enum.Material.Fabric }, CFrame.new(0, top - 0.25, 0))
		piece(m, head, { Size = Vector3.new(1.2, 0.1, 0.9), Color = red, Material = Enum.Material.Fabric }, CFrame.new(0, top - 0.05, -0.95))
	end,
	propeller = function(m, head, top)
		for i, c in { Color3.fromRGB(220, 50, 50), Color3.fromRGB(240, 200, 40), Color3.fromRGB(50, 120, 220), Color3.fromRGB(70, 170, 80) } do
			piece(m, head, { Size = Vector3.new(0.75, 0.6, 0.75), Color = c, Material = Enum.Material.Fabric }, CFrame.new(((i - 1) % 2 - 0.5) * 0.74, top + 0.05, (math.floor((i - 1) / 2) - 0.5) * 0.74))
		end
		piece(m, head, { Size = Vector3.new(0.12, 0.5, 0.12), Color = Color3.fromRGB(60, 60, 60), Material = Enum.Material.Metal }, CFrame.new(0, top + 0.55, 0))
		piece(m, head, { Size = Vector3.new(1.8, 0.06, 0.25), Color = Color3.fromRGB(240, 200, 40), Material = Enum.Material.SmoothPlastic }, CFrame.new(0, top + 0.8, 0) * CFrame.Angles(0, math.rad(30), 0))
	end,
	chef = function(m, head, top)
		local white = Color3.fromRGB(250, 250, 250)
		piece(m, head, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 1.3, 1.3), Color = white, Material = Enum.Material.Fabric }, CFrame.new(0, top + 0.25, 0) * CFrame.Angles(0, 0, math.rad(90)))
		for _, o in { Vector3.new(0, 0.95, 0), Vector3.new(0.35, 0.85, 0.2), Vector3.new(-0.35, 0.85, -0.2) } do
			piece(m, head, { Shape = Enum.PartType.Ball, Size = Vector3.new(1.1, 1.1, 1.1), Color = white, Material = Enum.Material.Fabric }, CFrame.new(o + Vector3.new(0, top, 0)))
		end
	end,
	party = function(m, head, top)
		-- A cone from stacked, shrinking discs with a pom-pom on top
		for i = 0, 5 do
			local d = 1.1 - i * 0.17
			piece(m, head, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, d, d), Color = i % 2 == 0 and Color3.fromRGB(150, 80, 200) or Color3.fromRGB(240, 200, 40), Material = Enum.Material.SmoothPlastic }, CFrame.new(0, top + 0.15 + i * 0.28, 0) * CFrame.Angles(0, 0, math.rad(90)))
		end
		piece(m, head, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.4, 0.4, 0.4), Color = GOLD, Material = Enum.Material.Neon }, CFrame.new(0, top + 1.85, 0))
	end,
}

local function applyHat(player: Player, character: Model, hatId: string?)
	clear(character, "TaskgamesHat")
	local head = character:FindFirstChild("Head") :: BasePart?
	local build = hatId and HAT_BUILDERS[hatId]
	if not (head and build and Roles.owns(player, "HatRack")) then
		return
	end
	local model = Instance.new("Model")
	model.Name = "TaskgamesHat"
	-- Sit above the champion crown if the player is wearing one
	local top = head.Size.Y / 2 + (character:FindFirstChild("ChampionCrown") and 1.2 or 0)
	build(model, head, top)
	model.Parent = character
end

local function applyPet(player: Player, character: Model, on: boolean)
	clear(character, "MiniPip")
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (root and on and Roles.owns(player, "MiniPip")) then
		return
	end
	local m = Instance.new("Model")
	m.Name = "MiniPip"
	local off = CFrame.new(2.4, 1.8, 1.2)
	piece(m, root, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.1, 0.8, 0.8), Color = Color3.fromRGB(90, 170, 220), Material = Enum.Material.Metal }, off * CFrame.Angles(0, 0, math.rad(90)))
	piece(m, root, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.75, 0.75, 0.75), Color = Color3.fromRGB(220, 225, 235), Material = Enum.Material.Metal }, off * CFrame.new(0, 0.9, 0))
	piece(m, root, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.28, 0.28, 0.28), Color = Color3.fromRGB(80, 255, 200), Material = Enum.Material.Neon }, off * CFrame.new(0, 0.95, -0.32))
	piece(m, root, { Size = Vector3.new(0.06, 0.4, 0.06), Color = Color3.fromRGB(60, 60, 60) }, off * CFrame.new(0, 1.45, 0))
	local tip = piece(m, root, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.18, 0.18, 0.18), Color = Color3.fromRGB(255, 80, 80), Material = Enum.Material.Neon }, off * CFrame.new(0, 1.7, 0))
	Kit.light(tip, "PointLight", { Range = 5, Brightness = 0.6, Color = Color3.fromRGB(255, 120, 120) })
	m.Parent = character
end

local function applyTrail(player: Player, character: Model, on: boolean)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	for _, n in { "ShowboatTrail", "ShowboatA0", "ShowboatA1", "ShowboatSparkles" } do
		local old = root:FindFirstChild(n)
		if old then
			old:Destroy()
		end
	end
	if not (on and Roles.owns(player, "Showboat")) then
		return
	end
	local a0 = Instance.new("Attachment")
	a0.Name = "ShowboatA0"
	a0.Position = Vector3.new(0, 0.9, 0)
	a0.Parent = root
	local a1 = Instance.new("Attachment")
	a1.Name = "ShowboatA1"
	a1.Position = Vector3.new(0, -0.9, 0)
	a1.Parent = root
	local trail = Instance.new("Trail")
	trail.Name = "ShowboatTrail"
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = 0.6
	trail.Color = ColorSequence.new(GOLD, Color3.new(1, 1, 1))
	trail.Transparency = NumberSequence.new(0.2, 1)
	trail.LightEmission = 0.6
	trail.Parent = root
end

local function applyNametag(player: Player, character: Model)
	clear(character, "VipTag")
	local head = character:FindFirstChild("Head")
	player:SetAttribute("VIP", Roles.owns(player, "VIP") or nil)
	if not (head and Roles.owns(player, "VIP")) then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "VipTag"
	gui.Size = UDim2.fromOffset(200, 44)
	gui.StudsOffset = Vector3.new(0, 2.6, 0)
	gui.MaxDistance = 80
	gui.Adornee = head
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = GOLD
	label.TextStrokeTransparency = 0.3
	label.Text = "\u{2605} VIP \u{2605}"
	label.Parent = gui
	gui.Parent = character
end

function Cosmetics.apply(player: Player)
	local character = player.Character
	local profile = PlayerData.get(player)
	if not character then
		return
	end
	local c = profile and profile.cosmetics or { hat = "none", pet = true, trail = true }
	applyHat(player, character, c.hat)
	applyPet(player, character, c.pet ~= false)
	applyTrail(player, character, c.trail ~= false)
	applyNametag(player, character)
end

-- Showboat: a burst of gold confetti when you win a task.
function Cosmetics.celebrate(player: Player)
	if not Roles.owns(player, "Showboat") then
		return
	end
	local root = Kit.getRoot(player)
	if not root then
		return
	end
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "Confetti"
	emitter.Color = ColorSequence.new(GOLD, Color3.fromRGB(220, 60, 60))
	emitter.Size = NumberSequence.new(0.35)
	emitter.Lifetime = NumberRange.new(1, 2)
	emitter.Speed = NumberRange.new(18, 30)
	emitter.SpreadAngle = Vector2.new(60, 60)
	emitter.Acceleration = Vector3.new(0, -30, 0)
	emitter.Rate = 0
	emitter.Parent = root
	emitter:Emit(60)
	task.delay(3, function()
		emitter:Destroy()
	end)
end

function Cosmetics.handle(player: Player, kind: string, payload: any): boolean
	if kind ~= "SetCosmetic" or type(payload) ~= "table" then
		return false
	end
	if payload.hat ~= nil and type(payload.hat) == "string" then
		local valid = payload.hat == "none"
		for _, h in Cosmetics.Hats do
			if h.id == payload.hat then
				valid = true
			end
		end
		if valid and Roles.owns(player, "HatRack") then
			PlayerData.setCosmetic(player, "hat", payload.hat)
		end
	end
	if type(payload.pet) == "boolean" and Roles.owns(player, "MiniPip") then
		PlayerData.setCosmetic(player, "pet", payload.pet)
	end
	if type(payload.trail) == "boolean" and Roles.owns(player, "Showboat") then
		PlayerData.setCosmetic(player, "trail", payload.trail)
	end
	Cosmetics.apply(player)
	Roles.sendState(player)
	return true
end

function Cosmetics.init()
	local function hook(player: Player)
		player.CharacterAdded:Connect(function(character)
			character:WaitForChild("Head", 5)
			task.wait(0.3)
			Cosmetics.apply(player)
		end)
		if player.Character then
			task.defer(Cosmetics.apply, player)
		end
	end
	Players.PlayerAdded:Connect(hook)
	for _, p in Players:GetPlayers() do
		hook(p)
	end
end

return Cosmetics
