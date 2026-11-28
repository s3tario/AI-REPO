-- DELIVER: carry an item from the start to a destination.
-- params:
--   prop             item carried in front of you (egg, teacup, watermelon...)
--   to               destination place (a glowing pad is put there)
--   fragile? true    falling fast breaks it
--   noGrass? bool    touching grass sends you back
--   spill? bool      the item is a full drink: score = % left on arrival
--   slow? number     walk speed while carrying (default 16)

local M = { kind = "Deliver", unit = "s", decimals = 1, higherIsBetter = false }

function M.scoring(params)
	if params.spill then
		return { higherIsBetter = true, unit = "% left", decimals = 0 }
	end
	return {}
end

local BREAK_SPEED = -70

function M.new(ctx)
	local self = {}
	local p = ctx.params
	local Kit = ctx.Kit
	local items: { [Player]: Model } = {}
	local finished: { [Player]: number } = {}
	local level: { [Player]: number } = {}
	local resets: { [Player]: number } = {}
	local cooling: { [Player]: boolean } = {}
	local lastVel: { [Player]: Vector3 } = {}

	local dest = ctx.place(p.to)
	local padPos = ctx.groundAt(dest.cframe.Position)
	local pad = Kit.part({ Name = "Destination", Size = Vector3.new(10, 0.3, 10), CFrame = CFrame.new(padPos + Vector3.new(0, 0.15, 0)), Color = Color3.fromRGB(80, 220, 120), Material = Enum.Material.Neon, Transparency = 0.3, CanCollide = false, Parent = ctx.folder })
	Kit.billboard(pad, "DELIVER HERE", Vector3.new(0, 5, 0), Color3.fromRGB(170, 255, 190))

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.RespectCanCollide = true

	local function give(player: Player)
		local root = Kit.getRoot(player)
		if not root then
			return
		end
		if items[player] then
			items[player]:Destroy()
		end
		local model = ctx.makeProp(p.prop, root.CFrame * CFrame.new(0, -0.2, -2), { anchored = false })
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.CanCollide = false
				d.Massless = true
			end
		end
		Kit.weld(root, model.PrimaryPart :: BasePart)
		items[player] = model
		level[player] = 100
		local h = Kit.getHumanoid(player)
		if h and p.slow then
			h.WalkSpeed = p.slow
		end
	end

	local function reset(player: Player, why: string)
		if cooling[player] or finished[player] then
			return
		end
		cooling[player] = true
		resets[player] = (resets[player] or 0) + 1
		local item = items[player]
		if item then
			item:Destroy()
			items[player] = nil
		end
		ctx.toast(player, why .. " Back to the start!")
		task.delay(0.5, function()
			if ctx.active then
				Kit.teleport(player, ctx.spawns[player])
				task.wait(0.1)
				give(player)
			end
			cooling[player] = nil
		end)
	end

	ctx.every(0.1, function()
		if not ctx.active then
			return
		end
		for _, player in ctx.players do
			if finished[player] or cooling[player] then
				continue
			end
			local root = Kit.getRoot(player)
			if not root or not items[player] then
				continue
			end
			local vel = root.AssemblyLinearVelocity
			if (p.fragile ~= false) and vel.Y < BREAK_SPEED then
				reset(player, "SPLAT! You fell too fast.")
				continue
			end
			if p.noGrass then
				local exclude = { ctx.folder }
				if player.Character then
					table.insert(exclude, player.Character)
				end
				rayParams.FilterDescendantsInstances = exclude
				local hit = workspace:Raycast(root.Position, Vector3.new(0, -6, 0), rayParams)
				if hit and hit.Instance == workspace.Terrain and (hit.Material == Enum.Material.Grass or hit.Material == Enum.Material.LeafyGrass) then
					reset(player, "You touched the grass!")
					continue
				end
			end
			if p.spill then
				local prev = lastVel[player] or vel
				local accel = (vel - prev).Magnitude
				lastVel[player] = vel
				local loss = math.max(0, accel - 6) * 0.25 + math.max(0, vel.Magnitude - 14) * 0.02
				if loss > 0 then
					level[player] = math.max(0, level[player] - loss)
					ctx.hud(player, string.format("%s: %d%% left", p.prop, math.floor(level[player])))
				end
			end
			local rel = root.Position - pad.Position
			if math.abs(rel.X) < 5.5 and math.abs(rel.Z) < 5.5 and math.abs(rel.Y) < 8 then
				finished[player] = p.spill and level[player] or ctx.elapsed()
				local item = items[player]
				if item then
					item:Destroy()
					items[player] = nil
				end
				local h = Kit.getHumanoid(player)
				if h then
					h.WalkSpeed = 16
				end
				ctx.toastAll(string.format("%s delivered!", Kit.nameOf(player)))
			end
		end
	end)

	function self:Start()
		for _, player in ctx.players do
			give(player)
			if p.spill then
				ctx.hud(player, p.prop .. ": 100% left")
			end
		end
	end

	function self:OnRespawn(player: Player)
		if not finished[player] then
			task.wait(0.2)
			give(player)
		end
	end

	function self:Stop() end

	function self:IsComplete()
		for _, player in ctx.livePlayers() do
			if not finished[player] then
				return false
			end
		end
		return true
	end

	function self:GetScores()
		local scores = {}
		for player, v in finished do
			scores[player] = math.floor(v * 10 + 0.5) / 10
		end
		return scores
	end

	function self:GetNote(player: Player)
		local n = resets[player] or 0
		return n > 0 and string.format("%d restart%s", n, n == 1 and "" or "s") or nil
	end

	return self
end

return M
