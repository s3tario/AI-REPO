-- CLAIM: every tile you stand on turns your colour; tiles can be stolen.
-- params: grid? (14), tile? (5)

local M = { kind = "Claim", unit = "tiles", decimals = 0, higherIsBetter = true }

function M.new(ctx)
	local self = {}
	local p = ctx.params
	local Kit = ctx.Kit
	local grid = p.grid or 14
	local tile = p.tile or 5
	local size = grid * tile
	local forward, room = ctx.lane()
	local right = Vector3.yAxis:Cross(forward).Unit
	local center = ctx.groundAt(ctx.cardCFrame.Position + forward * math.min(size / 2 + 6, room))
	local frame = CFrame.fromMatrix(center + Vector3.new(0, 0.35, 0), right, Vector3.yAxis)
	local tiles: { [number]: { [number]: BasePart } } = {}
	local owner: { [BasePart]: Player } = {}
	local counts: { [Player]: number } = {}
	local colors: { [Player]: Color3 } = {}

	for gx = 1, grid do
		tiles[gx] = {}
		for gz = 1, grid do
			tiles[gx][gz] = Kit.part({
				Name = "ClaimTile",
				Size = Vector3.new(tile - 0.25, 0.5, tile - 0.25),
				CFrame = frame * CFrame.new((gx - 0.5) * tile - size / 2, 0, (gz - 0.5) * tile - size / 2),
				Color = Color3.fromRGB(215, 215, 220),
				Material = Enum.Material.SmoothPlastic,
				Parent = ctx.folder,
			})
		end
	end

	local spots = Kit.ring(center, size / 2 - 3, #ctx.players, 3)
	for i, player in ctx.players do
		local entry = Kit.colorFor(i)
		colors[player] = entry.color
		counts[player] = 0
		player:SetAttribute("TaskColor", entry.color)
		ctx.setSpawn(player, spots[i])
		ctx.toast(player, "Your colour is " .. entry.name .. ".")
	end

	ctx.every(0.1, function()
		if not ctx.active then
			return
		end
		for _, player in ctx.players do
			local root = Kit.getRoot(player)
			local h = Kit.getHumanoid(player)
			if root and h and h.FloorMaterial ~= Enum.Material.Air then
				local rel = frame:PointToObjectSpace(root.Position)
				local gx = math.floor((rel.X + size / 2) / tile) + 1
				local gz = math.floor((rel.Z + size / 2) / tile) + 1
				local t = tiles[gx] and tiles[gx][gz]
				if t and owner[t] ~= player then
					local prev = owner[t]
					if prev then
						counts[prev] -= 1
						ctx.hud(prev, "Tiles: " .. counts[prev])
					end
					owner[t] = player
					counts[player] += 1
					t.Color = colors[player]
					ctx.hud(player, "Tiles: " .. counts[player])
				end
			end
		end
	end)

	function self:Start() end
	function self:Stop() end
	function self:GetScores()
		return counts
	end

	return self
end

return M
