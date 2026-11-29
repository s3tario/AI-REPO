-- The wardrobe department. Every contestant is put in a game-designed outfit
-- for the episode. There are no characters: everyone keeps their own name,
-- it's just clothes, chosen so avatars behave the same in every task.
--
-- Dressing replaces the whole avatar description:
--   * standard blocky body, standard proportions (no giant, tiny or
--     oddly-shaped bodies that clip through props or doorways)
--   * no player accessories, layered clothing, emotes or animation packs
--   * the outfit's catalog shirt, pants, hair and accessories
--   * the player's own skin tone and classic face are kept
-- Custom Outfit owners keep their own clothes and accessories, but their
-- body is still normalised.

local Avatars = require(script.Parent.Avatars)

local Wardrobe = {}

export type Outfit = { id: string, name: string, shirt: string, pants: string, hair: string?, acc: { string } }

Wardrobe.List = {
	{ id = "sunday_best", name = "Sunday Best", shirt = "grey_suit", pants = "grey_suit", hair = "stylish_brown", acc = { "blue_tie" } },
	{ id = "weekend_plaid", name = "Weekend Plaid", shirt = "blue_plaid", pants = "jeans", hair = "brown", acc = { "red_cap" } },
	{ id = "gig_night", name = "Gig Night", shirt = "guitar_black_jacket", pants = "black_jeans", hair = "black_spiky", acc = {} },
	{ id = "beach_day", name = "Beach Day", shirt = "teal", pants = "jean_shorts", hair = "straw_hat", acc = { "sunglasses" } },
	{ id = "garden_club", name = "Garden Club", shirt = "green_jersey", pants = "black_slacks", hair = "sun_hat_brown", acc = {} },
	{ id = "denim_hoodie", name = "Denim & Hoodie", shirt = "denim_hoodie", pants = "black_jeans_white_shoes", hair = "trecky", acc = { "headphones" } },
	{ id = "starburst", name = "Starburst", shirt = "pastel_gray_jacket", pants = "beautiful_you_jeans", hair = "lavender_updo", acc = {} },
	{ id = "road_trip", name = "Road Trip", shirt = "motorcycle", pants = "black_jeans", hair = "scene", acc = { "sunglasses" } },
	{ id = "varsity", name = "Varsity", shirt = "roblox_jacket", pants = "black_jeans_white_shoes", hair = "down_to_earth", acc = {} },
	{ id = "purple_pop", name = "Purple Pop", shirt = "purple_teal", pants = "white_skirt", hair = "true_blue", acc = {} },
	{ id = "art_school", name = "Art School", shirt = "striped_denim", pants = "dark_green_jeans", hair = "messy", acc = { "red_beret" } },
	{ id = "white_tie", name = "White Tie", shirt = "white_suit", pants = "white_suit", hair = "charming_fellow", acc = { "bow_tie" } },
	{ id = "ranch_hand", name = "Ranch Hand", shirt = "blue_plaid", pants = "jeans", hair = "brown", acc = { "cowboy_hat" } },
	{ id = "stage_crew", name = "Stage Crew", shirt = "guitar_black_jacket", pants = "jeans", hair = "pal", acc = { "headphones" } },
	{ id = "library_day", name = "Library Day", shirt = "pastel_gray_jacket", pants = "black_slacks", hair = "brown_charmer", acc = { "nerd_glasses" } },
	{ id = "game_day", name = "Game Day", shirt = "green_jersey", pants = "jeans", hair = "down_to_earth", acc = { "red_cap" } },
	{ id = "coffee_run", name = "Coffee Run", shirt = "striped_denim", pants = "black_slacks", hair = "stylish_brown", acc = { "horn_rimmed" } },
	{ id = "summer_fete", name = "Summer Fete", shirt = "teal", pants = "white_skirt", hair = "sun_hat_brown", acc = { "jade_necklace" } },
	{ id = "night_out", name = "Night Out", shirt = "white_suit", pants = "black_slacks", hair = "black_spiky", acc = { "sunglasses" } },
	{ id = "easy_sunday", name = "Easy Sunday", shirt = "denim_hoodie", pants = "jean_shorts", hair = "true_blue", acc = {} },
} :: { Outfit }

Wardrobe.ById = {} :: { [string]: Outfit }
for _, o in Wardrobe.List do
	Wardrobe.ById[o.id] = o
end

local BODY_FIELDS = { "Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg" }
local SCALE_FIELDS = { "HeightScale", "WidthScale", "DepthScale", "HeadScale", "ProportionScale", "BodyTypeScale" }
local ANIM_FIELDS = { "IdleAnimation", "WalkAnimation", "RunAnimation", "JumpAnimation", "FallAnimation", "ClimbAnimation", "SwimAnimation" }
local COLOR_FIELDS = { "HeadColor", "TorsoColor", "LeftArmColor", "RightArmColor", "LeftLegColor", "RightLegColor" }

-- Standard body and proportions, default animations.
local function normalise(d: HumanoidDescription)
	local fresh = Instance.new("HumanoidDescription")
	for _, f in BODY_FIELDS do
		(d :: any)[f] = 0
	end
	for _, f in SCALE_FIELDS do
		(d :: any)[f] = (fresh :: any)[f]
	end
	for _, f in ANIM_FIELDS do
		(d :: any)[f] = 0
	end
	fresh:Destroy()
end

local function current(humanoid: Humanoid): HumanoidDescription?
	local ok, d = pcall(function()
		return humanoid:GetAppliedDescription()
	end)
	return ok and d or nil
end

-- The description an outfit puts on this player.
function Wardrobe.describe(outfit: Outfit, own: HumanoidDescription?): HumanoidDescription
	local d = Avatars.describe({ shirt = outfit.shirt, pants = outfit.pants, hair = outfit.hair, acc = outfit.acc })
	if own then
		for _, f in COLOR_FIELDS do
			(d :: any)[f] = (own :: any)[f]
		end
		-- classic (decal) faces only; animated faces belong to custom heads
		if own.Head == 0 and own.Face ~= 0 then
			d.Face = own.Face
		end
	end
	normalise(d)
	return d
end

local function waitForAppearance(player: Player)
	if player:HasAppearanceLoaded() then
		return
	end
	local loaded = false
	local conn = player.CharacterAppearanceLoaded:Connect(function()
		loaded = true
	end)
	local t0 = os.clock()
	while not loaded and os.clock() - t0 < 5 do
		task.wait(0.1)
	end
	conn:Disconnect()
end

-- Put `player` in `outfit`. With keepOutfit (Custom Outfit pass) their own
-- clothes stay on and only the body is normalised.
function Wardrobe.dress(player: Player, outfit: Outfit, keepOutfit: boolean): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return false
	end
	humanoid.DisplayName = player.DisplayName
	waitForAppearance(player)
	if not humanoid.Parent then
		return false
	end
	local own = current(humanoid)
	local d
	if keepOutfit then
		if not own then
			return false
		end
		d = own:Clone()
		normalise(d)
	else
		d = Wardrobe.describe(outfit, own)
	end
	for attempt = 1, 3 do
		local ok = pcall(function()
			humanoid:ApplyDescription(d)
		end)
		if ok then
			character:SetAttribute("Outfit", outfit.id)
			return true
		end
		task.wait(0.5 * attempt)
	end
	warn("[Taskgames] Couldn't dress " .. player.Name .. " in " .. outfit.name)
	return false
end

-- Hand out a different outfit to each player. Returns player -> outfit.
function Wardrobe.deal(players: { Player }, rng: Random?): { [Player]: Outfit }
	local r = rng or Random.new()
	local pool = table.clone(Wardrobe.List)
	for i = #pool, 2, -1 do
		local j = r:NextInteger(1, i)
		pool[i], pool[j] = pool[j], pool[i]
	end
	local dealt = {}
	for i, p in players do
		local o = pool[(i - 1) % #pool + 1]
		dealt[p] = o
		p:SetAttribute("OutfitId", o.id)
	end
	return dealt
end

-- Re-dress after a respawn, if the player has an outfit this episode.
function Wardrobe.reapply(player: Player)
	local id = player:GetAttribute("OutfitId")
	local o = id and Wardrobe.ById[id]
	if o then
		task.spawn(Wardrobe.dress, player, o, player:GetAttribute("KeepOutfit") == true)
	end
end

-- End of episode: give the player their own avatar back.
function Wardrobe.release(player: Player)
	if player:GetAttribute("OutfitId") then
		player:SetAttribute("OutfitId", nil)
		pcall(function()
			player:LoadCharacter()
		end)
	end
end

return Wardrobe
