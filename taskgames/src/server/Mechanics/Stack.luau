-- STACK: build the tallest tower on your own pad from a pile of props.
-- params:
--   prop    crate | book | can | pillow | hay_bale | chair | tire | pumpkin ...
--   count?  props each (12)
--   measure? "tower" (highest prop on your pad, default) | "head" (how high
--            your own feet get while standing on your pile)

local M = { kind = "Stack", unit = "studs", decimals = 1, higherIsBetter = true }

local PAD = 14
local SPACING = 30

local function topOf(model: Model): number
	local cf, size = model:GetBoundingBox()
	return cf.Position.Y + size.Y / 2
end

function M.new(ctx)
	local self = {}
	local p = ctx.params
	local Kit = ctx.Kit
	local carrier = ctx.useCarry(1)
	local pads: { [Player]: BasePart } = {}
	local props: { [Player]: { Model } } = {}
	local labels: { [Player]: TextLabel } = {}
	local bestHead: { [Player]: number } = {}

	local forward, room = ctx.lane()
	local base = ctx.cardCFrame.Position + forward * math.min(20, room)
	local right = Vector3.yAxis:Cross(forward).Unit
	local n = #ctx.players

	local function padTop(player: Player): number
		local pad = pads[player]
		return pad.Position.Y + pad.Size.Y / 2
	end

	local function measure(player: Player): number
		local pad = pads[player]
		if not pad then
			return 0
		end
		if p.measure == "head" then
			return bestHead[player] or 0
		end
		local best = 0
		for _, model in props[player] do
			if model.Parent and not carrier:holder(model) then
				local pos = model:GetPivot().Position
				local rel = pos - pad.Position
				if math.abs(rel:Dot(right)) <= PAD / 2 + 0.5 and math.abs(rel:Dot(forward)) <= PAD / 2 + 0.5 then
					best = math.max(best, topOf(model) - padTop(player))
				end
			end
		end
		return math.max(best, 0)
	end

	for i, player in ctx.players do
		local entry = Kit.colorFor(i)
		local center = ctx.groundAt(base + right * ((i - (n + 1) / 2) * SPACING))
		local pad = Kit.part({ Name = "Pad", Size = Vector3.new(PAD, 0.6, PAD), CFrame = CFrame.lookAt(center + Vector3.new(0, 0.3, 0), center + Vector3.new(0, 0.3, 0) + forward), Color = entry.color, Material = Enum.Material.Neon, Transparency = 0.4, Parent = ctx.folder })
		pads[player] = pad
		labels[player] = Kit.billboard(pad, player.DisplayName .. ": 0.0", Vector3.new(0, 5, 0), entry.color)
		props[player] = {}
		player:SetAttribute("TaskColor", entry.color)
		for c = 1, p.count or 12 do
			local row = math.floor((c - 1) / 4)
			local col = (c - 1) % 4
			local pos = center - forward * (PAD / 2 + 4 + row * 6) + right * ((col - 1.5) * 5)
			local model = ctx.makeProp(p.prop, CFrame.lookAt(ctx.groundAt(pos), ctx.groundAt(pos) + forward), { anchored = false, color = p.prop == "crate" and entry.color:Lerp(Color3.fromRGB(175, 130, 80), 0.6) or nil })
			pcall(function()
				(model.PrimaryPart :: BasePart):SetNetworkOwner(nil)
			end)
			carrier:add(model, { owner = player })
			table.insert(props[player], model)
		end
		ctx.setSpawn(player, CFrame.lookAt(center - forward * (PAD / 2 + 1) + Vector3.new(0, 3, 0), center + Vector3.new(0, 3, 0)))
	end

	-- Near your own pad, a drop lands on top of the pile, but only if you're
	-- holding it higher than the current top (so you have to climb).
	local originalDrop = carrier.drop
	function carrier.drop(c, player: Player, place: CFrame?)
		if place or not pads[player] then
			return originalDrop(c, player, place)
		end
		local root = Kit.getRoot(player)
		local held = c:heldBy(player)
		local model = held[#held]
		if not (root and model) then
			return originalDrop(c, player, place)
		end
		local pad = pads[player]
		local rel = root.Position - pad.Position
		if math.abs(rel:Dot(right)) > PAD / 2 + 8 or math.abs(rel:Dot(forward)) > PAD / 2 + 8 then
			return originalDrop(c, player, nil)
		end
		local _, size = model:GetBoundingBox()
		local heldBottom = model:GetPivot().Position.Y - size.Y / 2
		local top = padTop(player) + measure(player)
		if heldBottom < top - 1.5 then
			ctx.toast(player, "Too low to reach the top! Climb up and try again.")
			return nil
		end
		local jitter = Vector3.new(ctx.rng:NextNumber(-0.6, 0.6), 0, ctx.rng:NextNumber(-0.6, 0.6))
		local y = math.max(heldBottom, top + 0.15) + size.Y / 2
		return originalDrop(c, player, CFrame.new(Vector3.new(pad.Position.X, y, pad.Position.Z) + jitter) * CFrame.Angles(0, ctx.rng:NextNumber(-0.2, 0.2), 0))
	end

	ctx.every(0.4, function()
		for player, label in labels do
			if p.measure == "head" and ctx.active then
				local root = Kit.getRoot(player)
				local h = Kit.getHumanoid(player)
				if root and h and h.FloorMaterial ~= Enum.Material.Air and pads[player] then
					local rel = root.Position - pads[player].Position
					if math.abs(rel:Dot(right)) < PAD and math.abs(rel:Dot(forward)) < PAD then
						bestHead[player] = math.max(bestHead[player] or 0, root.Position.Y - 3 - padTop(player))
					end
				end
			end
			label.Text = string.format("%s: %.1f", player.DisplayName, measure(player))
		end
	end)

	function self:Start()
		carrier:enable(true)
		for _, player in ctx.players do
			ctx.hud(player, "Lift with E, drop with F. Climb to go higher.")
		end
	end

	function self:Stop()
		carrier:freeze()
		for _, list in props do
			for _, model in list do
				if model.PrimaryPart then
					model.PrimaryPart.Anchored = true
				end
			end
		end
	end

	function self:GetScores()
		local scores = {}
		for _, player in ctx.players do
			local h = measure(player)
			if h > 0 then
				scores[player] = math.floor(h * 10 + 0.5) / 10
			end
		end
		return scores
	end

	return self
end

return M
