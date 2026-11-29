-- Episode flow:
--   lobby in the studio barn (intermission)
--   -> pick the Taskman / Pip (gamepass volunteers, a Custom Game party's
--      choice, or the AI) and up to five contestants; wardrobe hands out outfits
--   -> four field tasks, each played solo at the house or off site and filmed
--   -> back in the studio, live: the prize task ("bring in the best...")
--   -> the tapes: each field task replayed person by person, then rated
--   -> the live final task on the studio stage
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
local Wardrobe = require(script.Parent.Systems.Wardrobe)
local Replay = require(script.Parent.Systems.Replay)
local PrizeTask = require(script.Parent.PrizeTask)
local LiveTasks = require(script.Parent.LiveTasks)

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
			local look = Cosmetics.seatLook(p)
			-- No.1 on the MOST GAME WINS board sits in a replica of the Taskman's throne
			look.champion = Leaderboards.leader("GameWins") == p.UserId
			Studio.setSeat(i, Kit.nameOf(p), PlayerData.getPoints(p), look)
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
-- Points, stats and the results board (shared by every kind of task)
---------------------------------------------------------------------------

local function liveContestants(): { Player }
	local list = {}
	if cast then
		for _, p in cast.contestants do
			if p.Parent then
				table.insert(list, p)
			end
		end
	end
	return list
end

-- The human Taskman (if there is one) confirms or overrides the points.
-- describe(row) -> text shown next to each name. Returns the Taskman's own verdict line, if any.
local function hostReview(title: string, judged: boolean, rows, describe, entryOf, flags): (string?, boolean)
	if not (cast and cast.taskman and cast.taskman.Parent) then
		return nil, false
	end
	local panelRows = {}
	for _, r in rows do
		table.insert(panelRows, {
			userId = r.player.UserId,
			name = Kit.nameOf(r.player),
			valueText = describe(r),
			entry = entryOf and entryOf(r) or nil,
			suggested = r.points,
			flags = flags and flags[r.player.UserId] or nil,
		})
	end
	local picked, line = humanJudging(cast.taskman, { title = title, judged = judged, rows = panelRows, seconds = Config.HostJudgingSeconds })
	if picked then
		for _, r in rows do
			local v = picked[r.player.UserId]
			if type(v) == "number" then
				r.points = math.clamp(math.floor(v), 0, 5)
				r.overridden = true
			end
		end
	end
	return (line and line ~= "") and line or nil, picked ~= nil
end

-- Hand out points, Envelopes and lifetime stats, then show the results board.
-- info = { title, rows, verdict, valueText = (row) -> string, found?, clueEffect?,
--          recordDef? (measured field tasks: personal bests / house records), rawScores?, hidden?, back? }
local function award(info)
	local rows = info.rows
	local found = info.found or {}
	local rawScores = info.rawScores or {}
	-- Task winners: the top points award (ties share it), before clue bonuses.
	local topPoints = 0
	for _, r in rows do
		topPoints = math.max(topPoints, r.points)
	end
	local counts = #rows >= Config.StatsMinContestants
	if info.clueEffect and info.clueEffect.type == "bonus" then
		for _, r in rows do
			if found[r.player] then
				r.points += info.clueEffect.amount
				r.bonus = info.clueEffect.amount
			end
		end
	end

	local out = {}
	local recordLines = {}
	for _, r in rows do
		if r.points > 0 then
			PlayerData.addPoints(r.player, r.points)
		end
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
		if info.recordDef and raw ~= nil then
			local res = Leaderboards.submit(info.recordDef, r.player, raw, #rows)
			if res.record then
				tag = "NEW HOUSE RECORD!"
				table.insert(recordLines, string.format("%s set a new house record: %s!", Kit.nameOf(r.player), TaskRunner.format(info.recordDef, raw)))
			elseif res.pb then
				tag = "Personal best!"
			end
		end
		local valueText = info.valueText(r)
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
	Studio.setScreen(info.title, info.verdict)
	hostSays(info.verdict, cast and cast.taskman and Kit.nameOf(cast.taskman) .. " (Taskman)" or nil)
	broadcast("Results", { title = info.title, verdict = info.verdict, rows = out, seconds = Config.ResultsSeconds, hidden = info.hidden, back = info.back })
	for _, line in recordLines do
		broadcast("Record", { text = line })
	end
	status("Results: " .. info.title, Config.ResultsSeconds)
	task.wait(Config.ResultsSeconds)
end

---------------------------------------------------------------------------
-- One task, part 1: play it (solo, filmed) out at the house or off site.
-- Returns a record that judgeTask() scores later in the studio.
---------------------------------------------------------------------------

local function playTask(def, label: string, opts: { live: boolean? }?)
	assert(cast)
	local live = opts and opts.live == true
	local contestants = liveContestants()
	if #contestants == 0 then
		return nil
	end
	local observers = {}
	if not live then
		for _, p in { cast.taskman, cast.pip } do
			if p and p.Parent then
				table.insert(observers, p)
			end
		end
	end

	local ok, ctx, inst = pcall(TaskRunner.prepare, def, contestants, observers)
	if not ok then
		warn("[Taskgames] Task failed to set up:", def.id, ctx)
		local f = workspace:FindFirstChild("ActiveTask")
		if f then
			f:Destroy()
		end
		return nil
	end
	ctx.duration = def.duration
	current = { def = def, ctx = ctx, inst = inst, phase = "briefing" }
	pipFlags = {}

	-- Wipe the screen, then move everyone while it's covered.
	broadcast("Transition", { kind = "task", label = label, title = def.title, mechanic = def.kind, seconds = 2.2 })
	task.wait(0.6)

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
	status(label .. ": " .. def.title, Config.CardReadSeconds)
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
	-- Field tasks are done alone: nobody can bump into (or copy) anyone else, and it's all filmed.
	local stopFilming = nil
	local stage = nil
	if not live then
		local ids = {}
		for _, p in contestants do
			table.insert(ids, p.UserId)
		end
		Replay.solo(contestants, true)
		broadcast("Solo", { on = true, ids = ids })
		stage = Replay.snapshot(ctx.folder)
		stopFilming = Replay.record(contestants)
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
	local tracks = stopFilming and stopFilming() or nil
	if not live then
		Replay.solo(contestants, false)
		broadcast("Solo", { on = false })
	end
	broadcast("TimeUp", {})
	for _, p in contestants do
		if p.Parent then
			Net.GameEvent:FireClient(p, "TaskInput", { mode = "close" })
		end
	end
	status(live and "Time's up!" or "Time's up! The footage goes to the Taskman.")
	task.wait(2.5) -- let last-second answers arrive

	local judged = TaskRunner.isJudged(def)
	local higher = TaskRunner.higherIsBetter(def)
	local scores, entries = {}, {}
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
	local record = {
		def = def,
		label = label,
		title = def.title,
		judged = judged,
		higher = higher,
		scores = scores,
		entries = entries,
		rawScores = rawScores,
		notes = notes,
		found = table.clone(ctx.found),
		clueEffect = ctx.clueEffect,
		contestants = contestants,
		flags = pipFlags,
		replay = tracks and { tracks = tracks, stage = stage } or nil,
		live = live,
	}
	TaskRunner.cleanup(ctx)
	current = nil
	if not tracks and stage then
		stage:Destroy()
	end
	return record
end

---------------------------------------------------------------------------
-- One task, part 2: in the studio, watch each contestant's tape, then the
-- Taskman rates everyone.
---------------------------------------------------------------------------

local function describeResult(rec, p: Player): string
	if rec.judged then
		return rec.entries[p] and "Entry submitted" or "No entry"
	end
	local v = rec.scores[p]
	local text = v ~= nil and TaskRunner.format(rec.def, v) or "Did not finish"
	if rec.notes[p] then
		text ..= "  (" .. rec.notes[p] .. ")"
	end
	return text
end

local function showReplay(rec, p: Player)
	local track = rec.replay and rec.replay.tracks[p]
	if not track or #track.frames < 10 or track.length < 1 then
		return
	end
	local seconds = math.min(Config.ReplaySeconds, math.max(3, track.length))
	local ghost = Replay.ghost(track, Kit.nameOf(p))
	Studio.setScreen(rec.title, "REPLAY: " .. Kit.nameOf(p))
	broadcast("Replay", {
		ghost = ghost,
		frames = track.frames,
		speed = track.length / seconds,
		seconds = seconds,
		name = Kit.nameOf(p),
		title = rec.title,
	})
	task.wait(seconds + 0.4)
	broadcast("Replay", { close = true })
	ghost:Destroy()
end

local function judgeTask(rec)
	assert(cast)
	local def = rec.def
	pipFlags = rec.flags
	local judged = rec.judged
	if not rec.live then
		broadcast("Transition", { kind = "studio", title = string.upper(rec.label), subtitle = def.title .. ": let's see the tapes", seconds = 1.8 })
		task.wait(0.7)
		toStudio()
	end
	refreshSeats()
	Studio.setScreen(def.title, judged and "Let's see what you made." or "Let's see how you did.")
	hostSays(Quips.format(Quips.TapeLines, def.title))
	-- Read the card again for the audience
	for _, p in Players:GetPlayers() do
		Net.GameEvent:FireClient(p, "TaskCard", { title = def.title, front = def.front, back = def.back or "", place = def.place, duration = 0, auto = true, recap = true })
	end
	task.wait(4)

	local stage = rec.replay and rec.replay.stage
	if stage then
		stage.Parent = workspace
	end
	-- Person by person: their tape, then what they ended up with
	local order = {}
	for _, p in rec.contestants do
		if p.Parent then
			table.insert(order, p)
		end
	end
	table.sort(order, function(a, b)
		return (cast.seats[a] or 9) < (cast.seats[b] or 9)
	end)
	for _, p in order do
		showReplay(rec, p)
		if not p.Parent then
			continue
		end
		local entry = judged and rec.entries[p] or nil
		if judged then
			Studio.setScreen(def.title, Kit.nameOf(p) .. "'s entry")
			broadcast("Present", { title = def.title, name = Kit.nameOf(p), entry = entry or { kind = "none" } })
			task.wait(entry and 5 or 2)
		else
			local text = describeResult(rec, p)
			Studio.setScreen(def.title, Kit.nameOf(p) .. ": " .. text)
			broadcast("Present", { title = def.title, name = Kit.nameOf(p), entry = { kind = "text", text = text } })
			task.wait(3)
		end
	end
	broadcast("Present", { close = true })
	if stage then
		stage:Destroy()
	end
	Replay.clear()

	-- The Taskman rates them all
	local rows
	local comments: { [Player]: string } = {}
	local verdict: string
	local contestants = liveContestants()
	if judged then
		local verdicts = Judge.scoreAll(def.id, def.front, rec.entries)
		local values = {}
		for p, v in verdicts do
			values[p] = v.score
			comments[p] = v.comment
		end
		rows = rank(contestants, values, true)
		verdict = Quips.pick(Quips.JudgedLines)
	else
		rows = rank(contestants, rec.scores, rec.higher)
		verdict = verdictLine(rows)
	end
	local line, overridden = hostReview(def.title, judged, rows, function(r)
		if judged then
			return comments[r.player] and ("AI suggests: " .. comments[r.player]) or "No entry"
		end
		return r.value ~= nil and TaskRunner.format(def, r.value) or "Did not finish"
	end, function(r)
		return judged and rec.entries[r.player] or nil
	end, rec.flags)
	if overridden then
		comments = {}
	end
	verdict = line or verdict

	award({
		title = def.title,
		rows = rows,
		verdict = verdict,
		found = rec.found,
		clueEffect = rec.clueEffect,
		recordDef = (not judged and not rec.live) and def or nil,
		rawScores = rec.rawScores,
		hidden = def.hidden and def.hidden.text or nil,
		back = def.back,
		valueText = function(r)
			local text
			if judged then
				text = comments[r.player] or (rec.entries[r.player] and "Judged by the Taskman" or "No entry")
			else
				text = r.value ~= nil and TaskRunner.format(def, r.value) or "Did not finish"
			end
			if rec.notes[r.player] then
				text ..= "  (" .. rec.notes[r.player] .. ")"
			end
			return text
		end,
	})
end

---------------------------------------------------------------------------
-- The prize task: everyone was told to "bring in" something. They type what
-- they brought; it's looked up on the Taskman's secret board (1-100).
---------------------------------------------------------------------------

local function runPrizeTask()
	assert(cast)
	local contestants = liveContestants()
	if #contestants == 0 then
		return
	end
	local question = PrizeTask.pick()
	local title = "The Prize Task"
	broadcast("Transition", { kind = "task", label = "PRIZE TASK", title = string.upper(title), mechanic = "Write", seconds = 2.2 })
	task.wait(0.6)
	toStudio()
	refreshSeats()
	local front = question.q .. "\n\nType what you brought in. Everything is worth something on the Taskman's secret board (1 to 100). Most valuable item wins. One answer each."
	for _, p in Players:GetPlayers() do
		Net.GameEvent:FireClient(p, "TaskCard", { title = title, front = front, back = "Not on the board? It's worth nothing. Choose wisely.", place = "studio", duration = Config.PrizeSeconds, auto = true })
	end
	Studio.setScreen("THE PRIZE TASK", question.q)
	hostSays(question.q)
	task.wait(Config.CardReadSeconds)

	local state = { answers = {} :: { [Player]: string }, contestants = contestants }
	current = { phase = "running", prize = state }
	for _, p in contestants do
		Net.GameEvent:FireClient(p, "TaskInput", { mode = "text", maxLength = 60, placeholder = "I brought in..." })
	end
	status("What did you bring in?", Config.PrizeSeconds)
	local deadline = os.clock() + Config.PrizeSeconds
	while os.clock() < deadline do
		task.wait(0.25)
		local waiting = false
		for _, p in contestants do
			if p.Parent and state.answers[p] == nil then
				waiting = true
			end
		end
		if not waiting then
			task.wait(1)
			break
		end
	end
	current = nil
	for _, p in contestants do
		if p.Parent then
			Net.GameEvent:FireClient(p, "TaskInput", { mode = "close" })
		end
	end
	broadcast("TimeUp", {})
	task.wait(1.5)

	-- Reveal, seat by seat
	local values: { [Player]: number } = {}
	local shown: { [Player]: string } = {}
	local matched: { [Player]: any } = {}
	local order = liveContestants()
	table.sort(order, function(a, b)
		return (cast.seats[a] or 9) < (cast.seats[b] or 9)
	end)
	for _, p in order do
		local raw = state.answers[p]
		local answer = raw and PrizeTask.match(question, raw) or nil
		local text = raw and Filter.broadcast(p, raw) or ""
		if answer and (text == "" or string.find(text, "#", 1, true)) then
			text = answer.name
		end
		shown[p] = text
		matched[p] = answer
		if answer then
			values[p] = answer.value
		end
		Studio.setScreen("THE PRIZE TASK", Kit.nameOf(p) .. " brought in...")
		broadcast("PrizeReveal", {
			name = Kit.nameOf(p),
			item = raw and text or "",
			value = answer and answer.value or 0,
			onBoard = answer ~= nil,
			question = question.q,
			seconds = Config.PrizeRevealSeconds,
		})
		task.wait(Config.PrizeRevealSeconds)
		if answer then
			Studio.setScreen("THE PRIZE TASK", string.format("%s: %s  (worth %d)", Kit.nameOf(p), text, answer.value))
		else
			Studio.setScreen("THE PRIZE TASK", Kit.nameOf(p) .. ": " .. (raw and (text .. " (not on the board)") or "nothing"))
		end
	end
	broadcast("PrizeReveal", { close = true })

	local rows = rank(liveContestants(), values, true)
	local function describe(r)
		local item = shown[r.player]
		if not state.answers[r.player] then
			return "Brought nothing"
		elseif matched[r.player] then
			return string.format("\"%s\" (worth %d)", item, matched[r.player].value)
		end
		return string.format("\"%s\" (not on the board)", item)
	end
	local verdict = verdictLine(rows)
	local line = hostReview(title, true, rows, describe, function(r)
		return state.answers[r.player] and { kind = "text", text = shown[r.player] } or nil
	end, nil)
	local top = {}
	for i = 1, math.min(5, #question.answers) do
		local a = question.answers[i]
		table.insert(top, string.format("%s (%d)", a.name, a.value))
	end
	award({
		title = title,
		rows = rows,
		verdict = line or verdict,
		valueText = describe,
		back = "Top of the board: " .. table.concat(top, ", "),
	})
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
	-- Wardrobe: each contestant is put in a game-designed outfit for the episode
	local dealt = Wardrobe.deal(cast.contestants)
	local castList = {}
	for _, p in cast.contestants do
		Cosmetics.apply(p)
		local c = dealt[p]
		table.insert(castList, { userId = p.UserId, player = p.DisplayName, outfit = c.name, ownOutfit = p:GetAttribute("KeepOutfit") == true })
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

	-- 1. Field tasks: each contestant plays them alone at the house or off site, on camera.
	local tasks = chooseTasks(override and override.settings)
	local records = {}
	for i, def in tasks do
		if #liveContestants() == 0 then
			break
		end
		local rec = playTask(def, string.format("TASK %d OF %d", i, #tasks))
		if rec then
			table.insert(records, rec)
		end
	end

	-- 2. Back to the studio, live: the prize task.
	if #liveContestants() > 0 then
		runPrizeTask()
	end

	-- 3. The tapes: each field task, person by person, then the Taskman rates it.
	for _, rec in records do
		if #liveContestants() == 0 then
			break
		end
		judgeTask(rec)
	end
	for _, rec in records do
		local stage = rec.replay and rec.replay.stage
		if stage and stage.Parent then
			stage:Destroy()
		end
	end

	-- 4. The live final task, on the studio stage.
	if #liveContestants() > 0 and #LiveTasks > 0 then
		local def = LiveTasks[math.random(1, #LiveTasks)]
		local rec = playTask(def, "LIVE FINAL TASK", { live = true })
		if rec then
			judgeTask(rec)
		end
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
			Wardrobe.release(p)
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
	runPrizeTask = function()
		return runPrizeTask()
	end,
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
		if c and c.prize then
			local st = c.prize
			if action == "Submit" and type(payload) == "table" and type(payload.text) == "string" and table.find(st.contestants, player) and st.answers[player] == nil then
				local text = string.sub(payload.text, 1, 60)
				if string.match(text, "%S") then
					st.answers[player] = text
					Net.GameEvent:FireClient(player, "TaskInput", { mode = "close" })
					Net.GameEvent:FireClient(player, "Toast", { text = "Locked in. Pip has put it on your chair." })
				end
			end
		elseif c and c.phase == "running" and c.ctx.isParticipant(player) then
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
			if c and c.ctx and c.ctx.isParticipant(player) then
				local spawn = c.ctx.spawns[player]
				if spawn then
					Kit.teleport(player, spawn)
				end
				if c.phase == "briefing" then
					Kit.setFrozen(player, true)
				elseif c.phase == "running" then
					TaskRunner.respawned(c.ctx, c.inst, player)
				end
			elseif cast and not (c and c.ctx) then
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
					Wardrobe.release(p)
				end
				toLobby(Players:GetPlayers())
				task.wait(3)
			end
		end
	end)
end

return RoundManager
