-- FIND: search the house or garden for hidden things.
-- params:
--   prop       what's hidden (spoon, key, glasses, bolt, sock, golden_egg, trophy...)
--   color?     tint (e.g. gold spoon)
--   count?     how many to find (1)
--   where?     "house" | "garden" | "everywhere" (default "house")
--   bring?     true = after finding them all, bring them back to the card (score = time)
--              false = score = how many you found
-- Every contestant has their own copy hidden in the same places. Searching a
-- spot is a short hold of the "Search" prompt.

local M = { kind = "Find", unit = "s", decimals = 1, higherIsBetter = false }

function M.scoring(params)
	if params.bring == false then
		return { higherIsBetter = true, unit = "found", decimals = 0 }
	end
	return {}
end

M.HouseSpots = { "under_kitchen_table", "under_dining_table", "under_study_desk", "behind_sofa", "in_fireplace", "behind_painting", "in_kitchen_drawer", "on_top_of_fridge", "in_flowerpot", "under_attic_bed", "garage_toolbox", "under_doormat" }
M.GardenSpots = { "inside_mailbox", "in_birdhouse", "under_patio_chair", "shed_shelf", "in_wheelbarrow", "under_dock_bench" }

function M.new(ctx)
	local self = {}
	local p = ctx.params
	local Kit = ctx.Kit
	local count = p.count or 1
	local bring = p.bring ~= false
	local found: { [Player]: { [string]: boolean } } = {}
	local nFound: { [Player]: number } = {}
	local finished: { [Player]: number } = {}

	local pool = {}
	local where = p.where or "house"
	if where == "house" or where == "everywhere" then
		for _, s in M.HouseSpots do
			table.insert(pool, s)
		end
	end
	if where == "garden" or where == "everywhere" then
		for _, s in M.GardenSpots do
			table.insert(pool, s)
		end
	end
	-- Don't hide things in the same place as this task's clue note.
	if ctx.def.hidden then
		local i = table.find(pool, ctx.def.hidden.spot)
		if i then
			table.remove(pool, i)
		end
	end
	-- Shuffle and choose the hiding places
	for i = #pool, 2, -1 do
		local j = ctx.rng:NextInteger(1, i)
		pool[i], pool[j] = pool[j], pool[i]
	end
	local hiding = {}
	for i = 1, math.min(count, #pool) do
		hiding[pool[i]] = true
	end

	for _, player in ctx.players do
		found[player] = {}
		nFound[player] = 0
	end

	local function status(player: Player)
		if bring and nFound[player] >= count and not finished[player] then
			ctx.hud(player, "Found them all! Bring them back to the task card!")
		else
			ctx.hud(player, string.format("Found: %d / %d", nFound[player], count))
		end
	end

	-- Every spot in the pool gets a "Search" prompt, hidden item or not.
	for _, name in pool do
		local spot = ctx.Places.getSpot(name)
		local marker = Kit.part({ Name = "SearchSpot", Size = Vector3.new(0.5, 0.5, 0.5), CFrame = spot.cframe, Transparency = 1, CanCollide = false, Parent = ctx.folder })
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Search"
		prompt.ObjectText = spot.label
		prompt.HoldDuration = 0.8
		prompt.MaxActivationDistance = 8
		prompt.RequiresLineOfSight = false
		prompt.Parent = marker
		if hiding[name] then
			-- A peek of the hidden thing, tucked in
			ctx.makeProp(p.prop, spot.cframe * CFrame.new(0, -0.1, 0), { color = p.color and Color3.fromHex(p.color) or nil, scale = 0.8 })
		end
		ctx.connect(prompt.Triggered, function(player: Player)
			if not ctx.active or not ctx.isParticipant(player) or finished[player] then
				return
			end
			if hiding[name] and not found[player][name] then
				found[player][name] = true
				nFound[player] += 1
				ctx.toast(player, "Found one " .. spot.label .. "!")
				status(player)
			elseif hiding[name] then
				ctx.toast(player, "You already found the one " .. spot.label .. ".")
			else
				ctx.toast(player, "Nothing " .. spot.label .. ".")
			end
		end)
	end

	if bring then
		ctx.every(0.2, function()
			if not ctx.active then
				return
			end
			for _, player in ctx.players do
				if not finished[player] and nFound[player] >= count then
					local root = Kit.getRoot(player)
					if root and (root.Position - ctx.cardCFrame.Position).Magnitude < 9 then
						finished[player] = ctx.elapsed()
						ctx.toastAll(string.format("%s found everything in %.1fs!", Kit.nameOf(player), finished[player]))
						ctx.hud(player, "Done!")
					end
				end
			end
		end)
	end

	function self:Start()
		for _, player in ctx.players do
			status(player)
		end
	end

	function self:Stop() end

	function self:IsComplete()
		for _, player in ctx.livePlayers() do
			if bring and not finished[player] then
				return false
			end
			if not bring and nFound[player] < count then
				return false
			end
		end
		return true
	end

	function self:GetScores()
		local scores = {}
		for _, player in ctx.players do
			if bring then
				if finished[player] then
					scores[player] = math.floor(finished[player] * 10 + 0.5) / 10
				end
			else
				scores[player] = nFound[player]
			end
		end
		return scores
	end

	return self
end

return M
