-- QUIZ: multiple-choice questions, often about the house itself.
-- params:
--   questions = { { q = "...", options = { "a", "b", "c", "d" }, answer = 2 }, ... }
--   or a question may use a fact instead of fixed options:
--     { q = "How many pickets...?", fact = "pickets" }  -- options are generated round the true value
-- Client sends Submit { answers = { [i] = optionIndex } }
-- Score = number correct (ties broken by who submitted first).

local M = { kind = "Quiz", unit = "correct", decimals = 0, higherIsBetter = true }

function M.new(ctx)
	local self = {}
	local p = ctx.params
	local questions = {}
	for _, q in p.questions or {} do
		if q.fact then
			local truth = ctx.Places.getFact(q.fact) or 0
			local opts = { truth }
			local spread = math.max(2, math.floor(truth * 0.2))
			while #opts < 4 do
				local guess = math.max(0, truth + ctx.rng:NextInteger(-spread * 2, spread * 2))
				if not table.find(opts, guess) then
					table.insert(opts, guess)
				end
			end
			table.sort(opts)
			local strs = {}
			for _, v in opts do
				table.insert(strs, tostring(v))
			end
			table.insert(questions, { q = q.q, options = strs, answer = table.find(opts, truth) })
		else
			table.insert(questions, { q = q.q, options = q.options, answer = q.answer })
		end
	end
	local scores: { [Player]: number } = {}
	local submittedAt: { [Player]: number } = {}

	function self:Start()
		local sendable = {}
		for _, q in questions do
			table.insert(sendable, { q = q.q, options = q.options })
		end
		ctx.inputAll({ mode = "quiz", questions = sendable })
	end

	function self:OnAction(player: Player, action: string, payload: any)
		if action ~= "Submit" or type(payload) ~= "table" or type(payload.answers) ~= "table" or submittedAt[player] then
			return
		end
		local correct = 0
		for i, q in questions do
			if tonumber(payload.answers[i]) == q.answer then
				correct += 1
			end
		end
		scores[player] = correct
		submittedAt[player] = ctx.elapsed()
		ctx.toast(player, "Answers locked in.")
	end

	function self:Stop() end

	function self:IsComplete()
		for _, player in ctx.livePlayers() do
			if not submittedAt[player] then
				return false
			end
		end
		return true
	end

	function self:GetScores()
		-- A tiny time bonus breaks ties without changing whole-number scores.
		local out = {}
		for player, v in scores do
			out[player] = v + (1 - math.min(submittedAt[player] / 600, 1)) * 0.001
		end
		return out
	end

	function self:GetNote(player: Player)
		local t = submittedAt[player]
		return t and string.format("%d/%d in %.0fs", scores[player], #questions, t) or nil
	end

	return self
end

return M
