-- FILL: ferry water from a source to your barrel in a leaky container.
-- params:
--   container  teacup | bucket | sponge | spoon  (sets how much it holds)
--   source     place where you fill up (pond, kitchen, ...)
--   leak?      percent lost per second while carrying (8)
-- Stand in the blue zone to fill; stand by your barrel to pour.
-- Jumping and sprinting spill water. Score = total poured.

local M = { kind = "Fill", unit = "cups", decimals = 1, higherIsBetter = true }

local CAPACITY = { teacup = 1, spoon = 0.3, sponge = 2, bucket = 4 }

function M.new(ctx)
	local self = {}
	local p = ctx.params
	local Kit = ctx.Kit
	local cap = CAPACITY[p.container or "teacup"] or 1
	local leak = (p.leak or 8) / 100
	local carrying: { [Player]: number } = {}
	local poured: { [Player]: number } = {}
	local barrels: { [Player]: { pos: Vector3, water: BasePart } } = {}
	local items: { [Player]: Model } = {}

	local sourcePlace = ctx.place(p.source)
	local sourcePos = ctx.groundAt(sourcePlace.cframe.Position)
	local zone = Kit.part({ Name = "FillZone", Size = Vector3.new(12, 0.3, 12), CFrame = CFrame.new(sourcePos + Vector3.new(0, 0.15, 0)), Color = Color3.fromRGB(60, 150, 240), Material = Enum.Material.Neon, Transparency = 0.35, CanCollide = false, Parent = ctx.folder })
	Kit.billboard(zone, "FILL UP HERE", Vector3.new(0, 5, 0), Color3.fromRGB(150, 210, 255))

	local forward, room = ctx.lane()
	local right = Vector3.yAxis:Cross(forward).Unit
	local n = #ctx.players
	for i, player in ctx.players do
		local pos = ctx.groundAt(ctx.cardCFrame.Position + forward * math.min(10, room) + right * ((i - (n + 1) / 2) * 7))
		ctx.makeProp("barrel", CFrame.new(pos), { color = Kit.colorFor(i).color:Lerp(Color3.fromRGB(130, 85, 50), 0.5) })
		local water = Kit.part({ Name = "Water", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 2.7, 2.7), CFrame = CFrame.new(pos + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(70, 150, 230), Material = Enum.Material.Glass, Transparency = 0.2, CanCollide = false, Parent = ctx.folder })
		barrels[player] = { pos = pos, water = water }
		poured[player] = 0
		carrying[player] = 0
		Kit.billboard(water, Kit.nameOf(player), Vector3.new(0, 5, 0), Kit.colorFor(i).color)
	end

	local function give(player: Player)
		local root = Kit.getRoot(player)
		if not root then
			return
		end
		if items[player] then
			items[player]:Destroy()
		end
		local model = ctx.makeProp(p.container or "teacup", root.CFrame * CFrame.new(0, 0, -1.8), { anchored = false })
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.CanCollide = false
				d.Massless = true
			end
		end
		Kit.weld(root, model.PrimaryPart :: BasePart)
		items[player] = model
	end

	local function status(player: Player)
		ctx.hud(player, string.format("Holding: %.1f / %.1f   |   Barrel: %.1f", carrying[player], cap, poured[player]))
	end

	ctx.every(0.2, function(dt)
		if not ctx.active then
			return
		end
		for _, player in ctx.players do
			local root = Kit.getRoot(player)
			if not root then
				continue
			end
			local changed = false
			if (Vector3.new(root.Position.X, 0, root.Position.Z) - Vector3.new(sourcePos.X, 0, sourcePos.Z)).Magnitude < 7 then
				if carrying[player] < cap then
					carrying[player] = math.min(cap, carrying[player] + cap * dt * 1.2)
					changed = true
				end
			elseif carrying[player] > 0 then
				local v = root.AssemblyLinearVelocity
				local spill = leak * dt + (math.abs(v.Y) > 20 and 0.08 or 0) + (v.Magnitude > 20 and 0.03 or 0)
				carrying[player] = math.max(0, carrying[player] - cap * spill)
				changed = true
			end
			local b = barrels[player]
			if carrying[player] > 0 and (root.Position - b.pos).Magnitude < 6 then
				poured[player] += carrying[player]
				carrying[player] = 0
				local level = math.min(3.6, poured[player] * 0.12)
				b.water.CFrame = CFrame.new(b.pos + Vector3.new(0, 0.6 + level, 0)) * CFrame.Angles(0, 0, math.rad(90))
				ctx.toast(player, string.format("Poured! Barrel: %.1f", poured[player]))
				changed = true
			end
			if changed then
				status(player)
			end
		end
	end)

	function self:Start()
		for _, player in ctx.players do
			give(player)
			status(player)
		end
	end

	function self:OnRespawn(player: Player)
		carrying[player] = 0
		task.wait(0.2)
		give(player)
	end

	function self:Stop() end

	function self:GetScores()
		local scores = {}
		for player, v in poured do
			scores[player] = math.floor(v * 10 + 0.5) / 10
		end
		return scores
	end

	return self
end

return M
