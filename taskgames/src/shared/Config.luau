--!strict
-- Every tunable setting for Taskgames lives here.

local Config = {}

Config.GameName = "TASKGAMES"
Config.HostName = "The Taskman"
Config.AssistantName = "Pip"

---------------------------------------------------------------------------
-- Gamepasses. Create these on the Roblox Creator Dashboard
-- (Creations > your experience > Monetization > Passes) and paste the IDs.
-- 0 = not set up yet; nobody owns it (except in Studio, see below).
---------------------------------------------------------------------------
Config.GamePasses = {
	Taskman = 0, -- lets you volunteer to host and judge an episode
	Pip = 0, -- lets you volunteer to be the assistant
	CustomGame = 0, -- party leaders can pick the Taskman/Pip and the task list
}

-- In Studio every pass counts as owned, so you can test every role.
Config.StudioOwnsAllPasses = true

---------------------------------------------------------------------------
-- Episodes
---------------------------------------------------------------------------
Config.MinContestants = 1 -- raise to 2+ for live servers
Config.MaxContestants = 5 -- extra players watch from the studio audience
Config.TasksPerEpisode = 5
Config.IntermissionSeconds = 25
Config.CardReadSeconds = 12 -- time to read the card before the clock starts
Config.CountdownSeconds = 3
Config.ResultsSeconds = 10
Config.EpisodeEndSeconds = 14
Config.HostJudgingSeconds = 90 -- a human Taskman gets this long per task, then the AI fills in

-- Points by finishing place. Anyone further down who still finished gets the
-- last value. Disqualified or did-not-finish = 0.
Config.Points = { 5, 4, 3, 2, 1 }

---------------------------------------------------------------------------
-- AI judge
---------------------------------------------------------------------------
Config.AIJudge = {
	-- Optional: let Claude judge written answers. Needs:
	--   * Game Settings > Security > Allow HTTP Requests = ON
	--   * a secret named below added under Creator Dashboard > Secrets
	--     (scoped to api.anthropic.com)
	-- Leave false to use the built-in heuristic judge for everything.
	UseClaude = false,
	SecretName = "anthropic_api_key",
	Model = "claude-opus-5-5",
	Effort = "low",
	TimeoutSeconds = 25,
}

---------------------------------------------------------------------------
-- Parties / private games
---------------------------------------------------------------------------
Config.MaxPartySize = 6
Config.PartyInviteSeconds = 60

---------------------------------------------------------------------------
-- Data
---------------------------------------------------------------------------
Config.DataStoreName = "Taskgames_v1"
Config.PartyMemoryMap = "TaskgamesParties_v1"

return Config
