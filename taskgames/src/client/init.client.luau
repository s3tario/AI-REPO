-- Taskgames client: builds the UI and routes server events to it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage:WaitForChild("Shared").Net)
local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)
local Theme = require(script.UI.Theme)
local Hud = require(script.UI.Hud)
local Card = require(script.UI.Card)
local Inputs = require(script.UI.Inputs)
local Studio = require(script.UI.Studio)
local Lobby = require(script.UI.Lobby)
local Controls = require(script.UI.Controls)
local Transitions = require(script.UI.Transitions)
local Replay = require(script.UI.Replay)

local player = Players.LocalPlayer

local gui = Theme.make("ScreenGui", {
	Name = "TaskgamesUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})

Hud.init(gui)
Card.init(gui)
Inputs.init(gui)
Studio.init(gui)
Lobby.init(gui)
Controls.init(gui)
Replay.init(gui)
-- Transitions sit above everything, edge to edge
Transitions.init(Theme.make("ScreenGui", {
	Name = "TaskgamesTransitions",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 10,
	Parent = player:WaitForChild("PlayerGui"),
}))

local episode: { [string]: any } = {}

local function updateRoleBadge()
	local id = player.UserId
	if episode.taskman and episode.taskman.userId == id then
		Hud.role("You are tonight's TASKMAN")
	elseif episode.pip and episode.pip.userId == id then
		Hud.role("You are tonight's PIP")
	elseif episode.contestants then
		local playing = false
		for _, c in episode.contestants do
			if c.userId == id then
				playing = true
			end
		end
		Hud.role(playing and "" or "You're in the studio audience this episode")
	else
		Hud.role("")
	end
end

local handlers = {}

function handlers.Status(d)
	Hud.status(d.text or "", d.endsAt, d.hideTimer)
end

function handlers.Toast(d)
	Hud.toast(d.text or "")
end

function handlers.HostSays(d)
	Hud.speak(d.speaker or Config.HostName, d.text or "")
end

function handlers.Episode(d)
	episode = d or {}
	Studio.setEpisode(episode)
	updateRoleBadge()
end

function handlers.TaskCard(d)
	Card.show(d)
end

function handlers.ClueFound(d)
	Card.addNote(d.text or "", d.where or "somewhere")
	Hud.toast("You found a hidden note " .. (d.where or "") .. "! It's pinned under your task card.", Color3.fromRGB(255, 220, 120))
end

function handlers.TaskHud(d)
	Hud.hint(d.text or "")
end

function handlers.TaskInput(d)
	Inputs.handle(d)
end

function handlers.Countdown(d)
	if d.n > 0 then
		Hud.splash(tostring(d.n), 0.9)
	else
		Hud.splash("GO!", 1)
		Studio.setTaskRunning(true)
	end
end

function handlers.Transition(d)
	Transitions.play(d)
end

function handlers.TimeUp()
	Transitions.play({ kind = "timeup", seconds = 0.6 })
	Hud.splash("TIME!", 1.6, 90)
	Hud.hint("")
	Studio.setTaskRunning(false)
end

function handlers.Present(d)
	Card.hide()
	Studio.present(d)
end

function handlers.Replay(d)
	Card.hide()
	Replay.play(d)
end

function handlers.PrizeReveal(d)
	Card.hide()
	Replay.prize(d)
end

function handlers.Solo(d)
	Replay.solo(d)
end

function handlers.Results(d)
	Card.hide()
	Studio.results(d)
end

function handlers.EpisodeEnd(d)
	Studio.episodeEnd(d)
	if d.champions and #d.champions > 0 then
		Hud.splash(table.concat(d.champions, " & ") .. " WINS!", 3.5, 60)
	end
end

function handlers.JudgePanel(d)
	Studio.judgePanel(d)
end

function handlers.Passes(d)
	Lobby.passes(d)
end

function handlers.Party(d)
	Lobby.party(d)
end

function handlers.PartyInvite(d)
	Lobby.invite(d)
end

function handlers.Catalog(d)
	Lobby.catalog(d)
end

function handlers.Leaderboards(d)
	Lobby.leaderboards(d)
end

function handlers.TaskTop(d)
	Lobby.taskTop(d)
end

function handlers.Record(d)
	Hud.splash("NEW HOUSE RECORD!", 2.5, 64)
	Hud.toast(d.text or "", Color3.fromRGB(255, 215, 90))
end

-- Pass chat tags (default TextChatService chat). The server sets ChatTag.
local TextChatService = game:GetService("TextChatService")
TextChatService.OnIncomingMessage = function(message)
	local props = Instance.new("TextChatMessageProperties")
	local source = message.TextSource
	local sender = source and Players:GetPlayerByUserId(source.UserId)
	local tag = sender and sender:GetAttribute("ChatTag")
	if tag == "STAR" then
		props.PrefixText = "<font color='#E6B946'>[\u{2B50} STAR] " .. message.PrefixText .. "</font>"
	elseif tag == "GOLD" then
		props.PrefixText = "<font color='#E6B946'>[GOLD] " .. message.PrefixText .. "</font>"
	elseif tag == "VIP" then
		props.PrefixText = "\u{1F451} " .. message.PrefixText
	end
	return props
end

-- "Tonight's contestants": the line-up and what wardrobe put everyone in.
local castPanel, castContent = Theme.panel(gui, "Cast", UDim2.fromOffset(520, 440), "Tonight's contestants")
local castList = Theme.make("ScrollingFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = Theme.Gold, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = castContent }, { Theme.list(6) })

function handlers.Cast(d)
	Theme.clear(castList, true)
	for i, c in d.cast or {} do
		local me = c.userId == player.UserId
		local row = Theme.make("Frame", { Size = UDim2.new(1, -8, 0, 50), BackgroundColor3 = me and Color3.fromRGB(58, 48, 34) or Theme.PanelLight, BackgroundTransparency = 0.1, LayoutOrder = i, Parent = castList }, { Theme.corner(3), Theme.stroke(me and Theme.Gold or Theme.Line, 1, me and 0.2 or 0.5) })
		local num = Theme.make("Frame", { Size = UDim2.new(0, 44, 1, 0), BackgroundColor3 = Color3.fromRGB(28, 27, 36), Parent = row }, { Theme.corner(3) })
		Theme.label({ Size = UDim2.fromScale(1, 1), Font = Theme.Mono, TextSize = 20, TextColor3 = Theme.Gold, Text = string.format("%02d", i), Parent = num })
		Theme.label({ Position = UDim2.fromOffset(56, 5), Size = UDim2.new(1, -66, 0, 22), Font = Theme.Title, TextSize = 20, TextColor3 = Theme.Cream, TextXAlignment = Enum.TextXAlignment.Left, Text = string.upper(c.player) .. (me and "  (YOU)" or ""), Parent = row })
		Theme.label({ Position = UDim2.fromOffset(56, 28), Size = UDim2.new(1, -66, 0, 16), TextSize = 13, TextColor3 = Theme.Muted, TextXAlignment = Enum.TextXAlignment.Left, Text = c.ownOutfit and "Wearing their own outfit" or ("Wardrobe: " .. (c.outfit or "studio outfit")), Parent = row })
		if me and not c.ownOutfit and c.outfit then
			Hud.toast("Wardrobe has dressed you in: " .. c.outfit)
		end
	end
	Theme.pop(castPanel)
	task.delay(9, function()
		castPanel.Visible = false
	end)
end

Net.GameEvent.OnClientEvent:Connect(function(kind: string, data)
	local h = handlers[kind]
	if h then
		local ok, err = pcall(h, data or {})
		if not ok then
			warn("[Taskgames] UI error in", kind, err)
		end
	end
end)

Net.Request:FireServer("Hello")
