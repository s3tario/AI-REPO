-- Studio screens: entry presentations, results, final standings, the human
-- Taskman's judging panel, and the role/spectator tools used during tasks.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage:WaitForChild("Shared").Net)
local Theme = require(script.Parent.Theme)
local EntryView = require(script.Parent.EntryView)

local make, label = Theme.make, Theme.label
local player = Players.LocalPlayer

local Studio = {}

local gui: ScreenGui
local present: Frame
local presentTitle: TextLabel
local presentView: Frame
local results: Frame
local resultsTitle: TextLabel
local resultsList: ScrollingFrame
local resultsFooter: TextLabel
local judge: Frame
local judgeContent: Frame
local judgeTitle: TextLabel
local tools: Frame
local toolsContent: Frame
local resultsToken = 0
local episode: { [string]: any } = {}
local taskRunning = false
local spectating: number = 0

local function ordinal(n: number?): string
	if not n then
		return "-"
	end
	local s = "th"
	if n % 100 < 11 or n % 100 > 13 then
		s = ({ "st", "nd", "rd" })[n % 10] or "th"
	end
	return n .. s
end

-- One scoreboard row: place block, name and detail, points in a recessed box.
local function row(parent: Instance, order: number, place: number?, name: string, detail: string, right: string, highlight: boolean)
	local first = place == 1
	local f = make("Frame", { Size = UDim2.new(1, -8, 0, 52), BackgroundColor3 = highlight and Color3.fromRGB(58, 48, 34) or Theme.PanelLight, BackgroundTransparency = 0.1, LayoutOrder = order, Parent = parent }, {
		Theme.corner(3),
		Theme.stroke(first and Theme.Gold or Theme.Line, 1, first and 0.2 or 0.5),
	})
	local block = make("Frame", { Size = UDim2.new(0, 54, 1, 0), BackgroundColor3 = first and Theme.Gold or Color3.fromRGB(28, 27, 36), Parent = f }, { Theme.corner(3) })
	label({ Size = UDim2.fromScale(1, 1), Font = Theme.Title, TextSize = 22, TextColor3 = first and Theme.Ink or Theme.Cream, Text = ordinal(place), Parent = block })
	label({ Position = UDim2.fromOffset(66, 5), Size = UDim2.new(1, -170, 0, 22), Font = Theme.Title, TextSize = 19, TextColor3 = Theme.Cream, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, Text = string.upper(name), Parent = f })
	label({ Position = UDim2.fromOffset(66, 28), Size = UDim2.new(1, -170, 0, 18), TextSize = 13, TextColor3 = Theme.Muted, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, Text = detail, Parent = f })
	local box = make("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(88, 36), BackgroundColor3 = Color3.fromRGB(12, 12, 16), Parent = f }, { Theme.corner(3), Theme.stroke(Theme.Gold, 1, 0.55) })
	label({ Size = UDim2.fromScale(1, 1), Font = Theme.Mono, TextSize = 18, TextColor3 = Theme.Gold, Text = right, Parent = box })
end

local function showResults(seconds: number)
	resultsToken += 1
	local token = resultsToken
	Theme.pop(results)
	task.delay(seconds, function()
		if token == resultsToken then
			results.Visible = false
		end
	end)
end

---------------------------------------------------------------------------
-- Role tools (Taskman shout, Pip flags) and spectating for non-contestants
---------------------------------------------------------------------------

local function isContestant(): boolean
	for _, c in episode.contestants or {} do
		if c.userId == player.UserId then
			return true
		end
	end
	return false
end

local function spectate(index: number)
	local list = episode.contestants or {}
	if #list == 0 then
		return
	end
	spectating = ((index - 1) % #list) + 1
	local target = Players:GetPlayerByUserId(list[spectating].userId)
	local h = target and target.Character and target.Character:FindFirstChildOfClass("Humanoid")
	if h then
		workspace.CurrentCamera.CameraSubject = h
	end
end

local function stopSpectating()
	spectating = 0
	local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if h then
		workspace.CurrentCamera.CameraSubject = h
	end
end

local function renderTools()
	Theme.clear(toolsContent, true)
	local isTaskman = episode.taskman and episode.taskman.userId == player.UserId
	local isPip = episode.pip and episode.pip.userId == player.UserId
	if not taskRunning or isContestant() or not episode.contestants then
		tools.Visible = false
		stopSpectating()
		return
	end
	tools.Visible = true
	label({ Size = UDim2.new(1, 0, 0, 20), Font = Theme.Title, TextSize = 16, TextColor3 = Theme.Gold, Text = isTaskman and "YOU ARE THE TASKMAN" or isPip and "YOU ARE PIP" or "SPECTATING", LayoutOrder = 0, Parent = toolsContent })
	local nav = make("Frame", { Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, LayoutOrder = 1, Parent = toolsContent }, { Theme.list(4, true) })
	local prev = Theme.button({ Size = UDim2.fromOffset(40, 30), Text = "<", BackgroundColor3 = Theme.Navy, Parent = nav })
	local who = label({ Size = UDim2.fromOffset(150, 30), TextSize = 14, Text = spectating > 0 and episode.contestants[spectating].name or "Watching: you", Parent = nav })
	local nxt = Theme.button({ Size = UDim2.fromOffset(40, 30), Text = ">", BackgroundColor3 = Theme.Navy, Parent = nav })
	prev.Activated:Connect(function()
		spectate(spectating <= 1 and #episode.contestants or spectating - 1)
		who.Text = episode.contestants[spectating].name
	end)
	nxt.Activated:Connect(function()
		spectate(spectating + 1)
		who.Text = episode.contestants[spectating].name
	end)
	local me = Theme.button({ Size = UDim2.new(1, 0, 0, 28), Text = "STOP WATCHING", TextSize = 13, BackgroundColor3 = Theme.PanelLight, LayoutOrder = 2, Parent = toolsContent })
	me.Activated:Connect(function()
		stopSpectating()
		who.Text = "Watching: you"
	end)
	if isTaskman then
		local box = make("TextBox", { Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = Theme.Cream, TextColor3 = Theme.Ink, Font = Theme.Body, TextSize = 14, ClearTextOnFocus = true, PlaceholderText = "Say something to everyone...", Text = "", LayoutOrder = 3, Parent = toolsContent }, { Theme.corner(6) })
		box.FocusLost:Connect(function(enter)
			if enter and box.Text ~= "" then
				Net.Request:FireServer("TaskmanShout", box.Text)
				box.Text = ""
			end
		end)
	end
	if isPip then
		label({ Size = UDim2.new(1, 0, 0, 18), TextSize = 13, TextColor3 = Theme.Muted, Text = "Flag a rule-breaker for the Taskman:", LayoutOrder = 3, Parent = toolsContent })
		for i, c in episode.contestants do
			local line = make("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, LayoutOrder = 3 + i, Parent = toolsContent })
			local box = make("TextBox", { Size = UDim2.new(1, -70, 1, 0), BackgroundColor3 = Theme.Cream, TextColor3 = Theme.Ink, TextSize = 13, Font = Theme.Body, ClearTextOnFocus = false, PlaceholderText = c.name .. ": what happened?", Text = "", Parent = line }, { Theme.corner(6) })
			local flag = Theme.button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(64, 30), Text = "FLAG", TextSize = 13, Parent = line })
			flag.Activated:Connect(function()
				if box.Text ~= "" then
					Net.Request:FireServer("PipFlag", { userId = c.userId, note = box.Text })
					box.Text = ""
				end
			end)
		end
	end
end

---------------------------------------------------------------------------

function Studio.init(screen: ScreenGui)
	gui = screen
	local content
	present, content, presentTitle = Theme.panel(gui, "Present", UDim2.fromOffset(560, 520), "")
	presentView = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = content })

	results, content, resultsTitle = Theme.panel(gui, "Results", UDim2.fromOffset(600, 540), "")
	resultsList = make("ScrollingFrame", { Size = UDim2.new(1, 0, 1, -100), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = Theme.Gold, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = content }, { Theme.list(6) })
	-- Footer: the clue reveal, set in typewriter on a strip of card stock
	local slip = make("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, -8, 0, 88), BackgroundColor3 = Theme.Cream, ClipsDescendants = true, Parent = content }, { Theme.corner(2) })
	Theme.texture(slip, Theme.Textures.Paper, { stretch = true })
	resultsFooter = label({ Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 1, -16), Font = Theme.Type, TextSize = 14, TextColor3 = Theme.Ink, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = "", Parent = slip })

	judge, judgeContent, judgeTitle = Theme.panel(gui, "Judge", UDim2.fromOffset(760, 560), "JUDGE")

	tools = make("Frame", { Name = "RoleTools", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 70), Size = UDim2.fromOffset(260, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Theme.Panel, BackgroundTransparency = 0.05, Visible = false, Parent = gui }, { Theme.corner(4), Theme.stroke(Theme.Gold, 1, 0.4), Theme.pad(12) })
	toolsContent = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = tools }, { Theme.list(6) })
end

function Studio.setEpisode(data: { [string]: any })
	episode = data or {}
	renderTools()
end

function Studio.setTaskRunning(on: boolean)
	taskRunning = on
	renderTools()
end

function Studio.present(data: { [string]: any })
	if data.close then
		present.Visible = false
		return
	end
	results.Visible = false
	presentTitle.Text = string.upper(data.name .. "'s entry")
	EntryView.render(presentView, data.entry)
	Theme.pop(present)
end

function Studio.results(data: { [string]: any })
	present.Visible = false
	Theme.clear(resultsList, true)
	resultsTitle.Text = string.upper(data.title or "Results")
	for i, r in data.rows or {} do
		local name = r.name .. (r.foundClue and "  (found the note)" or "")
		row(resultsList, i, r.place, name, r.valueText or "", (r.points > 0 and "+" or "") .. r.points .. " pts", r.userId == player.UserId or r.record == true)
	end
	local footer = {}
	if data.back and data.back ~= "" then
		table.insert(footer, "On the back of the card: " .. data.back)
	end
	if data.hidden and data.hidden ~= "" then
		table.insert(footer, "The hidden note said: " .. data.hidden)
	end
	resultsFooter.Text = #footer > 0 and table.concat(footer, "\n") or "No clues this time. All the information was on the card."
	showResults(data.seconds or 10)
end

function Studio.episodeEnd(data: { [string]: any })
	Theme.clear(resultsList, true)
	resultsTitle.Text = "FINAL STANDINGS"
	for i, r in data.rows or {} do
		local champ = table.find(data.champions or {}, r.name) ~= nil
		row(resultsList, i, r.place, (champ and "\u{1F451} " or "") .. r.name, champ and "Taskgames champion" or "", r.points .. " pts", r.name == player.DisplayName)
	end
	resultsFooter.Text = "Lifetime wins are on the leaderboard. The crown stays on until someone takes it."
	showResults(data.seconds or 12)
end

-- The human Taskman's judging panel.
function Studio.judgePanel(data: { [string]: any })
	if data.close then
		judge.Visible = false
		return
	end
	Theme.clear(judgeContent)
	judgeTitle.Text = string.upper("Judge: " .. (data.title or ""))
	local scroll = make("ScrollingFrame", { Size = UDim2.new(1, 0, 1, -100), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = judgeContent }, { Theme.list(8) })
	local picks: { [string]: number } = {}
	for i, r in data.rows or {} do
		local height = r.entry and 150 or 74
		local f = make("Frame", { Size = UDim2.new(1, -10, 0, height), BackgroundColor3 = Theme.PanelLight, LayoutOrder = i, Parent = scroll }, { Theme.corner(3), Theme.stroke(Theme.Line, 1, 0.4), Theme.pad(8) })
		local left = r.entry and 140 or 0
		if r.entry then
			local view = make("Frame", { Size = UDim2.fromOffset(130, 130), BackgroundTransparency = 1, ClipsDescendants = true, Parent = f })
			EntryView.render(view, r.entry)
			for _, d in view:GetDescendants() do
				if d:IsA("TextLabel") then
					d.TextSize = 12
				end
			end
		end
		label({ Position = UDim2.fromOffset(left, 0), Size = UDim2.new(1, -left - 250, 0, 22), Font = Theme.Title, TextSize = 19, TextColor3 = Theme.Cream, TextXAlignment = Enum.TextXAlignment.Left, Text = string.upper(r.name), Parent = f })
		local detail = r.valueText or ""
		if r.flags then
			detail ..= "\nPip flagged: " .. table.concat(r.flags, "; ")
		end
		label({ Position = UDim2.fromOffset(left, 24), Size = UDim2.new(1, -left - 250, 1, -24), TextSize = 13, TextColor3 = Theme.Muted, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = detail, Parent = f })
		local pts = make("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(240, 36), BackgroundTransparency = 1, Parent = f }, { Theme.list(4, true) })
		local buttons = {}
		local key = tostring(r.userId)
		picks[key] = r.suggested or 0
		for p = 0, 5 do
			local b = make("TextButton", { Size = UDim2.fromOffset(36, 36), Text = tostring(p), Font = Theme.Mono, TextSize = 18, AutoButtonColor = false, BackgroundColor3 = Theme.Navy, TextColor3 = Theme.White, LayoutOrder = p, Parent = pts }, { Theme.corner(3), Theme.stroke(Theme.Gold, 1, 0.6) })
			buttons[p] = b
			b.Activated:Connect(function()
				picks[key] = p
				for q, o in buttons do
					o.BackgroundColor3 = q == p and Theme.Gold or Theme.Navy
					o.TextColor3 = q == p and Theme.Navy or Theme.White
				end
			end)
		end
		local s = buttons[picks[key]]
		if s then
			s.BackgroundColor3 = Theme.Gold
			s.TextColor3 = Theme.Navy
		end
	end
	local verdict = make("TextBox", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -48), Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = Theme.Cream, TextColor3 = Theme.Ink, Font = Theme.Type, TextSize = 16, ClearTextOnFocus = false, PlaceholderText = "Your verdict (optional): say something cutting but kind...", Text = "", Parent = judgeContent }, { Theme.corner(2), Theme.stroke(Theme.GoldDeep, 1, 0.3), Theme.pad(6) })
	label({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, -200, 0, 40), TextSize = 13, TextColor3 = Theme.Muted, TextXAlignment = Enum.TextXAlignment.Left, Text = "Suggested points are pre-selected. You have " .. tostring(data.seconds or 90) .. " seconds.", Parent = judgeContent })
	local send = Theme.button({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.fromOffset(190, 40), Text = "AWARD POINTS", Parent = judgeContent })
	send.Activated:Connect(function()
		Net.Request:FireServer("JudgeSubmit", { points = picks, verdict = verdict.Text })
		judge.Visible = false
	end)
	Theme.pop(judge)
end

return Studio
