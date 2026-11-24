-- DRAW (judged): paint a picture on a 24x24 canvas. Judged in the studio.
-- params: size? (24)
-- Client sends Submit { pixels = string of size*size digits "0"-"8" }
-- ("0" = blank, 1-8 = palette colours).

local M = { kind = "Draw", judged = true, unit = "", decimals = 0 }

M.Palette = { "#1E1E1E", "#F5F5F5", "#E04B4B", "#F2C93A", "#4DB35A", "#3A78D8", "#9B59B6", "#A0703E" }

function M.new(ctx)
	local self = {}
	local size = math.clamp(ctx.params.size or 24, 8, 32)
	local entries: { [Player]: { [string]: any } } = {}
	local Kit = ctx.Kit

	-- An easel for each contestant round the card table (for looks and somewhere to stand).
	local ring = Kit.ring(ctx.cardCFrame.Position, 10, #ctx.players, 0)
	for i, player in ctx.players do
		local at = ring[i]
		local pos = ctx.groundAt(at.Position)
		local cf = CFrame.lookAt(pos, pos + (pos - ctx.cardCFrame.Position).Unit)
		Kit.part({ Name = "EaselLeg", Size = Vector3.new(0.3, 6, 0.3), CFrame = cf * CFrame.new(-1.2, 3, 0) * CFrame.Angles(math.rad(-10), 0, 0), Color = Color3.fromRGB(150, 110, 70), Material = Enum.Material.Wood, Parent = ctx.folder })
		Kit.part({ Name = "EaselLeg", Size = Vector3.new(0.3, 6, 0.3), CFrame = cf * CFrame.new(1.2, 3, 0) * CFrame.Angles(math.rad(-10), 0, 0), Color = Color3.fromRGB(150, 110, 70), Material = Enum.Material.Wood, Parent = ctx.folder })
		Kit.part({ Name = "Canvas", Size = Vector3.new(3.4, 3.4, 0.15), CFrame = cf * CFrame.new(0, 4.2, -0.4) * CFrame.Angles(math.rad(-10), 0, 0), Color = Color3.fromRGB(250, 250, 245), Material = Enum.Material.Fabric, Parent = ctx.folder })
		ctx.setSpawn(player, CFrame.lookAt(pos + Vector3.new(0, 3, 0) + (ctx.cardCFrame.Position - pos).Unit * 2.5, pos + Vector3.new(0, 3, 0)))
	end

	function self:Start()
		ctx.inputAll({ mode = "draw", size = size, palette = M.Palette })
	end

	function self:OnAction(player: Player, action: string, payload: any)
		if action ~= "Submit" or type(payload) ~= "table" then
			return
		end
		local pixels = payload.pixels
		if type(pixels) ~= "string" or #pixels ~= size * size or string.find(pixels, "[^0-8]") then
			return
		end
		entries[player] = { kind = "drawing", size = size, pixels = pixels, palette = M.Palette }
	end

	function self:Stop() end

	function self:GetEntries()
		return entries
	end

	return self
end

return M
