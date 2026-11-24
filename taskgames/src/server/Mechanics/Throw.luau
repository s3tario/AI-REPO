-- THROW: throw things at a target. Equip the throwable and click/tap to aim.
-- params:
--   projectile  prop used for looks (tomato, beanbag, football, sock, egg...)
--   target      prop at the far end (gong, bucket, hoop, barrel, tire, target)
--   mode        "distance" (longest successful hit) | "count" (most hits)
--               | "closest" (land nearest the target's centre)
--   lane? (160) length of the throwing lane
--   line? (30)  for "count": you must be at least this far from the target

local Debris = game:GetService("Debris")

local M = { kind = "Throw", unit = "studs", decimals = 1, higherIsBetter = true }

function M.scoring(params)
	if params.mode == "count" then
		return { higherIsBetter = true, unit = "hits", decimals = 0 }
	elseif params.mode == "closest" then
		return { higherIsBetter = false, unit = "studs away", decimals = 1 }
	end
	return {}
end

local COLORS = {
	tomato = Color3.fromRGB(220, 40, 30),
	beanbag = Color3.fromRGB(60, 110, 200),
	football = Color3.fromRGB(130, 70, 35),
	sock = Color3.fromRGB(240, 240, 240),
	egg = Color3.fromRGB(250, 245, 230),
	apple = Color3.fromRGB(200, 30, 35),
	rubber_chicken = Color3.fromRGB(250, 220, 90),
	balloon = Color3.fromRGB(80, 170, 240),
}

function M.new(ctx)
	local self = {}
	local p = ctx.params
	local Kit = ctx.Kit
	local mode = p.mode or "distance"
	local lane = p.lane or 160
	local best: { [Player]: number } = {}
	local hits: { [Player]: number } = {}
	local lastThrow: { [Player]: number } = {}
	local color = COLORS[p.projectile] or Color3.fromRGB(220, 40, 30)

	-- Lane runs from the card table towards the place's look direction.
	local base = ctx.cardCFrame
	local forward, room = ctx.lane()
	local targetPos = ctx.groundAt(base.Position + forward * math.min(mode == "closest" and 45 or lane * 0.6, room))
	local targetCf = CFrame.lookAt(targetPos, targetPos - forward)
	local target = ctx.makeProp(p.target or "gong", targetCf)
	for _, d in target:GetDescendants() do
		if d:IsA("BasePart") then
			d:SetAttribute("IsTarget", true)
		end
	end
	local targetCenter = target:GetBoundingBox().Position
	Kit.billboard(target.PrimaryPart :: BasePart, "TARGET", Vector3.new(0, 8, 0), Color3.fromRGB(255, 220, 120))
	if mode == "count" then
		local linePos = targetPos - forward * (p.line or 30)
		Kit.part({ Name = "ThrowLine", Size = Vector3.new(40, 0.2, 0.8), CFrame = CFrame.lookAt(linePos + Vector3.new(0, 0.1, 0), linePos + Vector3.new(0, 0.1, 0) + forward), Color = Color3.new(1, 1, 1), Material = Enum.Material.Neon, CanCollide = false, Parent = ctx.folder })
	end

	local function makeTool(): Tool
		local tool = Instance.new("Tool")
		tool.Name = p.projectile or "Throwable"
		tool.ToolTip = "Click to throw"
		tool.CanBeDropped = false
		tool:SetAttribute("TaskTool", true)
		tool:SetAttribute("AimTool", true)
		local handle = Instance.new("Part")
		handle.Name = "Handle"
		handle.Shape = Enum.PartType.Ball
		handle.Size = Vector3.new(1.3, 1.3, 1.3)
		handle.Color = color
		handle.CanCollide = false
		handle.Massless = true
		handle.Parent = tool
		return tool
	end

	local function record(player: Player, value: number)
		if mode == "count" then
			hits[player] = (hits[player] or 0) + 1
			ctx.hud(player, "Hits: " .. hits[player])
			ctx.toast(player, "HIT!")
		elseif mode == "closest" then
			if not best[player] or value < best[player] then
				best[player] = value
				ctx.toast(player, string.format("New best: %.1f studs from the centre", value))
				ctx.hud(player, string.format("Best: %.1f studs", value))
			end
		else
			if not best[player] or value > best[player] then
				best[player] = value
				ctx.toastAll(string.format("%s hit it from %.0f studs!", player.DisplayName, value))
				ctx.hud(player, string.format("Best: %.1f studs", value))
			end
		end
	end

	local function throw(player: Player, aim: Vector3)
		local root = Kit.getRoot(player)
		local character = player.Character
		local tool = character and character:FindFirstChildOfClass("Tool")
		if not (root and tool and tool:GetAttribute("AimTool")) then
			return
		end
		local now = os.clock()
		if lastThrow[player] and now - lastThrow[player] < 0.9 then
			return
		end
		lastThrow[player] = now
		local origin = root.Position + Vector3.new(0, 2, 0) + root.CFrame.LookVector * 2
		local fromTarget = Vector3.new(root.Position.X - targetPos.X, 0, root.Position.Z - targetPos.Z).Magnitude
		local distance = math.clamp((aim - origin).Magnitude, 5, 400)
		local spread = distance * 0.04
		local aimed = aim + Vector3.new(ctx.rng:NextNumber(-spread, spread), ctx.rng:NextNumber(-spread, spread) * 0.5, ctx.rng:NextNumber(-spread, spread))
		local delta = aimed - origin
		local flat = Vector3.new(delta.X, 0, delta.Z)
		local speed = math.clamp(distance * 1.1, 60, 180)
		local t = math.max(flat.Magnitude / speed, 0.15)
		local velocity = flat / t + Vector3.new(0, delta.Y / t + 0.5 * workspace.Gravity * t, 0)

		local ball = Kit.part({ Name = "Projectile", Shape = Enum.PartType.Ball, Size = Vector3.new(1.4, 1.4, 1.4), Position = origin, Color = color, Anchored = false, CanCollide = true, Parent = ctx.folder })
		pcall(function()
			ball:SetNetworkOwner(nil)
		end)
		ball.AssemblyLinearVelocity = velocity
		Debris:AddItem(ball, 6)
		local done = false
		ctx.connect(ball.Touched, function(hit)
			if done or Kit.playerFromPart(hit) == player then
				return
			end
			done = true
			if ctx.active then
				if mode == "closest" then
					local land = ball.Position
					record(player, Vector3.new(land.X - targetCenter.X, 0, land.Z - targetCenter.Z).Magnitude)
				elseif hit:GetAttribute("IsTarget") then
					if mode == "count" then
						if fromTarget >= (p.line or 30) - 1 then
							record(player, 1)
						else
							ctx.toast(player, "Hit, but you were over the line!")
						end
					else
						record(player, math.floor(fromTarget * 10 + 0.5) / 10)
					end
				end
			end
			ball.Anchored = true
			ball.CanCollide = false
			ball.Transparency = 0.4
			Debris:AddItem(ball, 1.2)
		end)
	end

	-- Contestants start beside the card table, facing the target.
	local row = Kit.row(CFrame.lookAt(base.Position, base.Position + forward), #ctx.players, 5, 3)
	for i, player in ctx.players do
		ctx.setSpawn(player, row[i] * CFrame.new(0, 0, -6))
	end

	function self:Start()
		for _, player in ctx.players do
			local backpack = player:FindFirstChildOfClass("Backpack")
			if backpack then
				makeTool().Parent = backpack
			end
			ctx.hud(player, "Equip it (press 1), then click to throw")
		end
	end

	function self:OnRespawn(player: Player)
		local backpack = player:FindFirstChildOfClass("Backpack")
		if backpack then
			makeTool().Parent = backpack
		end
	end

	function self:OnAction(player: Player, action: string, payload: any)
		if action == "Aim" and ctx.active and typeof(payload) == "Vector3" and payload == payload then
			local root = Kit.getRoot(player)
			if root and (payload - root.Position).Magnitude < 600 then
				throw(player, payload)
			end
		end
	end

	function self:Stop() end

	function self:GetScores()
		if mode == "count" then
			return hits
		end
		return best
	end

	return self
end

return M
