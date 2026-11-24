-- RACE: visit checkpoints, then get back to the task card. Fastest wins.
-- params:
--   checkpoints  list of place names, or "spot:<clue spot name>" entries
--   ordered?     must be visited in the listed order (default true)
--   rule?        nil | "no_grass" (touch grass = back to start)
--                | "no_floor" (indoor floors are lava: rugs and furniture are safe)
--   finish?      "card" (default) or "last" (race ends at the last checkpoint)

local M = { kind = "Race", unit = "s", decimals = 1, higherIsBetter = false }

local FLAG_COLORS = { Color3.fromRGB(220, 50, 50), Color3.fromRGB(50, 120, 220), Color3.fromRGB(60, 170, 80), Color3.fromRGB(240, 190, 40), Color3.fromRGB(160, 80, 200), Color3.fromRGB(240, 130, 40) }

function M.new(ctx)
	local self = {}
	local p = ctx.params
	local Kit = ctx.Kit
	local ordered = p.ordered ~= false
	local points: { { pos: Vector3, name: string, radius: number } } = {}
	local progress: { [Player]: { [number]: boolean } } = {}
	local nextIndex: { [Player]: number } = {}
	local finished: { [Player]: number } = {}
	local resets: { [Player]: number } = {}
	local cooling: { [Player]: boolean } = {}

	for i, cp in p.checkpoints do
		local pos: Vector3
		local name: string
		if string.sub(cp, 1, 5) == "spot:" then
			local spot = ctx.Places.getSpot(string.sub(cp, 6))
			pos = spot.cframe.Position
			name = spot.label
		else
			local place = ctx.place(cp)
			pos = ctx.groundAt(place.cframe.Position)
			name = string.gsub(cp, "_", " ")
		end
		local color = FLAG_COLORS[(i - 1) % #FLAG_COLORS + 1]
		local flag = ctx.makeProp("flag", CFrame.new(pos), { color = color })
		Kit.billboard(flag.PrimaryPart :: BasePart, (ordered and (tostring(i) .. ". ") or "") .. name, Vector3.new(0, 7, 0), color, 400)
		table.insert(points, { pos = pos, name = name, radius = string.sub(cp, 1, 5) == "spot:" and 8 or 7 })
	end

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.RespectCanCollide = false

	local function status(player: Player)
		local done = 0
		for _ in progress[player] do
			done += 1
		end
		if done >= #points then
			ctx.hud(player, p.finish == "last" and "Done!" or "All checkpoints! Back to the task card!")
		elseif ordered then
			ctx.hud(player, string.format("Next: %d. %s  (%d/%d)", nextIndex[player], points[nextIndex[player]].name, done, #points))
		else
			ctx.hud(player, string.format("Checkpoints: %d/%d", done, #points))
		end
	end

	local function reset(player: Player, why: string)
		if cooling[player] then
			return
		end
		cooling[player] = true
		resets[player] = (resets[player] or 0) + 1
		ctx.toast(player, why .. " Back to the start (your checkpoints are kept).")
		task.delay(0.3, function()
			if ctx.active then
				Kit.teleport(player, ctx.spawns[player])
			end
			task.wait(0.5)
			cooling[player] = nil
		end)
	end

	for _, player in ctx.players do
		progress[player] = {}
		nextIndex[player] = 1
	end

	ctx.every(0.15, function()
		if not ctx.active then
			return
		end
		for _, player in ctx.players do
			if finished[player] or cooling[player] then
				continue
			end
			local root = Kit.getRoot(player)
			if not root then
				continue
			end
			-- Floor rules (not enforced within 8 studs of the task card, where you start)
			local atStart = (root.Position - ctx.cardCFrame.Position).Magnitude < 8
			if (p.rule == "no_grass" or p.rule == "no_floor") and not atStart then
				local exclude = { ctx.folder }
				if player.Character then
					table.insert(exclude, player.Character)
				end
				rayParams.FilterDescendantsInstances = exclude
				local hit = workspace:Raycast(root.Position, Vector3.new(0, -4.2, 0), rayParams)
				if hit then
					if p.rule == "no_grass" and hit.Instance == workspace.Terrain and (hit.Material == Enum.Material.Grass or hit.Material == Enum.Material.LeafyGrass) then
						reset(player, "You touched the grass!")
						continue
					elseif p.rule == "no_floor" and hit.Instance:GetAttribute("IsFloor") then
						reset(player, "Your foot touched the floor!")
						continue
					end
				end
			end
			-- Checkpoints
			for i, cp in points do
				if not progress[player][i] and (not ordered or i == nextIndex[player]) then
					if (root.Position - cp.pos).Magnitude < cp.radius then
						progress[player][i] = true
						nextIndex[player] = i + 1
						ctx.toast(player, "Checkpoint: " .. cp.name)
						status(player)
					end
				end
			end
			local done = 0
			for _ in progress[player] do
				done += 1
			end
			if done >= #points then
				local home = p.finish == "last" or (root.Position - ctx.cardCFrame.Position).Magnitude < 8
				if home then
					finished[player] = ctx.elapsed()
					ctx.toastAll(string.format("%s finished in %.1fs!", player.DisplayName, finished[player]))
				end
			end
		end
	end)

	function self:Start()
		for _, player in ctx.players do
			status(player)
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
		for player, t in finished do
			scores[player] = math.floor(t * 10 + 0.5) / 10
		end
		return scores
	end

	function self:GetNote(player: Player)
		local n = resets[player] or 0
		return n > 0 and string.format("%d reset%s", n, n == 1 and "" or "s") or nil
	end

	return self
end

return M
