-- Runs the game loop: intermission -> episode (several assignments) -> champion.
--
-- Every assignment is a ModuleScript in the Tasks folder that returns:
--   {
--     Id: string, Title: string, Brief: string, Duration: number,
--     HigherIsBetter: boolean, HideTimer: boolean?,
--     Format: (value: number) -> string,
--     new: (ctx) -> instance,
--   }
-- and the instance may implement:
--   instance.brief / instance.duration   (override the static values)
--   instance:Start()                      (the whistle has gone)
--   instance:Stop()                       (time is up; freeze everything)
--   instance:GetScores() -> { [Player]: number }  (missing player = did not finish)
--   instance:GetNote(player) -> string?   (extra text in the results row)
--   instance:IsComplete() -> boolean      (end early, e.g. everyone finished)
--   instance:OnAction(player, action, payload)
--   instance:OnRespawn(player)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Quips = require(ReplicatedStorage.Shared.Quips)
local ArenaKit = require(script.Parent.ArenaKit)
local PlayerData = require(script.Parent.PlayerData)
local WorldBuilder = require(script.Parent.WorldBuilder)

local RoundManager = {}

local taskDefs = {}
for _, module in script.Parent.Tasks:GetChildren() do
	if module:IsA("ModuleScript") then
		local ok, def = pcall(require, module)
		if ok and type(def) == "table" and type(def.new) == "function" then
			table.insert(taskDefs, def)
		else
			warn("[AbsurdAssignments] Could not load task", module.Name, def)
		end
	end
end
table.sort(taskDefs, function(a, b)
	return a.Id < b.Id
end)

local current = nil -- { def, inst, ctx, phase }
local championIds: { [number]: boolean } = {}

---------------------------------------------------------------------------
-- Messaging
---------------------------------------------------------------------------

local function broadcast(kind: string, data: { [string]: any })
	Net.GameEvent:FireAllClients(kind, data)
end

local function setStatus(text: string, seconds: number?, hideTimer: boolean?)
	broadcast("Status", {
		text = text,
		endsAt = seconds and (workspace:GetServerTimeNow() + seconds) or nil,
		hideTimer = hideTimer == true,
	})
end

local function hostSays(text: string)
	WorldBuilder.flashHostEyes()
	broadcast("HostSays", { speaker = Config.HostName, text = text })
end

---------------------------------------------------------------------------
-- Task context
---------------------------------------------------------------------------

local function makeContext(players: { Player })
	local folder = Instance.new("Folder")
	folder.Name = "ActiveArena"
	folder.Parent = workspace

	local ctx = {
		folder = folder,
		origin = Config.ArenaOrigin,
		players = players,
		spawns = {} :: { [Player]: CFrame },
		connections = {} :: { RBXScriptConnection },
	}

	function ctx.isParticipant(player: Player): boolean
		return table.find(ctx.players, player) ~= nil
	end

	function ctx.connect(signal: RBXScriptSignal, fn: (...any) -> ()): RBXScriptConnection
		local connection = signal:Connect(fn)
		table.insert(ctx.connections, connection)
		return connection
	end

	function ctx.setSpawn(player: Player, cframe: CFrame)
		ctx.spawns[player] = cframe
	end

	function ctx.toast(player: Player, text: string)
		if player.Parent then
			Net.GameEvent:FireClient(player, "Toast", { text = text })
		end
	end

	function ctx.toastAll(text: string)
		for _, player in ctx.players do
			ctx.toast(player, text)
		end
	end

	function ctx.livePlayers(): { Player }
		local list = {}
		for _, player in ctx.players do
			if player.Parent then
				table.insert(list, player)
			end
		end
		return list
	end

	return ctx
end

local function cleanupContext(ctx)
	for _, connection in ctx.connections do
		connection:Disconnect()
	end
	table.clear(ctx.connections)
	ctx.folder:Destroy()
	for _, player in ctx.players do
		if player.Parent then
			ArenaKit.stripArenaTools(player)
			player:SetAttribute("Carrying", nil)
			player:SetAttribute("ArenaColor", nil)
		end
	end
end

---------------------------------------------------------------------------
-- Scoring
---------------------------------------------------------------------------

local function rankResults(def, inst, players: { Player }, scores: { [Player]: number })
	local entries = {}
	for _, player in players do
		if player.Parent then
			table.insert(entries, { player = player, value = scores[player] })
		end
	end

	table.sort(entries, function(a, b)
		if a.value == nil then
			return false
		end
		if b.value == nil then
			return true
		end
		if a.value == b.value then
			return a.player.Name < b.player.Name
		end
		if def.HigherIsBetter then
			return a.value > b.value
		end
		return a.value < b.value
	end)

	local lastValue, lastPlace = nil, 0
	for i, entry in entries do
		if entry.value == nil then
			entry.place = nil
			entry.merits = 0
		else
			if entry.value == lastValue then
				entry.place = lastPlace
			else
				entry.place = i
				lastPlace = i
				lastValue = entry.value
			end
			entry.merits = Config.PlaceMerits[entry.place] or Config.ParticipationMerits
		end

		local valueText = entry.value ~= nil and def.Format(entry.value) or "Did not finish"
		if inst.GetNote then
			local note = inst:GetNote(entry.player)
			if note then
				valueText ..= "  (" .. note .. ")"
			end
		end
		entry.valueText = valueText
	end

	return entries
end

local function verdictFor(entries): string
	local finished = {}
	for _, entry in entries do
		if entry.value ~= nil then
			table.insert(finished, entry)
		end
	end
	if #finished == 0 then
		return Quips.pick(Quips.NobodyLines)
	end
	if #entries == 1 then
		return Quips.format(Quips.SoloLines, entries[1].player.DisplayName)
	end
	local line = Quips.format(Quips.WinnerLines, finished[1].player.DisplayName)
	local last = entries[#entries]
	if last.player ~= finished[1].player and last.place ~= finished[1].place then
		line ..= " " .. Quips.format(Quips.LoserLines, last.player.DisplayName)
	end
	return line
end

---------------------------------------------------------------------------
-- Player movement helpers
---------------------------------------------------------------------------

local function sendToLobby(players: { Player })
	for i, player in players do
		if player.Parent then
			ArenaKit.setFrozen(player, false)
			ArenaKit.teleport(player, WorldBuilder.lobbySpot(i, #players))
		end
	end
end

local function onCharacterAdded(player: Player, character: Model)
	character:WaitForChild("HumanoidRootPart", 5)
	task.wait(0.1)

	if championIds[player.UserId] then
		WorldBuilder.giveCrown(player)
	end

	if current and current.ctx.isParticipant(player) then
		local spawn = current.ctx.spawns[player]
		if spawn then
			ArenaKit.teleport(player, spawn)
		end
		if current.phase == "briefing" then
			ArenaKit.setFrozen(player, true)
		elseif current.phase == "running" and current.inst.OnRespawn then
			current.inst:OnRespawn(player)
		end
	end
end

---------------------------------------------------------------------------
-- Flow
---------------------------------------------------------------------------

local function waitForPlayers()
	while true do
		local count = #Players:GetPlayers()
		if count < Config.MinPlayers then
			setStatus(string.format("Waiting for contestants (%d/%d)", count, Config.MinPlayers))
			task.wait(1)
		else
			setStatus("Next episode starts in", Config.IntermissionSeconds)
			local deadline = os.clock() + Config.IntermissionSeconds
			local enough = true
			while os.clock() < deadline do
				task.wait(0.5)
				if #Players:GetPlayers() < Config.MinPlayers then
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

local function pickTasks(): { any }
	local pool = table.clone(taskDefs)
	local chosen = {}
	for _ = 1, math.min(Config.TasksPerEpisode, #pool) do
		table.insert(chosen, table.remove(pool, math.random(1, #pool)))
	end
	return chosen
end

local function runTask(def, index: number, total: number, players: { Player })
	local ctx = makeContext(players)
	local ok, inst = pcall(def.new, ctx)
	if not ok then
		warn("[AbsurdAssignments] Task failed to build:", def.Id, inst)
		cleanupContext(ctx)
		return
	end

	current = { def = def, inst = inst, ctx = ctx, phase = "briefing" }

	-- Teleport everyone in and hold them still while the scroll is read.
	for i, player in players do
		local spawn = ctx.spawns[player] or CFrame.new(ctx.origin + Vector3.new(i * 4, 5, 0))
		ctx.spawns[player] = spawn
		ArenaKit.teleport(player, spawn)
		ArenaKit.setFrozen(player, true)
	end

	local brief = inst.brief or def.Brief
	local duration = inst.duration or def.Duration
	broadcast("TaskIntro", {
		index = index,
		total = total,
		title = def.Title,
		brief = brief,
		seconds = Config.BriefingSeconds,
		duration = duration,
	})
	setStatus(string.format("Assignment %d of %d: %s", index, total, def.Title), Config.BriefingSeconds)
	task.wait(Config.BriefingSeconds)

	for n = Config.CountdownSeconds, 1, -1 do
		broadcast("Countdown", { n = n })
		task.wait(1)
	end
	broadcast("Countdown", { n = 0 })

	for _, player in players do
		ArenaKit.setFrozen(player, false)
	end
	current.phase = "running"
	inst:Start()
	setStatus(def.Title, duration, def.HideTimer)

	local deadline = os.clock() + duration
	while os.clock() < deadline do
		task.wait(0.25)
		if #ctx.livePlayers() == 0 then
			break
		end
		if inst.IsComplete and inst:IsComplete() then
			task.wait(1)
			break
		end
	end

	current.phase = "results"
	inst:Stop()
	broadcast("TimeUp", {})
	setStatus("Time's up! Pip is measuring...")
	task.wait(2)

	local scores = inst:GetScores()
	local entries = rankResults(def, inst, players, scores)

	for _, entry in entries do
		if entry.merits > 0 then
			PlayerData.addMerits(entry.player, entry.merits)
		end
	end

	local whim = nil
	if #entries > 0 and math.random() < Config.WhimChance then
		local lucky = entries[math.random(1, #entries)]
		PlayerData.addMerits(lucky.player, Config.WhimMerits)
		whim = {
			name = lucky.player.DisplayName,
			reason = Quips.pick(Quips.WhimReasons),
			merits = Config.WhimMerits,
		}
	end

	cleanupContext(ctx)
	current = nil
	sendToLobby(players)

	local rows = {}
	for _, entry in entries do
		table.insert(rows, {
			name = entry.player.DisplayName,
			place = entry.place,
			valueText = entry.valueText,
			merits = entry.merits,
			total = PlayerData.getMerits(entry.player),
		})
	end

	local verdict = verdictFor(entries)
	hostSays(verdict)
	broadcast("Results", {
		title = def.Title,
		verdict = verdict,
		rows = rows,
		whim = whim,
		seconds = Config.ResultsSeconds,
	})
	setStatus("Results: " .. def.Title, Config.ResultsSeconds)
	task.wait(Config.ResultsSeconds)
end

local function runEpisode()
	local contestants = Players:GetPlayers()
	for _, player in contestants do
		PlayerData.resetMerits(player)
	end
	sendToLobby(contestants)

	hostSays(Quips.pick(Quips.Greetings))
	setStatus("The Assessor is speaking...", 5)
	task.wait(5)

	local chosen = pickTasks()
	for index, def in chosen do
		local alive = {}
		for _, player in contestants do
			if player.Parent and player.Character then
				table.insert(alive, player)
			end
		end
		if #alive == 0 then
			return
		end
		runTask(def, index, #chosen, alive)
	end

	-- Crown the champion(s).
	local standings = {}
	for _, player in contestants do
		if player.Parent then
			table.insert(standings, { player = player, merits = PlayerData.getMerits(player) })
		end
	end
	table.sort(standings, function(a, b)
		return a.merits > b.merits
	end)
	if #standings == 0 then
		return
	end

	local best = standings[1].merits
	local champions = {}
	for _, row in standings do
		if row.merits == best and best > 0 then
			table.insert(champions, row.player)
		end
	end

	-- Old crowns come off; new ones go on.
	for _, player in Players:GetPlayers() do
		local crown = player.Character and player.Character:FindFirstChild("ChampionCrown")
		if crown then
			crown:Destroy()
		end
	end
	table.clear(championIds)

	local names = {}
	for _, player in champions do
		championIds[player.UserId] = true
		PlayerData.addWin(player)
		WorldBuilder.giveCrown(player)
		table.insert(names, player.DisplayName)
	end

	local line
	if #names == 0 then
		line = Quips.pick(Quips.NobodyLines)
		WorldBuilder.setChampionText("LAST CHAMPION\n(nobody earned it)")
	else
		local joined = table.concat(names, " & ")
		line = Quips.format(Quips.ChampionLines, joined)
		WorldBuilder.setChampionText(string.format("LAST CHAMPION\n%s\n%d Merits", joined, best))
	end
	hostSays(line)

	local rows = {}
	for i, row in standings do
		table.insert(rows, { name = row.player.DisplayName, merits = row.merits, place = i })
	end
	broadcast("EpisodeEnd", { line = line, champions = names, rows = rows, seconds = Config.EpisodeEndSeconds })
	setStatus("Episode over!", Config.EpisodeEndSeconds)
	task.wait(Config.EpisodeEndSeconds)
end

function RoundManager.start()
	if #taskDefs == 0 then
		error("[AbsurdAssignments] No tasks found in the Tasks folder")
	end

	local function hook(player: Player)
		player.CharacterAdded:Connect(function(character)
			onCharacterAdded(player, character)
		end)
	end
	Players.PlayerAdded:Connect(hook)
	for _, player in Players:GetPlayers() do
		hook(player)
	end

	Net.TaskAction.OnServerEvent:Connect(function(player, action, payload)
		if type(action) ~= "string" then
			return
		end
		local active = current
		if active and active.phase == "running" and active.inst.OnAction and active.ctx.isParticipant(player) then
			active.inst:OnAction(player, action, payload)
		end
	end)

	-- Late joiners get the current status on arrival.
	Players.PlayerAdded:Connect(function(player)
		task.wait(2)
		if current then
			Net.GameEvent:FireClient(player, "Toast", {
				text = "An episode is in progress. You'll join the next one!",
			})
		end
	end)

	task.spawn(function()
		while true do
			waitForPlayers()
			local ok, err = pcall(runEpisode)
			if not ok then
				warn("[AbsurdAssignments] Episode crashed:", err)
				if current then
					pcall(cleanupContext, current.ctx)
					current = nil
				end
				sendToLobby(Players:GetPlayers())
				task.wait(3)
			end
		end
	end)
end

return RoundManager
