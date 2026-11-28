-- BUILD (judged): make something on your own plot from a palette of blocks.
-- The Taskman (or the AI) judges the results in the studio.
-- params:
--   palette? "default" | "snow" | "wood" | "garden" | "candy"
--   maxParts? (60)
-- Client sends:
--   Place  { pos: Vector3, shape: 1-4, color: 1-8, size: 1-3, rot: 0-3 }
--   Remove { part: BasePart }

local M = { kind = "Build", judged = true, unit = "", decimals = 0 }

M.Palettes = {
	default = { "#E04B4B", "#3A78D8", "#4DB35A", "#F2C93A", "#9B59B6", "#F08C2E", "#F5F5F5", "#333333" },
	snow = { "#FFFFFF", "#E8F1F8", "#BFD7EA", "#FF7A1A", "#222222", "#C0392B", "#2E86C1", "#7D5A3C" },
	wood = { "#7A4E2D", "#A0703E", "#C79A5B", "#E2C08D", "#5B3A21", "#3E2A18", "#B5651D", "#8E8E8E" },
	garden = { "#3B7D3A", "#6DB04A", "#A8D46F", "#E64A5A", "#F7D33D", "#B38FE0", "#7A4E2D", "#FFFFFF" },
	candy = { "#FF8FB1", "#FFD1DC", "#B4F8C8", "#A0E7E5", "#FBE7C6", "#FF6F61", "#C3A6FF", "#FFFFFF" },
}

local SHAPES = { "Block", "Wedge", "Ball", "Cylinder" }
local SIZES = { 1, 2, 4 }
local PLOT = 26
local MAX_HEIGHT = 40

function M.new(ctx)
	local self = {}
	local p = ctx.params
	local Kit = ctx.Kit
	local palette = M.Palettes[p.palette or "default"] or M.Palettes.default
	local maxParts = p.maxParts or 60
	local plots: { [Player]: BasePart } = {}
	local built: { [Player]: { BasePart } } = {}

	local forward, room = ctx.lane()
	local right = Vector3.yAxis:Cross(forward).Unit
	local base = ctx.cardCFrame.Position + forward * math.min(PLOT / 2 + 8, room)
	local n = #ctx.players

	for i, player in ctx.players do
		local center = ctx.groundAt(base + right * ((i - (n + 1) / 2) * (PLOT + 6)))
		local entry = Kit.colorFor(i)
		local plot = Kit.part({ Name = "BuildPlot", Size = Vector3.new(PLOT, 0.4, PLOT), CFrame = CFrame.lookAt(center + Vector3.new(0, 0.2, 0), center + Vector3.new(0, 0.2, 0) + forward), Color = Color3.fromRGB(235, 232, 222), Material = Enum.Material.Concrete, Parent = ctx.folder })
		plot:SetAttribute("Owner", player.UserId)
		for _, s in { -1, 1 } do
			Kit.part({ Name = "PlotEdge", Size = Vector3.new(PLOT + 1, 0.5, 0.5), CFrame = plot.CFrame * CFrame.new(0, 0.1, s * PLOT / 2), Color = entry.color, Material = Enum.Material.Neon, Parent = ctx.folder })
			Kit.part({ Name = "PlotEdge", Size = Vector3.new(0.5, 0.5, PLOT + 1), CFrame = plot.CFrame * CFrame.new(s * PLOT / 2, 0.1, 0), Color = entry.color, Material = Enum.Material.Neon, Parent = ctx.folder })
		end
		Kit.billboard(plot, Kit.nameOf(player), Vector3.new(0, 3, PLOT / 2), entry.color)
		plots[player] = plot
		built[player] = {}
		ctx.setSpawn(player, plot.CFrame * CFrame.new(0, 3, PLOT / 2 - 2))
	end

	local function place(player: Player, data: any)
		if type(data) ~= "table" or typeof(data.pos) ~= "Vector3" then
			return
		end
		local plot = plots[player]
		local list = built[player]
		if #list >= maxParts then
			ctx.toast(player, "That's the limit: " .. maxParts .. " pieces.")
			return
		end
		local shape = SHAPES[tonumber(data.shape) or 1] or "Block"
		local size = SIZES[tonumber(data.size) or 2] or 2
		local color = palette[tonumber(data.color) or 1] or palette[1]
		local rot = (tonumber(data.rot) or 0) % 4
		-- Snap to a 1-stud grid in plot space
		local rel = plot.CFrame:PointToObjectSpace(data.pos)
		local half = size / 2
		local x = math.clamp(math.floor(rel.X) + (size % 2 == 1 and 0.5 or 0), -PLOT / 2 + half, PLOT / 2 - half)
		local z = math.clamp(math.floor(rel.Z) + (size % 2 == 1 and 0.5 or 0), -PLOT / 2 + half, PLOT / 2 - half)
		local y = math.max(math.floor(rel.Y - 0.2) + 0.2, 0.2) + half
		if y > MAX_HEIGHT or math.abs(rel.X) > PLOT / 2 + 2 or math.abs(rel.Z) > PLOT / 2 + 2 then
			return
		end
		local props = {
			Name = "Built",
			Size = Vector3.new(size, size, size),
			CFrame = plot.CFrame * CFrame.new(x, y, z) * CFrame.Angles(0, rot * math.pi / 2, 0),
			Color = Color3.fromHex(color),
			Material = Enum.Material.SmoothPlastic,
			Parent = ctx.folder,
		}
		local part
		if shape == "Wedge" then
			part = Kit.wedge(props)
		else
			if shape == "Ball" then
				props.Shape = Enum.PartType.Ball
			elseif shape == "Cylinder" then
				props.Shape = Enum.PartType.Cylinder
				props.CFrame = props.CFrame * CFrame.Angles(0, 0, math.rad(90))
			end
			part = Kit.part(props)
		end
		part:SetAttribute("Owner", player.UserId)
		part:SetAttribute("Shape", table.find(SHAPES, shape))
		part:SetAttribute("ColorIndex", table.find(palette, color))
		table.insert(list, part)
		ctx.hud(player, string.format("Pieces: %d / %d", #list, maxParts))
	end

	local function remove(player: Player, data: any)
		local target = type(data) == "table" and data.part
		if typeof(target) == "Instance" and target:IsA("BasePart") and target:GetAttribute("Owner") == player.UserId and target.Name == "Built" then
			local list = built[player]
			local i = table.find(list, target)
			if i then
				table.remove(list, i)
			end
			target:Destroy()
			ctx.hud(player, string.format("Pieces: %d / %d", #list, maxParts))
		end
	end

	function self:Start()
		for _, player in ctx.players do
			ctx.input(player, { mode = "build", palette = palette, maxParts = maxParts })
			ctx.hud(player, string.format("Pieces: 0 / %d", maxParts))
		end
	end

	function self:OnAction(player: Player, action: string, payload: any)
		if not ctx.active then
			return
		end
		if action == "Place" then
			place(player, payload)
		elseif action == "Remove" then
			remove(player, payload)
		end
	end

	function self:Stop() end

	function self:GetEntries()
		local entries = {}
		for player, list in built do
			local parts = {}
			local plot = plots[player]
			for _, part in list do
				if part.Parent then
					local rel = plot.CFrame:ToObjectSpace(part.CFrame)
					local rx, ry, rz = rel:ToEulerAnglesYXZ()
					table.insert(parts, {
						s = part:GetAttribute("Shape") or 1,
						p = { rel.X, rel.Y - 0.2, rel.Z },
						z = { part.Size.X, part.Size.Y, part.Size.Z },
						r = { rx, ry, rz },
						h = part.Color:ToHex(),
						c = part:GetAttribute("ColorIndex") or 1,
					})
				end
			end
			entries[player] = { kind = "build", parts = parts }
		end
		return entries
	end

	return self
end

return M
