-- The cast. At the start of every episode each contestant is dealt one of
-- these 20 characters at random (no two the same), like drawing a suspect in
-- a murder-mystery board game. You're shown by the character's name all
-- episode and dressed in their look. Custom Outfit owners keep their own
-- clothes but still play as the character.

local Kit = require(script.Parent.Parent.Kit)
local Avatars = require(script.Parent.Avatars)

local Characters = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

-- Skin tones
local S1, S2, S3, S4, S5, S6 = rgb(255, 224, 196), rgb(241, 194, 160), rgb(224, 172, 128), rgb(198, 134, 88), rgb(141, 85, 54), rgb(96, 58, 38)
-- Hair colours
local BLACK, BROWN, AUBURN, BLONDE, RED, GREY, WHITE = rgb(30, 26, 24), rgb(95, 60, 35), rgb(140, 60, 35), rgb(235, 200, 120), rgb(190, 75, 40), rgb(150, 150, 150), rgb(235, 235, 235)

-- look fields:
--   skin, hair = { style, color }, shirt, pants, shoes, sleeves = "long"|"short",
--   legs = "pants"|"shorts"|"dress"|"skirt", extras = { ... }, accent (extra colour)
-- hair styles: short, slick, side_part, bob, long, ponytail, pigtails, bun,
--   beehive, curly, spiky, buzz, bald
-- extras: glasses, sunglasses, mustache, beard, bowtie, tie, earrings, pearls,
--   headphones, chain, bandana, headband, cap, trucker, cowboy, beret, wide_hat,
--   beanie, overalls, stripes, blazer
Characters.List = {
	{ id = "william_scott", name = "William Scott", blurb = "Retired dentist. Very calm. Suspiciously calm.",
		avatar = { shirt = "grey_suit", pants = "black_slacks", hair = "stylish_brown", acc = { "horn_rimmed", "blue_tie" } }, look = { skin = S2, hair = { "side_part", BROWN }, shirt = rgb(35, 50, 90), pants = rgb(200, 180, 140), shoes = rgb(70, 45, 30), sleeves = "long", extras = {  }, accent = rgb(170, 40, 45) } },
	{ id = "jake_turner", name = "Jake Turner", blurb = "Builds decks. Has opinions about decks.",
		avatar = { shirt = "blue_plaid", pants = "jeans", hair = "brown", acc = { "red_cap", "beard" } }, look = { skin = S3, hair = { "short", BROWN }, shirt = rgb(170, 40, 40), pants = rgb(60, 85, 130), shoes = rgb(110, 75, 40), sleeves = "long", extras = {  }, accent = rgb(240, 240, 240) } },
	{ id = "angela_black", name = "Angela Black", blurb = "Mystery novelist. Writing about you right now.",
		avatar = { shirt = "guitar_black_jacket", pants = "black_jeans", hair = nil, acc = {  } }, look = { skin = S4, hair = { "bob", BLACK }, shirt = rgb(25, 25, 28), pants = rgb(25, 25, 28), shoes = rgb(140, 20, 30), sleeves = "long", extras = { "earrings" }, accent = rgb(230, 185, 70) } },
	{ id = "rosa_martinez", name = "Rosa Martinez", blurb = "Runs the best taco truck in three counties.",
		avatar = { shirt = nil, pants = nil, hair = "straw_hat", acc = { "sunglasses" } }, look = { skin = S3, hair = { "long", BLACK }, shirt = rgb(245, 200, 50), pants = rgb(245, 200, 50), shoes = rgb(240, 240, 240), sleeves = "short", legs = "dress", extras = {  } } },
	{ id = "harold_greene", name = "Harold Greene", blurb = "Grows prize-winning zucchini. Will tell you about them.",
		avatar = { shirt = "green_jersey", pants = "black_slacks", hair = nil, acc = { "white_mustache", "bow_tie" } }, look = { skin = S1, hair = { "bald", GREY }, shirt = rgb(60, 110, 60), pants = rgb(120, 120, 125), shoes = rgb(60, 40, 30), sleeves = "long", extras = {  }, accent = rgb(190, 40, 45) } },
	{ id = "betty_lou_parker", name = "Betty Lou Parker", blurb = "Bake-sale champion, 1987 to present.",
		avatar = { shirt = nil, pants = "white_skirt", hair = nil, acc = { "jade_necklace" } }, look = { skin = S1, hair = { "beehive", BLONDE }, shirt = rgb(245, 150, 190), pants = rgb(250, 250, 250), shoes = rgb(245, 150, 190), sleeves = "long", legs = "skirt", extras = {  } } },
	{ id = "marcus_bell", name = "Marcus Bell", blurb = "Podcaster. Episode 400 is about this.",
		avatar = { shirt = "denim_hoodie", pants = "black_jeans_white_shoes", hair = "trecky", acc = { "headphones" } }, look = { skin = S5, hair = { "short", BLACK }, shirt = rgb(240, 130, 40), pants = rgb(110, 110, 115), shoes = rgb(240, 240, 240), sleeves = "long", extras = {  }, accent = rgb(30, 30, 30) } },
	{ id = "diane_foster", name = "Diane Foster", blurb = "Real-estate agent. Already valued the house.",
		avatar = { shirt = nil, pants = nil, hair = nil, acc = { "reading_glasses" } }, look = { skin = S2, hair = { "bob", AUBURN }, shirt = rgb(110, 60, 150), pants = rgb(110, 60, 150), shoes = rgb(30, 30, 30), sleeves = "long", extras = { "blazer" }, accent = rgb(240, 240, 240) } },
	{ id = "tommy_rivers", name = "Tommy Rivers", blurb = "Surf instructor from a state with no ocean.",
		avatar = { shirt = "teal", pants = "jean_shorts", hair = "pal", acc = { "sunglasses" } }, look = { skin = S2, hair = { "spiky", BLONDE }, shirt = rgb(30, 170, 160), pants = rgb(245, 245, 240), shoes = rgb(200, 160, 110), sleeves = "short", legs = "shorts", extras = {  } } },
	{ id = "evelyn_hart", name = "Evelyn Hart", blurb = "Former lounge singer. Still dressed for it.",
		avatar = { shirt = nil, pants = nil, hair = "sun_hat_brown", acc = { "jade_necklace" } }, look = { skin = S1, hair = { "curly", BROWN }, shirt = rgb(180, 25, 40), pants = rgb(180, 25, 40), shoes = rgb(180, 25, 40), sleeves = "short", legs = "dress", extras = { "pearls" }, accent = rgb(180, 25, 40) } },
	{ id = "frank_mason", name = "Frank Mason", blurb = "Mechanic. Has already looked at Doris.",
		avatar = { shirt = nil, pants = "jeans", hair = nil, acc = { "red_cap", "beard" } }, look = { skin = S3, hair = { "short", BROWN }, shirt = rgb(240, 240, 240), pants = rgb(50, 80, 140), shoes = rgb(90, 60, 35), sleeves = "short", extras = { "overalls" }, accent = rgb(50, 80, 140) } },
	{ id = "grace_kim", name = "Grace Kim", blurb = "Violinist. Practises at 6am. The neighbours know.",
		avatar = { shirt = "purple_teal", pants = nil, hair = nil, acc = {  } }, look = { skin = S1, hair = { "long", BLACK }, shirt = rgb(170, 230, 200), pants = rgb(245, 245, 240), shoes = rgb(250, 250, 250), sleeves = "long", extras = { "headband" }, accent = rgb(240, 120, 150) } },
	{ id = "leo_castillo", name = "Leo Castillo", blurb = "Owns a vintage motorbike. Mentions it.",
		avatar = { shirt = "motorcycle", pants = "black_jeans", hair = "scene", acc = {  } }, look = { skin = S3, hair = { "slick", BLACK }, shirt = rgb(110, 70, 40), pants = rgb(30, 30, 32), shoes = rgb(30, 30, 32), sleeves = "long", extras = { "mustache" } } },
	{ id = "molly_quinn", name = "Molly Quinn", blurb = "Art student. Paints everything orange.",
		avatar = { shirt = "striped_denim", pants = "beautiful_you_jeans", hair = nil, acc = { "red_beret" } }, look = { skin = S1, hair = { "pigtails", RED }, shirt = rgb(60, 140, 80), pants = rgb(70, 100, 160), shoes = rgb(150, 40, 40), sleeves = "short", legs = "skirt", extras = {  }, accent = rgb(150, 40, 40) } },
	{ id = "walter_brooks", name = "Walter Brooks", blurb = "Small-town mayor. Has never lost a ribbon-cutting.",
		avatar = { shirt = "white_suit", pants = "white_suit", hair = nil, acc = { "nerd_glasses", "blue_tie" } }, look = { skin = S4, hair = { "short", WHITE }, shirt = rgb(110, 112, 118), pants = rgb(110, 112, 118), shoes = rgb(30, 30, 30), sleeves = "long", extras = {  }, accent = rgb(180, 30, 40) } },
	{ id = "priya_patel", name = "Priya Patel", blurb = "Pediatrician and undefeated trivia captain.",
		avatar = { shirt = nil, pants = "dark_green_jeans", hair = nil, acc = {  } }, look = { skin = S4, hair = { "ponytail", BLACK }, shirt = rgb(30, 140, 140), pants = rgb(30, 40, 80), shoes = rgb(30, 30, 30), sleeves = "long", extras = { "blazer" }, accent = rgb(240, 240, 240) } },
	{ id = "dwayne_carter", name = "Dwayne Carter", blurb = "High-school football coach. Blows a whistle at birds.",
		avatar = { shirt = "roblox_jacket", pants = "black_jeans_white_shoes", hair = nil, acc = {  } }, look = { skin = S6, hair = { "buzz", BLACK }, shirt = rgb(180, 30, 40), pants = rgb(60, 85, 130), shoes = rgb(240, 240, 240), sleeves = "long", extras = { "chain" }, accent = rgb(240, 240, 240) } },
	{ id = "nora_fitzgerald", name = "Nora Fitzgerald", blurb = "Librarian. Has shushed a thunderstorm.",
		avatar = { shirt = nil, pants = nil, hair = nil, acc = { "reading_glasses", "jade_necklace" } }, look = { skin = S1, hair = { "bun", GREY }, shirt = rgb(190, 170, 220), pants = rgb(100, 40, 90), shoes = rgb(60, 40, 30), sleeves = "long", legs = "skirt", extras = {  } } },
	{ id = "buck_wilson", name = "Buck Wilson", blurb = "Rancher. Says 'well I'll be' a lot.",
		avatar = { shirt = nil, pants = "jeans", hair = nil, acc = { "cowboy_hat" } }, look = { skin = S3, hair = { "short", BROWN }, shirt = rgb(200, 170, 120), pants = rgb(60, 85, 130), shoes = rgb(110, 70, 35), sleeves = "long", extras = { "mustache", "bandana" }, accent = rgb(170, 30, 40) } },
	{ id = "sophie_laurent", name = "Sophie Laurent", blurb = "Pastry chef. Judges your croissant silently.",
		avatar = { shirt = "pastel_gray_jacket", pants = nil, hair = "messy", acc = { "red_beret" } }, look = { skin = S1, hair = { "bob", BLONDE }, shirt = rgb(240, 240, 240), pants = rgb(190, 35, 45), shoes = rgb(30, 30, 30), sleeves = "long", extras = {  }, accent = rgb(30, 40, 90) } },
}

Characters.ById = {}
for _, c in Characters.List do
	Characters.ById[c.id] = c
end

---------------------------------------------------------------------------
-- Dressing a character
---------------------------------------------------------------------------

local SHIRT_PARTS = { UpperTorso = true, Torso = true }
local ARM_UPPER = { LeftUpperArm = true, RightUpperArm = true, ["Left Arm"] = true, ["Right Arm"] = true }
local ARM_LOWER = { LeftLowerArm = true, RightLowerArm = true }
local HANDS = { LeftHand = true, RightHand = true }
local LEG_UPPER = { LeftUpperLeg = true, RightUpperLeg = true, ["Left Leg"] = true, ["Right Leg"] = true }
local LEG_LOWER = { LeftLowerLeg = true, RightLowerLeg = true }
local FEET = { LeftFoot = true, RightFoot = true }

local function isClothing(inst: Instance): boolean
	return inst:IsA("Accessory") or inst:IsA("Shirt") or inst:IsA("Pants") or inst:IsA("ShirtGraphic") or inst:IsA("BodyColors") or inst:IsA("CharacterMesh")
end

local function addPart(model: Model, anchor: BasePart, props: { [string]: any }, offset: CFrame): BasePart
	props.Anchored = false
	props.CanCollide = false
	props.CanTouch = false
	props.CanQuery = false
	props.Massless = true
	props.CFrame = anchor.CFrame * offset
	props.Parent = model
	local p = Kit.part(props)
	Kit.weld(anchor, p)
	return p
end

local function hair(model: Model, head: BasePart, style: string, color: Color3)
	local h = head.Size
	local top = h.Y / 2
	local w, d = h.X * 1.04, h.Z * 1.04
	local function slab(size: Vector3, offset: Vector3)
		return addPart(model, head, { Name = "Hair", Size = size, Color = color, Material = Enum.Material.Sand }, CFrame.new(offset))
	end
	if style == "bald" then
		slab(Vector3.new(0.15, h.Y * 0.35, d * 0.7), Vector3.new(-w / 2, 0.05, 0.1))
		slab(Vector3.new(0.15, h.Y * 0.35, d * 0.7), Vector3.new(w / 2, 0.05, 0.1))
		slab(Vector3.new(w, h.Y * 0.35, 0.15), Vector3.new(0, 0.05, d / 2))
		return
	end
	if style == "buzz" then
		slab(Vector3.new(w, 0.12, d), Vector3.new(0, top + 0.02, 0))
		return
	end
	-- crown of the head for every other style
	local crown = (style == "spiky" or style == "beehive" or style == "curly") and 0.2 or 0.28
	slab(Vector3.new(w, crown, d), Vector3.new(0, top + crown / 2 - 0.05, 0))
	slab(Vector3.new(w, h.Y * 0.45, 0.18), Vector3.new(0, top - h.Y * 0.2, d / 2))
	if style ~= "slick" and style ~= "short" and style ~= "side_part" and style ~= "spiky" then
		slab(Vector3.new(0.18, h.Y * 0.45, d), Vector3.new(-w / 2, top - h.Y * 0.2, 0))
		slab(Vector3.new(0.18, h.Y * 0.45, d), Vector3.new(w / 2, top - h.Y * 0.2, 0))
	end
	if style == "side_part" then
		slab(Vector3.new(w * 0.6, 0.18, d * 0.3), Vector3.new(w * 0.15, top + 0.1, -d * 0.35))
	elseif style == "slick" then
		addPart(model, head, { Name = "Hair", Size = Vector3.new(w, 0.12, d), Color = color, Material = Enum.Material.Glass, Reflectance = 0.15 }, CFrame.new(0, top + 0.15, 0))
	elseif style == "bob" then
		slab(Vector3.new(w + 0.1, h.Y * 0.75, 0.25), Vector3.new(0, top - h.Y * 0.4, d / 2))
		slab(Vector3.new(0.25, h.Y * 0.75, d), Vector3.new(-w / 2 - 0.05, top - h.Y * 0.4, 0.05))
		slab(Vector3.new(0.25, h.Y * 0.75, d), Vector3.new(w / 2 + 0.05, top - h.Y * 0.4, 0.05))
		slab(Vector3.new(w, 0.2, d * 0.35), Vector3.new(0, top - 0.05, -d * 0.35))
	elseif style == "long" then
		slab(Vector3.new(w + 0.1, h.Y * 1.9, 0.3), Vector3.new(0, top - h.Y * 0.9, d / 2 + 0.05))
		slab(Vector3.new(0.25, h.Y * 1.2, d * 0.6), Vector3.new(-w / 2 - 0.05, top - h.Y * 0.6, 0.15))
		slab(Vector3.new(0.25, h.Y * 1.2, d * 0.6), Vector3.new(w / 2 + 0.05, top - h.Y * 0.6, 0.15))
	elseif style == "ponytail" then
		addPart(model, head, { Name = "Hair", Size = Vector3.new(0.45, 1.5, 0.45), Color = color, Material = Enum.Material.Sand }, CFrame.new(0, top - 0.6, d / 2 + 0.3) * CFrame.Angles(math.rad(15), 0, 0))
	elseif style == "pigtails" then
		for _, side in { -1, 1 } do
			addPart(model, head, { Name = "Hair", Size = Vector3.new(0.4, 1.2, 0.4), Color = color, Material = Enum.Material.Sand }, CFrame.new(side * (w / 2 + 0.25), top - 0.8, 0.2) * CFrame.Angles(0, 0, side * math.rad(-20)))
		end
	elseif style == "bun" then
		addPart(model, head, { Name = "Hair", Shape = Enum.PartType.Ball, Size = Vector3.new(0.75, 0.75, 0.75), Color = color, Material = Enum.Material.Sand }, CFrame.new(0, top + 0.25, d * 0.35))
	elseif style == "beehive" then
		addPart(model, head, { Name = "Hair", Shape = Enum.PartType.Ball, Size = Vector3.new(w, 1.7, d), Color = color, Material = Enum.Material.Sand }, CFrame.new(0, top + 0.55, 0.05))
	elseif style == "curly" then
		for i = 0, 7 do
			local a = i / 8 * math.pi * 2
			addPart(model, head, { Name = "Hair", Shape = Enum.PartType.Ball, Size = Vector3.new(0.6, 0.6, 0.6), Color = color, Material = Enum.Material.Sand }, CFrame.new(math.cos(a) * w * 0.48, top - 0.05 + (math.sin(a) > 0 and -0.35 or 0.05), math.sin(a) * d * 0.48))
		end
	elseif style == "spiky" then
		for x = -1, 1 do
			for z = -1, 1 do
				addPart(model, head, { Name = "Hair", Size = Vector3.new(0.25, 0.45, 0.25), Color = color, Material = Enum.Material.Sand }, CFrame.new(x * w * 0.3, top + 0.3, z * d * 0.3) * CFrame.Angles(math.rad(z * 15), 0, math.rad(-x * 15)))
			end
		end
	end
end

local function extras(model: Model, character: Model, head: BasePart, look: { [string]: any })
	local h = head.Size
	local top = h.Y / 2
	local front = -h.Z / 2
	local accent = look.accent or Color3.new(1, 1, 1)
	local torso = (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")) :: BasePart?
	for _, e in look.extras or {} do
		if e == "glasses" or e == "sunglasses" then
			local frame = e == "sunglasses" and Color3.fromRGB(20, 20, 20) or Color3.fromRGB(40, 30, 25)
			for _, x in { -0.28, 0.28 } do
				local lens = addPart(model, head, { Name = "Glasses", Size = Vector3.new(0.4, 0.28, 0.05), Color = e == "sunglasses" and Color3.fromRGB(15, 15, 20) or Color3.fromRGB(200, 225, 235), Material = Enum.Material.Glass, Transparency = e == "sunglasses" and 0 or 0.5 }, CFrame.new(x * h.X, 0.12, front - 0.05))
				lens.Name = "Lens"
				addPart(model, head, { Name = "Glasses", Size = Vector3.new(0.46, 0.05, 0.06), Color = frame }, CFrame.new(x * h.X, 0.28, front - 0.06))
			end
			addPart(model, head, { Name = "Glasses", Size = Vector3.new(0.2, 0.05, 0.06), Color = frame }, CFrame.new(0, 0.2, front - 0.06))
		elseif e == "mustache" then
			addPart(model, head, { Name = "Mustache", Size = Vector3.new(h.X * 0.45, 0.14, 0.08), Color = look.hair[2], Material = Enum.Material.Sand }, CFrame.new(0, -0.18, front - 0.04))
		elseif e == "beard" then
			addPart(model, head, { Name = "Beard", Size = Vector3.new(h.X * 0.9, h.Y * 0.45, 0.25), Color = look.hair[2], Material = Enum.Material.Sand }, CFrame.new(0, -h.Y * 0.32, front + 0.05))
		elseif e == "earrings" then
			for _, x in { -1, 1 } do
				addPart(model, head, { Name = "Earring", Shape = Enum.PartType.Ball, Size = Vector3.new(0.18, 0.18, 0.18), Color = Color3.fromRGB(230, 185, 70), Material = Enum.Material.Metal }, CFrame.new(x * h.X * 0.52, -0.25, 0))
			end
		elseif e == "headphones" then
			addPart(model, head, { Name = "Headphones", Size = Vector3.new(h.X * 1.15, 0.14, 0.2), Color = accent }, CFrame.new(0, top + 0.08, 0))
			for _, x in { -1, 1 } do
				addPart(model, head, { Name = "Headphones", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 0.6, 0.6), Color = accent }, CFrame.new(x * h.X * 0.55, 0, 0))
			end
		elseif e == "headband" then
			addPart(model, head, { Name = "Headband", Size = Vector3.new(h.X * 1.08, 0.14, h.Z * 1.08), Color = accent }, CFrame.new(0, top - 0.15, 0))
		elseif e == "cap" or e == "trucker" then
			local c = e == "trucker" and accent or look.pants
			addPart(model, head, { Name = "Cap", Shape = Enum.PartType.Ball, Size = Vector3.new(h.X * 1.1, h.X * 1.1, h.Z * 1.1), Color = c, Material = Enum.Material.Fabric }, CFrame.new(0, top - 0.15, 0))
			addPart(model, head, { Name = "CapBill", Size = Vector3.new(h.X * 0.8, 0.08, 0.6), Color = e == "trucker" and look.shirt or c, Material = Enum.Material.Fabric }, CFrame.new(0, top - 0.05, front - 0.25))
		elseif e == "cowboy" then
			local brown = Color3.fromRGB(150, 105, 60)
			addPart(model, head, { Name = "Hat", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, h.X * 2.1, h.X * 2.1), Color = brown, Material = Enum.Material.Leather }, CFrame.new(0, top + 0.05, 0) * CFrame.Angles(0, 0, math.rad(90)))
			addPart(model, head, { Name = "Hat", Size = Vector3.new(h.X * 0.85, 0.75, h.Z * 0.8), Color = brown, Material = Enum.Material.Leather }, CFrame.new(0, top + 0.4, 0))
		elseif e == "beret" then
			addPart(model, head, { Name = "Beret", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.25, h.X * 1.25, h.X * 1.25), Color = accent, Material = Enum.Material.Fabric }, CFrame.new(0.1, top + 0.12, 0) * CFrame.Angles(0, 0, math.rad(80)))
		elseif e == "wide_hat" then
			addPart(model, head, { Name = "Hat", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, h.X * 2.4, h.X * 2.4), Color = accent, Material = Enum.Material.Fabric }, CFrame.new(0, top + 0.05, 0) * CFrame.Angles(0, 0, math.rad(90)))
			addPart(model, head, { Name = "Hat", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, h.X * 1.05, h.X * 1.05), Color = accent, Material = Enum.Material.Fabric }, CFrame.new(0, top + 0.3, 0) * CFrame.Angles(0, 0, math.rad(90)))
		elseif torso then
			local t = torso.Size
			local chest = -t.Z / 2 - 0.03
			if e == "tie" then
				addPart(model, torso, { Name = "Tie", Size = Vector3.new(0.25, t.Y * 0.75, 0.05), Color = accent }, CFrame.new(0, t.Y * 0.08, chest))
			elseif e == "bowtie" then
				addPart(model, torso, { Name = "BowTie", Size = Vector3.new(0.6, 0.25, 0.08), Color = accent }, CFrame.new(0, t.Y / 2 - 0.15, chest))
			elseif e == "pearls" or e == "chain" then
				for i = 0, 6 do
					local x = (i - 3) * t.X * 0.1
					local y = t.Y / 2 - 0.2 - (3 - math.abs(i - 3)) * 0.06
					addPart(model, torso, { Name = "Necklace", Shape = Enum.PartType.Ball, Size = Vector3.new(0.17, 0.17, 0.17), Color = e == "pearls" and Color3.fromRGB(250, 248, 240) or Color3.fromRGB(230, 185, 70), Material = e == "pearls" and Enum.Material.SmoothPlastic or Enum.Material.Metal }, CFrame.new(x, y, chest))
				end
			elseif e == "bandana" then
				addPart(model, torso, { Name = "Bandana", Size = Vector3.new(t.X * 0.6, 0.35, 0.08), Color = accent, Material = Enum.Material.Fabric }, CFrame.new(0, t.Y / 2 - 0.2, chest))
			elseif e == "blazer" then
				for _, x in { -1, 1 } do
					addPart(model, torso, { Name = "Lapel", Size = Vector3.new(t.X * 0.22, t.Y * 0.9, 0.05), Color = look.shirt:Lerp(Color3.new(0, 0, 0), 0.25), Material = Enum.Material.Fabric }, CFrame.new(x * t.X * 0.3, 0, chest - 0.01))
				end
				addPart(model, torso, { Name = "ShirtFront", Size = Vector3.new(t.X * 0.36, t.Y * 0.9, 0.04), Color = look.accent and Color3.fromRGB(245, 245, 245) or Color3.new(1, 1, 1), Material = Enum.Material.Fabric }, CFrame.new(0, 0, chest + 0.005))
			elseif e == "overalls" then
				addPart(model, torso, { Name = "Bib", Size = Vector3.new(t.X * 0.6, t.Y * 0.55, 0.05), Color = accent, Material = Enum.Material.Fabric }, CFrame.new(0, -t.Y * 0.2, chest))
				for _, x in { -1, 1 } do
					addPart(model, torso, { Name = "Strap", Size = Vector3.new(0.18, t.Y * 0.5, 0.05), Color = accent, Material = Enum.Material.Fabric }, CFrame.new(x * t.X * 0.25, t.Y * 0.25, chest))
				end
			elseif e == "stripes" then
				for i = 0, 3 do
					addPart(model, torso, { Name = "Stripe", Size = Vector3.new(t.X * 1.02, 0.14, t.Z * 1.02), Color = accent, Material = Enum.Material.Fabric }, CFrame.new(0, t.Y * 0.35 - i * t.Y * 0.22, 0))
				end
			end
		end
	end
end

-- Dress `player`'s current body as character `c`. With keepOutfit (Custom
-- Outfit pass) only the name changes.
function Characters.dress(player: Player, c: { [string]: any }, keepOutfit: boolean)
	local character = player.Character
	if not character then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayName = c.name
	end
	local old = character:FindFirstChild("CastLook")
	if old then
		old:Destroy()
	end
	if keepOutfit then
		return
	end
	local look = c.look
	local avatar = c.avatar or {}
	-- Let the player's own avatar finish loading, then swap in the character's
	-- catalog outfit (shirt, pants, hair, accessories, skin tone).
	if not player:HasAppearanceLoaded() then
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
	local applied = false
	if humanoid then
		applied = pcall(function()
			humanoid:ApplyDescription(Avatars.describe({ skin = look.skin, shirt = avatar.shirt, pants = avatar.pants, hair = avatar.hair, acc = avatar.acc }))
		end)
	end
	if not applied then
		-- No catalog access: strip the player's own items and use painted colours only.
		for _, d in character:GetChildren() do
			if isClothing(d) then
				d:Destroy()
			end
		end
		avatar = {}
	end
	local legs = look.legs or "pants"
	for _, part in character:GetChildren() do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
			local n = part.Name
			local color = look.skin
			if SHIRT_PARTS[n] then
				color = look.shirt
			elseif n == "LowerTorso" then
				color = (legs == "dress") and look.shirt or look.pants
			elseif ARM_UPPER[n] then
				color = look.shirt
			elseif ARM_LOWER[n] then
				color = look.sleeves == "long" and look.shirt or look.skin
			elseif HANDS[n] then
				color = look.skin
			elseif LEG_UPPER[n] then
				color = (legs == "dress") and look.shirt or look.pants
			elseif LEG_LOWER[n] then
				color = (legs == "pants") and look.pants or look.skin
			elseif FEET[n] then
				color = look.shoes
			end
			-- Catalog clothing covers its own parts; only paint what it doesn't
			local covered = (avatar.shirt and (SHIRT_PARTS[n] or ARM_UPPER[n] or ARM_LOWER[n]))
				or (avatar.pants and (n == "LowerTorso" or LEG_UPPER[n] or LEG_LOWER[n] or FEET[n]))
			if not covered then
				part.Color = color
			end
		end
	end
	local head = character:FindFirstChild("Head") :: BasePart?
	if not head then
		return
	end
	local model = Instance.new("Model")
	model.Name = "CastLook"
	if not avatar.hair then
		hair(model, head, look.hair[1], look.hair[2])
	end
	extras(model, character, head, look)
	model.Parent = character
end

-- Deal a different random character to each player. Returns player -> character.
function Characters.deal(players: { Player }, rng: Random?): { [Player]: { [string]: any } }
	local r = rng or Random.new()
	local pool = table.clone(Characters.List)
	for i = #pool, 2, -1 do
		local j = r:NextInteger(1, i)
		pool[i], pool[j] = pool[j], pool[i]
	end
	local dealt = {}
	for i, p in players do
		local c = pool[(i - 1) % #pool + 1]
		dealt[p] = c
		p:SetAttribute("CharacterId", c.id)
		p:SetAttribute("CharacterName", c.name)
	end
	return dealt
end

-- Re-dress after a respawn, if the player has a character this episode.
function Characters.reapply(player: Player)
	local id = player:GetAttribute("CharacterId")
	local c = id and Characters.ById[id]
	if c then
		Characters.dress(player, c, player:GetAttribute("KeepOutfit") == true)
	end
end

-- End of episode: drop the character and give the player their own avatar back.
function Characters.release(player: Player)
	if player:GetAttribute("CharacterId") then
		player:SetAttribute("CharacterId", nil)
		player:SetAttribute("CharacterName", nil)
		pcall(function()
			player:LoadCharacter()
		end)
	end
end

return Characters
