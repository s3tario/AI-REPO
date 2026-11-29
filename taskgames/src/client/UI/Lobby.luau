-- The TASKGAMES menu: gamepasses and roles, parties and private games, help.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage:WaitForChild("Shared").Net)
local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)
local Theme = require(script.Parent.Theme)

local make, label = Theme.make, Theme.label
local player = Players.LocalPlayer

local Lobby = {}

local gui: ScreenGui
local menu: Frame
local body: Frame
local tabButtons: { [string]: TextButton } = {}
local tab = "Roles"
local passes: { [string]: any } = {}
local party: { [string]: any }? = nil
local catalog: { { id: string, title: string, kind: string, judged: boolean } }? = nil
local friendCache: { [number]: boolean } = {}
local stats: { [string]: any }? = nil
local statsView = "me"
local taskTop: { [string]: any }? = nil
local invitePopup: Frame

local function isFriend(p: Player): boolean
	if friendCache[p.UserId] == nil then
		local ok, result = pcall(function()
			return player:IsFriendsWith(p.UserId)
		end)
		friendCache[p.UserId] = ok and result == true
	end
	return friendCache[p.UserId]
end

local function section(title: string, order: number): Frame
	return Theme.section(body, title, order)
end

local function line(parent: Instance, text: string, order: number, color: Color3?)
	return label({ Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextSize = 14, TextColor3 = color or Theme.Muted, TextXAlignment = Enum.TextXAlignment.Left, Text = text, LayoutOrder = order, Parent = parent })
end

local function buttonRow(parent: Instance, order: number): Frame
	return make("Frame", { Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1, LayoutOrder = order, Parent = parent }, { Theme.list(6, true) })
end

local render

local function rolesTab()
	local perks = passes.perks or {}
	for i, role in { "Taskman", "Pip" } do
		local s = section(role == "Taskman" and "BE THE TASKMAN" or "BE PIP", i)
		line(s, role == "Taskman" and "Host and judge an episode: set every score, give the verdicts, heckle from the sidelines." or "Be the assistant: watch any contestant and flag rule-breakers for the Taskman.", 1)
		if perks[role] then
			local on = passes["volunteer" .. role]
			local t = Theme.button({ Size = UDim2.fromOffset(260, 34), TextSize = 15, Text = on and ("Volunteering as " .. role .. " (on)") or ("Volunteer as " .. role), BackgroundColor3 = on and Theme.Green or Theme.Navy, LayoutOrder = 2, Parent = s })
			t.Activated:Connect(function()
				Net.Request:FireServer("SetVolunteer", { role = role, on = not on })
			end)
		else
			line(s, "Unlocked by the " .. tostring(Config.Perks[role]) .. " pass.", 2, Theme.Gold)
		end
	end
	local s = section("NOBODY VOLUNTEERS?", 10)
	line(s, "Then the AI Taskman judges and the AI Pip keeps watch.", 1)
end

local function partyTab()
	if not party then
		local s = section("PARTIES", 1)
		line(s, "Start a party, invite friends in this server, then take everyone to a private game. Friends only.", 1)
		local b = Theme.button({ Size = UDim2.fromOffset(180, 38), Text = "START A PARTY", LayoutOrder = 2, Parent = s })
		b.Activated:Connect(function()
			Net.Request:FireServer("PartyCreate")
		end)
		return
	end
	local p = party
	local s = section(p.leaderName .. "'s PARTY (" .. #p.members .. "/" .. (p.maxSize or 6) .. ")", 1)
	for i, m in p.members do
		local r = buttonRow(s, i)
		label({ Size = UDim2.fromOffset(230, 34), TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, Text = m.name .. (m.userId == p.leaderId and "  (leader)" or ""), Parent = r })
		if p.isLeader and m.userId ~= player.UserId then
			local k = Theme.button({ Size = UDim2.fromOffset(70, 30), Text = "KICK", TextSize = 13, BackgroundColor3 = Theme.Navy, Parent = r })
			k.Activated:Connect(function()
				Net.Request:FireServer("PartyKick", m.userId)
			end)
		end
	end
	local controls = buttonRow(s, 50)
	local leave = Theme.button({ Size = UDim2.fromOffset(110, 34), Text = "LEAVE", TextSize = 15, BackgroundColor3 = Theme.Navy, Parent = controls })
	leave.Activated:Connect(function()
		Net.Request:FireServer("PartyLeave")
	end)
	if p.isLeader then
		local start = Theme.button({ Size = UDim2.fromOffset(200, 34), Text = "START PRIVATE GAME", TextSize = 15, BackgroundColor3 = Theme.Green, Parent = controls })
		start.Activated:Connect(function()
			Net.Request:FireServer("PartyStart")
		end)

		-- Invite friends who are in this server
		local inv = section("INVITE FRIENDS", 2)
		local any = false
		for _, other in Players:GetPlayers() do
			if other ~= player and isFriend(other) then
				local already = false
				for _, m in p.members do
					if m.userId == other.UserId then
						already = true
					end
				end
				if not already then
					any = true
					local r = buttonRow(inv, other.UserId % 1000 + 1)
					label({ Size = UDim2.fromOffset(230, 34), TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, Text = other.DisplayName, Parent = r })
					local b = Theme.button({ Size = UDim2.fromOffset(90, 30), Text = "INVITE", TextSize = 13, Parent = r })
					b.Activated:Connect(function()
						Net.Request:FireServer("PartyInvite", other.UserId)
						b.Text = "SENT"
					end)
				end
			end
		end
		if not any then
			line(inv, "None of your friends are in this server right now. Use Roblox's invite button to bring them here first.", 1)
		end

		-- Settings
		local set = section("GAME SETTINGS", 3)
		local settings = table.clone(p.settings or {})
		local maxTasks = p.canCustomize and 10 or 5
		local count = settings.taskCount or 5
		local cRow = buttonRow(set, 1)
		label({ Size = UDim2.fromOffset(150, 34), TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, Text = "Tasks per episode:", Parent = cRow })
		local minus = Theme.button({ Size = UDim2.fromOffset(34, 34), Text = "-", BackgroundColor3 = Theme.Navy, Parent = cRow })
		label({ Size = UDim2.fromOffset(40, 34), Font = Theme.Title, TextSize = 20, Text = tostring(count), Parent = cRow })
		local plus = Theme.button({ Size = UDim2.fromOffset(34, 34), Text = "+", BackgroundColor3 = Theme.Navy, Parent = cRow })
		local function push()
			Net.Request:FireServer("PartySettings", settings)
		end
		minus.Activated:Connect(function()
			settings.taskCount = math.max(3, count - 1)
			push()
		end)
		plus.Activated:Connect(function()
			settings.taskCount = math.min(maxTasks, count + 1)
			push()
		end)
		if p.canCustomize then
			for i, role in { "taskman", "pip" } do
				local r = buttonRow(set, 1 + i)
				label({ Size = UDim2.fromOffset(150, 34), TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, Text = role == "taskman" and "Taskman:" or "Pip:", Parent = r })
				local options = { { "Volunteers", nil }, { "AI", "ai" } }
				for _, m in p.members do
					table.insert(options, { m.name, m.userId })
				end
				local currentValue = settings[role]
				local idx = 1
				for j, o in options do
					if o[2] == currentValue then
						idx = j
					end
				end
				local pick = Theme.button({ Size = UDim2.fromOffset(200, 34), TextSize = 15, Text = options[idx][1] .. "  \u{25BC}", BackgroundColor3 = Theme.Navy, Parent = r })
				pick.Activated:Connect(function()
					local nextIdx = idx % #options + 1
					settings[role] = options[nextIdx][2]
					push()
				end)
			end
			local picked = settings.tasks or {}
			local tRow = buttonRow(set, 5)
			label({ Size = UDim2.fromOffset(250, 34), TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, Text = #picked > 0 and (#picked .. " task(s) picked") or "Tasks: random", Parent = tRow })
			local choose = Theme.button({ Size = UDim2.fromOffset(150, 34), TextSize = 15, Text = "PICK TASKS", BackgroundColor3 = Theme.Gold, TextColor3 = Theme.Navy, Parent = tRow })
			choose.Activated:Connect(function()
				tab = "Tasks"
				if not catalog then
					Net.Request:FireServer("Catalog")
				end
				render()
			end)
		else
			line(set, "Want to choose the Taskman, Pip and the exact tasks? The party leader needs the " .. tostring(Config.Perks.CustomGame) .. " pass (or STAR).", 10)
		end
	end
end

local function tasksTab()
	if not party or not party.isLeader then
		tab = "Party"
		render()
		return
	end
	local settings = table.clone(party.settings or {})
	local picked = table.clone(settings.tasks or {})
	local top = section("PICK UP TO 10 TASKS (" .. #picked .. " picked)", 0)
	local r = buttonRow(top, 1)
	local back = Theme.button({ Size = UDim2.fromOffset(100, 34), Text = "BACK", TextSize = 15, BackgroundColor3 = Theme.Navy, Parent = r })
	back.Activated:Connect(function()
		tab = "Party"
		render()
	end)
	local clear = Theme.button({ Size = UDim2.fromOffset(160, 34), Text = "CLEAR (RANDOM)", TextSize = 15, BackgroundColor3 = Theme.Navy, Parent = r })
	clear.Activated:Connect(function()
		settings.tasks = nil
		Net.Request:FireServer("PartySettings", settings)
	end)
	if not catalog then
		line(top, "Loading the task list...", 2)
		return
	end
	for i, t in catalog do
		local on = table.find(picked, t.id) ~= nil
		local b = Theme.button({ Size = UDim2.new(1, -8, 0, 32), TextSize = 14, Font = Theme.Body, TextXAlignment = Enum.TextXAlignment.Left, Text = (on and "  \u{2713} " or "     ") .. t.title .. "   (" .. t.kind .. (t.judged and ", judged" or "") .. ")", BackgroundColor3 = on and Theme.Green or Theme.PanelLight, LayoutOrder = 10 + i, Parent = body })
		b.Activated:Connect(function()
			local idx = table.find(picked, t.id)
			if idx then
				table.remove(picked, idx)
			elseif #picked < 10 then
				table.insert(picked, t.id)
			end
			settings.tasks = picked
			Net.Request:FireServer("PartySettings", settings)
		end)
	end
end

local function envelopesLine(order: number)
	local profile = passes.profile or {}
	local s = section("\u{2709} " .. tostring(profile.envelopes or 0) .. " ENVELOPES", order)
	line(s, string.format("Earn Envelopes by playing: %d per point, +%d for winning a task, +%d for finding a hidden note, +%d for winning an episode.", Config.EnvelopeRewards.perPoint, Config.EnvelopeRewards.taskWin, Config.EnvelopeRewards.clueFound, Config.EnvelopeRewards.episodeWin), 1)
end

local function passCards(order: number)
	local owned = passes.owned or {}
	for i, info in Config.PassInfo do
		local s = section(string.format("%s  -  R$%d", info.name, info.price), order + i)
		for j, perk in info.perks do
			line(s, "\u{2022} " .. perk, j, Theme.White)
		end
		if owned[info.key] then
			line(s, "OWNED", 20, Theme.Green)
		else
			local buy = Theme.button({ Size = UDim2.fromOffset(160, 34), TextSize = 15, Text = "GET PASS", BackgroundColor3 = Theme.Gold, TextColor3 = Theme.Navy, LayoutOrder = 20, Parent = s })
			buy.Activated:Connect(function()
				Net.Request:FireServer("BuyPass", info.key)
			end)
		end
	end
end

local function perksSettings(order: number)
	local owned = passes.owned or {}
	local cos = (passes.profile or {}).cosmetics or {}
	if owned.VIP then
		local s = section("YOUR STUDIO SEAT", order)
		line(s, "Pick your armchair in the studio barn (if two VIPs want the same seat, first come first served).", 1)
		local grid = make("Frame", { Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, LayoutOrder = 2, Parent = s }, { Theme.list(4, true) })
		for seat = 0, 6 do
			local on = (cos.seat or 0) == seat
			local b = Theme.button({ Size = UDim2.fromOffset(seat == 0 and 80 or 44, 34), TextSize = 15, Text = seat == 0 and "ANY" or tostring(seat), BackgroundColor3 = on and Theme.Gold or Theme.Navy, TextColor3 = on and Theme.Navy or Theme.White, Parent = grid })
			b.Activated:Connect(function()
				Net.Request:FireServer("SetSeat", seat > 0 and seat or nil)
			end)
		end
		line(s, "Seat color:", 3)
		local colors = make("Frame", { Size = UDim2.new(1, 0, 0, 74), BackgroundTransparency = 1, LayoutOrder = 4, Parent = s }, { make("UIGridLayout", { CellSize = UDim2.fromOffset(44, 34), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })
		if owned.Gold then
			local on = cos.seatColor == nil or cos.seatColor == "gold"
			local g = make("TextButton", { Text = "GOLD", Font = Theme.Bold, TextSize = 11, BackgroundColor3 = Theme.Gold, BorderColor3 = Theme.White, BorderSizePixel = on and 3 or 0, LayoutOrder = 0, Parent = colors })
			g.Activated:Connect(function()
				Net.Request:FireServer("SetSeatColor", "gold")
			end)
		end
		for i, c in Config.SeatColors do
			local b = make("TextButton", { Text = "", BackgroundColor3 = c.color, BorderColor3 = Theme.White, BorderSizePixel = cos.seatColor == i and 3 or 0, LayoutOrder = i, Parent = colors })
			b.Activated:Connect(function()
				Net.Request:FireServer("SetSeatColor", i)
			end)
		end
	end
	if owned.CustomOutfit then
		local s = section("CUSTOM OUTFIT", order + 1)
		local on = cos.ownOutfit ~= false
		line(s, "Wear your own avatar's clothes instead of the outfit wardrobe hands you. (Everyone plays on the standard body so tasks stay fair.)", 1)
		local t = Theme.button({ Size = UDim2.fromOffset(260, 34), TextSize = 15, Text = on and "Wear my own outfit: ON" or "Wear my own outfit: OFF", BackgroundColor3 = on and Theme.Green or Theme.Navy, LayoutOrder = 2, Parent = s })
		t.Activated:Connect(function()
			Net.Request:FireServer("SetOutfit", not on)
		end)
	end
end

local KIND_TITLES = { hat = "HATS", trail = "TRAILS", pet = "PETS", chair = "STUDIO CHAIRS" }

local function itemShop(order: number)
	local profile = passes.profile or {}
	local ownedItems = {}
	for _, id in profile.items or {} do
		ownedItems[id] = true
	end
	local cos = profile.cosmetics or {}
	for k, kind in { "hat", "trail", "pet", "chair" } do
		local s = section(KIND_TITLES[kind], order + k)
		local grid = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1, Parent = s }, { make("UIGridLayout", { CellSize = UDim2.fromOffset(240, 40), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })
		local none = Theme.button({ Text = "None", TextSize = 14, BackgroundColor3 = (cos[kind] or "none") == "none" and Theme.Gold or Theme.Navy, TextColor3 = (cos[kind] or "none") == "none" and Theme.Navy or Theme.White, LayoutOrder = 0, Parent = grid })
		none.Activated:Connect(function()
			Net.Request:FireServer("Equip", { kind = kind, id = "none" })
		end)
		local n = 0
		for _, item in Config.ShopItems do
			if item.kind == kind then
				n += 1
				local have = ownedItems[item.id]
				local wearing = cos[kind] == item.id
				local text
				if wearing then
					text = item.name .. "  (wearing)"
				elseif have then
					text = "Equip " .. item.name
				elseif item.season then
					text = item.name .. "  (Season Pass)"
				else
					text = string.format("%s  \u{2709}%d", item.name, item.price)
				end
				local b = Theme.button({ Text = text, TextSize = 13, Font = Theme.Body, BackgroundColor3 = wearing and Theme.Gold or have and Theme.Green or Theme.PanelLight, TextColor3 = wearing and Theme.Navy or Theme.White, LayoutOrder = n, Parent = grid })
				b.Activated:Connect(function()
					if have then
						Net.Request:FireServer("Equip", { kind = kind, id = item.id })
					elseif not item.season then
						Net.Request:FireServer("BuyItem", item.id)
					else
						Net.Request:FireServer("BuyPass", "Season")
					end
				end)
			end
		end
	end
end

local function shopTab()
	envelopesLine(1)
	perksSettings(2)
	itemShop(10)
	passCards(20)
	line(section("SEASON: " .. string.upper(Config.Season.name), 40), "Season items come with the Season Pass, and you keep them after the season ends. STAR PASS unlocks every season forever.", 1)
end

local STAT_NAMES = {
	{ "wins", "Game wins" },
	{ "taskWins", "Task wins" },
	{ "points", "Lifetime points" },
	{ "tasksPlayed", "Tasks played" },
	{ "episodes", "Episodes played" },
	{ "clues", "Hidden notes found" },
	{ "hosted", "Episodes hosted as Taskman" },
}

local function statsTab()
	local nav = buttonRow(body, 0)
	for _, v in { { "me", "MY STATS" }, { "top", "TOP PLAYERS" }, { "records", "TASK RECORDS" } } do
		local on = statsView == v[1]
		local b = Theme.button({ Size = UDim2.fromOffset(150, 34), TextSize = 14, Text = v[2], BackgroundColor3 = on and Theme.Gold or Theme.Navy, TextColor3 = on and Theme.Navy or Theme.White, Parent = nav })
		b.Activated:Connect(function()
			statsView = v[1]
			render()
		end)
	end
	if not stats then
		line(section("LOADING", 1), "Fetching the leaderboards...", 1)
		return
	end
	local data = stats
	if statsView == "me" then
		local s = section(string.upper(player.DisplayName) .. "'S STATS", 1)
		for i, kv in STAT_NAMES do
			local r = buttonRow(s, i)
			label({ Size = UDim2.fromOffset(300, 30), TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, Text = kv[2], Parent = r })
			label({ Size = UDim2.fromOffset(150, 30), Font = Theme.Title, TextSize = 20, TextColor3 = Theme.Gold, TextXAlignment = Enum.TextXAlignment.Right, Text = tostring(data.me[kv[1]] or 0), Parent = r })
		end
		local records = 0
		for _, t in data.records or {} do
			if t.mine then
				records += 1
			end
		end
		line(s, string.format("House records held: %d", records), 20, Theme.Gold)
		line(s, "Stats count in episodes with at least " .. Config.StatsMinContestants .. " contestants.", 21)
	elseif statsView == "top" then
		for i, b in data.boards or {} do
			local s = section(b.title, i)
			if #b.rows == 0 then
				line(s, "Nobody yet. It could be you.", 1)
			end
			for j, r in b.rows do
				local me = r.userId == player.UserId
				label({ Size = UDim2.new(1, 0, 0, 22), TextSize = 15, TextColor3 = me and Theme.Gold or Theme.White, TextXAlignment = Enum.TextXAlignment.Left, Text = string.format("%d.  %s  -  %d", j, r.name, r.value), LayoutOrder = j, Parent = s })
			end
		end
	else
		if taskTop then
			local s = section("TOP 10: " .. string.upper(taskTop.title), 1)
			if #taskTop.rows == 0 then
				line(s, "No results yet.", 1)
			end
			for j, r in taskTop.rows do
				label({ Size = UDim2.new(1, 0, 0, 22), TextSize = 15, TextColor3 = r.me and Theme.Gold or Theme.White, TextXAlignment = Enum.TextXAlignment.Left, Text = string.format("%d.  %s  -  %s", r.place, r.name, r.value), LayoutOrder = j, Parent = s })
			end
		end
		local s = section("HOUSE RECORDS", 2)
		line(s, "Best result ever on every measured task. Press a task to see its top 10.", 1)
		for i, t in data.records or {} do
			local text = t.title .. "   " .. (t.record and ("Record: " .. t.record .. " by " .. t.holder .. (t.mine and " (you!)" or "")) or "No record yet") .. (t.pb and ("   |   Your best: " .. t.pb) or "")
			local b = Theme.button({ Size = UDim2.new(1, 0, 0, 30), TextSize = 13, Font = Theme.Body, TextXAlignment = Enum.TextXAlignment.Left, Text = "  " .. text, BackgroundColor3 = t.mine and Color3.fromRGB(90, 72, 30) or Theme.PanelLight, LayoutOrder = 10 + i, Parent = s })
			b.Activated:Connect(function()
				Net.Request:FireServer("TaskTop", t.id)
			end)
		end
	end
end

local function helpTab()
	local s = section("HOW TO PLAY", 1)
	line(s, "Each episode: four tasks you play ON YOUR OWN at the house or off site (they're filmed), then the PRIZE TASK live in the studio, the tapes, and a LIVE final task. Read every task card carefully: everything you need to know is on it.", 1, Theme.White)
	line(s, "Some cards have something written on the back. FLIP THE CARD. Some tasks have notes hidden under tables, behind the sofa, in the mailbox... Look around before you rush off.", 2, Theme.White)
	line(s, "Prize task: type what you \"brought in\". Every item on the Taskman's secret board is worth 1 to 100; anything else is worth nothing. In the studio everyone's replays are shown one person at a time, then the Taskman (a player, or the AI) awards 5, 4, 3, 2 or 1 points. Most points at the end wins the crown.", 3, Theme.White)
	local c = section("CONTROLS", 2)
	line(c, "E: pick up / use     F: drop     1: equip throwables, then click to throw     K: hold to kick\nPaint, write, guess and build with the panel on your screen.", 1, Theme.White)
end

render = function()
	Theme.clear(body, true)
	for name, b in tabButtons do
		b.TextColor3 = name == tab and Theme.Cream or Theme.Muted
		local u = b:FindFirstChild("Underline")
		if u then
			u.Visible = name == tab
		end
	end
	if tab == "Roles" then
		rolesTab()
	elseif tab == "Party" then
		partyTab()
	elseif tab == "Tasks" then
		tasksTab()
	elseif tab == "Shop" then
		shopTab()
	elseif tab == "Stats" then
		statsTab()
	else
		helpTab()
	end
end

function Lobby.init(screen: ScreenGui)
	gui = screen
	-- Menu button: a brass-edged plate with the monogram
	local toggle = Theme.button({ Name = "MenuButton", Position = UDim2.fromOffset(12, 70), Size = UDim2.fromOffset(156, 42), Text = "", BackgroundColor3 = Theme.Panel, Parent = gui })
	toggle:FindFirstChildOfClass("UIStroke").Color = Theme.Gold
	toggle:FindFirstChildOfClass("UIStroke").Transparency = 0.3
	Theme.monogram(toggle, 28, { Position = UDim2.new(0, 7, 0.5, 0) })
	label({ Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -48, 1, 0), Font = Theme.Title, TextSize = 19, TextColor3 = Theme.Cream, TextXAlignment = Enum.TextXAlignment.Left, Text = "TASKGAMES", Parent = toggle })
	local content
	menu, content = Theme.panel(gui, "Menu", UDim2.fromOffset(600, 600), "TASKGAMES")
	-- Tabs: text with a brass underline under the open one
	local tabs = make("Frame", { Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, Parent = content }, { Theme.list(2, true) })
	Theme.rule(content, UDim2.fromOffset(0, 36), UDim2.new(1, 0, 0, 1), Theme.Line, 0.2)
	for i, name in { "Roles", "Shop", "Party", "Stats", "Help" } do
		local b = make("TextButton", { Size = UDim2.new(0.2, -2, 1, 0), BackgroundTransparency = 1, AutoButtonColor = false, Font = Theme.Title, TextSize = 17, TextColor3 = Theme.Muted, Text = string.upper(name), LayoutOrder = i, Parent = tabs })
		make("Frame", { Name = "Underline", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.new(0.7, 0, 0, 3), BackgroundColor3 = Theme.Gold, BorderSizePixel = 0, Visible = false, Parent = b })
		tabButtons[name] = b
		b.Activated:Connect(function()
			tab = name
			if name == "Stats" then
				Net.Request:FireServer("Leaderboards")
			end
			render()
		end)
	end
	local close = Theme.ghostButton({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, -62), Size = UDim2.fromOffset(34, 30), Text = "X", TextSize = 16, Parent = content })
	close.Activated:Connect(function()
		menu.Visible = false
	end)
	body = make("ScrollingFrame", { Position = UDim2.fromOffset(0, 48), Size = UDim2.new(1, 0, 1, -48), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = Theme.Gold, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = content }, { Theme.list(8) })
	toggle.Activated:Connect(function()
		if menu.Visible then
			menu.Visible = false
		else
			render()
			Theme.pop(menu)
		end
	end)

	invitePopup = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 90), Size = UDim2.fromOffset(400, 116), BackgroundColor3 = Theme.Panel, Visible = false, Parent = gui }, { Theme.corner(5), Theme.stroke(Theme.Gold, 1, 0.3), Theme.pad(12) })
	Theme.surface(invitePopup, { corner = 5, hairline = false })
end

function Lobby.passes(data: { [string]: any })
	passes = data
	if menu.Visible then
		render()
	end
end

function Lobby.party(data: { [string]: any }?)
	-- "no party" arrives as nil (or an empty table after the event router's default)
	party = (data and data.members) and data or nil
	if menu.Visible then
		render()
	end
end

function Lobby.leaderboards(data: { [string]: any })
	stats = data
	if menu.Visible and tab == "Stats" then
		render()
	end
end

function Lobby.taskTop(data: { [string]: any })
	taskTop = data
	if menu.Visible and tab == "Stats" then
		render()
	end
end

function Lobby.catalog(data: { [string]: any })
	catalog = data.tasks
	table.sort(catalog :: any, function(a, b)
		return a.title < b.title
	end)
	if menu.Visible then
		render()
	end
end

function Lobby.invite(data: { [string]: any })
	Theme.clear(invitePopup, true)
	label({ Size = UDim2.new(1, 0, 0, 44), TextSize = 16, Text = data.leaderName .. " invited you to their party!", Parent = invitePopup })
	local yes = Theme.button({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(0.5, -4, 0, 40), Text = "JOIN", BackgroundColor3 = Theme.Green, Parent = invitePopup })
	local no = Theme.button({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.new(0.5, -4, 0, 40), Text = "NO THANKS", BackgroundColor3 = Theme.Navy, Parent = invitePopup })
	yes.Activated:Connect(function()
		Net.Request:FireServer("PartyAccept", data.leaderId)
		invitePopup.Visible = false
	end)
	no.Activated:Connect(function()
		Net.Request:FireServer("PartyDecline", data.leaderId)
		invitePopup.Visible = false
	end)
	Theme.pop(invitePopup)
	task.delay(data.seconds or 60, function()
		invitePopup.Visible = false
	end)
end

return Lobby
