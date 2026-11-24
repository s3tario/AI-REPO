--!strict
-- Tunable settings for Absurd Assignments.

local Config = {}

Config.GameName = "ABSURD ASSIGNMENTS"
Config.HostName = "The Assessor"
Config.AssistantName = "Pip"

-- Players needed before an episode starts. 1 lets you test solo in Studio.
Config.MinPlayers = 1

Config.IntermissionSeconds = 20
Config.TasksPerEpisode = 4
Config.BriefingSeconds = 8 -- how long the assignment scroll is read out before the task starts
Config.CountdownSeconds = 3
Config.ResultsSeconds = 9
Config.EpisodeEndSeconds = 12

-- Merits handed out by finishing place. Anyone below the table who still
-- finished gets ParticipationMerits; a no-show gets nothing.
Config.PlaceMerits = { 10, 7, 5, 3 }
Config.ParticipationMerits = 1

-- The Assessor is capricious: chance per task of a random "whim" bonus.
Config.WhimChance = 0.45
Config.WhimMerits = 2

-- World layout
Config.LobbyOrigin = Vector3.new(0, 0, 0)
Config.ArenaOrigin = Vector3.new(0, 0, 1200)

-- DataStore used to remember lifetime episode wins.
Config.DataStoreName = "AbsurdAssignments_v1"

return Config
