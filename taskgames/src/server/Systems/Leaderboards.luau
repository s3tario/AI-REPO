-- Global leaderboards and task records.
--
--   * Top-10 boards (OrderedDataStores): task wins, game wins, lifetime
--     points, hidden notes found. Refreshed every two minutes.
--   * House records: the best measured result ever for every task, kept in
--     one DataStore key ("all") so a single read gets them all.
--   * Per-task top 10 (one OrderedDataStore per task, read on demand).
--   * Two "Wall of Fame" boards in the world that cycle through the boards.
-- Everything degrades gracefully when DataStores are unavailable (Studio
-- without API access): boards then show this server's players only.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)
local Net = require(ReplicatedStorage:WaitForChild("Shared").Net)
local Kit = require(script.Parent.Parent.Kit)
local PlayerData = require(script.Parent.PlayerData)

local Leaderboards = {}

Leaderboards.Boards = {
	{ key = "TaskWins", stat = "taskWins", title = "MOST TASK WINS" },
	{ key = "GameWins", stat = "wins", title = "MOST GAME WINS" },
	{ key = "Points", stat = "points", title = "MOST LIFETIME POINTS" },
	{ key = "Clues", stat = "clues", title = "MOST HIDDEN NOTES FOUND" },
}

-- Records are not kept for these (no single measured number worth comparing).
local NO_RECORDS = { Quiz = true }
-- Shared-resource tasks only count for records with at least two contestants.
Leaderboards.CompetitiveKinds = { Collect = true, Claim = true }

local SCALE = 100 -- ordered stores hold integers: values are stored x100

type Row = { userId: number, name: string, value: number }
type Record = { v: number, uid: number, n: string, t: number }

local ordered: { [string]: OrderedDataStore } = {}
local boardCache: { [string]: { Row } } = {}
local records: { [string]: Record } = {}
local recordStore: DataStore? = nil
local taskTops: { [string]: { at: number, rows: { Row } } } = {}
local names: { [number]: string } = {}
local defsById: { [string]: any } = {}
local formatter: ((any, number) -> string)? = nil
local higherFn: ((any) -> boolean)? = nil
local boardLabels: { { title: TextLabel, rows: TextLabel } } = {}

local function safe<T>(fn: () -> T): (boolean, T)
	return pcall(fn)
end

local function nameOf(userId: number): string
	if names[userId] then
		return names[userId]
	end
	local p = Players:GetPlayerByUserId(userId)
	if p then
		names[userId] = p.DisplayName
		return p.DisplayName
	end
	local ok, n = safe(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	names[userId] = ok and n or ("Player " .. userId)
	return names[userId]
end

local function getOrdered(name: string): OrderedDataStore?
	if ordered[name] == nil then
		local ok, ds = safe(function()
			return DataStoreService:GetOrderedDataStore(name)
		end)
		ordered[name] = ok and ds or (false :: any)
	end
	return ordered[name] or nil
end

---------------------------------------------------------------------------
-- Global boards
---------------------------------------------------------------------------

-- Fold a live profile into the cached board so this server sees changes at once.
local function mergeLocal(player: Player, profile: { [string]: any })
	for _, b in Leaderboards.Boards do
		local list = boardCache[b.key] or {}
		local value = profile[b.stat] or 0
		local found = false
		for _, r in list do
			if r.userId == player.UserId then
				r.value = value
				r.name = player.DisplayName
				found = true
			end
		end
		if not found and value > 0 then
			table.insert(list, { userId = player.UserId, name = player.DisplayName, value = value })
		end
		table.sort(list, function(a, c)
			return a.value > c.value
		end)
		while #list > 10 do
			table.remove(list)
		end
		boardCache[b.key] = list
	end
end

-- The userId at the top of a board (e.g. "GameWins"), if anyone.
function Leaderboards.leader(key: string): number?
	local list = boardCache[key]
	local top = list and list[1]
	return top and top.value > 0 and top.userId or nil
end

function Leaderboards.refresh()
	for _, b in Leaderboards.Boards do
		local ds = getOrdered(Config.DataStoreName .. "_LB_" .. b.key)
		if ds then
			local ok, page = safe(function()
				return (ds :: OrderedDataStore):GetSortedAsync(false, 10):GetCurrentPage()
			end)
			if ok and type(page) == "table" then
				local list = {}
				for _, entry in page do
					local id = tonumber(entry.key)
					if id and entry.value > 0 then
						table.insert(list, { userId = id, name = nameOf(id), value = entry.value })
					end
				end
				boardCache[b.key] = list
			end
		end
	end
	for _, p in Players:GetPlayers() do
		local profile = PlayerData.get(p)
		if profile then
			mergeLocal(p, profile)
		end
	end
	if recordStore then
		local ok, data = safe(function()
			return (recordStore :: DataStore):GetAsync("all")
		end)
		if ok and type(data) == "table" then
			for id, rec in data do
				local mine = records[id]
				if type(rec) == "table" and type(rec.v) == "number" and (not mine or rec.t >= (mine.t or 0)) then
					records[id] = rec
				end
			end
		end
	end
end

local function pushStats(player: Player, profile: { [string]: any })
	mergeLocal(player, profile)
	for _, b in Leaderboards.Boards do
		local ds = getOrdered(Config.DataStoreName .. "_LB_" .. b.key)
		local value = profile[b.stat] or 0
		if ds and value > 0 then
			safe(function()
				(ds :: OrderedDataStore):SetAsync(tostring(player.UserId), math.floor(value))
			end)
		end
	end
end

---------------------------------------------------------------------------
-- Task records
---------------------------------------------------------------------------

local function better(a: number, b: number?, higher: boolean): boolean
	if b == nil then
		return true
	end
	if higher then
		return a > b
	end
	return a < b
end

-- Submit a measured result. Returns { pb = bool, record = bool, previous = Record? }.
function Leaderboards.submit(def, player: Player, value: number, contestants: number)
	local result = { pb = false, record = false, previous = nil :: Record? }
	if NO_RECORDS[def.kind] or not higherFn or value ~= value then
		return result
	end
	if Leaderboards.CompetitiveKinds[def.kind] and contestants < 2 then
		return result
	end
	local higher = higherFn(def)
	-- Collect/Claim/etc. score 0 when you did nothing: don't record those.
	if higher and value <= 0 then
		return result
	end
	result.pb = PlayerData.personalBest(player, def.id, value, higher)
	if result.pb then
		local ds = getOrdered(Config.DataStoreName .. "_TR_" .. def.id)
		if ds then
			local scaled = math.floor(value * SCALE + 0.5)
			task.spawn(function()
				safe(function()
					(ds :: OrderedDataStore):UpdateAsync(tostring(player.UserId), function(old)
						if old == nil or (higher and scaled > old) or (not higher and scaled < old) then
							return scaled
						end
						return nil
					end)
				end)
			end)
		end
		taskTops[def.id] = nil
	end
	local current = records[def.id]
	if better(value, current and current.v, higher) then
		result.record = true
		result.previous = current
		local rec = { v = value, uid = player.UserId, n = player.DisplayName, t = os.time() }
		records[def.id] = rec
		if recordStore then
			task.spawn(function()
				safe(function()
					(recordStore :: DataStore):UpdateAsync("all", function(data)
						data = type(data) == "table" and data or {}
						local existing = data[def.id]
						if type(existing) == "table" and type(existing.v) == "number" and not better(value, existing.v, higher) then
							return nil
						end
						data[def.id] = rec
						return data
					end)
				end)
			end)
		end
	end
	return result
end

-- Top 10 for one task (cached for a minute).
function Leaderboards.taskTop(taskId: string): { Row }
	local cached = taskTops[taskId]
	if cached and os.clock() - cached.at < 60 then
		return cached.rows
	end
	local def = defsById[taskId]
	local rows: { Row } = {}
	if def and higherFn then
		local higher = higherFn(def)
		local ds = getOrdered(Config.DataStoreName .. "_TR_" .. taskId)
		local ok, page = false, nil
		if ds then
			ok, page = safe(function()
				return (ds :: OrderedDataStore):GetSortedAsync(not higher, 10):GetCurrentPage()
			end)
		end
		if ok and type(page) == "table" then
			for _, entry in page do
				local id = tonumber(entry.key)
				if id then
					table.insert(rows, { userId = id, name = nameOf(id), value = entry.value / SCALE })
				end
			end
		else
			-- No DataStore: fall back to this server's personal bests
			for _, p in Players:GetPlayers() do
				local profile = PlayerData.get(p)
				local v = profile and profile.pb[taskId]
				if v then
					table.insert(rows, { userId = p.UserId, name = p.DisplayName, value = v })
				end
			end
			table.sort(rows, function(a, b)
				return better(a.value, b.value, higher)
			end)
		end
	end
	taskTops[taskId] = { at = os.clock(), rows = rows }
	return rows
end

---------------------------------------------------------------------------
-- Sending to clients
---------------------------------------------------------------------------

local function fmt(def, v: number): string
	return formatter and formatter(def, v) or tostring(v)
end

function Leaderboards.sendTo(player: Player)
	local profile = PlayerData.get(player) or {}
	local me = {}
	for _, k in PlayerData.StatKeys do
		me[k] = profile[k] or 0
	end
	local list = {}
	for id, def in defsById do
		if not NO_RECORDS[def.kind] then
			local rec = records[id]
			local pb = profile.pb and profile.pb[id]
			table.insert(list, {
				id = id,
				title = def.title,
				kind = def.kind,
				record = rec and fmt(def, rec.v) or nil,
				holder = rec and rec.n or nil,
				mine = rec and rec.uid == player.UserId or false,
				pb = pb and fmt(def, pb) or nil,
			})
		end
	end
	table.sort(list, function(a, b)
		return a.title < b.title
	end)
	local boards = {}
	for _, b in Leaderboards.Boards do
		table.insert(boards, { key = b.key, title = b.title, rows = boardCache[b.key] or {} })
	end
	Net.GameEvent:FireClient(player, "Leaderboards", { me = me, boards = boards, records = list })
end

function Leaderboards.handle(player: Player, kind: string, payload: any): boolean
	if kind == "Leaderboards" then
		Leaderboards.sendTo(player)
		return true
	elseif kind == "TaskTop" then
		local def = type(payload) == "string" and defsById[payload]
		if def then
			local rows = {}
			for i, r in Leaderboards.taskTop(payload) do
				table.insert(rows, { place = i, name = r.name, value = fmt(def, r.value), me = r.userId == player.UserId })
			end
			Net.GameEvent:FireClient(player, "TaskTop", { id = payload, title = def.title, rows = rows })
		end
		return true
	end
	return false
end

---------------------------------------------------------------------------
-- Wall of Fame boards in the world
---------------------------------------------------------------------------

local function buildBoard(parent: Instance, cf: CFrame)
	local wood = Color3.fromRGB(110, 75, 45)
	local post = function(x)
		Kit.part({ Name = "BoardPost", Size = Vector3.new(0.8, 12, 0.8), CFrame = cf * CFrame.new(x, 6, 0.3), Color = wood, Material = Enum.Material.Wood, Parent = parent })
	end
	post(-5.6)
	post(5.6)
	Kit.part({ Name = "BoardRoof", Size = Vector3.new(13.4, 0.5, 2.4), CFrame = cf * CFrame.new(0, 12.2, 0.2) * CFrame.Angles(math.rad(-12), 0, 0), Color = Color3.fromRGB(70, 72, 76), Material = Enum.Material.RoofShingles, Parent = parent })
	Kit.part({ Name = "BoardFrame", Size = Vector3.new(11.6, 9, 0.4), CFrame = cf * CFrame.new(0, 6.8, 0.25), Color = Color3.fromRGB(214, 170, 70), Material = Enum.Material.Metal, Parent = parent })
	local face = Kit.part({ Name = "WallOfFame", Size = Vector3.new(11, 8.4, 0.3), CFrame = cf * CFrame.new(0, 6.8, 0), Color = Color3.fromRGB(22, 21, 28), Material = Enum.Material.Fabric, Parent = parent })
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0.1
	gui.Parent = face
	-- brass double rule under the title and a hairline inset
	for i, y in { 0.175, 0.188 } do
		local r = Instance.new("Frame")
		r.BorderSizePixel = 0
		r.Position = UDim2.fromScale(0.06, y)
		r.Size = UDim2.new(0.88, 0, 0, i == 1 and 4 or 2)
		r.BackgroundColor3 = Color3.fromRGB(214, 178, 96)
		r.BackgroundTransparency = i == 1 and 0 or 0.6
		r.Parent = gui
	end
	local inset = Instance.new("Frame")
	inset.BackgroundTransparency = 1
	inset.Position = UDim2.fromOffset(10, 10)
	inset.Size = UDim2.new(1, -20, 1, -20)
	inset.Parent = gui
	local insetStroke = Instance.new("UIStroke")
	insetStroke.Color = Color3.fromRGB(214, 178, 96)
	insetStroke.Transparency = 0.6
	insetStroke.Thickness = 2
	insetStroke.Parent = inset
	local title = Instance.new("TextLabel")
	title.Position = UDim2.fromScale(0, 0.02)
	title.Size = UDim2.fromScale(1, 0.14)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.Oswald
	title.TextScaled = true
	title.TextColor3 = Color3.fromRGB(230, 185, 70)
	title.Text = "WALL OF FAME"
	title.Parent = gui
	local rows = Instance.new("TextLabel")
	rows.Position = UDim2.fromScale(0.08, 0.22)
	rows.Size = UDim2.fromScale(0.84, 0.72)
	rows.BackgroundTransparency = 1
	rows.Font = Enum.Font.RobotoMono
	rows.TextScaled = true
	rows.TextXAlignment = Enum.TextXAlignment.Left
	rows.TextYAlignment = Enum.TextYAlignment.Top
	rows.TextColor3 = Color3.new(1, 1, 1)
	rows.Text = ""
	rows.Parent = gui
	table.insert(boardLabels, { title = title, rows = rows })
end

local function renderBoards(index: number)
	local b = Leaderboards.Boards[(index - 1) % #Leaderboards.Boards + 1]
	local lines = {}
	for i, r in boardCache[b.key] or {} do
		table.insert(lines, string.format("%d.  %s  -  %d", i, r.name, r.value))
	end
	if #lines == 0 then
		lines = { "Nobody yet. It could be you." }
	end
	for _, l in boardLabels do
		l.title.Text = b.title
		l.rows.Text = table.concat(lines, "\n")
	end
end

---------------------------------------------------------------------------

-- `defs`: all task definitions; `format(def, v)` and `higher(def)` come from TaskRunner.
function Leaderboards.init(parent: Instance, defs: { any }, format: (any, number) -> string, higher: (any) -> boolean, isJudged: (any) -> boolean)
	formatter, higherFn = format, higher
	for _, def in defs do
		if not isJudged(def) then
			defsById[def.id] = def
		end
	end
	local ok, ds = safe(function()
		return DataStoreService:GetDataStore(Config.DataStoreName .. "_Records")
	end)
	recordStore = ok and ds or nil

	PlayerData.onSaved = pushStats

	local folder = Instance.new("Folder")
	folder.Name = "WallsOfFame"
	folder.Parent = parent
	-- Inside the studio barn (the lobby), on both side walls of the audience area.
	buildBoard(folder, CFrame.lookAt(Vector3.new(41.8, 0.5, -150), Vector3.new(20, 0.5, -150)))
	buildBoard(folder, CFrame.lookAt(Vector3.new(-1.8, 0.5, -150), Vector3.new(20, 0.5, -150)))

	task.spawn(function()
		local i = 0
		while true do
			if i % 10 == 0 then
				Leaderboards.refresh()
			end
			i += 1
			renderBoards(i)
			task.wait(12)
		end
	end)
end

return Leaderboards
