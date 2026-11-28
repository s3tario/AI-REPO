-- HIDE: stay out of sight of Pip's patrol robot for as long as possible.
-- params:
--   cover?  number of hay bales / crates scattered for hiding behind (14)
--   speed?  robot walk speed (12)
--   range?  how far the robot can see (55)
-- Spotted = out (your time is recorded). Survivors get the full time.

local M = { kind = "Hide", unit = "s", decimals = 1, higherIsBetter = true }

function M.new(ctx)
	local self = {}
	local p = ctx.params
	local Kit = ctx.Kit
	local out: { [Player]: number } = {}
	local range = p.range or 55
	local speed = p.speed or 12
	local area = ctx.def.place

	for _ = 1, p.cover or 14 do
		local pos = ctx.randomPoint(area, 6)
		local kind = ctx.rng:NextNumber() < 0.5 and "hay_bale" or "crate"
		ctx.makeProp(kind, CFrame.new(pos) * CFrame.Angles(0, ctx.rng:NextNumber(0, math.pi), 0), { scale = 1.4 })
	end

	-- The patrol robot
	local bot = Instance.new("Model")
	bot.Name = "PatrolPip"
	local startPos = ctx.groundAt(ctx.cardCFrame.Position)
	local body = Kit.cylinder({ Name = "Body", Color = Color3.fromRGB(90, 170, 220), Material = Enum.Material.Metal, CanCollide = false, Parent = bot }, startPos, 3.4, 2.6)
	local head = Kit.ball({ Name = "Head", Color = Color3.fromRGB(220, 225, 235), Material = Enum.Material.Metal, CanCollide = false, Parent = bot }, startPos + Vector3.new(0, 4.4, 0), 2.3)
	local eye = Kit.ball({ Name = "Eye", Color = Color3.fromRGB(255, 60, 60), Material = Enum.Material.Neon, CanCollide = false, Parent = bot }, startPos + Vector3.new(0, 4.6, -1), 0.8)
	local beam = Instance.new("SpotLight")
	beam.Angle = 60
	beam.Range = range
	beam.Brightness = 3
	beam.Color = Color3.fromRGB(255, 80, 80)
	beam.Face = Enum.NormalId.Front
	beam.Parent = eye
	bot.PrimaryPart = body
	bot.Parent = ctx.folder
	Kit.billboard(head, "PATROL PIP", Vector3.new(0, 3, 0), Color3.fromRGB(255, 120, 120))

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = { bot }

	-- Contestants start spread out; the robot waits 5 seconds before moving.
	local ring = Kit.ring(startPos, 20, #ctx.players, 3)
	for i, player in ctx.players do
		ctx.setSpawn(player, ring[i])
	end

	local pos = startPos
	local facing = Vector3.new(0, 0, -1)
	local goal = pos

	ctx.every(0.1, function(dt)
		if not ctx.active or ctx.elapsed() < 5 then
			return
		end
		if (goal - pos).Magnitude < 2 then
			goal = ctx.randomPoint(area, 6)
		end
		local dir = Vector3.new(goal.X - pos.X, 0, goal.Z - pos.Z)
		if dir.Magnitude > 0.01 then
			-- Turn smoothly towards the goal, sweeping its gaze
			local want = dir.Unit
			local turned = facing:Lerp(want, math.min(1, dt * 3))
			-- (turning to face straight behind passes through zero length)
			facing = turned.Magnitude > 0.05 and turned.Unit or want
			pos += want * math.min(speed * dt, dir.Magnitude)
		end
		local sway = math.sin(os.clock() * 1.5) * 0.5
		local look = (CFrame.Angles(0, sway, 0) * CFrame.lookAt(Vector3.zero, facing)).LookVector
		bot:PivotTo(CFrame.lookAt(pos + Vector3.new(0, 1.7, 0), pos + Vector3.new(0, 1.7, 0) + look))

		local eyePos = eye.Position
		for _, player in ctx.players do
			if not out[player] then
				local root = Kit.getRoot(player)
				if root then
					local to = root.Position - eyePos
					if to.Magnitude < range and to.Unit:Dot(look) > math.cos(math.rad(32)) then
						local hit = workspace:Raycast(eyePos, to, rayParams)
						if hit and player.Character and hit.Instance:IsDescendantOf(player.Character) then
							out[player] = ctx.elapsed()
							ctx.toastAll(string.format("Pip spotted %s after %.1fs!", Kit.nameOf(player), out[player]))
							ctx.hud(player, "Spotted!")
						end
					end
				end
			end
		end
	end)

	function self:Start()
		for _, player in ctx.players do
			ctx.hud(player, "Hide! Pip starts patrolling in 5 seconds.")
		end
	end

	function self:Stop() end

	function self:IsComplete()
		for _, player in ctx.livePlayers() do
			if not out[player] then
				return false
			end
		end
		return true
	end

	function self:GetScores()
		local scores = {}
		local full = ctx.elapsed()
		for _, player in ctx.players do
			scores[player] = math.floor((out[player] or full) * 10 + 0.5) / 10
		end
		return scores
	end

	return self
end

return M
