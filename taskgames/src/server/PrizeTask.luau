-- Prize task boards: parsing and answer matching (see PrizeQuestions).
-- The episode flow that runs the prize task lives in RoundManager.

local PrizeTask = {}

export type Answer = { name: string, value: number, keys: { string } }
export type Question = { q: string, answers: { Answer } }

local FILLER = { a = true, an = true, the = true, my = true, some = true, i = true, brought = true, bring = true, very = true, really = true, your = true, his = true, her = true, their = true, our = true }

local function singular(word: string): string
	if #word > 4 and string.sub(word, -3) == "ies" then
		return string.sub(word, 1, -4) .. "y"
	elseif #word > 4 and (string.sub(word, -4) == "ches" or string.sub(word, -4) == "shes" or string.sub(word, -3) == "xes" or string.sub(word, -3) == "ses") then
		return string.sub(word, 1, -3)
	elseif #word > 3 and string.sub(word, -1) == "s" and string.sub(word, -2) ~= "ss" then
		return string.sub(word, 1, -2)
	end
	return word
end

-- "My Big, OLD sock!!" -> "big old sock"
function PrizeTask.normalize(text: string): string
	text = string.lower(text)
	text = string.gsub(text, "'", "")
	text = string.gsub(text, "[^%w]+", " ")
	local words = {}
	for word in string.gmatch(text, "%S+") do
		if not FILLER[word] then
			table.insert(words, singular(word))
		end
	end
	return table.concat(words, " ")
end

local function distance(a: string, b: string): number
	if a == b then
		return 0
	end
	local la, lb = #a, #b
	if math.abs(la - lb) > 2 then
		return 3
	end
	local prev = {}
	for j = 0, lb do
		prev[j] = j
	end
	for i = 1, la do
		local cur = { [0] = i }
		local ca = string.byte(a, i)
		for j = 1, lb do
			local cost = ca == string.byte(b, j) and 0 or 1
			cur[j] = math.min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + cost)
		end
		prev = cur
	end
	return prev[lb]
end

local function parse(raw: { q: string, a: string }): Question
	local answers = {}
	for chunk in string.gmatch(raw.a, "[^;]+") do
		local names, value = string.match(chunk, "^%s*(.-)%s*=%s*(%d+)%s*$")
		if names and value then
			local keys = {}
			local first = nil
			for name in string.gmatch(names, "[^:]+") do
				name = string.gsub(name, "^%s+", "")
				name = string.gsub(name, "%s+$", "")
				first = first or name
				local key = PrizeTask.normalize(name)
				if key ~= "" and not table.find(keys, key) then
					table.insert(keys, key)
				end
			end
			table.insert(answers, { name = first, value = math.clamp(tonumber(value) :: number, 1, 100), keys = keys })
		end
	end
	table.sort(answers, function(x, y)
		return x.value > y.value
	end)
	return { q = raw.q, answers = answers }
end

PrizeTask.questions = {} :: { Question }
do
	local ok, list = pcall(require, script.Parent.PrizeQuestions)
	if ok then
		for _, raw in list do
			table.insert(PrizeTask.questions, parse(raw))
		end
	else
		warn("[Taskgames] Couldn't load prize questions:", list)
	end
end

local function contains(hay: string, needle: string): boolean
	return string.find(" " .. hay .. " ", " " .. needle .. " ", 1, true) ~= nil
end

-- Look a typed item up on a question's board. Returns the answer or nil.
function PrizeTask.match(question: Question, text: string): Answer?
	local said = PrizeTask.normalize(text)
	if said == "" then
		return nil
	end
	-- 1. exact
	for _, a in question.answers do
		for _, key in a.keys do
			if key == said then
				return a
			end
		end
	end
	-- 2. the whole answer appears in what they typed ("a big shiny trophy"); longest key wins
	local best, bestLen = nil, 0
	for _, a in question.answers do
		for _, key in a.keys do
			if #key > bestLen and contains(said, key) then
				best, bestLen = a, #key
			end
		end
	end
	if best then
		return best
	end
	-- 3. a small typo ("trophey", "seashel")
	for _, a in question.answers do
		for _, key in a.keys do
			if #key >= 4 then
				local allowed = #key >= 8 and 2 or 1
				if distance(key, said) <= allowed then
					return a
				end
				for word in string.gmatch(said, "%S+") do
					if #word >= 4 and not string.find(key, " ", 1, true) and distance(key, word) <= allowed then
						return a
					end
				end
			end
		end
	end
	return nil
end

local recent: { number } = {}

function PrizeTask.pick(rng: Random?): (Question, number)
	local r = rng or Random.new()
	local count = #PrizeTask.questions
	local index
	for _ = 1, 20 do
		index = r:NextInteger(1, count)
		if not table.find(recent, index) then
			break
		end
	end
	table.insert(recent, index)
	if #recent > math.min(40, count - 1) then
		table.remove(recent, 1)
	end
	return PrizeTask.questions[index], index
end

return PrizeTask
