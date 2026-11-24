-- GUESS: estimate a number. Closest wins.
-- params (one of):
--   answer = number                       fixed answer written into the task
--   fact = "pickets"                      a counted fact about the world (Places facts)
--   spawn = { prop, min, max, container? = "jar" | "area", area? }
--                                          the game spawns a random number of things to count
-- Client sends Submit { value = number }

local M = { kind = "Guess", unit = "off", decimals = 0, higherIsBetter = false }

function M.new(ctx)
	local self = {}
	local p = ctx.params
	local Kit = ctx.Kit
	local guesses: { [Player]: number } = {}
	local answer: number = 0

	if p.answer then
		answer = p.answer
	elseif p.fact then
		answer = ctx.Places.getFact(p.fact) or 0
	elseif p.spawn then
		local s = p.spawn
		answer = ctx.rng:NextInteger(s.min or 20, s.max or 60)
		if s.container == "jar" then
			-- A big jar on a stand next to the card table, filled with the props.
			local stand = ctx.cardCFrame.Position + ctx.cardCFrame.RightVector * 5
			local ground = ctx.groundAt(stand)
			Kit.part({ Name = "JarStand", Size = Vector3.new(4, 3, 4), CFrame = CFrame.new(ground + Vector3.new(0, 1.5, 0)), Color = Color3.fromRGB(120, 80, 50), Material = Enum.Material.Wood, Parent = ctx.folder })
			local jar = ctx.makeProp("jar", CFrame.new(ground + Vector3.new(0, 3, 0)), { scale = 2 })
			local inside = jar:GetBoundingBox().Position
			for i = 1, answer do
				local layer = math.floor((i - 1) / 22)
				local a = ctx.rng:NextNumber(0, math.pi * 2)
				local r = ctx.rng:NextNumber(0, 2.1)
				ctx.makeProp(s.prop or "jellybean", CFrame.new(inside + Vector3.new(math.cos(a) * r, -2.6 + layer * 0.42, math.sin(a) * r)) * CFrame.Angles(ctx.rng:NextNumber(0, 3), ctx.rng:NextNumber(0, 3), 0))
			end
		else
			for _ = 1, answer do
				local pos = ctx.randomPoint(s.area or ctx.def.place, 3)
				ctx.makeProp(s.prop, CFrame.new(pos) * CFrame.Angles(0, ctx.rng:NextNumber(0, math.pi * 2), 0))
			end
		end
	end
	self.answer = answer

	function self:Start()
		ctx.inputAll({ mode = "number", prompt = p.prompt or "Your guess:" })
	end

	function self:OnAction(player: Player, action: string, payload: any)
		if action == "Submit" and type(payload) == "table" then
			local v = tonumber(payload.value)
			if v and v == v and math.abs(v) < 1e9 then
				guesses[player] = v
				ctx.toast(player, "Guess locked in: " .. tostring(v) .. " (you can change it until time is up)")
			end
		end
	end

	function self:Stop() end

	function self:GetScores()
		local scores = {}
		for player, v in guesses do
			scores[player] = math.abs(v - answer)
		end
		return scores
	end

	function self:GetNote(player: Player)
		local g = guesses[player]
		return g and string.format("guessed %s, answer %s", tostring(g), tostring(answer)) or nil
	end

	return self
end

return M
