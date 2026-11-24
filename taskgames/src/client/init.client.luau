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

function handlers.TimeUp()
	Hud.splash("TIME!", 1.6, 90)
	Hud.hint("")
	Studio.setTaskRunning(false)
end

function handlers.Present(d)
	Card.hide()
	Studio.present(d)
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

-- VIP chat tag (works with the default TextChatService chat)
local TextChatService = game:GetService("TextChatService")
TextChatService.OnIncomingMessage = function(message)
	local props = Instance.new("TextChatMessageProperties")
	local source = message.TextSource
	local sender = source and Players:GetPlayerByUserId(source.UserId)
	if sender and sender:GetAttribute("VIP") then
		props.PrefixText = "<font color='#E6B946'>[VIP]</font> " .. message.PrefixText
	end
	return props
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
