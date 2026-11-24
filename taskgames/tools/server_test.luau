-- Server smoke test (runs inside the mock). Builds the world, validates every
-- task definition and runs each task through setup -> simulated play ->
-- scoring -> cleanup, reporting any runtime errors.

MOCK.isServer = true
local players = { MOCK.makePlayer(101, "Alice"), MOCK.makePlayer(102, "Bob"), MOCK.makePlayer(103, "Cara") }
local Players = MOCK.services.Players
local RunService = MOCK.services.RunService

local server = MOCK.services.ServerScriptService.Server
local ok, err = pcall(rawget(server, "_fn"), server, MOCK.require)
assert(ok, "server init failed: " .. tostring(err))

local TaskRunner = MOCK.require(server.TaskRunner)
local TaskList = MOCK.require(server.TaskList)
local Places = MOCK.require(server.Places)
local Props = MOCK.require(server.Props)
local Judge = MOCK.require(server.Systems.Judge)

local failures = {}
local function fail(id, msg)
	table.insert(failures, id .. ": " .. msg)
end

-- World sanity
print(string.format("World: %d places, %d clue spots", #Places.placeNames(), #Places.spotNames()))
for _, f in { "pickets", "books", "boxwoods", "stairs", "dormers", "shutters", "orchard_trees", "paint_cans", "dining_chairs", "lamp_posts", "porch_columns", "porch_steps", "raised_beds" } do
	local v = Places.getFact(f)
	if not v or v <= 0 then
		fail("world", "missing fact " .. f)
	end
end
print(string.format("Facts: pickets=%s books=%s boxwoods=%s stairs=%s", tostring(Places.getFact("pickets")), tostring(Places.getFact("books")), tostring(Places.getFact("boxwoods")), tostring(Places.getFact("stairs"))))
local partCount = 0
for _, d in workspace:GetDescendants() do
	if d:IsA("BasePart") then
		partCount += 1
	end
end
print("World parts:", partCount)

-- Static validation of task definitions
local kinds, withBack, withHidden, plain = {}, 0, 0, 0
local function needPlace(id, name, what)
	if type(name) ~= "string" or not Places.has(name) then
		fail(id, what .. " place missing: " .. tostring(name))
	end
end
local function needProp(id, name)
	if type(name) ~= "string" or not Props.has(name) then
		fail(id, "unknown prop " .. tostring(name))
	end
end
for _, def in TaskList.all do
	local id = def.id
	kinds[def.kind] = (kinds[def.kind] or 0) + 1
	for _, field in { "id", "title", "kind", "place", "front" } do
		if type(def[field]) ~= "string" or def[field] == "" then
			fail(id, "missing " .. field)
		end
	end
	if type(def.duration) ~= "number" or def.duration < 20 then
		fail(id, "bad duration")
	end
	if not TaskRunner.mechanic(def.kind) then
		fail(id, "no mechanic " .. tostring(def.kind))
	end
	needPlace(id, def.place, "start")
	if def.back then
		withBack += 1
	end
	if def.hidden then
		withHidden += 1
		if not Places.hasSpot(def.hidden.spot) then
			fail(id, "hidden spot missing: " .. tostring(def.hidden.spot))
		end
		local e = def.hidden.effect
		if e and not ({ info = true, bonus = true, capacity = true, multiplier = true, time = true })[e.type] then
			fail(id, "bad clue effect " .. tostring(e.type))
		end
		if e and e.type == "capacity" and not (def.params and def.params.deliver or def.kind == "Stack") then
			fail(id, "capacity clue on a task with no carrying")
		end
		if e and e.type == "multiplier" and not TaskRunner.higherIsBetter(def) then
			fail(id, "multiplier clue on a lower-is-better task")
		end
		if e and e.type == "time" and TaskRunner.higherIsBetter(def) then
			fail(id, "time clue on a higher-is-better task")
		end
	end
	if not def.back and not def.hidden then
		plain += 1
	end
	if string.find(def.front, "{T}") and def.kind ~= "Timing" then
		fail(id, "{T} placeholder outside a Timing task")
	end
	local p = def.params or {}
	if def.kind == "Collect" then
		needProp(id, p.prop)
		for _, a in p.areas or {} do
			needPlace(id, a, "area")
		end
		if p.golden then
			needProp(id, p.golden.prop)
		end
		if p.decoy then
			needProp(id, p.decoy.prop)
		end
		if p.deliver then
			needPlace(id, p.deliver, "deliver")
		end
	elseif def.kind == "Deliver" then
		needProp(id, p.prop)
		needPlace(id, p.to, "to")
	elseif def.kind == "Throw" then
		needProp(id, p.target)
	elseif def.kind == "Stack" or def.kind == "Arrange" then
		needProp(id, p.prop)
	elseif def.kind == "Roll" then
		needProp(id, p.ball)
	elseif def.kind == "Fill" then
		needPlace(id, p.source, "source")
		needProp(id, p.container)
	elseif def.kind == "Find" then
		needProp(id, p.prop)
	elseif def.kind == "Race" then
		for _, cp in p.checkpoints or {} do
			if string.sub(cp, 1, 5) == "spot:" then
				if not Places.hasSpot(string.sub(cp, 6)) then
					fail(id, "checkpoint spot missing " .. cp)
				end
			else
				needPlace(id, cp, "checkpoint")
			end
		end
	elseif def.kind == "Guess" then
		if p.fact and not Places.getFact(p.fact) then
			fail(id, "fact missing " .. p.fact)
		end
		if p.spawn then
			needProp(id, p.spawn.prop)
		end
	elseif def.kind == "Quiz" then
		for i, q in p.questions or {} do
			if q.fact then
				if not Places.getFact(q.fact) then
					fail(id, "quiz fact missing " .. q.fact)
				end
			elseif not (q.options and q.answer and q.options[q.answer]) then
				fail(id, "quiz question " .. i .. " has no valid answer")
			end
		end
	end
end
print(string.format("Tasks: %d total (%d with a clue on the back, %d with a hidden note, %d with no clues)", #TaskList.all, withBack, withHidden, plain))
local kindNames = {}
for k, n in kinds do
	table.insert(kindNames, k .. "=" .. n)
end
table.sort(kindNames)
print("By mechanic: " .. table.concat(kindNames, ", "))
if #TaskList.all < 150 then
	fail("tasklist", "fewer than 150 tasks")
end

-- Run every task
local heartbeat = RunService.Heartbeat
local function fireAll(folder, root)
	for _, d in folder:GetDescendants() do
		if d:IsA("ProximityPrompt") then
			d.Triggered:Fire(players[1])
		end
	end
	for _, d in folder:GetDescendants() do
		if d:IsA("BasePart") then
			rawget(d, "_signals").Touched = rawget(d, "_signals").Touched
			local s = rawget(d, "_signals").Touched
			if s then
				s:Fire(root)
			end
		end
	end
end

local judgedEntries = 0
for _, def in TaskList.all do
	MOCK.errors = {}
	local okPrep, ctx, inst = pcall(TaskRunner.prepare, def, players, {})
	if not okPrep then
		fail(def.id, "prepare: " .. tostring(ctx))
		local f = workspace:FindFirstChild("ActiveTask")
		if f then
			f:Destroy()
		end
		continue
	end
	local step, stepErr = pcall(function()
		ctx.duration = def.duration
		TaskRunner.sendCard(ctx, players[1], true)
		ctx.active = true
		ctx.startedAt = os.clock() - 30
		inst:Start()
		-- move players around the task area so position-based logic runs
		for i, p in players do
			local root = p.Character.HumanoidRootPart
			root.CFrame = ctx.cardCFrame * CFrame.new(i * 2, 3, -4)
			root.AssemblyLinearVelocity = Vector3.new(0, i == 3 and -90 or 0, 0)
		end
		for _ = 1, 4 do
			heartbeat:Fire(0.3)
		end
		local p1 = players[1]
		local root = p1.Character.HumanoidRootPart
		fireAll(ctx.folder, root)
		-- carrying: pick up then drop
		if ctx.carrier then
			TaskRunner.action(ctx, inst, p1, "Drop", nil)
		end
		-- typical client actions for each mechanic
		TaskRunner.action(ctx, inst, p1, "Submit", { text = "A very charming house with a duck problem!", value = 42, pixels = string.rep("0123", 144), answers = { 1, 2, 3, 4, 1 } })
		TaskRunner.action(ctx, inst, players[2], "Submit", { text = "short", value = 7, pixels = string.rep("5", 576), answers = { 2, 2, 2, 2, 2 } })
		TaskRunner.action(ctx, inst, p1, "Aim", Vector3.new(0, 5, -60))
		TaskRunner.action(ctx, inst, p1, "Kick", { power = 0.7 })
		TaskRunner.action(ctx, inst, p1, "Button", nil)
		TaskRunner.action(ctx, inst, p1, "Place", { pos = ctx.cardCFrame.Position + Vector3.new(0, 0.5, -20), shape = 2, color = 3, size = 2, rot = 1 })
		TaskRunner.action(ctx, inst, p1, "Place", { pos = ctx.cardCFrame.Position + Vector3.new(1, 0.5, -20), shape = 4, color = 1, size = 1, rot = 0 })
		for _, d in ctx.folder:GetDescendants() do
			if d.Name == "Built" then
				TaskRunner.action(ctx, inst, p1, "Remove", { part = d })
				break
			end
		end
		TaskRunner.respawned(ctx, inst, players[3])
		for _ = 1, 3 do
			heartbeat:Fire(0.3)
		end
		MOCK.runDeferred(true)
		if inst.IsComplete then
			inst:IsComplete()
		end
		ctx.endedAt = os.clock()
		inst:Stop()
		ctx.active = false
		if TaskRunner.isJudged(def) then
			local entries = inst:GetEntries()
			local n = 0
			for _ in entries do
				n += 1
			end
			judgedEntries += n
			local verdicts = Judge.scoreAll(def.id, def.front, entries)
			for _, v in verdicts do
				assert(type(v.score) == "number" and v.score == v.score, "judge score NaN")
				assert(type(v.comment) == "string", "judge comment missing")
			end
		else
			local scores = inst:GetScores()
			TaskRunner.applyClueEffects(ctx, scores, TaskRunner.higherIsBetter(def))
			for p, v in scores do
				assert(type(v) == "number" and v == v, "score not a number for " .. tostring(p))
				TaskRunner.format(def, v)
			end
		end
		if inst.GetNote then
			for _, p in players do
				inst:GetNote(p)
			end
		end
		TaskRunner.cardText(ctx, def.front)
	end)
	TaskRunner.cleanup(ctx)
	if not step then
		fail(def.id, tostring(stepErr))
	end
	for _, e in MOCK.errors do
		fail(def.id, "async: " .. e)
	end
	if workspace:FindFirstChild("ActiveTask") then
		fail(def.id, "ActiveTask folder left behind")
	end
	-- reset per-player state
	for _, p in players do
		for _, c in p.Backpack:GetChildren() do
			c:Destroy()
		end
	end
end
print("Judged entries scored:", judgedEntries)

-- Systems
local Filter = MOCK.require(server.Systems.Filter)
assert(Filter.broadcast(players[1], "hello") == "hello")
local Roles = MOCK.require(server.Systems.Roles)
players[1]:SetAttribute("VolunteerTaskman", true)
local picked = Roles.pick(players, nil)
print("Roles.pick (studio owns all passes): Taskman =", picked.Taskman and picked.Taskman.Name or "AI", "Pip =", picked.Pip and picked.Pip.Name or "AI")
local forced = Roles.pick(players, { Taskman = 102, Pip = "ai" })
assert(forced.Taskman == players[2] and forced.Pip == nil, "forced roles wrong")
local Party = MOCK.require(server.Systems.Party)
Party.handle(players[1], "PartyCreate", nil)
Party.handle(players[1], "PartyInvite", 102)
Party.handle(players[2], "PartyAccept", 101)
Party.handle(players[1], "PartySettings", { taskCount = 7, taskman = 102, pip = "ai", tasks = { "write_listing", "throw_gong", "nope" } })
Party.handle(players[1], "PartyStart", nil)
local override = Party.episodeOverride()
assert(override and #override.members == 2, "party override missing")
assert(override.settings.taskman == 102 and #override.settings.tasks == 2, "party settings not sanitised")
print("Party flow OK:", #override.members, "members,", override.settings.taskCount, "tasks")

for _, e in MOCK.errors do
	fail("systems", e)
end

-- Leaderboards: records, personal bests, task top 10s, global boards
local Leaderboards = MOCK.require(server.Systems.Leaderboards)
local PlayerData = MOCK.require(server.Systems.PlayerData)
local race = TaskList.byId["race_house_tour"] -- lower is better
local r1 = Leaderboards.submit(race, players[1], 40, 3)
local r2 = Leaderboards.submit(race, players[2], 35.5, 3)
local r3 = Leaderboards.submit(race, players[1], 45, 3)
local r4 = Leaderboards.submit(race, players[1], 30, 3)
assert(r1.record and r1.pb, "first result should be a record")
assert(r2.record and r2.pb, "faster result should be a record")
assert(not r3.record and not r3.pb, "slower result is neither record nor PB")
assert(r4.record and r4.pb, "Alice's 30s should retake the record")
local collect = TaskList.byId["collect_coins"]
assert(not Leaderboards.submit(collect, players[1], 12, 1).pb, "competitive tasks need 2+ contestants for records")
assert(Leaderboards.submit(collect, players[1], 12, 2).record, "collect record with 2 contestants")
local top = Leaderboards.taskTop("race_house_tour")
assert(#top == 2 and top[1].userId == 101 and math.abs(top[1].value - 30) < 0.01 and top[2].userId == 102, "task top 10 wrong order")
assert(PlayerData.get(players[1]).pb["race_house_tour"] == 30, "PB not stored")
PlayerData.bump(players[2], "taskWins", 3)
PlayerData.bump(players[1], "taskWins", 1)
Leaderboards.refresh()
MOCK.sentToClient = {}
Leaderboards.handle(players[1], "Leaderboards", nil)
Leaderboards.handle(players[1], "TaskTop", "race_house_tour")
local lb, tt
for _, m in MOCK.sentToClient do
	if m.kind == "Leaderboards" then
		lb = m.data
	elseif m.kind == "TaskTop" then
		tt = m.data
	end
end
assert(lb and lb.boards[1].rows[1].name == "Bob" and lb.boards[1].rows[1].value == 3, "task wins board wrong")
local recRow
for _, r in lb.records do
	if r.id == "race_house_tour" then
		recRow = r
	end
end
assert(recRow and recRow.record == "30.0 s" and recRow.mine and recRow.pb == "30.0 s", "record row wrong: " .. tostring(recRow and recRow.record))
assert(tt and #tt.rows == 2 and tt.rows[1].me, "TaskTop payload wrong")
print(string.format("Leaderboards OK: %d records listed, task-wins leader %s", #lb.records, lb.boards[1].rows[1].name))

-- Cosmetics (Studio owns every pass)
local Cosmetics = MOCK.require(server.Systems.Cosmetics)
Cosmetics.handle(players[1], "SetCosmetic", { hat = "cowboy", pet = true, trail = true })
local ch = players[1].Character
assert(ch:FindFirstChild("TaskgamesHat") and ch:FindFirstChild("MiniPip") and ch.HumanoidRootPart:FindFirstChild("ShowboatTrail") and ch:FindFirstChild("VipTag"), "cosmetics not applied")
for _, hat in Cosmetics.Hats do
	Cosmetics.handle(players[1], "SetCosmetic", { hat = hat.id })
	assert(ch:FindFirstChild("TaskgamesHat"), "hat " .. hat.id .. " missing")
end
Cosmetics.handle(players[1], "SetCosmetic", { hat = "none", pet = false, trail = false })
assert(not ch:FindFirstChild("TaskgamesHat") and not ch:FindFirstChild("MiniPip") and not ch.HumanoidRootPart:FindFirstChild("ShowboatTrail"), "cosmetics not removed")
Cosmetics.handle(players[1], "SetCosmetic", { hat = "sombrero" })
assert(PlayerData.get(players[1]).cosmetics.hat == "none", "invalid hat accepted")
Cosmetics.celebrate(players[2])
assert(players[1]:GetAttribute("VIP") == true, "VIP attribute missing")
MOCK.require(server.World.Studio).setSeat(1, "Alice", 3, true)
print("Cosmetics OK")

-- A whole episode on the virtual clock: Alice volunteered as Taskman, so Bob
-- and Cara compete and Alice's judging panel times out (AI suggestions kept).
MOCK.errors = {}
MOCK.sentToClient = {}
local RoundManager = MOCK.require(server.RoundManager)
local startClock = os.clock()
local okEp, epErr = pcall(RoundManager._test.runEpisode)
if not okEp then
	fail("episode", tostring(epErr))
end
for _, e in MOCK.errors do
	fail("episode", "async: " .. e)
end
local kinds = {}
for _, m in MOCK.sentToClient do
	kinds[m.kind] = (kinds[m.kind] or 0) + 1
end
for _, needed in { "TaskCard", "Countdown", "TimeUp", "Results", "EpisodeEnd", "JudgePanel", "HostSays" } do
	if not kinds[needed] then
		fail("episode", "never sent " .. needed)
	end
end
local Points = {}
for _, p in players do
	Points[p.Name] = p.leaderstats.Points.Value
end
print(string.format("Episode ran %.0f virtual seconds; %d Results, points Alice=%d Bob=%d Cara=%d, Bob wins=%d",
	os.clock() - startClock, kinds.Results or 0, Points.Alice, Points.Bob, Points.Cara, players[2].leaderstats.Wins.Value))
if Points.Alice ~= 0 then
	fail("episode", "the Taskman should not score points")
end
local bob, alice = PlayerData.get(players[2]), PlayerData.get(players[1])
print(string.format("Lifetime after episode: Bob tasksPlayed=%d episodes=%d points=%d taskWins=%d | Alice hosted=%d", bob.tasksPlayed, bob.episodes, bob.points, bob.taskWins, alice.hosted))
if bob.tasksPlayed ~= 5 or bob.episodes ~= 1 or alice.hosted ~= 1 then
	fail("episode", "lifetime stats not recorded")
end

print(string.format("Warnings: %d", #MOCK.warnings))
for i, w in MOCK.warnings do
	if i <= 10 then
		print("  warn:", w)
	end
end
if #failures > 0 then
	print(string.format("FAILURES (%d):", #failures))
	for i, f in failures do
		if i <= 60 then
			print("  " .. f)
		end
	end
	error("server test failed")
end
print("SERVER TEST PASSED")
