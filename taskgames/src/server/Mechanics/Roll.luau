-- ROLL: kick/push a ball so it stops as close to the target line as possible.
-- params:
--   ball      watermelon | bowling_ball | beach_ball | pumpkin | tire | football
--   distance? how far away the target is (40)
--   attempts? (3)
-- Client sends Kick { power = 0..1 } (hold to charge, release to kick).
-- Score = your best distance from the target (lower is better).

local M = { kind = "Roll", unit = "studs away", decimals = 1, higherIsBetter = false }

function M.new(ctx)
	local self = {}
	local p = ctx.params
	local Kit = ctx.Kit
	local attempts = p.attempts or 3
	local forward, room = ctx.lane()
	local right = Vector3.yAxis:Cross(forward).Unit
	local distance = math.min(p.distance or 40, room - 8)
	local lanes: { [Player]: { start: Vector3, target: Vector3, ball: Model?, used: number, rolling: boolean } } = {}
	local best: { [Player]: number } = {}
	local n = #ctx.players

	for i, player in ctx.players do
		local offset = right * ((i - (n + 1) / 2) * 10)
		local start = ctx.groundAt(ctx.cardCFrame.Position + forward * 6 + offset)
		local target = ctx.groundAt(start + forward * distance)
		local entry = Kit.colorFor(i)
		Kit.part({ Name = "TargetLine", Size = Vector3.new(9, 0.2, 0.6), CFrame = CFrame.lookAt(target + Vector3.new(0, 0.12, 0), target + Vector3.new(0, 0.12, 0) + forward), Color = entry.color, Material = Enum.Material.Neon, CanCollide = false, Parent = ctx.folder })
		Kit.part({ Name = "LaneLine", Size = Vector3.new(0.3, 0.15, distance + 10), CFrame = CFrame.lookAt(start + forward * (distance / 2) + right * 4.8 + Vector3.new(0, 0.08, 0), start + forward * distance + right * 4.8), Color = Color3.new(1, 1, 1), CanCollide = false, Parent = ctx.folder })
		lanes[player] = { start = start, target = target, ball = nil, used = 0, rolling = false }
		ctx.setSpawn(player, CFrame.lookAt(start - forward * 4 + Vector3.new(0, 3, 0), start + Vector3.new(0, 3, 0)))
	end

	local function placeBall(player: Player)
		local lane = lanes[player]
		if lane.ball then
			lane.ball:Destroy()
		end
		local ball = ctx.makeProp(p.ball or "watermelon", CFrame.lookAt(lane.start + forward * 1.5, lane.start + forward * 3), { anchored = false })
		pcall(function()
			(ball.PrimaryPart :: BasePart):SetNetworkOwner(nil)
		end)
		for _, d in ball:GetDescendants() do
			if d:IsA("BasePart") then
				d.CustomPhysicalProperties = PhysicalProperties.new(1.2, 0.6, 0.3)
			end
		end
		lane.ball = ball
		lane.rolling = false
	end

	local function status(player: Player)
		local lane = lanes[player]
		local b = best[player]
		ctx.hud(player, string.format("Kicks left: %d%s  (hold K or the KICK button, release to kick)", attempts - lane.used, b and string.format("  |  Best: %.1f", b) or ""))
	end

	function self:Start()
		for _, player in ctx.players do
			placeBall(player)
			status(player)
			ctx.input(player, { mode = "kick" })
		end
	end

	function self:OnAction(player: Player, action: string, payload: any)
		if action ~= "Kick" or not ctx.active then
			return
		end
		local lane = lanes[player]
		if not lane or lane.rolling or lane.used >= attempts or not lane.ball then
			return
		end
		local root = Kit.getRoot(player)
		local primary = lane.ball.PrimaryPart :: BasePart
		if not root or (root.Position - primary.Position).Magnitude > 8 then
			ctx.toast(player, "Get closer to your ball first.")
			return
		end
		local power = math.clamp(tonumber(type(payload) == "table" and payload.power or 0.5) or 0.5, 0, 1)
		local look = root.CFrame.LookVector
		local dir = Vector3.new(look.X, 0, look.Z).Unit
		lane.used += 1
		lane.rolling = true
		primary.AssemblyLinearVelocity = dir * (20 + power * 110) + Vector3.new(0, 6 + power * 12, 0)
		status(player)
		task.spawn(function()
			local still = 0
			local t0 = os.clock()
			while ctx.active and lane.ball and primary.Parent and os.clock() - t0 < 12 do
				task.wait(0.2)
				if primary.AssemblyLinearVelocity.Magnitude < 0.6 then
					still += 0.2
					if still >= 0.8 then
						break
					end
				else
					still = 0
				end
			end
			if not ctx.active or not primary.Parent then
				return
			end
			local rel = primary.Position - lane.target
			local d = math.abs(rel:Dot(forward))
			local sideways = math.abs(rel:Dot(right))
			if sideways > 12 then
				ctx.toast(player, "Out of your lane! That one doesn't count.")
			else
				d = math.floor(d * 10 + 0.5) / 10
				if not best[player] or d < best[player] then
					best[player] = d
				end
				ctx.toast(player, string.format("%.1f studs from the line.", d))
			end
			if lane.used < attempts then
				task.wait(1)
				placeBall(player)
			else
				lane.rolling = false
			end
			status(player)
		end)
	end

	function self:Stop() end

	function self:IsComplete()
		for _, player in ctx.livePlayers() do
			local lane = lanes[player]
			if lane.used < attempts or lane.rolling then
				return false
			end
		end
		return true
	end

	function self:GetScores()
		return best
	end

	return self
end

return M
