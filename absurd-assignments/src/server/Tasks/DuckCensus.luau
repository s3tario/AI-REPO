-- DUCK CENSUS
-- Collect rubber ducks. Golden ducks are worth 5. Some ducks are frauds
-- (a slightly wrong shade of yellow, eyebrows) and cost you 3.

local TweenService = game:GetService("TweenService")

local ArenaKit = require(script.Parent.Parent.ArenaKit)
local part = ArenaKit.part

local FIELD = 180

local KINDS = {
	normal = { count = 40, points = 1, color = Color3.fromRGB(255, 215, 40), message = "+1 duck" },
	golden = { count = 5, points = 5, color = Color3.fromRGB(255, 190, 0), message = "+5 GOLDEN DUCK!" },
	fraud = { count = 9, points = -3, color = Color3.fromRGB(255, 200, 70), message = "-3 That duck was a fraud." },
}

local Task = {
	Id = "DuckCensus",
	Title = "Duck Census",
	Brief = "Count the ducks by collecting them. Walk into a duck to collect it.\n\nDucks: +1. Golden ducks: +5.\nSome ducks are frauds. Frauds have EYEBROWS. Frauds: -3.",
	Duration = 60,
	HigherIsBetter = true,
}

function Task.Format(value: number): string
	return string.format("%d points", value)
end

local function buildDuck(parent: Instance, position: Vector3, kind: string)
	local info = KINDS[kind]
	local model = Instance.new("Model")
	model.Name = "Duck"
	local facing = CFrame.new(position) * CFrame.Angles(0, math.random() * math.pi * 2, 0)
	local material = kind == "golden" and Enum.Material.Neon or Enum.Material.SmoothPlastic

	local body = part({ Name = "Body", Shape = Enum.PartType.Ball, Size = Vector3.new(2.4, 2.4, 2.4), CFrame = facing, Color = info.color, Material = material, CanCollide = false, Parent = model })
	part({ Name = "Head", Shape = Enum.PartType.Ball, Size = Vector3.new(1.5, 1.5, 1.5), CFrame = facing * CFrame.new(0, 1.3, -0.7), Color = info.color, Material = material, CanCollide = false, CanTouch = false, Parent = model })
	part({ Name = "Beak", Size = Vector3.new(0.7, 0.3, 0.7), CFrame = facing * CFrame.new(0, 1.2, -1.55), Color = Color3.fromRGB(255, 130, 30), CanCollide = false, CanTouch = false, Parent = model })
	for _, x in { -0.35, 0.35 } do
		part({ Name = "Eye", Shape = Enum.PartType.Ball, Size = Vector3.new(0.25, 0.25, 0.25), CFrame = facing * CFrame.new(x, 1.5, -1.35), Color = Color3.new(0, 0, 0), CanCollide = false, CanTouch = false, Parent = model })
		if kind == "fraud" then
			part({ Name = "Eyebrow", Size = Vector3.new(0.4, 0.08, 0.08), CFrame = facing * CFrame.new(x, 1.75, -1.32) * CFrame.Angles(0, 0, x > 0 and 0.4 or -0.4), Color = Color3.fromRGB(60, 40, 20), CanCollide = false, CanTouch = false, Parent = model })
		end
	end
	if kind == "golden" then
		local sparkle = Instance.new("Sparkles")
		sparkle.SparkleColor = Color3.fromRGB(255, 240, 150)
		sparkle.Parent = body
	end

	-- Weld the decorations to the (anchored) body so the whole duck bobs together.
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") and child ~= body then
			child.Anchored = false
			child.Massless = true
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = body
			weld.Part1 = child
			weld.Parent = child
		end
	end

	-- Larger invisible hitbox so collecting feels generous.
	local hitbox = part({ Name = "Hitbox", Size = Vector3.new(4, 5, 4), CFrame = facing * CFrame.new(0, 0.6, 0), Transparency = 1, CanCollide = false, Parent = model })
	model.PrimaryPart = hitbox
	model:SetAttribute("Kind", kind)
	model.Parent = parent

	-- Gentle bob.
	TweenService:Create(body, TweenInfo.new(1 + math.random(), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
		CFrame = facing * CFrame.new(0, 0.4, 0),
	}):Play()

	return model, hitbox
end

function Task.new(ctx)
	local self = {}
	local origin = ctx.origin
	local active = false
	local points: { [Player]: number } = {}
	local genuineLeft = 0

	part({ Name = "Grass", Size = Vector3.new(FIELD + 20, 2, FIELD + 20), Position = origin + Vector3.new(0, -1, 0), Color = Color3.fromRGB(90, 160, 70), Material = Enum.Material.Grass, Parent = ctx.folder })
	-- A pond in the middle, just for atmosphere (and confusion).
	part({ Name = "Pond", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 40, 40), CFrame = CFrame.new(origin + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(60, 140, 200), Material = Enum.Material.Glass, Transparency = 0.2, CanCollide = false, Parent = ctx.folder })
	for _, offset in { Vector3.new(FIELD / 2 + 8, 0, 0), Vector3.new(-FIELD / 2 - 8, 0, 0), Vector3.new(0, 0, FIELD / 2 + 8), Vector3.new(0, 0, -FIELD / 2 - 8) } do
		local wallSize = offset.X ~= 0 and Vector3.new(4, 8, FIELD + 20) or Vector3.new(FIELD + 20, 8, 4)
		part({ Name = "Hedge", Size = wallSize, Position = origin + offset + Vector3.new(0, 4, 0), Color = Color3.fromRGB(40, 100, 40), Material = Enum.Material.Grass, Parent = ctx.folder })
	end

	local rng = Random.new()
	local function randomSpot(): Vector3
		while true do
			local x = rng:NextNumber(-FIELD / 2 + 6, FIELD / 2 - 6)
			local z = rng:NextNumber(-FIELD / 2 + 6, FIELD / 2 - 6)
			if Vector2.new(x, z).Magnitude > 24 then
				return origin + Vector3.new(x, 0, z)
			end
		end
	end

	-- Hay bales to hide ducks behind.
	for _ = 1, 22 do
		local spot = randomSpot()
		part({
			Name = "HayBale",
			Size = Vector3.new(rng:NextNumber(5, 10), rng:NextNumber(4, 7), rng:NextNumber(5, 10)),
			CFrame = CFrame.new(spot + Vector3.new(0, 2, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0),
			Color = Color3.fromRGB(210, 180, 90),
			Material = Enum.Material.Fabric,
			Parent = ctx.folder,
		})
	end

	for kind, info in KINDS do
		for _ = 1, info.count do
			local _, hitbox = buildDuck(ctx.folder, randomSpot() + Vector3.new(0, 1.3, 0), kind)
			if info.points > 0 then
				genuineLeft += 1
			end
			local collected = false
			ctx.connect(hitbox.Touched, function(hit)
				if not active or collected then
					return
				end
				local player = ArenaKit.playerFromPart(hit)
				if not player or not ctx.isParticipant(player) then
					return
				end
				collected = true
				points[player] = (points[player] or 0) + info.points
				if info.points > 0 then
					genuineLeft -= 1
				end
				ctx.toast(player, string.format("%s  (total %d)", info.message, points[player]))
				local model = hitbox.Parent
				if model then
					model:Destroy()
				end
			end)
		end
	end

	local spots = ArenaKit.ring(origin, 30, #ctx.players)
	for i, player in ctx.players do
		points[player] = 0
		ctx.setSpawn(player, spots[i])
	end

	function self:Start()
		active = true
	end

	function self:Stop()
		active = false
	end

	function self:IsComplete()
		return genuineLeft <= 0
	end

	function self:GetScores()
		return points
	end

	return self
end

return Task
