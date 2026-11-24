-- LONG-DISTANCE GONG
-- Hit the gong with a squishy tomato from as far away as possible.
-- Equip the tomato and click/tap where you want to throw. Throws get less
-- accurate the further away you are. Longest successful hit wins.

local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local ArenaKit = require(script.Parent.Parent.ArenaKit)
local part = ArenaKit.part

local LANE_LENGTH = 280
local LANE_WIDTH = 50
local NO_THROW_ZONE = 25
local GRAVITY = workspace.Gravity
local COOLDOWN = 0.9

local Task = {
	Id = "LongDistanceGong",
	Title = "Long-Distance Gong",
	Brief = "Hit the gong with a squishy tomato from as far away as you dare.\n\nEquip the tomato, then click or tap to throw. The further away you stand, the wobblier your aim. Throws from the red zone do not count. Your longest hit is your score.",
	Duration = 75,
	HigherIsBetter = true,
}

function Task.Format(value: number): string
	return string.format("%.1f studs", value)
end

local function makeTomatoTool(): Tool
	local tool = Instance.new("Tool")
	tool.Name = "Squishy Tomato"
	tool.ToolTip = "Click to throw"
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool:SetAttribute("ArenaTool", true)
	tool:SetAttribute("AimTool", true)

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Shape = Enum.PartType.Ball
	handle.Size = Vector3.new(1.4, 1.4, 1.4)
	handle.Color = Color3.fromRGB(220, 40, 30)
	handle.Material = Enum.Material.SmoothPlastic
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool

	local leaf = Instance.new("Part")
	leaf.Name = "Leaf"
	leaf.Size = Vector3.new(0.6, 0.15, 0.6)
	leaf.Color = Color3.fromRGB(60, 160, 60)
	leaf.CanCollide = false
	leaf.Massless = true
	leaf.CFrame = handle.CFrame * CFrame.new(0, 0.7, 0)
	leaf.Parent = tool
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = handle
	weld.Part1 = leaf
	weld.Parent = leaf

	return tool
end

function Task.new(ctx)
	local self = {}
	local origin = ctx.origin
	local active = false
	local best: { [Player]: number } = {}
	local lastThrow: { [Player]: number } = {}

	-- Lane runs from the gong (at -Z end) towards +Z.
	local gongCenter = origin + Vector3.new(0, 12, -LANE_LENGTH / 2)

	part({ Name = "Lane", Size = Vector3.new(LANE_WIDTH, 2, LANE_LENGTH), Position = origin + Vector3.new(0, -1, 0), Color = Color3.fromRGB(110, 150, 90), Material = Enum.Material.Grass, Parent = ctx.folder })
	part({ Name = "NoThrowZone", Size = Vector3.new(LANE_WIDTH, 0.2, NO_THROW_ZONE), Position = origin + Vector3.new(0, 0.1, -LANE_LENGTH / 2 + NO_THROW_ZONE / 2), Color = Color3.fromRGB(200, 50, 50), Material = Enum.Material.Neon, Transparency = 0.4, CanCollide = false, Parent = ctx.folder })
	for _, x in { -LANE_WIDTH / 2 - 1, LANE_WIDTH / 2 + 1 } do
		part({ Name = "Rail", Size = Vector3.new(2, 10, LANE_LENGTH), Position = origin + Vector3.new(x, 5, 0), Color = Color3.fromRGB(90, 60, 40), Material = Enum.Material.Wood, Parent = ctx.folder })
	end
	part({ Name = "BackWall", Size = Vector3.new(LANE_WIDTH + 4, 30, 2), Position = origin + Vector3.new(0, 15, -LANE_LENGTH / 2 - 6), Color = Color3.fromRGB(50, 40, 60), Parent = ctx.folder })
	part({ Name = "EndWall", Size = Vector3.new(LANE_WIDTH + 4, 10, 2), Position = origin + Vector3.new(0, 5, LANE_LENGTH / 2 + 1), Color = Color3.fromRGB(90, 60, 40), Parent = ctx.folder })

	-- Distance markers
	for d = 50, LANE_LENGTH - 25, 25 do
		local z = -LANE_LENGTH / 2 + d
		part({ Name = "Marker", Size = Vector3.new(LANE_WIDTH, 0.25, 0.6), Position = origin + Vector3.new(0, 0.12, z), Color = Color3.new(1, 1, 1), CanCollide = false, Parent = ctx.folder })
		local post = part({ Name = "MarkerSign", Size = Vector3.new(1, 4, 6), Position = origin + Vector3.new(LANE_WIDTH / 2 - 1, 2, z), Color = Color3.fromRGB(240, 240, 240), Parent = ctx.folder })
		ArenaKit.surfaceText(post, tostring(d), Enum.NormalId.Left, Color3.fromRGB(30, 30, 30))
	end

	-- The gong and its frame
	local gong = part({
		Name = "Gong",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1, 20, 20),
		CFrame = CFrame.new(gongCenter) * CFrame.Angles(0, math.rad(90), 0),
		Color = Color3.fromRGB(220, 170, 50),
		Material = Enum.Material.Metal,
		Parent = ctx.folder,
	})
	part({ Name = "FrameTop", Size = Vector3.new(28, 2, 2), Position = gongCenter + Vector3.new(0, 12, 0), Color = Color3.fromRGB(70, 30, 20), Material = Enum.Material.Wood, Parent = ctx.folder })
	for _, x in { -13, 13 } do
		part({ Name = "FrameLeg", Size = Vector3.new(2, 26, 2), Position = Vector3.new(gongCenter.X + x, origin.Y + 12, gongCenter.Z), Color = Color3.fromRGB(70, 30, 20), Material = Enum.Material.Wood, Parent = ctx.folder })
	end
	local gongLabel = ArenaKit.billboard(gong, "GONG", Vector3.new(0, 14, 0), Color3.fromRGB(255, 220, 120))

	local function flashGong()
		local original = gong.Color
		gong.Color = Color3.fromRGB(255, 250, 200)
		gong.Material = Enum.Material.Neon
		TweenService:Create(gong, TweenInfo.new(0.6), { Color = original }):Play()
		task.delay(0.6, function()
			if gong.Parent then
				gong.Material = Enum.Material.Metal
			end
		end)
	end

	local function throwFrom(player: Player, target: Vector3)
		local root = ArenaKit.getRoot(player)
		if not root then
			return
		end
		local character = player.Character
		local tool = character and character:FindFirstChildOfClass("Tool")
		if not (tool and tool:GetAttribute("AimTool")) then
			return
		end

		local now = os.clock()
		if lastThrow[player] and now - lastThrow[player] < COOLDOWN then
			return
		end
		lastThrow[player] = now

		local throwOrigin = root.Position + Vector3.new(0, 2, 0) + root.CFrame.LookVector * 2
		local flatDistance = Vector3.new(root.Position.X - gongCenter.X, 0, root.Position.Z - gongCenter.Z).Magnitude
		local inNoThrowZone = root.Position.Z < gongCenter.Z + NO_THROW_ZONE

		-- Wobble grows with distance to the target.
		local toTarget = target - throwOrigin
		local distance = math.clamp(toTarget.Magnitude, 5, 400)
		local spread = distance * 0.045
		local rng = Random.new()
		local aimed = target + Vector3.new(rng:NextNumber(-spread, spread), rng:NextNumber(-spread, spread) * 0.6, rng:NextNumber(-spread, spread) * 0.5)

		-- Ballistic launch that lands on `aimed` (if nothing is in the way).
		local delta = aimed - throwOrigin
		local horizontal = Vector3.new(delta.X, 0, delta.Z)
		local speed = math.clamp(distance * 1.1, 70, 190)
		local flightTime = math.max(horizontal.Magnitude / speed, 0.15)
		local velocity = horizontal / flightTime + Vector3.new(0, delta.Y / flightTime + 0.5 * GRAVITY * flightTime, 0)

		local tomato = part({
			Name = "Tomato",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(1.6, 1.6, 1.6),
			Position = throwOrigin,
			Color = Color3.fromRGB(220, 40, 30),
			Anchored = false,
			CanCollide = true,
			Parent = ctx.folder,
		})
		pcall(function()
			tomato:SetNetworkOwner(nil)
		end)
		tomato.AssemblyLinearVelocity = velocity
		Debris:AddItem(tomato, 5)

		local done = false
		ctx.connect(tomato.Touched, function(hit)
			if done then
				return
			end
			if ArenaKit.playerFromPart(hit) == player then
				return
			end
			done = true
			if hit == gong and active then
				flashGong()
				if inNoThrowZone then
					ctx.toast(player, "GONG! ...from the red zone. Doesn't count.")
				else
					local rounded = math.floor(flatDistance * 10 + 0.5) / 10
					if rounded > (best[player] or 0) then
						best[player] = rounded
						ctx.toastAll(string.format("GONG! %s hit it from %.1f studs!", player.DisplayName, rounded))
						gongLabel.Text = string.format("BEST: %s %.0f", player.DisplayName, rounded)
					else
						ctx.toast(player, string.format("GONG! %.1f studs (your best is %.1f)", rounded, best[player]))
					end
				end
			end
			-- Splat.
			tomato.Anchored = true
			tomato.CanCollide = false
			tomato.Size = Vector3.new(2.4, 2.4, 2.4)
			tomato.Transparency = 0.35
			Debris:AddItem(tomato, 1.5)
		end)
	end

	for i, player in ctx.players do
		local x = (i - (#ctx.players + 1) / 2) * 5
		local spot = origin + Vector3.new(x, 4, -LANE_LENGTH / 2 + 60)
		ctx.setSpawn(player, CFrame.lookAt(spot, Vector3.new(gongCenter.X, spot.Y, gongCenter.Z)))
	end

	function self:Start()
		active = true
		for _, player in ctx.players do
			local backpack = player:FindFirstChildOfClass("Backpack")
			if backpack then
				makeTomatoTool().Parent = backpack
			end
		end
		ctx.toastAll("Equip the tomato (press 1) and click to throw!")
	end

	function self:OnRespawn(player: Player)
		local backpack = player:FindFirstChildOfClass("Backpack")
		if backpack and not backpack:FindFirstChild("Squishy Tomato") then
			makeTomatoTool().Parent = backpack
		end
	end

	function self:OnAction(player: Player, action: string, payload: any)
		if action == "Aim" and active and typeof(payload) == "Vector3" then
			-- Ignore absurd targets (NaN or miles away).
			if payload.Magnitude ~= payload.Magnitude then
				return
			end
			local root = ArenaKit.getRoot(player)
			if root and (payload - root.Position).Magnitude < 600 then
				throwFrom(player, payload)
			end
		end
	end

	function self:Stop()
		active = false
	end

	function self:GetScores()
		return best
	end

	return self
end

return Task
