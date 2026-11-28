-- ENDURE: stay on the platform the longest.
-- params:
--   mode = "shrink" (the platform shrinks) | "sweep" (a spinning bar knocks
--          you off unless you jump it) | "sink" (tiles drop away at random)
--   speed? multiplier (1)
-- Fall off and you're out; your time is recorded. Survivors get the full time.

local RunService = game:GetService("RunService")

local M = { kind = "Endure", unit = "s", decimals = 1, higherIsBetter = true }

function M.new(ctx)
	local self = {}
	local p = ctx.params
	local Kit = ctx.Kit
	local speed = p.speed or 1
	local mode = p.mode or "shrink"
	local out: { [Player]: number } = {}
	local forward, room = ctx.lane()
	local center = ctx.groundAt(ctx.cardCFrame.Position + forward * math.min(28, room))
	local height = 6
	local topY = center.Y + height
	local radius = 22

	-- Splash pool under the platform
	Kit.part({ Name = "Goo", Size = Vector3.new(radius * 2 + 20, 0.4, radius * 2 + 20), CFrame = CFrame.new(center + Vector3.new(0, 0.25, 0)), Color = Color3.fromRGB(110, 210, 70), Material = Enum.Material.Neon, Transparency = 0.2, CanCollide = false, Parent = ctx.folder })

	local platform: BasePart? = nil
	local tiles: { BasePart } = {}
	local bar: BasePart? = nil

	if mode == "sink" then
		local t = 6
		for x = -3, 3 do
			for z = -3, 3 do
				if x * x + z * z <= 11 then
					table.insert(tiles, Kit.part({ Name = "SinkTile", Size = Vector3.new(t - 0.3, 1, t - 0.3), CFrame = CFrame.new(center + Vector3.new(x * t, height - 0.5, z * t)), Color = Color3.fromRGB(230, 230, 235), Parent = ctx.folder }))
				end
			end
		end
	else
		platform = Kit.part({ Name = "Platform", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, radius * 2, radius * 2), CFrame = CFrame.new(center + Vector3.new(0, height - 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(240, 238, 230), Material = Enum.Material.Marble, Parent = ctx.folder })
		Kit.part({ Name = "Pillar", Size = Vector3.new(3, height - 1, 3), CFrame = CFrame.new(center + Vector3.new(0, (height - 1) / 2, 0)), Color = Color3.fromRGB(150, 150, 155), Parent = ctx.folder })
		if mode == "sweep" then
			bar = Kit.part({ Name = "SweepBar", Size = Vector3.new(radius * 2, 1.4, 1.4), CFrame = CFrame.new(center + Vector3.new(0, height + 0.8, 0)), Color = Color3.fromRGB(220, 50, 50), Material = Enum.Material.Neon, CanCollide = false, Parent = ctx.folder })
		end
	end

	local ring = Kit.ring(center, 8, #ctx.players, height + 3)
	for i, player in ctx.players do
		ctx.setSpawn(player, ring[i])
	end

	local function knockOut(player: Player)
		if out[player] then
			return
		end
		out[player] = ctx.elapsed()
		ctx.toastAll(string.format("%s is out after %.1fs!", Kit.nameOf(player), out[player]))
		ctx.hud(player, string.format("Out! You lasted %.1fs", out[player]))
	end

	local angle = 0
	local sinceDrop = 0
	ctx.connect(RunService.Heartbeat, function(dt)
		if not ctx.active then
			return
		end
		local t = ctx.elapsed()
		if mode == "shrink" and platform then
			local r = math.max(3, radius - t * 0.18 * speed * radius / 22)
			platform.Size = Vector3.new(1, r * 2, r * 2)
		elseif mode == "sweep" and bar then
			angle += dt * (1.2 + t * 0.02) * speed
			bar.CFrame = CFrame.new(center + Vector3.new(0, height + 0.8, 0)) * CFrame.Angles(0, angle, 0)
		elseif mode == "sink" then
			sinceDrop += dt
			if sinceDrop > math.max(0.6, 2.2 - t * 0.02) / speed and #tiles > 1 then
				sinceDrop = 0
				local tile = table.remove(tiles, ctx.rng:NextInteger(1, #tiles))
				tile.Color = Color3.fromRGB(240, 120, 60)
				task.delay(0.9, function()
					if tile.Parent then
						tile.Anchored = false
						tile.CanCollide = false
						game:GetService("Debris"):AddItem(tile, 3)
					end
				end)
			end
		end
		for _, player in ctx.players do
			if not out[player] then
				local root = Kit.getRoot(player)
				if root then
					if root.Position.Y < topY - 3 then
						knockOut(player)
					elseif bar and root.Position.Y < topY + 3.6 then
						local cf = bar.CFrame
						local rel = root.Position - cf.Position
						local along = math.clamp(rel:Dot(cf.RightVector), -radius, radius)
						local closest = cf.Position + cf.RightVector * along
						local flat = Vector3.new(root.Position.X - closest.X, 0, root.Position.Z - closest.Z)
						if flat.Magnitude < 1.8 then
							local push = (flat.Magnitude > 0.01 and flat.Unit or cf.LookVector) * 70 + Vector3.new(0, 35, 0)
							root.AssemblyLinearVelocity = push
						end
					end
				end
			end
		end
	end)

	function self:Start()
		for _, player in ctx.players do
			ctx.hud(player, "Stay on!")
		end
	end

	function self:Stop() end

	function self:IsComplete()
		local alive = 0
		for _, player in ctx.livePlayers() do
			if not out[player] then
				alive += 1
			end
		end
		return alive == 0 or (#ctx.players > 1 and alive <= 0)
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
