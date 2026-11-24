-- COLLECT: gather props scattered around one or more places.
-- params:
--   prop, count, value? (1), areas? { place, ... } (default: task place)
--   golden? { prop, count, value }   bonus items
--   decoy?  { prop, count, value }   items that cost you (value < 0)
--   deliver? place name  -- items must be carried there and dropped on the pad
--   capacity? (1)        -- how many you can carry at once when delivering

local M = { kind = "Collect", unit = "points", decimals = 0, higherIsBetter = true }

function M.new(ctx)
	local self = {}
	local p = ctx.params
	local areas = p.areas or { ctx.def.place }
	local points: { [Player]: number } = {}
	local positiveLeft = 0
	local Kit = ctx.Kit

	for _, player in ctx.players do
		points[player] = 0
		ctx.hud(player, "Score: 0")
	end

	local function award(player: Player, value: number, label: string)
		points[player] = (points[player] or 0) + value
		ctx.hud(player, "Score: " .. points[player])
		local sign = value >= 0 and "+" or ""
		ctx.toast(player, string.format("%s%d  %s", sign, value, label))
	end

	-- Delivery pad
	local pad: BasePart? = nil
	local carrier = nil
	if p.deliver then
		local dest = ctx.place(p.deliver)
		pad = Kit.part({
			Name = "DeliveryPad",
			Size = Vector3.new(12, 0.3, 12),
			CFrame = CFrame.new(ctx.groundAt(dest.cframe.Position) + Vector3.new(0, 0.15, 0)),
			Color = Color3.fromRGB(240, 200, 60),
			Material = Enum.Material.Neon,
			Transparency = 0.35,
			CanCollide = false,
			Parent = ctx.folder,
		})
		Kit.billboard(pad :: BasePart, "DROP THEM HERE", Vector3.new(0, 4, 0), Color3.fromRGB(255, 230, 140))
		carrier = ctx.useCarry(p.capacity or 1)
	end

	local function onPad(model: Model): boolean
		if not pad then
			return false
		end
		local rel = model:GetPivot().Position - pad.Position
		return math.abs(rel.X) < 6.5 and math.abs(rel.Z) < 6.5 and rel.Y > -2 and rel.Y < 12
	end

	local function spawnItems(prop: string, count: number, value: number, label: string)
		for i = 1, count do
			local area = areas[(i - 1) % #areas + 1]
			local pos = ctx.randomPoint(area, 4)
			local model = ctx.makeProp(prop, CFrame.new(pos) * CFrame.Angles(0, ctx.rng:NextNumber(0, math.pi * 2), 0))
			if value > 0 then
				positiveLeft += 1
			end
			if carrier then
				model:SetAttribute("Value", value)
				carrier:add(model, {
					label = "Pick up",
					onDrop = function(player: Player, m: Model)
						if ctx.active and onPad(m) then
							if value > 0 then
								positiveLeft -= 1
							end
							award(player, value, label)
							m:Destroy()
						end
					end,
				})
			else
				local hit = Kit.part({ Name = "Hitbox", Size = Vector3.new(4, 5, 4), CFrame = CFrame.new(pos + Vector3.new(0, 2, 0)), Transparency = 1, CanCollide = false, Parent = model })
				local taken = false
				ctx.connect(hit.Touched, function(other)
					if taken or not ctx.active then
						return
					end
					local player = Kit.playerFromPart(other)
					if not player or not ctx.isParticipant(player) then
						return
					end
					taken = true
					if value > 0 then
						positiveLeft -= 1
					end
					award(player, value, label)
					model:Destroy()
				end)
			end
		end
	end

	spawnItems(p.prop, p.count or 20, p.value or 1, p.label or p.prop)
	if p.golden then
		spawnItems(p.golden.prop, p.golden.count, p.golden.value, "BONUS " .. p.golden.prop)
	end
	if p.decoy then
		spawnItems(p.decoy.prop, p.decoy.count, p.decoy.value, "That one was a fake!")
	end

	function self:Start()
		if carrier then
			carrier:enable(true)
		end
	end

	function self:Stop()
		if carrier then
			carrier:freeze()
		end
	end

	function self:IsComplete()
		return positiveLeft <= 0
	end

	function self:GetScores()
		return points
	end

	return self
end

return M
