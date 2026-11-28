-- Client smoke test (runs inside the mock). Starts the UI, feeds it every
-- server event the game sends, and presses every button it creates.

MOCK.isServer = false
local me = MOCK.makePlayer(101, "Alice")
local friend = MOCK.makePlayer(102, "Bob")
rawget(MOCK.services.Players, "_props").LocalPlayer = me

-- The server normally creates the remotes.
local folder = Instance.new("Folder", MOCK.services.ReplicatedStorage)
folder.Name = "TaskgamesRemotes"
for _, n in { "GameEvent", "TaskAction", "Request" } do
	local r = Instance.new("RemoteEvent", folder)
	r.Name = n
end

local client = MOCK.services.StarterPlayer.StarterPlayerScripts.Client
local ok, err = pcall(rawget(client, "_fn"), client, MOCK.require)
assert(ok, "client init failed: " .. tostring(err))

local ge = folder.GameEvent.OnClientEvent
local failures = {}

local function send(kind, data)
	MOCK.errors = {}
	MOCK.warnings = {}
	ge:Fire(kind, data)
	MOCK.runDeferred(true)
	for _, e in MOCK.errors do
		table.insert(failures, kind .. ": " .. e)
	end
	for _, w in MOCK.warnings do
		table.insert(failures, kind .. " (warn): " .. w)
	end
end

local gui = me.PlayerGui.TaskgamesUI

local function pressAll(label)
	MOCK.errors = {}
	MOCK.warnings = {}
	for _, d in gui:GetDescendants() do
		if d:IsA("GuiButton") then
			d.Activated:Fire()
			d.MouseButton1Down:Fire()
			d.MouseButton1Up:Fire()
		end
	end
	MOCK.runDeferred(true)
	for _, e in MOCK.errors do
		table.insert(failures, "press " .. label .. ": " .. e)
	end
	for _, w in MOCK.warnings do
		table.insert(failures, "press " .. label .. " (warn): " .. w)
	end
end

local drawing = string.rep("0", 200) .. string.rep("3", 176) .. string.rep("6", 200)
local build = { kind = "build", parts = {
	{ s = 1, p = { 0, 1, 0 }, z = { 2, 2, 2 }, r = { 0, 0, 0 }, h = "E04B4B", c = 1 },
	{ s = 4, p = { 2, 1, 0 }, z = { 2, 2, 2 }, r = { 0, 0, 1.57 }, h = "3A78D8", c = 2 },
} }
local palette = { "#1E1E1E", "#F5F5F5", "#E04B4B", "#F2C93A", "#4DB35A", "#3A78D8", "#9B59B6", "#A0703E" }
local episode = { contestants = { { userId = 101, name = "Alice" }, { userId = 102, name = "Bob" } }, taskman = { userId = 103, name = "Cara" }, pip = nil }

send("Status", { text = "Next episode starts in", endsAt = os.clock() + 20 })
send("Passes", { owned = { VIP = true, Season = true, Gold = true, Star = false, CustomOutfit = true }, perks = { Taskman = true, Pip = true, CustomGame = true }, configured = {}, volunteerTaskman = true, profile = { envelopes = 5400, items = { "hat_cap", "chair_rocking" }, cosmetics = { hat = "hat_cap", trail = "none", pet = "none", chair = "chair_rocking", seat = 3, seatColor = 2, ownOutfit = true } } })
send("Cast", { cast = { { userId = 101, player = "Alice", name = "Angela Black", blurb = "Mystery novelist.", ownOutfit = false }, { userId = 102, player = "Bob", name = "Jake Turner", blurb = "Builds decks.", ownOutfit = true } } })
send("Leaderboards", { me = { wins = 2, taskWins = 9, points = 120, tasksPlayed = 30, episodes = 6, clues = 4, hosted = 1 }, boards = {
	{ key = "TaskWins", title = "MOST TASK WINS", rows = { { userId = 101, name = "Alice", value = 9 }, { userId = 102, name = "Bob", value = 4 } } },
	{ key = "GameWins", title = "MOST GAME WINS", rows = {} },
}, records = {
	{ id = "race_house_tour", title = "Open House", kind = "Race", record = "30.0 s", holder = "Alice", mine = true, pb = "30.0 s" },
	{ id = "collect_coins", title = "Spare Change", kind = "Collect" },
} })
send("TaskTop", { id = "race_house_tour", title = "Open House", rows = { { place = 1, name = "Alice", value = "30.0 s", me = true } } })
send("Record", { text = "Alice set a new house record: 30.0 s!" })
send("Episode", episode)
send("HostSays", { speaker = "The Taskman", text = "Welcome to my house." })
for _, t in {
	{ kind = "episode", title = "TASKGAMES", subtitle = "Tonight's Taskman: Cara", seconds = 3.2 },
	{ kind = "task", index = 2, total = 5, title = "Duck Census", mechanic = "Collect", seconds = 2.2 },
	{ kind = "task", index = 3, total = 5, title = "Mystery", mechanic = "Unknown", seconds = 2.2 },
	{ kind = "studio", title = "BACK TO THE STUDIO", subtitle = "Duck Census", seconds = 1.8 },
	{ kind = "timeup", seconds = 0.6 },
	{ kind = "champion", title = "Angela Black", seconds = 4 },
	{ kind = "nonsense" },
} do
	send("Transition", t)
end
send("Toast", { text = "Hello" })
send("TaskCard", { title = "Duck Census", front = "Collect ducks.", back = "Check the eyebrows.", place = "back_lawn", duration = 90, auto = true })
send("ClueFound", { text = "You can carry three.", where = "in the wheelbarrow" })
send("Countdown", { n = 3 })
send("Countdown", { n = 0 })
send("TaskHud", { text = "Score: 3" })
pressAll("during task card")

for _, spec in {
	{ mode = "text", maxLength = 150, placeholder = "Type" },
	{ mode = "number", prompt = "How many?" },
	{ mode = "draw", size = 24, palette = palette },
	{ mode = "quiz", questions = { { q = "Q1?", options = { "a", "b", "c", "d" } }, { q = "Q2?", options = { "1", "2", "3", "4" } } } },
	{ mode = "button", label = "NOW!" },
	{ mode = "kick" },
	{ mode = "build", palette = palette, maxParts = 60 },
} do
	send("TaskInput", spec)
	pressAll("input " .. spec.mode)
	send("TaskInput", { mode = "close" })
end

send("TimeUp", {})
send("Present", { title = "Paint", name = "Bob", entry = { kind = "drawing", size = 24, pixels = drawing, palette = palette } })
send("Present", { title = "Build", name = "Bob", entry = build })
send("Present", { title = "Write", name = "Bob", entry = { kind = "text", text = "Hi" } })
send("Present", { title = "None", name = "Bob", entry = { kind = "none" } })
send("Present", { close = true })
-- Replays: a ghost walking a short path, then the prize reveal and solo mode
do
	local ghost = Instance.new("Model", workspace)
	local groot = Instance.new("Part", ghost)
	groot.Name = "HumanoidRootPart"
	groot.CFrame = CFrame.new(0, 3, 0)
	local gh = Instance.new("Humanoid", ghost)
	Instance.new("Animator", gh)
	ghost.PrimaryPart = groot
	local frames = {}
	for i = 0, 20 do
		for _, v in { i * 0.2, i * 2, 3, 0, 0.1 * i } do
			table.insert(frames, v)
		end
	end
	send("Replay", { ghost = ghost, frames = frames, speed = 2, seconds = 2, name = "Bob", title = "Duck Census" })
	for _ = 1, 20 do
		task.wait(0.05)
		MOCK.fireRender(0.05)
	end
	send("Replay", { close = true })
	send("PrizeReveal", { name = "Bob", item = "a seashell", value = 92, onBoard = true, question = "Bring in the best thing to find on a beach.", seconds = 4 })
	task.wait(3)
	send("PrizeReveal", { name = "Cara", item = "a lawnmower", value = 0, onBoard = false, question = "?", seconds = 4 })
	task.wait(3)
	send("PrizeReveal", { close = true })
	send("Solo", { on = true, ids = { 1, 2, 3 } })
	MOCK.fireRender(0.05)
	send("Solo", { on = false })
end
send("JudgePanel", { title = "Paint", judged = true, seconds = 90, rows = {
	{ userId = 101, name = "Alice", valueText = "AI suggests: nice", entry = { kind = "drawing", size = 24, pixels = drawing, palette = palette }, suggested = 5, flags = { "jumped the line" } },
	{ userId = 102, name = "Bob", valueText = "No entry", suggested = 0 },
} })
pressAll("judge panel")
send("JudgePanel", { close = true })
send("Results", { title = "Duck Census", verdict = "Bob wins.", rows = {
	{ name = "Bob", userId = 102, place = 1, valueText = "NEW HOUSE RECORD!  12 points", points = 5, total = 5, foundClue = true, record = true },
	{ name = "Alice", userId = 101, place = 2, valueText = "Did not finish", points = 0, total = 0 },
}, seconds = 10, hidden = "You can carry three.", back = "Check the eyebrows." })
send("EpisodeEnd", { line = "Bob wins", champions = { "Bob" }, rows = { { name = "Bob", points = 20, place = 1 }, { name = "Alice", points = 12, place = 2 } }, seconds = 12 })

-- Lobby menu: roles, party (leader with Custom Game), task picker, invite popup
send("Party", { leaderId = 101, leaderName = "Alice", isLeader = true, canCustomize = true, maxSize = 6, members = { { userId = 101, name = "Alice", taskmanPass = true, pipPass = false }, { userId = 102, name = "Bob", taskmanPass = false, pipPass = true } }, settings = { taskCount = 5, taskman = 102 } })
send("Catalog", { tasks = { { id = "a", title = "Alpha", kind = "Write", judged = true }, { id = "b", title = "Beta", kind = "Throw", judged = false } } })
local function pressIn(root, label)
	MOCK.errors = {}
	for _, d in root:GetDescendants() do
		if d:IsA("GuiButton") and d.Text ~= "X" and not table.find({ "ROLES", "SHOP", "PARTY", "STATS", "HELP", "MY STATS", "TOP PLAYERS", "TASK RECORDS" }, d.Text) then
			d.Activated:Fire()
		end
	end
	MOCK.runDeferred(true)
	for _, e in MOCK.errors do
		table.insert(failures, "press " .. label .. ": " .. e)
	end
end
local menu = gui.Menu
gui.MenuButton.Activated:Fire()
assert(menu.Visible, "menu did not open")
local function tab(name)
	for _, d in menu:GetDescendants() do
		if d:IsA("GuiButton") and d.Text == name then
			d.Activated:Fire()
			return
		end
	end
	error("no tab " .. name)
end
for _, name in { "ROLES", "SHOP", "PARTY", "STATS", "HELP" } do
	tab(name)
	pressIn(menu.Content, "menu " .. name)
end
tab("STATS")
for _, view in { "MY STATS", "TOP PLAYERS", "TASK RECORDS" } do
	tab(view)
	pressIn(menu.Content, "stats " .. view)
end
-- PICK TASKS switches to the task picker
tab("PARTY")
for _, d in menu:GetDescendants() do
	if d:IsA("GuiButton") and d.Text == "PICK TASKS" then
		d.Activated:Fire()
	end
end
pressIn(menu.Content, "task picker")
send("Party", nil)
tab("PARTY")
pressIn(menu.Content, "menu no party")
send("PartyInvite", { leaderId = 102, leaderName = "Bob", seconds = 60 })
pressAll("invite")

print(string.format("UI built %d GUI objects; client sent %d requests/actions", #gui:GetDescendants(), #MOCK.sentToServer))
local seen = {}
for _, m in MOCK.sentToServer do
	local key = m.name .. ":" .. tostring(m.args[1])
	seen[key] = (seen[key] or 0) + 1
end
local keys = {}
for k in seen do
	table.insert(keys, k)
end
table.sort(keys)
print("Messages:", table.concat(keys, ", "))

if #failures > 0 then
	print(string.format("FAILURES (%d):", #failures))
	for i, f in failures do
		if i <= 40 then
			print("  " .. f)
		end
	end
	error("client test failed")
end
print("CLIENT TEST PASSED")
