-- ARRANGE: put props onto your shelf in the right order, as fast as you can.
-- params:
--   prop    book | can | pumpkin | pillow | teacup | trophy ...
--   count?  (5)
--   order   "size" (smallest on the left) | "color" (rainbow: red on the left)
--           | "number" (1 on the left; each prop has a number on it)

local M = { kind = "Arrange", unit = "s", decimals = 1, higherIsBetter = false }

local RAINBOW = {
	{ "red", Color3.fromRGB(220, 50, 50) },
	{ "orange", Color3.fromRGB(240, 140, 40) },
	{ "yellow", Color3.fromRGB(245, 210, 50) },
	{ "green", Color3.fromRGB(70, 170, 80) },
	{ "blue", Color3.fromRGB(50, 110, 220) },
	{ "indigo", Color3.fromRGB(80, 60, 160) },
	{ "violet", Color3.fromRGB(170, 90, 200) },
}

function M.new(ctx)
	local self = {}
	local p = ctx.params
	local Kit = ctx.Kit
	local count = math.clamp(p.count or 5, 3, 7)
	local order = p.order or "size"
	local carrier = ctx.useCarry(1)
	local slots: { [Player]: { { part: BasePart, item: Model? } } } = {}
	local finished: { [Player]: number } = {}
	local forward, room = ctx.lane()
	local right = Vector3.yAxis:Cross(forward).Unit
	local n = #ctx.players
	local base = ctx.cardCFrame.Position + forward * math.min(18, room)

	local function check(player: Player)
		if finished[player] then
			return
		end
		local list = slots[player]
		local placed = 0
		for i, slot in list do
			if slot.item then
				placed += 1
				if slot.item:GetAttribute("Rank") ~= i then
					if placed == #list then
						ctx.toast(player, "All placed, but not in the right order!")
					end
					return
				end
			else
				return
			end
		end
		finished[player] = ctx.elapsed()
		ctx.toastAll(string.format("%s arranged everything in %.1fs!", Kit.nameOf(player), finished[player]))
		ctx.hud(player, "Done!")
	end

	for i, player in ctx.players do
		local center = ctx.groundAt(base + right * ((i - (n + 1) / 2) * 24))
		local shelfCf = CFrame.lookAt(center, center - forward)
		local width = count * 3.2
		Kit.part({ Name = "Shelf", Size = Vector3.new(width + 1, 3, 2.4), CFrame = shelfCf * CFrame.new(0, 1.5, 0), Color = Color3.fromRGB(120, 85, 55), Material = Enum.Material.Wood, Parent = ctx.folder })
		Kit.billboard(Kit.part({ Name = "ShelfSign", Size = Vector3.new(1, 1, 1), CFrame = shelfCf * CFrame.new(0, 6, 0), Transparency = 1, CanCollide = false, Parent = ctx.folder }), Kit.nameOf(player) .. "'s shelf  (left -> right)", Vector3.zero, Kit.colorFor(i).color)
		slots[player] = {}
		for s = 1, count do
			-- slot 1 is on the contestant's left when facing the shelf
			local x = (s - (count + 1) / 2) * 3.2
			local slot = Kit.part({ Name = "Slot", Size = Vector3.new(2.8, 0.2, 2), CFrame = shelfCf * CFrame.new(-x, 3.1, 0), Color = Color3.fromRGB(240, 220, 150), Material = Enum.Material.Neon, Transparency = 0.5, CanCollide = false, Parent = ctx.folder })
			Kit.surfaceText(slot, tostring(s), Enum.NormalId.Top, Color3.fromRGB(60, 40, 20))
			local prompt = Instance.new("ProximityPrompt")
			prompt.ActionText = "Place here"
			prompt.ObjectText = "Slot " .. s
			prompt.HoldDuration = 0
			prompt.MaxActivationDistance = 7
			prompt.RequiresLineOfSight = false
			prompt.Parent = slot
			local record = { part = slot, item = nil }
			table.insert(slots[player], record)
			ctx.connect(prompt.Triggered, function(who: Player)
				if who ~= player or not ctx.active then
					return
				end
				local held = carrier:heldBy(player)
				local item = held[#held]
				if not item then
					ctx.toast(player, "Pick something up first.")
					return
				end
				if record.item then
					ctx.toast(player, "That slot's taken.")
					return
				end
				carrier:release(player, item)
				item:PivotTo(slot.CFrame * CFrame.new(0, 0.2, 0))
				if item.PrimaryPart then
					item.PrimaryPart.Anchored = true
				end
				record.item = item
				item:SetAttribute("Slot", s)
				check(player)
			end)
		end

		-- The props, scattered in front of the shelf, in shuffled order
		local ranks = {}
		for r = 1, count do
			table.insert(ranks, r)
		end
		for r = #ranks, 2, -1 do
			local j = ctx.rng:NextInteger(1, r)
			ranks[r], ranks[j] = ranks[j], ranks[r]
		end
		for k, rank in ranks do
			local pos = ctx.groundAt(center + forward * (8 + (k % 2) * 4) + right * ((k - (count + 1) / 2) * 3.4))
			local opts: { [string]: any } = { anchored = false }
			if order == "size" then
				opts.scale = 0.6 + (rank - 1) * (0.9 / (count - 1))
			elseif order == "color" then
				opts.color = RAINBOW[math.floor((rank - 1) * (#RAINBOW - 1) / math.max(count - 1, 1)) + 1][2]
			end
			local item = ctx.makeProp(p.prop or "book", CFrame.new(pos + Vector3.new(0, 0.5, 0)), opts)
			item:SetAttribute("Rank", rank)
			if order == "number" then
				Kit.billboard(item.PrimaryPart :: BasePart, tostring(rank), Vector3.new(0, 2, 0), Color3.new(1, 1, 1), 40)
			end
			carrier:add(item, {
				owner = player,
				onPick = function()
					for _, slot in slots[player] do
						if slot.item == item then
							slot.item = nil
						end
					end
				end,
			})
		end
		ctx.setSpawn(player, CFrame.lookAt(center + forward * 4 + Vector3.new(0, 3, 0), center + Vector3.new(0, 3, 0)))
	end

	function self:Start()
		carrier:enable(true)
		for _, player in ctx.players do
			ctx.hud(player, "Pick up with E, put on a slot with E. Order: " .. order)
		end
	end

	function self:Stop()
		carrier:freeze()
	end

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

	return self
end

return M
