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
	VIP = 0,
	Season = 0,
	Gold = 0,
	Star = 0,
	CustomOutfit = 0,
}

-- What each pass gives, shown in the SHOP tab. Prices are set on the
-- Creator Dashboard; the numbers here are only for display.
-- Passes stack: STAR includes GOLD, GOLD includes VIP. STAR also includes the
-- Season Pass (every season) and Custom Outfit.
Config.PassInfo = {
	{ key = "VIP", name = "VIP", price = 400, perks = { "Choose your seat in the studio", "Custom seat color", "5,000 Envelopes", "\u{1F451} crown tag in chat" } },
	{ key = "Season", name = "Season Pass", price = 250, perks = { "This season's cool chairs", "This season's hats, trail and pet" } },
	{ key = "Gold", name = "GOLD PASS", price = 1000, perks = { "Everything in VIP", "Golden throne in the studio", "GOLD tag in chat", "Gold name" } },
	{ key = "Star", name = "STAR PASS", price = 5000, perks = { "Everything in GOLD PASS", "STAR tag in chat", "Unlocks everything forever: every shop item, every season, Custom Outfit and Custom Games" } },
	{ key = "CustomOutfit", name = "Custom Outfit", price = 200, perks = { "Play in your own avatar's clothes instead of your random character's" } },
}

-- Who may do what. "free" = anyone; otherwise the pass that unlocks it
-- (owning a higher pass counts: STAR > GOLD > VIP).
Config.Perks = {
	Taskman = "free", -- volunteer to host and judge
	Pip = "free", -- volunteer to be the assistant
	CustomGame = "Gold", -- party leader picks the Taskman, Pip and tasks
}

---------------------------------------------------------------------------
-- Envelopes: the in-game currency, spent in the shop
---------------------------------------------------------------------------
Config.VipEnvelopes = 5000 -- one-time gift for VIP (and GOLD/STAR) owners
Config.EnvelopeRewards = {
	perPoint = 10, -- every task point you earn
	taskWin = 25,
	episodePlayed = 50,
	episodeWin = 200,
	clueFound = 15,
}

-- The current season. Season items are only available with the Season Pass
-- (or STAR). When you start a new season, change the id and add new items:
-- players keep any season item they already unlocked.
Config.Season = { id = "S1", name = "Porch Season" }

-- Shop items. `price` = Envelopes; `season` = Season Pass item (no price).
--   kind "hat"   -> hat id built in Systems/Cosmetics
--   kind "chair" -> studio chair style built in World/Studio
--   kind "trail", "pet"
Config.ShopItems = {
	{ id = "hat_cap", kind = "hat", look = "cap", name = "Ball Cap", price = 400 },
	{ id = "hat_party", kind = "hat", look = "party", name = "Party Hat", price = 500 },
	{ id = "hat_chef", kind = "hat", look = "chef", name = "Chef's Hat", price = 700 },
	{ id = "hat_cowboy", kind = "hat", look = "cowboy", name = "Cowboy Hat", price = 900 },
	{ id = "hat_top_hat", kind = "hat", look = "top_hat", name = "Top Hat", price = 1200 },
	{ id = "trail_gold", kind = "trail", look = "gold", name = "Gold Sparkle Trail", price = 1500 },
	{ id = "pet_minipip", kind = "pet", look = "pip", name = "Mini Pip", price = 2500 },
	{ id = "chair_recliner", kind = "chair", look = "recliner", name = "Leather Recliner", price = 3000 },
	-- Porch Season (Season Pass)
	{ id = "hat_propeller", kind = "hat", look = "propeller", name = "Propeller Beanie", season = "S1" },
	{ id = "trail_rainbow", kind = "trail", look = "rainbow", name = "Rainbow Trail", season = "S1" },
	{ id = "pet_goldpip", kind = "pet", look = "goldpip", name = "Golden Pip", season = "S1" },
	{ id = "chair_rocking", kind = "chair", look = "rocking", name = "Porch Rocker", season = "S1" },
	{ id = "chair_lawn", kind = "chair", look = "lawn", name = "Striped Lawn Chair", season = "S1" },
	{ id = "chair_hay", kind = "chair", look = "hay", name = "Hay Bale Seat", season = "S1" },
	{ id = "chair_beanbag", kind = "chair", look = "beanbag", name = "Beanbag", season = "S1" },
}

-- VIP seat colors (GOLD adds "Gold").
Config.SeatColors = {
	{ name = "Navy", color = Color3.fromRGB(40, 70, 110) },
	{ name = "Forest", color = Color3.fromRGB(50, 100, 70) },
	{ name = "Plum", color = Color3.fromRGB(120, 60, 100) },
	{ name = "Mustard", color = Color3.fromRGB(190, 150, 40) },
	{ name = "Cherry", color = Color3.fromRGB(170, 35, 45) },
	{ name = "Charcoal", color = Color3.fromRGB(60, 60, 64) },
	{ name = "Sky", color = Color3.fromRGB(110, 170, 220) },
	{ name = "Bubblegum", color = Color3.fromRGB(240, 140, 190) },
	{ name = "Mint", color = Color3.fromRGB(140, 220, 180) },
	{ name = "Snow", color = Color3.fromRGB(240, 240, 240) },
}

-- Lifetime stats (task wins, points...) only count in episodes with at least
-- this many contestants, so nobody can farm them alone in a private game.
Config.StatsMinContestants = 2

-- In Studio every pass counts as owned, so you can test everything.
Config.StudioOwnsAllPasses = true

---------------------------------------------------------------------------
-- Episodes
---------------------------------------------------------------------------
Config.MinContestants = 1 -- raise to 2+ for live servers
Config.MaxContestants = 5 -- extra players watch from the studio audience
Config.TasksPerEpisode = 4 -- field tasks (played solo, filmed); plus the prize task and a live final
Config.PrizeSeconds = 40 -- time to type what you "brought in"
Config.PrizeRevealSeconds = 4 -- each contestant's item and its value on the big screen
Config.ReplaySeconds = 9 -- each contestant's tape is sped up to fit this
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
