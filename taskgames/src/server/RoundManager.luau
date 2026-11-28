-- Episode flow:
--   intermission on the front lawn
--   -> pick the Taskman / Pip (gamepass volunteers, a Custom Game party's
--      choice, or the AI) and up to five contestants
--   -> for each task: read the card, do the task, go to the studio barn,
--      get judged (by the human Taskman or the AI), points awarded
--   -> champion crowned, lifetime Wins saved.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Quips = require(Shared.Quips)

local Kit = require(script.Parent.Kit)
local Places = require(script.Parent.Places)
local TaskRunner = require(script.Parent.TaskRunner)
local TaskList = require(script.Parent.TaskList)
local PlayerData = require(script.Parent.Systems.PlayerData)
local Roles = require(script.Parent.Systems.Roles)
local Party = require(script.Parent.Systems.Party)
local Judge = require(script.Parent.Systems.Judge)
local Filter = require(script.Parent.Systems.Filter)
local Studio = require(script.Parent.World.Studio)
local Leaderboards = require(script.Parent.Systems.Leaderboards)
local Cosmetics = require(script.Parent.Systems.Cosmetics)
local Characters = require(script.Parent.Systems.Characters)

local RoundManager = {}

type Cast = { contestants: { Player }, taskman: Player?, pip: Player?, audience: { Player }, seats: { [Player]: number } }

local current = nil -- { def, ctx, inst, phase, cast }
local cast: Cast? = nil
local judging = nil -- { taskman: Player, submitted: table?, flags: table }
local pipFlags: { [number]: { string } } = {}
local recent: { string } = {}
local championIds: { [number]: boolean } = {}
local satOut: { [number]: number } = {}

---------------------------------------------------------------------------
-- Messaging helpers
---------------------------------------------------------------------------

local function broadcast(kind: string, data: { [string]: any })
	Net.GameEvent:FireAllClients(kind, data)
end

local function status(text: string, seconds: number?, hideTimer: boolean?)
	broadcast("Status", { text = text, endsAt = seconds and (workspace:GetServerTimeNow() + seconds) or nil, hideTimer = hideTimer == true })
end

local function hostSays(text: string, speaker: string?)
	broadcast("HostSays", { speaker = speaker or Config.HostName, text = text })
end

local function castInfo()
	if not cast then
		return nil
	end
	local list = {}
	for _, p in cast.contestants do
		table.insert(list, { userId = p.UserId, name = Kit.nameOf(p) })
	end
	return {
		contestants = list,
		taskman = cast.taskman and { userId = cast.taskman.UserId, name = Kit.nameOf(cast.taskman) } or nil,
		pip = cast.pip and { userId = cast.pip.UserId, name = Kit.nameOf(cast.pip) } or nil,
		private = Party.isPrivateServer(),
	}
end

---------------------------------------------------------------------------
-- Positioning
---------------------------------------------------------------------------

local function toLobby(players: { Player })
	local lobby = Places.get("lobby")
	local row = Kit.row(lobby.cframe, #players, 4, 3)
	for i, p in players do
		if p.Parent then
			Kit.setFrozen(p, false)
			Kit.teleport(p, row[i])
		end
	end
end

local function studioSpot(p: Player): CFrame
	if cast then
		if p == cast.taskman then
			return Places.get("seat_host").cframe
		elseif p == cast.pip then
			return Places.get("seat_pip").cframe
		end
		local i = cast.seats[p]
		if i and Places.has("seat_" .. i) then
			return Places.get("seat_" .. i).cframe
		end
	end
	return CFrame.new(Places.randomPoint("audience", Random.new(), 2) + Vector3.new(0, 1, 0))
end

local function toStudio()
	for _, p in Players:GetPlayers() do
		Kit.setFrozen(p, false)
		Kit.teleport(p, studioSpot(p))
	end
end

local function refreshSeats()
	Studio.clearSeats()
	if not cast then
		return
	end
	for p, i in cast.seats do
		if p.Parent then
			Studio.setSeat(i, Kit.nameOf(p), PlayerData.getPoints(p), Cosmetics.seatLook(p))
		end
	end
	Studio.showNPC("Taskman", cast.taskman == nil)
	Studio.showNPC("Pip", cast.pip == nil)
end

local function crown(p: Player)
	local character = p.Character
	local head = character and character:FindFirstChild("Head") :: BasePart?
	if not (character and head) then
		return
	end
	local old = character:FindFirstChild("ChampionCrown")
	if old then
		old:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = "ChampionCrown"
	local gold = Color3.fromRGB(230, 185, 60)
	local band = Kit.part({ Name = "Band", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 1.6, 1.6), CFrame = head.CFrame * CFrame.new(0, head.Size.Y / 2 + 0.3, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = gold, Material = Enum.Material.Metal, Anchored = false, CanCollide = false, Massless = true, Parent = model })
	for i = 0, 4 do
		local a = i / 5 * math.pi * 2
		local spike = Kit.part({ Name = "Spike", Size = Vector3.new(0.3, 0.6, 0.3), CFrame = head.CFrame * CFrame.new(math.cos(a) * 0.7, head.Size.Y / 2 + 0.85, math.sin(a) * 0.7), Color = gold, Material = Enum.Material.Neon, Anchored = false, CanCollide = false, Massless = true, Parent = model })
		Kit.weld(band, spike)
	end
	Kit.weld(head, band)
	model.Parent = character
end

---------------------------------------------------------------------------
-- Task selection
---------------------------------------------------------------------------

local function chooseTasks(settings: { [string]: any }?): { any }
	local count = (settings and settings.taskCount) or Config.TasksPerEpisode
	if settings and settings.tasks then
		local list = {}
		for _, id in settings.tasks do
			local def = TaskList.byId[id]
			if def then
				table.insert(list, def)
			end
		end
		if #list > 0 then
			return list
		end
	end
	local pool = {}
	for _, def in TaskList.all do
		local allowed = true
		if settings and settings.kinds then
			allowed = table.find(settings.kinds, def.kind) ~= nil
		end
		if allowed and not table.find(recent, def.id) then
			table.insert(pool, def)
		end
	end
	if #pool < count then
		pool = table.clone(TaskList.all)
		table.clear(recent)
	end
	-- Shuffle, then take a varied set: one task per mechanic, at most two judged.
	for i = #pool, 2, -1 do
		local j = math.random(1, i)
		pool[i], pool[j] = pool[j], pool[i]
	end
	local chosen, kinds, judged = {}, {}, 0
	for _, def in pool do
		if #chosen >= count then
			break
		end
		local isJudged = TaskRunner.isJudged(def)
		if not kinds[def.kind] and (not isJudged or judged < 2) then
			table.insert(chosen, def)
			kinds[def.kind] = true
			if isJudged then
				judged += 1
			end
		end
	end
	for _, def in pool do
		if #chosen >= count then
			break
		end
		if not table.find(chosen, def) then
			table.insert(chosen, def)
		end
	end
	for _, def in chosen do
		table.insert(recent, def.id)
		if #recent > 60 then
			table.remove(recent, 1)
		end
	end
	return chosen
end

---------------------------------------------------------------------------
-- Ranking and judging
---------------------------------------------------------------------------

local function pointsForPlace(place: number): number
	return Config.Points[place] or Config.Points[#Config.Points]
end

-- values: player -> number (nil = did not finish). Returns rows with place and points.
local function rank(players: { Player }, values: { [Player]: number }, higherIsBetter: boolean)
	local rows = {}
	for _, p in players do
		if p.Parent then
			table.insert(rows, { player = p, value = values[p] })
		end
	end
	table.sort(rows, function(a, b)
		if a.value == nil then
			return false
		end
		if b.value == nil then
			return true
		end
		if a.value == b.value then
			return a.player.UserId < b.player.UserId
		end
		if higherIsBetter then
			return a.value > b.value
		end
		return a.value < b.value
	end)
	local lastValue, lastPlace = nil, 0
	for i, row in rows do
		if row.value == nil then
			row.place = nil
			row.points = 0
		else
			if row.value ~= lastValue then
				lastPlace = i
				lastValue = row.value
			end
			row.place = lastPlace
			row.points = pointsForPlace(lastPlace)
		end
	end
	return rows
end

local function verdictLine(rows): string
	local finished = {}
	for _, r in rows do
		if r.points > 0 then
			table.insert(finished, r)
		end
	end
	if #finished == 0 then
		return Quips.pick(Quips.NobodyLines)
	end
	if #rows == 1 then
		return Quips.format(Quips.SoloLines, Kit.nameOf(rows[1].player))
	end
	local line = Quips.format(Quips.WinnerLines, Kit.nameOf(finished[1].player))
	local last = rows[#rows]
	if last.player ~= finished[1].player and last.points < finished[1].points then
		line ..= " " .. Quips.format(Quips.LoserLines, Kit.nameOf(last.player))
	end
	return line
end

-- Ask the human Taskman to confirm/override points. Returns userId -> points, verdict text.
local function humanJudging(taskman: Player, payload: { [string]: any }): ({ [number]: number }?, string?)
	judging = { taskman = taskman, submitted = nil, verdict = nil }
	Net.GameEvent:FireClient(taskman, "JudgePanel", payload)
	status("The Taskman is deliberating...", Config.HostJudgingSeconds)
	local deadline = os.clock() + Config.HostJudgingSeconds
	while os.clock() < deadline and judging.submitted == nil and taskman.Parent do
		task.wait(0.25)
	end
	local result, verdict = judging.submitted, judging.verdict
	judging = nil
	Net.GameEvent:FireClient(taskman, "JudgePanel", { close = true })
	return result, verdict
end

---------------------------------------------------------------------------
-- One task
---------------------------------------------------------------------------

local function runTask(def, index: number, total: number)
	assert(cast)
	local contestants = {}
	for _, p in cast.contestants do
		if p.Parent then
			table.insert(contestants, p)
		end
	end
	if #contestants == 0 then
		return
	end
	local observers = {}
	for _, p in { cast.taskman, cast.pip } do
		if p and p.Parent then
			table.insert(observers, p)
		end
	end

	local ok, ctx, inst = pcall(TaskRunner.prepare, def, contestants, observers)
	if not ok then
		warn("[Taskgames] Task failed to set up:", def.id, ctx)
		local f = workspace:FindFirstChild("ActiveTask")
		if f then
			f:Destroy()
		end
		return
	end
	ctx.duration = def.duration
	current = { def = def, ctx = ctx, inst = inst, phase = "briefing" }
	table.clear(pipFlags)

	-- Wipe the screen, then move everyone while it's covered.
	broadcast("Transition", { kind = "task", index = index, total = total, title = def.title, mechanic = def.kind, seconds = 2.2 })
	task.wait(0.6)

	-- Positions: contestants at their marks (frozen while reading), Taskman and Pip nearby.
	for _, p in contestants do
		Kit.teleport(p, ctx.spawns[p])
		Kit.setFrozen(p, true)
	end
	local watch = Kit.ring(ctx.cardCFrame.Position, 16, math.max(#observers, 1), 3)
	for i, p in observers do
		Kit.teleport(p, watch[i])
	end
	broadcast("Episode", castInfo() or {})
	for _, p in Players:GetPlayers() do
		TaskRunner.sendCard(ctx, p, true)
	end
	status(string.format("Task %d of %d: %s", index, total, def.title), Config.CardReadSeconds)
	task.wait(Config.CardReadSeconds)

	for n = Config.CountdownSeconds, 1, -1 do
		broadcast("Countdown", { n = n })
		task.wait(1)
	end
	broadcast("Countdown", { n = 0 })
	for _, p in contestants do
		Kit.setFrozen(p, false)
	end
	ctx.active = true
	ctx.startedAt = os.clock()
	current.phase = "running"
	local startOk, startErr = pcall(inst.Start, inst)
	if not startOk then
		warn("[Taskgames] Task Start failed:", def.id, startErr)
	end
	status(def.title, def.duration, def.kind == "Timing")

	local deadline = os.clock() + def.duration
	while os.clock() < deadline do
		task.wait(0.25)
		if #ctx.livePlayers() == 0 then
			break
		end
		if inst.IsComplete then
			local okDone, done = pcall(inst.IsComplete, inst)
			if okDone and done then
				task.wait(1.5)
				break
			end
		end
	end

	ctx.endedAt = os.clock()
	current.phase = "results"
	pcall(inst.Stop, inst)
	ctx.active = false
	broadcast("TimeUp", {})
	for _, p in contestants do
		if p.Parent then
			Net.GameEvent:FireClient(p, "TaskInput", { mode = "close" })
		end
	end
	status("Time's up! Pip is measuring...")
	task.wait(2.5) -- let last-second answers arrive

	local judged = TaskRunner.isJudged(def)
	local higher = TaskRunner.higherIsBetter(def)
	local scores, entries = nil, nil
	local rawScores: { [Player]: number } = {}
	if judged then
		local okE, e = pcall(inst.GetEntries, inst)
		entries = okE and e or {}
	else
		local okS, s = pcall(inst.GetScores, inst)
		scores = okS and s or {}
		rawScores = table.clone(scores)
		TaskRunner.applyClueEffects(ctx, scores, higher)
	end
	local notes = {}
	for _, p in contestants do
		if inst.GetNote then
			local okN, note = pcall(inst.GetNote, inst, p)
			if okN and note then
				notes[p] = note
			end
		end
	end
	local found = table.clone(ctx.found)
	local clueEffect = ctx.clueEffect
	TaskRunner.cleanup(ctx)
	current = nil

	-- Studio
	broadcast("Transition", { kind = "studio", title = "BACK TO THE STUDIO", subtitle = def.title, seconds = 1.8 })
	task.wait(0.7)
	toStudio()
	refreshSeats()
	Studio.setScreen(def.title, judged and "Let's see what you made." or "Let's see how you did.")
	task.wait(2)

	local rows
	local comments: { [Player]: string } = {}
	local verdict: string
	if judged then
		-- Show every entry on the big screen
		local order = table.clone(contestants)
		for i = #order, 2, -1 do
			local j = math.random(1, i)
			order[i], order[j] = order[j], order[i]
		end
		for _, p in order do
			if p.Parent then
				local entry = entries[p]
				Studio.setScreen(def.title, Kit.nameOf(p) .. "'s entry")
				broadcast("Present", { title = def.title, name = Kit.nameOf(p), entry = entry or { kind = "none" } })
				task.wait(entry and 5 or 2)
			end
		end
		broadcast("Present", { close = true })

		local verdicts = Judge.scoreAll(def.id, def.front, entries)
		local values = {}
		for p, v in verdicts do
			values[p] = v.score
			comments[p] = v.comment
		end
		rows = rank(contestants, values, true)
		verdict = Quips.pick(Quips.JudgedLines)
	else
		rows = rank(contestants, scores, higher)
		verdict = verdictLine(rows)
	end

	-- A human Taskman can confirm or override the points.
	if cast.taskman and cast.taskman.Parent then
		local panelRows = {}
		for _, r in rows do
			table.insert(panelRows, {
				userId = r.player.UserId,
				name = Kit.nameOf(r.player),
				valueText = judged and (comments[r.player] and ("AI suggests: " .. comments[r.player]) or "No entry") or (r.value ~= nil and TaskRunner.format(def, r.value) or "Did not finish"),
				entry = judged and entries[r.player] or nil,
				suggested = r.points,
				flags = pipFlags[r.player.UserId],
			})
		end
		local picked, line = humanJudging(cast.taskman, { title = def.title, judged = judged, rows = panelRows, seconds = Config.HostJudgingSeconds })
		if picked then
			for _, r in rows do
				local v = picked[r.player.UserId]
				if type(v) == "number" then
					r.points = math.clamp(math.floor(v), 0, 5)
					r.overridden = true
				end
			end
			comments = {}
		end
		if line and line ~= "" then
			verdict = line
		end
	end

	-- Task winners: the top points award (ties share it), before clue bonuses.
	local topPoints = 0
	for _, r in rows do
		topPoints = math.max(topPoints, r.points)
	end
	local counts = #rows >= Config.StatsMinContestants

	-- Clue bonus points
	if clueEffect and clueEffect.type == "bonus" then
		for _, r in rows do
			if found[r.player] then
				r.points += clueEffect.amount
				r.bonus = clueEffect.amount
			end
		end
	end

	local out = {}
	local recordLines = {}
	for _, r in rows do
		if r.points > 0 then
			PlayerData.addPoints(r.player, r.points)
		end
		-- Lifetime stats
		local wonTask = topPoints > 0 and r.points - (r.bonus or 0) == topPoints
		if counts then
			PlayerData.bump(r.player, "tasksPlayed", 1)
			PlayerData.bump(r.player, "points", r.points)
			if wonTask then
				PlayerData.bump(r.player, "taskWins", 1)
			end
			if found[r.player] then
				PlayerData.bump(r.player, "clues", 1)
			end
		end
		if wonTask then
			Cosmetics.celebrate(r.player)
		end
		local rewards = Config.EnvelopeRewards
		local earned = r.points * rewards.perPoint + ((wonTask and counts) and rewards.taskWin or 0) + (found[r.player] and rewards.clueFound or 0)
		if earned > 0 then
			PlayerData.addEnvelopes(r.player, earned)
			Net.GameEvent:FireClient(r.player, "Toast", { text = string.format("+%d Envelopes", earned) })
		end
		-- Records and personal bests (measured tasks only, raw value before clue effects)
		local tag = nil
		local raw = rawScores[r.player]
		if not judged and raw ~= nil then
			local res = Leaderboards.submit(def, r.player, raw, #rows)
			if res.record then
				tag = "NEW HOUSE RECORD!"
				table.insert(recordLines, string.format("%s set a new house record: %s!", Kit.nameOf(r.player), TaskRunner.format(def, raw)))
			elseif res.pb then
				tag = "Personal best!"
			end
		end
		local valueText
		if judged then
			valueText = comments[r.player] or (entries[r.player] and "Judged by the Taskman" or "No entry")
		else
			valueText = r.value ~= nil and TaskRunner.format(def, r.value) or "Did not finish"
		end
		if notes[r.player] then
			valueText ..= "  (" .. notes[r.player] .. ")"
		end
		if r.bonus then
			valueText ..= "  +" .. r.bonus .. " clue bonus"
		end
		if tag then
			valueText = tag .. "  " .. valueText
		end
		table.insert(out, {
			name = Kit.nameOf(r.player),
			userId = r.player.UserId,
			place = r.place,
			valueText = valueText,
			points = r.points,
			total = PlayerData.getPoints(r.player),
			foundClue = found[r.player] == true,
			record = tag == "NEW HOUSE RECORD!",
			pb = tag == "Personal best!",
		})
	end
	table.sort(out, function(a, b)
		return a.points > b.points
	end)

	refreshSeats()
	Studio.setScreen(def.title, verdict)
	hostSays(verdict, cast.taskman and Kit.nameOf(cast.taskman) .. " (Taskman)" or nil)
	broadcast("Results", { title = def.title, verdict = verdict, rows = out, seconds = Config.ResultsSeconds, hidden = def.hidden and def.hidden.text or nil, back = def.back })
	for _, line in recordLines do
		broadcast("Record", { text = line })
	end
	status("Results: " .. def.title, Config.ResultsSeconds)
	task.wait(Config.ResultsSeconds)
end

---------------------------------------------------------------------------
-- Episode
---------------------------------------------------------------------------

local function eligiblePlayers(override): { Player }
	local list = {}
	for _, p in Players:GetPlayers() do
		local ok = true
		if override and override.members then
			ok = table.find(override.members, p) ~= nil
		elseif override and override.memberIds and #override.memberIds > 0 then
			ok = table.find(override.memberIds, p.UserId) ~= nil
		end
		if ok then
			table.insert(list, p)
		end
	end
	return list
end

local function castEpisode(override): Cast
	local pool = eligiblePlayers(override)
	local forced = nil
	if override and override.custom and override.settings then
		forced = {}
		if override.settings.taskman ~= nil then
			forced.Taskman = override.settings.taskman
		end
		if override.settings.pip ~= nil then
			forced.Pip = override.settings.pip
		end
	end
	local roles = Roles.pick(pool, forced)
	local contestants, audience = {}, {}
	for _, p in pool do
		if p ~= roles.Taskman and p ~= roles.Pip then
			table.insert(contestants, p)
		end
	end
	if #contestants == 0 then
		-- Not enough people for a human host: everyone competes, the AI hosts.
		roles = {}
		contestants = table.clone(pool)
	end
	-- Too many contestants: whoever sat out most recently gets priority.
	table.sort(contestants, function(a, b)
		local va, vb = Roles.has(a, "VIP"), Roles.has(b, "VIP")
		if va ~= vb then
			return va
		end
		return (satOut[a.UserId] or 0) > (satOut[b.UserId] or 0)
	end)
	while #contestants > Config.MaxContestants do
		local p = table.remove(contestants)
		table.insert(audience, p)
	end
	for _, p in contestants do
		satOut[p.UserId] = 0
	end
	for _, p in audience do
		satOut[p.UserId] = (satOut[p.UserId] or 0) + 1
	end
	for _, p in Players:GetPlayers() do
		if not table.find(pool, p) then
			table.insert(audience, p)
		end
	end
	-- Studio seats: VIPs get the seat they chose (if nobody beat them to it), everyone else fills in.
	local seats, taken = {}, {}
	for _, p in contestants do
		local want = Cosmetics.seatPreference(p)
		if want and not taken[want] then
			seats[p] = want
			taken[want] = true
		end
	end
	for _, p in contestants do
		if not seats[p] then
			for i = 1, 6 do
				if not taken[i] then
					seats[p] = i
					taken[i] = true
					break
				end
			end
		end
	end
	return { contestants = contestants, taskman = roles.Taskman, pip = roles.Pip, audience = audience, seats = seats }
end

local function waitForPlayers()
	local override = Party.isPrivateServer() and Party.private or nil
	local waited = 0
	while true do
		local count = #Players:GetPlayers()
		if count < Config.MinContestants then
			status(string.format("Waiting for contestants (%d/%d)", count, Config.MinContestants))
			task.wait(1)
		elseif override and #override.memberIds > count and waited < 30 then
			status("Waiting for the rest of your party...")
			task.wait(1)
			waited += 1
		else
			status("Next episode starts in", Config.IntermissionSeconds)
			local deadline = os.clock() + Config.IntermissionSeconds
			local enough = true
			while os.clock() < deadline do
				task.wait(0.5)
				if #Players:GetPlayers() < Config.MinContestants then
					enough = false
					break
				end
			end
			if enough then
				return
			end
		end
	end
end

local function runEpisode()
	local override = Party.episodeOverride()
	cast = castEpisode(override)
	assert(cast)
	for _, p in Players:GetPlayers() do
		PlayerData.resetPoints(p)
	end
	-- Deal each contestant a random character for this episode
	local dealt = Characters.deal(cast.contestants)
	local castList = {}
	for _, p in cast.contestants do
		Cosmetics.apply(p)
		local c = dealt[p]
		table.insert(castList, { userId = p.UserId, player = p.DisplayName, name = c.name, blurb = c.blurb, ownOutfit = p:GetAttribute("KeepOutfit") == true })
	end
	broadcast("Transition", {
		kind = "episode",
		title = "TASKGAMES",
		subtitle = cast.taskman and ("Tonight's Taskman: " .. Kit.nameOf(cast.taskman)) or "Tonight's Taskman: THE TASKMAN",
		seconds = 3.2,
	})
	task.wait(0.8)
	broadcast("Cast", { cast = castList })
	refreshSeats()
	broadcast("Episode", castInfo() or {})

	toStudio()
	Studio.setScreen("TASKGAMES", "Tonight's contestants: " .. table.concat((function()
		local names = {}
		for _, p in cast.contestants do
			table.insert(names, Kit.nameOf(p))
		end
		return names
	end)(), ", "))
	if cast.taskman then
		hostSays(Kit.nameOf(cast.taskman) .. " is tonight's Taskman. May the odds be ever in their favour.", "Pip")
	else
		hostSays(Quips.pick(Quips.Greetings))
	end
	status("The Taskman welcomes the contestants", 7)
	task.wait(7)

	local tasks = chooseTasks(override and override.settings)
	for i, def in tasks do
		local alive = false
		for _, p in cast.contestants do
			if p.Parent then
				alive = true
			end
		end
		if not alive then
			break
		end
		runTask(def, i, #tasks)
	end

	-- Champion(s)
	local standings = {}
	for _, p in cast.contestants do
		if p.Parent then
			table.insert(standings, { player = p, points = PlayerData.getPoints(p) })
		end
	end
	table.sort(standings, function(a, b)
		return a.points > b.points
	end)
	if #standings == 0 then
		cast = nil
		return
	end
	local best = standings[1].points
	local names = {}
	for _, p in Players:GetPlayers() do
		local c = p.Character and p.Character:FindFirstChild("ChampionCrown")
		if c then
			c:Destroy()
		end
	end
	table.clear(championIds)
	local counts = #standings >= Config.StatsMinContestants
	if counts then
		for _, row in standings do
			PlayerData.bump(row.player, "episodes", 1)
			PlayerData.addEnvelopes(row.player, Config.EnvelopeRewards.episodePlayed + (row.points == best and best > 0 and Config.EnvelopeRewards.episodeWin or 0))
		end
		if cast.taskman and cast.taskman.Parent then
			PlayerData.bump(cast.taskman, "hosted", 1)
		end
	end
	for _, row in standings do
		if row.points == best and best > 0 then
			championIds[row.player.UserId] = true
			if counts then
				PlayerData.addWin(row.player)
			end
			crown(row.player)
			table.insert(names, Kit.nameOf(row.player))
		end
	end
	local line = #names > 0 and Quips.format(Quips.ChampionLines, table.concat(names, " & ")) or Quips.pick(Quips.NobodyLines)
	if #names > 0 then
		broadcast("Transition", { kind = "champion", title = table.concat(names, " & "), seconds = 4 })
	end
	hostSays(line, cast.taskman and Kit.nameOf(cast.taskman) .. " (Taskman)" or nil)
	Studio.setScreen("CHAMPION", #names > 0 and table.concat(names, " & ") or "Nobody")
	local rows = {}
	for i, row in standings do
		table.insert(rows, { name = Kit.nameOf(row.player), points = row.points, place = i })
	end
	broadcast("EpisodeEnd", { line = line, champions = names, rows = rows, seconds = Config.EpisodeEndSeconds })
	status("Episode over!", Config.EpisodeEndSeconds)
	task.wait(Config.EpisodeEndSeconds)
	for _, p in cast.contestants do
		if p.Parent then
			Characters.release(p)
		end
	end
	cast = nil
	broadcast("Episode", {})
	refreshSeats()
	Studio.showNPC("Taskman", true)
	Studio.showNPC("Pip", true)
	toLobby(Players:GetPlayers())
end

---------------------------------------------------------------------------
-- Requests from clients
---------------------------------------------------------------------------

local function onRequest(player: Player, kind: any, payload: any)
	if type(kind) ~= "string" then
		return
	end
	if Roles.handle(player, kind, payload) or Party.handle(player, kind, payload) or Leaderboards.handle(player, kind, payload) or Cosmetics.handle(player, kind, payload) then
		return
	end
	if kind == "JudgeSubmit" then
		if judging and judging.taskman == player and type(payload) == "table" and type(payload.points) == "table" then
			local picked = {}
			for k, v in payload.points do
				local id = tonumber(k)
				if id and type(v) == "number" then
					picked[id] = v
				end
			end
			judging.submitted = picked
			if type(payload.verdict) == "string" and payload.verdict ~= "" then
				judging.verdict = Filter.broadcast(player, payload.verdict)
			end
		end
	elseif kind == "PipFlag" then
		if cast and cast.pip == player and type(payload) == "table" and type(payload.userId) == "number" and type(payload.note) == "string" then
			local note = Filter.broadcast(player, string.sub(payload.note, 1, 80))
			pipFlags[payload.userId] = pipFlags[payload.userId] or {}
			table.insert(pipFlags[payload.userId], note)
			Net.GameEvent:FireClient(player, "Toast", { text = "Noted. The Taskman will see that." })
			if cast.taskman and cast.taskman.Parent then
				local target = Players:GetPlayerByUserId(payload.userId)
				Net.GameEvent:FireClient(cast.taskman, "Toast", { text = string.format("Pip flagged %s: %s", target and Kit.nameOf(target) or "someone", note) })
			end
		end
	elseif kind == "TaskmanShout" then
		if cast and cast.taskman == player and type(payload) == "string" then
			local text = Filter.broadcast(player, string.sub(payload, 1, 120))
			if text ~= "" then
				hostSays(text, Kit.nameOf(player) .. " (Taskman)")
			end
		end
	elseif kind == "Catalog" then
		local list = {}
		for _, def in TaskList.all do
			table.insert(list, { id = def.id, title = def.title, kind = def.kind, judged = TaskRunner.isJudged(def) })
		end
		Net.GameEvent:FireClient(player, "Catalog", { tasks = list })
	elseif kind == "Hello" then
		Roles.sendState(player)
		Net.GameEvent:FireClient(player, "Episode", castInfo() or {})
	end
end

-- Exposed for the offline test harness (tools/server_test.luau).
RoundManager._test = {
	refreshSeats = function()
		return refreshSeats()
	end,
	runEpisode = function()
		return runEpisode()
	end,
	chooseTasks = chooseTasks,
	rank = rank,
	verdictLine = verdictLine,
}

function RoundManager.start()
	Cosmetics.onSeatsChanged = refreshSeats
	Party.setCatalog((function()
		local ids = {}
		for _, def in TaskList.all do
			table.insert(ids, def.id)
		end
		return ids
	end)())

	Net.Request.OnServerEvent:Connect(onRequest)
	Net.TaskAction.OnServerEvent:Connect(function(player, action, payload)
		if type(action) ~= "string" then
			return
		end
		local c = current
		if c and c.phase == "running" and c.ctx.isParticipant(player) then
			TaskRunner.action(c.ctx, c.inst, player, action, payload)
		end
	end)

	local function hook(player: Player)
		player.CharacterAdded:Connect(function(character)
			character:WaitForChild("HumanoidRootPart", 5)
			task.wait(0.1)
			if championIds[player.UserId] then
				crown(player)
			end
			local c = current
			if c and c.ctx.isParticipant(player) then
				local spawn = c.ctx.spawns[player]
				if spawn then
					Kit.teleport(player, spawn)
				end
				if c.phase == "briefing" then
					Kit.setFrozen(player, true)
				elseif c.phase == "running" then
					TaskRunner.respawned(c.ctx, c.inst, player)
				end
			elseif cast and not c then
				Kit.teleport(player, studioSpot(player))
			end
		end)
	end
	Players.PlayerAdded:Connect(hook)
	for _, p in Players:GetPlayers() do
		hook(p)
	end

	task.spawn(function()
		while true do
			waitForPlayers()
			local ok, err = pcall(runEpisode)
			if not ok then
				warn("[Taskgames] Episode crashed:", err)
				if current then
					pcall(TaskRunner.cleanup, current.ctx)
					current = nil
				end
				cast = nil
				judging = nil
				for _, p in Players:GetPlayers() do
					Characters.release(p)
				end
				toLobby(Players:GetPlayers())
				task.wait(3)
			end
		end
	end)
end

return RoundManager
