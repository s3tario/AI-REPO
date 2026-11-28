--!strict
-- Roblox asset IDs used by Taskgames. Every ID here was checked against the
-- Roblox catalog / Creator Store (name, creator, on sale) when it was added.
--
-- MATERIAL PACKS (free, from the Creator Store) give the house, grass and
-- studio high-resolution PBR textures. The Roblox-made pack loads on its own.
-- The others are from verified creators: open each link once while logged in
-- as the experience owner and press "Get" so InsertService is allowed to
-- load it. If a pack can't load, the game just keeps Roblox's default material.
--   https://create.roblox.com/store/asset/<id>

local Assets = {}

Assets.MaterialPacks = {
	-- Listed in priority order: the first pack to provide a base material wins.
	{ id = 11392874817, name = "2k Realistic Grass PBR Material", creator = "AndiArbeitlol" },
	{ id = 11417133447, name = "PBR-Main (Bricks/Concrete Pack)", creator = "mo2409" },
	{ id = 12838171529, name = "Realistic Wood Plank", creator = "BLTStylish" },
	{ id = 12015644368, name = "Wall Plaster Material", creator = "MaxBaxPamparapa" },
	{ id = 12790045445, name = "Asphalt Material Variant", creator = "TheECOMaster" },
	{ id = 10321967278, name = "Marble Tile PBR Material", creator = "N_ckD" },
	{ id = 10841357434, name = "Realistic Material Variants - Duvall Drive", creator = "Roblox" },
}

-- Variants whose names contain any of these are not used as overrides
-- (puddles and wallpaper would look odd on a whole material).
Assets.SkipVariants = { "Puddle", "Wallpaper", "Stainless", "Wet" }

-- Avatar items (HumanoidDescription). Classic shirts/pants and accessories.
Assets.Hair = {
	brown_charmer = 376548738, -- Brown Charmer Hair (Roblox)
	lavender_updo = 451220849, -- Lavender Updo (Roblox)
	true_blue = 451221329, -- True Blue Hair (Roblox)
	pal = 63690008, -- Pal Hair, ginger (Roblox)
	black_spiky = 16630147, -- Beautiful Hair for Beautiful People, black (Roblox)
	brown = 62234425, -- Brown Hair (Roblox)
	stylish_brown = 62743701, -- Stylish Brown Hair (Roblox)
	messy = 26658141, -- Messy Hair (Roblox)
	charming_fellow = 83013207, -- Charming Brown-haired Fellow (Roblox)
	scene = 323476364, -- Brown Scene Hair (Roblox)
	trecky = 32278814, -- Trecky Hair, dark brown (Roblox)
	down_to_earth = 1772336109, -- Down to Earth Hair (Roblox)
	sun_hat_brown = 236398736, -- Sun Hat & Brown Hair (Roblox)
	straw_hat = 236398519, -- Beach Day Straw Hat and Hair (Roblox)
}

Assets.Shirts = {
	grey_suit = 6554200369, -- Grey Suit w/ Black Vest [+] (TIX Clothing +)
	white_suit = 6553589977, -- White Suit w/ Black Vest [+] (TIX Clothing +)
	blue_plaid = 398635081, -- Blue Plaid Shirt (Roblox)
	teal = 382537702, -- Teal Shirt (Roblox)
	striped_denim = 144076436, -- Grey Striped Shirt with Denim Jacket (Roblox)
	green_jersey = 382538059, -- Green Jersey (Roblox)
	denim_hoodie = 398633584, -- Denim Jacket with White Hoodie (Roblox)
	guitar_black_jacket = 382538295, -- Guitar Tee with Black Jacket (Roblox)
	pastel_gray_jacket = 398634295, -- Pastel Starburst Top with Gray Jacket (Roblox)
	purple_teal = 4047886060, -- Purple and Teal Top (Roblox)
	motorcycle = 144076358, -- Blue and Black Motorcycle Shirt (Roblox)
	roblox_jacket = 607785314, -- ROBLOX Jacket (Roblox)
}

Assets.Pants = {
	grey_suit = 6555797786, -- Grey Suit w/ Black Vest [-] (TIX Clothing +)
	white_suit = 6555794614, -- White Suit 'n' Black Vest [-] (TIX Clothing +)
	black_slacks = 129459077, -- Black Slacks (Roblox)
	jeans = 129458426, -- Jeans (Roblox)
	dark_green_jeans = 144076760, -- Dark Green Jeans (Roblox)
	black_jeans = 382537569, -- Black Jeans (Roblox)
	beautiful_you_jeans = 398634487, -- Beautiful You Jeans (Roblox)
	jean_shorts = 382537806, -- Jean Shorts (Roblox)
	black_jeans_white_shoes = 398633812, -- Black Jeans with White Shoes (Roblox)
	white_skirt = 6788903446, -- White Skirt with Socks (Valentier)
}

Assets.Accessories = {
	nerd_glasses = { id = 11884330, kind = "Face" }, -- Nerd Glasses (Roblox)
	reading_glasses = { id = 4197739997, kind = "Face" }, -- Reading Glasses (WhoToTrus)
	horn_rimmed = { id = 22151904, kind = "Face" }, -- Horn Rimmed Glasses (Roblox)
	sunglasses = { id = 51245241, kind = "Face" }, -- Sleek Sunglasses (Roblox)
	white_mustache = { id = 4435441139, kind = "Face" }, -- Monopolist Mustache (maplestick)
	beard = { id = 158066137, kind = "Face" }, -- Andrew's Beard (Roblox)
	bow_tie = { id = 4602807964, kind = "Neck" }, -- Black Bow Tie (WhoToTrus)
	blue_tie = { id = 28503039, kind = "Neck" }, -- Blue Roblox Tie (Roblox)
	jade_necklace = { id = 376527115, kind = "Neck" }, -- Jade Necklace with Shell Pendant (Roblox)
	cowboy_hat = { id = 78033693, kind = "Hat" }, -- Dude Ranch Cowboy Hat (Roblox)
	red_beret = { id = 4623271709, kind = "Hat" }, -- Red Beret (DieSoft)
	red_cap = { id = 48474313, kind = "Hat" }, -- Red Roblox Cap (Roblox)
	headphones = { id = 96079043, kind = "Hat" }, -- Extreme Headphones (Roblox)
	straw_hat = { id = 22023246, kind = "Hat" }, -- Tropical Straw Hat (Roblox)
}

-- Detailed prop models (Creator Store, free, no scripts). They replace the
-- game's built-in part props of the same kind once loaded; until then, or if
-- a model can't load, the built-in version is used. Like the material packs,
-- press "Get" on each once as the experience owner.
Assets.PropModels = {
	duck = 5134201685, -- Rubber Duck (Kenekaise)
	trophy = 1331624495, -- Trophy (Ashbashthesmash)
	gnome = 2002909656, -- Garden Gnome (VERY GOOD: Building Company)
	cone = 8952512774, -- Traffic Cone (TheDiamondjordan)
	teapot = 5685897308, -- Utah teapot (Cheese127)
	barrel = 204351788, -- Wooden Barrel (Yourius)
	crate = 66229919, -- Wooden Crate / Box (DJKK)
	watermelon = 8729248863, -- Watermelon (LDI_P)
	bucket = 468219791, -- Bucket (Iz_0)
}

return Assets
