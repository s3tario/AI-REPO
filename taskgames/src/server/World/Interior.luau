-- Ground floor, attic, sunroom, mudroom and garage interiors.
--
-- Floor plan (main block, x -31..31, z -17..17, front door at +Z):
--   front hall + stairs   x  -8..8   (stairs up the right side, x 4..8)
--   living room           x -31..-8, z 0..17   (fireplace on the back wall)
--   dining room           x -31..-8, z -17..0
--   study                 x   8..31, z 0..17   (reached through the kitchen)
--   kitchen               x   8..31, z -17..0
--   attic (Pip's room)    under the roof, reached by the stairs

local Kit = require(script.Parent.Parent.Kit)
local Places = require(script.Parent.Parent.Places)
local Building = require(script.Parent.Building)
local Furniture = require(script.Parent.Furniture)
local House = require(script.Parent.House)
local Decor = require(script.Parent.Decor)

local part = Kit.part
local F = House.FLOOR
local EAVE = House.EAVE

local Interior = {}

local OAK = Color3.fromRGB(168, 120, 76)
local WALNUT = Color3.fromRGB(105, 70, 45)

local function floor(parent: Instance, x0: number, x1: number, z0: number, z1: number, color: Color3, material: Enum.Material, name: string)
	local f = part({ Name = name, Size = Vector3.new(x1 - x0, 0.2, z1 - z0), Position = Vector3.new((x0 + x1) / 2, F - 0.1, (z0 + z1) / 2), Color = color, Material = material, Parent = parent })
	f:SetAttribute("IsFloor", true)
	return f
end

local function at(x: number, z: number, facingX: number?, facingZ: number?): CFrame
	local pos = Vector3.new(x, F, z)
	if facingX then
		return CFrame.lookAt(pos, Vector3.new(facingX, F, facingZ :: number))
	end
	return CFrame.new(pos)
end

local function hall(parent: Instance)
	floor(parent, -8, 8, -17, 17, OAK, Enum.Material.WoodPlanks, "HallFloor")
	Decor.rug(Furniture.rug(parent, at(-1.5, 6), 4.5, 18, Color3.fromRGB(150, 40, 45), Color3.fromRGB(220, 200, 150)), Decor.Images.rug_terracotta, 2.9)
	-- Seascapes: one on the back wall past the stairs, one between the doorways
	Decor.painting(parent, CFrame.lookAt(Vector3.new(4.2, F + 6.8, -16.98), Vector3.new(4.2, F + 6.8, -15.98)), 3, 3.6, Decor.Images.red_lighthouse)
	Decor.painting(parent, CFrame.lookAt(Vector3.new(-7.68, F + 6.8, -0.5), Vector3.new(-6.68, F + 6.8, -0.5)), 3.2, 3.6, Decor.Images.lighthouse_storm)

	-- Stairs up the right side: 16 risers from the hall floor to the attic floor.
	local steps = 16
	local rise = (EAVE + 0.4 - F) / steps
	local run = 1.25
	for k = 1, steps do
		local z = 14 - (k - 0.5) * run
		part({ Name = "Stair", Size = Vector3.new(4, k * rise, run), Position = Vector3.new(6, F + k * rise / 2, z), Color = Building.Colors.Trim, Parent = parent })
		part({ Name = "Tread", Size = Vector3.new(4.1, 0.15, run + 0.1), Position = Vector3.new(6, F + k * rise + 0.02, z), Color = OAK, Material = Enum.Material.Wood, Parent = parent })
	end
	Places.fact("stairs", steps)
	-- Banister on the open side
	local bottom = Vector3.new(4.1, F + 3.2, 14)
	local top = Vector3.new(4.1, F + 3.2 + steps * rise, 14 - steps * run)
	local mid = (bottom + top) / 2
	part({ Name = "Handrail", Size = Vector3.new(0.3, 0.3, (top - bottom).Magnitude), CFrame = CFrame.lookAt(mid, top), Color = WALNUT, Material = Enum.Material.Wood, Parent = parent })
	for k = 1, steps, 2 do
		local z = 14 - (k - 0.5) * run
		local y = F + k * rise
		part({ Name = "Baluster", Size = Vector3.new(0.18, 3.2, 0.18), Position = Vector3.new(4.1, y + 1.6, z), Color = Building.Colors.Trim, Parent = parent })
	end
	part({ Name = "NewelPost", Size = Vector3.new(0.6, 4, 0.6), Position = Vector3.new(4.1, F + 2, 14.2), Color = WALNUT, Material = Enum.Material.Wood, Parent = parent })

	-- Console table, mirror and lamp by the front door
	Furniture.table(parent, at(-6.6, 12, 0, 12), 4.5, 1.6, 3)
	local mirror = part({ Name = "Mirror", Size = Vector3.new(0.15, 4, 2.6), Position = Vector3.new(-7.6, F + 6, 12), Color = Color3.fromRGB(200, 210, 215), Material = Enum.Material.Glass, Reflectance = 0.5, Parent = parent })
	part({ Name = "MirrorFrame", Size = Vector3.new(0.12, 4.5, 3.1), Position = mirror.Position + Vector3.new(-0.05, 0, 0), Color = Color3.fromRGB(190, 150, 70), Material = Enum.Material.Metal, Parent = parent })
	Furniture.lamp(parent, at(-6.6, 13.2) * CFrame.new(0, 3, 0), 1.2)
	-- Coat rack and umbrella stand
	part({ Name = "CoatRack", Size = Vector3.new(0.3, 6, 0.3), Position = Vector3.new(-6.8, F + 3, 16), Color = WALNUT, Material = Enum.Material.Wood, Parent = parent })
	Kit.ball({ Name = "Hat", Color = Color3.fromRGB(50, 40, 35), Material = Enum.Material.Fabric, Parent = parent }, Vector3.new(-6.8, F + 6.2, 16), 1.1)
	Furniture.ceilingLight(parent, Vector3.new(0, EAVE - 0.4, 10))
	Furniture.ceilingLight(parent, Vector3.new(-1, EAVE - 0.4, -10))

	Places.add("front_hall", CFrame.new(-1.5, F, 8), Vector3.new(6, 1, 14), true)
end

local function living(parent: Instance, rng: Random)
	floor(parent, -31, -8, 0, 17, OAK, Enum.Material.WoodPlanks, "LivingFloor")
	-- Fireplace on the back wall (z = 0), chimney breast in brick
	local fx = -20
	part({ Name = "ChimneyBreast", Size = Vector3.new(7.5, EAVE - F, 2), Position = Vector3.new(fx, (F + EAVE) / 2, 1.3), Color = Building.Colors.Brick, Material = Enum.Material.Brick, Parent = parent })
	part({ Name = "Firebox", Size = Vector3.new(3.6, 3, 0.4), Position = Vector3.new(fx, F + 1.6, 2.15), Color = Color3.fromRGB(25, 20, 18), Material = Enum.Material.Slate, Parent = parent })
	part({ Name = "Surround", Size = Vector3.new(6, 4.4, 0.3), Position = Vector3.new(fx, F + 2.2, 2.35), Color = Building.Colors.Trim, Parent = parent, Transparency = 0 })
	part({ Name = "FireboxOpening", Size = Vector3.new(3.6, 3, 0.35), Position = Vector3.new(fx, F + 1.6, 2.4), Color = Color3.fromRGB(20, 16, 14), Parent = parent })
	part({ Name = "Mantel", Size = Vector3.new(7, 0.35, 1.3), Position = Vector3.new(fx, F + 4.6, 2.6), Color = Building.Colors.Trim, Parent = parent })
	part({ Name = "Hearth", Size = Vector3.new(7, 0.3, 2.4), Position = Vector3.new(fx, F + 0.15, 3.4), Color = Color3.fromRGB(120, 60, 45), Material = Enum.Material.Brick, Parent = parent })
	for i = -1, 1, 2 do
		part({ Name = "Log", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2.6, 0.6, 0.6), CFrame = CFrame.new(fx, F + 0.55, 2.5 + i * 0.1) * CFrame.Angles(0, math.rad(i * 15), 0), Color = Color3.fromRGB(90, 60, 40), Material = Enum.Material.Wood, CanCollide = false, Parent = parent })
	end
	local flame = part({ Name = "Flame", Size = Vector3.new(1.5, 0.5, 0.5), Position = Vector3.new(fx, F + 0.9, 2.6), Transparency = 1, CanCollide = false, Parent = parent })
	local fire = Instance.new("Fire")
	fire.Size = 3
	fire.Heat = 4
	fire.Color = Color3.fromRGB(255, 150, 60)
	fire.SecondaryColor = Color3.fromRGB(255, 80, 20)
	fire.Parent = flame
	Kit.light(flame, "PointLight", { Range = 16, Brightness = 1.6, Color = Color3.fromRGB(255, 150, 80), Shadows = true })
	-- Log basket beside the hearth: a hiding spot
	part({ Name = "LogBasket", Size = Vector3.new(1.8, 1.6, 1.4), Position = Vector3.new(fx + 5, F + 0.8, 3.2), Color = Color3.fromRGB(140, 100, 60), Material = Enum.Material.Fabric, Parent = parent })
	Places.spot("in_fireplace", CFrame.new(fx + 5, F + 1.8, 3.2), "in the log basket next to the fireplace", "living_room")

	-- The portrait above the mantel
	local portrait, canvas = Decor.frame(parent, CFrame.lookAt(Vector3.new(fx, F + 8, 2.3), Vector3.new(fx, F + 8, 3.3)), 3.8, 4.6, { name = "Portrait", moulding = 0.55 })
	canvas.Name = "Portrait"
	Decor.portrait(canvas, Enum.NormalId.Front)
	local _ = portrait
	Places.spot("behind_painting", CFrame.new(fx, F + 8, 2.1), "taped behind the portrait above the fireplace", "living_room")

	-- Seating
	Decor.rug(Furniture.rug(parent, at(-19.5, 9), 15, 10, Color3.fromRGB(70, 90, 120), Color3.fromRGB(220, 210, 180)), Decor.Images.rug_medallion)
	-- Landscapes: between the front windows over the sofa, and on the side wall
	Decor.painting(parent, CFrame.lookAt(Vector3.new(-19, F + 6.9, 16.98), Vector3.new(-19, F + 6.9, 15.98)), 4, 3, Decor.Images.river_landscape)
	Decor.painting(parent, CFrame.lookAt(Vector3.new(-30.98, F + 7, 9.2), Vector3.new(-29.98, F + 7, 9.2)), 3.6, 2.8, Decor.Images.field_path)
	Furniture.sofa(parent, at(-19.5, 13.5, -19.5, 0), 10, Color3.fromRGB(215, 205, 185), Color3.fromRGB(205, 195, 172))
	Places.spot("behind_sofa", CFrame.new(-19.5, F + 0.3, 15.9), "on the floor behind the living-room sofa", "living_room")
	Furniture.armchair(parent, at(-28, 7, -19.5, 7), Color3.fromRGB(40, 70, 60))
	Furniture.armchair(parent, at(-11, 7, -19.5, 7), Color3.fromRGB(40, 70, 60))
	Furniture.table(parent, at(-19.5, 8.5), 5, 2.6, 1.6, WALNUT)
	-- Books and a bowl on the coffee table
	part({ Name = "CoffeeTableBooks", Size = Vector3.new(1.6, 0.4, 1.2), Position = Vector3.new(-21, F + 1.8, 8.5), Color = Color3.fromRGB(160, 40, 40), Parent = parent })
	Furniture.lamp(parent, at(-29.5, 15.5), 6)
	Furniture.plant(parent, Vector3.new(-9.6, F, 15.6), 1.6)
	local books = Furniture.bookshelf(parent, at(-30.1, 4, -20, 4) , 5, 9, rng)
	Places.addFact("books", books)
	Furniture.ceilingLight(parent, Vector3.new(-19.5, EAVE - 0.4, 9))
	Places.add("living_room", CFrame.new(-19.5, F, 6.5), Vector3.new(18, 1, 7), true)
end

local function dining(parent: Instance)
	floor(parent, -31, -8, -17, 0, OAK, Enum.Material.WoodPlanks, "DiningFloor")
	Decor.rug(Furniture.rug(parent, at(-19.5, -8.5), 16, 10, Color3.fromRGB(150, 120, 80), Color3.fromRGB(90, 40, 40)), Decor.Images.rug_red)
	Decor.painting(parent, CFrame.lookAt(Vector3.new(-19, F + 7, -16.98), Vector3.new(-19, F + 7, -15.98)), 3.4, 2.8, Decor.Images.mountain_autumn)
	Furniture.table(parent, at(-19.5, -8.5), 12, 4.6, 3.1, WALNUT)
	local chairs = 0
	for _, x in { -23.5, -19.5, -15.5 } do
		Furniture.chair(parent, at(x, -5.2, x, -8.5), WALNUT, Color3.fromRGB(150, 40, 45))
		Furniture.chair(parent, at(x, -11.8, x, -8.5), WALNUT, Color3.fromRGB(150, 40, 45))
		chairs += 2
	end
	Places.fact("dining_chairs", chairs)
	Places.spot("under_dining_table", CFrame.new(-19.5, F + 2.6, -8.5), "taped under the dining table", "dining_room")
	-- Chandelier
	local hub = part({ Name = "Chandelier", Size = Vector3.new(0.8, 1, 0.8), Position = Vector3.new(-19.5, EAVE - 2, -8.5), Color = Color3.fromRGB(190, 150, 70), Material = Enum.Material.Metal, Parent = parent })
	part({ Name = "ChandelierChain", Size = Vector3.new(0.12, 1.6, 0.12), Position = Vector3.new(-19.5, EAVE - 0.8, -8.5), Color = Color3.fromRGB(190, 150, 70), Material = Enum.Material.Metal, Parent = parent })
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		local arm = Vector3.new(math.cos(a) * 1.4, -0.4, math.sin(a) * 1.4)
		part({ Name = "Candle", Size = Vector3.new(0.18, 0.5, 0.18), Position = hub.Position + arm, Color = Color3.fromRGB(255, 240, 210), Material = Enum.Material.Neon, CanCollide = false, Parent = parent })
	end
	Kit.light(hub, "PointLight", { Range = 22, Brightness = 1.2, Color = Color3.fromRGB(255, 220, 180), Shadows = true })
	-- Sideboard and painting on the left wall
	Furniture.cabinetRun(parent, at(-29.6, -8.5, -20, -8.5), 8, WALNUT, WALNUT)
	Decor.painting(parent, CFrame.lookAt(Vector3.new(-30.98, F + 7.5, -8.5), Vector3.new(-29.98, F + 7.5, -8.5)), 6.4, 3.8, Decor.Images.hay_wain, { moulding = 0.55 })
	Places.add("dining_room", CFrame.new(-19.5, F, -2.5), Vector3.new(18, 1, 4), true)
end

local function study(parent: Instance, rng: Random)
	floor(parent, 8, 31, 0, 17, WALNUT, Enum.Material.WoodPlanks, "StudyFloor")
	Decor.rug(Furniture.rug(parent, at(19.5, 9), 12, 9, Color3.fromRGB(120, 40, 40), Color3.fromRGB(200, 170, 110)), Decor.Images.rug_green)
	-- An old map of the world on the wall opposite the shelves
	Decor.painting(parent, CFrame.lookAt(Vector3.new(8.32, F + 7, 8.5), Vector3.new(9.32, F + 7, 8.5)), 6, 4, Decor.Images.world_map, { gilt = Color3.fromRGB(92, 60, 40), moulding = 0.35 })
	-- Partner desk with a green banker's lamp
	Furniture.table(parent, at(19.5, 9, 19.5, 17), 7, 3.4, 3.1, WALNUT)
	part({ Name = "DeskModesty", Size = Vector3.new(6.4, 2.2, 0.2), Position = Vector3.new(19.5, F + 1.7, 10.5), Color = WALNUT, Material = Enum.Material.Wood, Parent = parent })
	Furniture.chair(parent, at(19.5, 6.2, 19.5, 9), Color3.fromRGB(80, 45, 30), Color3.fromRGB(110, 60, 35))
	local lampBase = part({ Name = "BankersLamp", Size = Vector3.new(1.4, 0.6, 0.6), Position = Vector3.new(21.5, F + 3.6, 9.6), Color = Color3.fromRGB(30, 100, 60), Material = Enum.Material.Glass, Parent = parent })
	Kit.light(lampBase, "SpotLight", { Range = 10, Brightness = 2, Angle = 70, Face = Enum.NormalId.Bottom, Color = Color3.fromRGB(255, 220, 170) })
	Places.spot("under_study_desk", CFrame.new(19.5, F + 2.6, 9), "taped under the study desk", "study")
	-- Globe on a stand
	part({ Name = "GlobeStand", Size = Vector3.new(0.3, 3, 0.3), Position = Vector3.new(28.5, F + 1.5, 15), Color = WALNUT, Material = Enum.Material.Wood, Parent = parent })
	Kit.ball({ Name = "Globe", Color = Color3.fromRGB(60, 120, 170), Material = Enum.Material.SmoothPlastic, Parent = parent }, Vector3.new(28.5, F + 3.8, 15), 2)
	-- Bookshelves along the right wall
	for _, z in { 3.5, 9, 14.5 } do
		local books = Furniture.bookshelf(parent, at(30.1, z, 20, z), 5, 11, rng)
		Places.addFact("books", books)
	end
	Furniture.armchair(parent, at(11.5, 14, 19.5, 9), Color3.fromRGB(110, 60, 35))
	Furniture.ceilingLight(parent, Vector3.new(19.5, EAVE - 0.4, 8.5))
	Places.add("study", CFrame.new(16, F, 4), Vector3.new(12, 1, 6), true)
end

local function kitchen(parent: Instance)
	-- Chalkboard menu by the breakfast table
	Decor.painting(parent, CFrame.lookAt(Vector3.new(8.32, F + 6.6, -4.6), Vector3.new(9.32, F + 6.6, -4.6)), 3.2, 4, Decor.Images.chalk_menu, { name = "Chalkboard", gilt = Color3.fromRGB(120, 84, 52), liner = false, light = false, moulding = 0.3 })
	-- Checkerboard tile floor
	for i = 0, 11 do
		for j = 0, 8 do
			local x0 = 8 + i * (23 / 12)
			local z0 = -17 + j * (17 / 9)
			local tile = part({
				Name = "Tile",
				Size = Vector3.new(23 / 12, 0.2, 17 / 9),
				Position = Vector3.new(x0 + 23 / 24, F - 0.1, z0 + 17 / 18),
				Color = (i + j) % 2 == 0 and Color3.fromRGB(235, 232, 225) or Color3.fromRGB(45, 48, 52),
				Material = Enum.Material.CeramicTiles,
				Parent = parent,
			})
			tile:SetAttribute("IsFloor", true)
		end
	end
	local cab = Color3.fromRGB(70, 95, 110)
	local counter = Color3.fromRGB(240, 238, 232)
	-- Back wall run with the sink under the window
	Furniture.cabinetRun(parent, at(19.5, -15.6, 19.5, 0), 22, cab, counter)
	part({ Name = "Sink", Size = Vector3.new(3, 0.3, 1.8), Position = Vector3.new(18, F + 3.15, -15.7), Color = Color3.fromRGB(200, 205, 210), Material = Enum.Material.Metal, Parent = parent })
	part({ Name = "Faucet", Size = Vector3.new(0.2, 1.4, 0.2), Position = Vector3.new(18, F + 3.9, -16.6), Color = Color3.fromRGB(200, 205, 210), Material = Enum.Material.Metal, Parent = parent })
	part({ Name = "Spout", Size = Vector3.new(0.2, 0.2, 0.9), Position = Vector3.new(18, F + 4.55, -16.2), Color = Color3.fromRGB(200, 205, 210), Material = Enum.Material.Metal, Parent = parent })
	Places.spot("in_kitchen_drawer", CFrame.new(12, F + 2.8, -14.3), "in the kitchen drawer left of the sink", "kitchen")
	-- Range and hood
	part({ Name = "Range", Size = Vector3.new(4, 3.2, 2.4), Position = Vector3.new(26.5, F + 1.6, -15.6), Color = Color3.fromRGB(210, 210, 212), Material = Enum.Material.Metal, Parent = parent })
	for _, dx in { -1, 1 } do
		for _, dz in { -0.5, 0.5 } do
			Kit.cylinder({ Name = "Burner", Color = Color3.fromRGB(30, 30, 30), Material = Enum.Material.Metal, Parent = parent }, Vector3.new(26.5 + dx, F + 3.2, -15.6 + dz), 0.1, 0.9)
		end
	end
	part({ Name = "Hood", Size = Vector3.new(4.4, 1.6, 2.4), Position = Vector3.new(26.5, F + 8.4, -15.8), Color = Color3.fromRGB(200, 200, 202), Material = Enum.Material.Metal, Parent = parent })
	-- Upper cabinets
	for _, x in { 12, 15.5, 21.5, 30 } do
		part({ Name = "UpperCabinet", Size = Vector3.new(3.2, 3.6, 1.4), Position = Vector3.new(x, F + 8.2, -16.2), Color = cab, Material = Enum.Material.Wood, Parent = parent })
	end
	-- Fridge
	part({ Name = "Fridge", Size = Vector3.new(3.4, 7.4, 2.8), Position = Vector3.new(29.4, F + 3.7, -7), Color = Color3.fromRGB(205, 208, 212), Material = Enum.Material.Metal, Parent = parent })
	part({ Name = "FridgeHandle", Size = Vector3.new(0.2, 3, 0.2), Position = Vector3.new(27.6, F + 4.5, -6), Color = Color3.fromRGB(150, 150, 155), Material = Enum.Material.Metal, Parent = parent })
	Places.spot("on_top_of_fridge", CFrame.new(29.4, F + 7.6, -7), "on top of the fridge", "kitchen")
	-- Island with pendants and stools
	part({ Name = "Island", Size = Vector3.new(9, 3, 3.6), Position = Vector3.new(20, F + 1.5, -8.5), Color = Color3.fromRGB(240, 238, 230), Material = Enum.Material.Wood, Parent = parent })
	part({ Name = "IslandTop", Size = Vector3.new(9.6, 0.3, 4.2), Position = Vector3.new(20, F + 3.15, -8.5), Color = Color3.fromRGB(120, 85, 55), Material = Enum.Material.Wood, Parent = parent })
	for _, x in { 17, 20, 23 } do
		local shade = part({ Name = "Pendant", Size = Vector3.new(1.2, 0.9, 1.2), Position = Vector3.new(x, EAVE - 3, -8.5), Color = Color3.fromRGB(30, 30, 30), Material = Enum.Material.Metal, Parent = parent })
		part({ Name = "PendantCord", Size = Vector3.new(0.08, 2.6, 0.08), Position = Vector3.new(x, EAVE - 1.3, -8.5), Color = Color3.fromRGB(20, 20, 20), Parent = parent })
		part({ Name = "Bulb", Size = Vector3.new(0.5, 0.5, 0.5), Shape = Enum.PartType.Ball, Position = shade.Position - Vector3.new(0, 0.5, 0), Color = Color3.fromRGB(255, 230, 190), Material = Enum.Material.Neon, CanCollide = false, Parent = parent })
		Kit.light(shade, "PointLight", { Range = 12, Brightness = 0.9, Color = Color3.fromRGB(255, 220, 180) })
		Kit.cylinder({ Name = "Stool", Color = Color3.fromRGB(40, 40, 40), Material = Enum.Material.Metal, Parent = parent }, Vector3.new(x, F, -5.6), 3.4, 1.4)
	end
	-- Breakfast table
	Furniture.roundTable(parent, at(12.5, -4.5), 4.2, 3.1, Color3.fromRGB(240, 238, 230))
	for i = 0, 3 do
		local a = i / 4 * math.pi * 2 + math.pi / 4
		local cx, cz = 12.5 + math.cos(a) * 3, -4.5 + math.sin(a) * 3
		Furniture.chair(parent, at(cx, cz, 12.5, -4.5), Color3.fromRGB(240, 238, 230), Color3.fromRGB(70, 95, 110))
	end
	Places.spot("under_kitchen_table", CFrame.new(12.5, F + 2.6, -4.5), "taped under the kitchen table", "kitchen")
	-- Fruit bowl on the island
	for i = 1, 5 do
		Kit.ball({ Name = "Fruit", Color = i % 2 == 0 and Color3.fromRGB(220, 60, 40) or Color3.fromRGB(240, 200, 50), CanCollide = false, Parent = parent }, Vector3.new(20 + (i - 3) * 0.6, F + 3.6, -8.5 + (i % 2) * 0.4), 0.7)
	end
	Furniture.ceilingLight(parent, Vector3.new(13, EAVE - 0.4, -12))
	Places.add("kitchen", CFrame.new(19.5, F, -2.5), Vector3.new(10, 1, 4), true)
end

local function ceilings(parent: Instance)
	-- Ceiling / attic floor with an opening above the stairs (x 4..8, z -6..4.5)
	local thickness = 0.6
	local y = EAVE + 0.1
	local function slab(x0, x1, z0, z1)
		part({ Name = "Ceiling", Size = Vector3.new(x1 - x0, thickness, z1 - z0), Position = Vector3.new((x0 + x1) / 2, y, (z0 + z1) / 2), Color = Building.Colors.Plaster, Material = Enum.Material.Plaster, Parent = parent })
		local af = part({ Name = "AtticFloor", Size = Vector3.new(x1 - x0, 0.1, z1 - z0), Position = Vector3.new((x0 + x1) / 2, y + thickness / 2 + 0.05, (z0 + z1) / 2), Color = OAK, Material = Enum.Material.WoodPlanks, Parent = parent })
		af:SetAttribute("IsFloor", true)
	end
	slab(-31, 4, -17, 17)
	slab(8, 31, -17, 17)
	slab(4, 8, -17, -6)
	slab(4, 8, 4.5, 17)
end

local function attic(parent: Instance)
	local floorY = EAVE + 0.45
	-- Knee walls at z = +-10 with alcoves for the dormers
	Building.partition(parent, Vector3.new(-26, floorY, 10), Vector3.new(26, floorY, 10), 7.5, { { along = 12, w = 9, h = 7.5 }, { along = 40, w = 9, h = 7.5 } })
	Building.partition(parent, Vector3.new(-26, floorY, -10), Vector3.new(26, floorY, -10), 7.5, {})
	Building.partition(parent, Vector3.new(-26, floorY, -10), Vector3.new(-26, floorY, 10), 14, {})
	Building.partition(parent, Vector3.new(26, floorY, -10), Vector3.new(26, floorY, 10), 14, {})
	-- The chimney passes through
	part({ Name = "AtticChimney", Size = Vector3.new(5.5, 10, 4), Position = Vector3.new(-20, floorY + 5, -1.5), Color = Building.Colors.Brick, Material = Enum.Material.Brick, Parent = parent })
	-- Railing round the stair opening
	part({ Name = "AtticRail", Size = Vector3.new(0.3, 0.3, 10.5), Position = Vector3.new(3.9, floorY + 3, -0.75), Color = WALNUT, Material = Enum.Material.Wood, Parent = parent })
	part({ Name = "AtticRail", Size = Vector3.new(4.2, 0.3, 0.3), Position = Vector3.new(6, floorY + 3, 4.6), Color = WALNUT, Material = Enum.Material.Wood, Parent = parent })
	for _, z in { -6, -3, 0, 3, 4.5 } do
		part({ Name = "AtticBaluster", Size = Vector3.new(0.2, 3, 0.2), Position = Vector3.new(3.9, floorY + 1.5, z), Color = Building.Colors.Trim, Parent = parent })
	end

	-- Pip's room: bed, desk with a monitor, boxes, a trunk, fairy lights
	Furniture.bed(parent, CFrame.lookAt(Vector3.new(-10, floorY, -5.5), Vector3.new(-10, floorY, 10)), Color3.fromRGB(80, 160, 210))
	Places.spot("under_attic_bed", CFrame.new(-10, floorY + 0.3, -5.5), "under Pip's bed in the attic", "attic")
	Furniture.table(parent, CFrame.lookAt(Vector3.new(14, floorY, -8), Vector3.new(14, floorY, 10)), 5, 2.2, 3, Color3.fromRGB(230, 230, 230))
	local screen = part({ Name = "Monitor", Size = Vector3.new(2.6, 1.6, 0.2), Position = Vector3.new(14, floorY + 4.1, -8.6), Color = Color3.fromRGB(20, 20, 25), Parent = parent })
	local glow = Kit.surfaceText(screen, "PIP OS\nall tasks nominal", Enum.NormalId.Front, Color3.fromRGB(80, 255, 200), Enum.Font.Code)
	glow.BackgroundTransparency = 0
	glow.BackgroundColor3 = Color3.fromRGB(10, 30, 30)
	Furniture.chair(parent, CFrame.lookAt(Vector3.new(14, floorY, -6), Vector3.new(14, floorY, -10)), Color3.fromRGB(230, 230, 230))
	for i = 1, 5 do
		part({ Name = "Box", Size = Vector3.new(2.4, 2, 2.4), Position = Vector3.new(20 + (i % 2) * 2.6, floorY + 1 + math.floor((i - 1) / 2) * 2, 7 - (i % 3)), Color = Color3.fromRGB(190, 150, 100), Material = Enum.Material.Cardboard, Parent = parent })
	end
	part({ Name = "Trunk", Size = Vector3.new(4, 2.2, 2.4), Position = Vector3.new(-20, floorY + 1.1, 7.5), Color = Color3.fromRGB(80, 50, 35), Material = Enum.Material.Wood, Parent = parent })
	for i = 0, 18 do
		local x = -24 + i * 2.6
		local bulb = part({ Name = "FairyLight", Shape = Enum.PartType.Ball, Size = Vector3.new(0.35, 0.35, 0.35), Position = Vector3.new(x, floorY + 9.5 - math.abs(math.sin(i * 0.6)) * 0.6, 0), Color = Color3.fromHSV((i * 0.13) % 1, 0.5, 1), Material = Enum.Material.Neon, CanCollide = false, Parent = parent })
		if i % 4 == 0 then
			Kit.light(bulb, "PointLight", { Range = 9, Brightness = 0.7, Color = Color3.fromRGB(255, 220, 180) })
		end
	end
	Furniture.rug(parent, CFrame.new(0, floorY, 0), 12, 8, Color3.fromRGB(80, 160, 210), Color3.fromRGB(240, 240, 240))
	Places.add("attic", CFrame.new(-9, floorY, 2), Vector3.new(12, 1, 8), true)
end

local function sunroom(parent: Instance)
	floor(parent, -51, -32, -11, 9, Color3.fromRGB(170, 160, 150), Enum.Material.Slate, "SunroomFloor")
	part({ Name = "SunroomCeiling", Size = Vector3.new(19, 0.4, 20), Position = Vector3.new(-41.5, F + 9.3, -1), Color = Color3.fromRGB(245, 245, 240), Material = Enum.Material.WoodPlanks, Parent = parent })
	Furniture.rug(parent, at(-42, -1), 11, 9, Color3.fromRGB(220, 215, 195), Color3.fromRGB(60, 110, 120))
	local wicker = Color3.fromRGB(190, 160, 110)
	Furniture.sofa(parent, at(-42, 3.5, -42, -1), 8, wicker, Color3.fromRGB(240, 238, 230))
	Furniture.armchair(parent, at(-47.5, -3, -42, -1), wicker)
	Furniture.armchair(parent, at(-36.5, -3, -42, -1), wicker)
	Furniture.table(parent, at(-42, -1), 4, 2.4, 1.5, wicker)
	Furniture.plant(parent, Vector3.new(-50, F, 7.8), 2.2, Color3.fromRGB(230, 230, 225))
	Places.spot("in_flowerpot", CFrame.new(-50, F + 2, 7.8), "in the big potted fern in the sunroom", "sunroom")
	Furniture.plant(parent, Vector3.new(-50, F, -9.8), 1.8)
	Furniture.plant(parent, Vector3.new(-34, F, -9.8), 1.4)
	Furniture.ceilingLight(parent, Vector3.new(-41.5, F + 8.9, -1), 22)
	Places.add("sunroom", CFrame.new(-42, F, -6.5), Vector3.new(14, 1, 5), true)
end

local function mudroom(parent: Instance)
	floor(parent, 32, 40, -8, 6, Color3.fromRGB(120, 115, 108), Enum.Material.Slate, "MudroomFloor")
	part({ Name = "MudroomCeiling", Size = Vector3.new(8, 0.4, 14), Position = Vector3.new(36, F + 9.8, -1), Color = Building.Colors.Plaster, Parent = parent })
	part({ Name = "Bench", Size = Vector3.new(5, 0.4, 1.6), Position = Vector3.new(36, F + 1.7, 4.8), Color = Building.Colors.Trim, Material = Enum.Material.Wood, Parent = parent })
	part({ Name = "BenchBase", Size = Vector3.new(5, 1.5, 1.5), Position = Vector3.new(36, F + 0.75, 4.8), Color = Building.Colors.Trim, Material = Enum.Material.Wood, Parent = parent })
	for i = 0, 3 do
		part({ Name = "Boot", Size = Vector3.new(0.7, 1.2, 1.4), Position = Vector3.new(34.4 + i * 1.1, F + 0.6, 2.8), Color = i % 2 == 0 and Color3.fromRGB(40, 70, 45) or Color3.fromRGB(150, 40, 40), Material = Enum.Material.Rubber, Parent = parent })
	end
	Furniture.ceilingLight(parent, Vector3.new(36, F + 9.4, -1), 16)
	Places.add("mudroom", CFrame.new(36, F, -2), Vector3.new(5, 1, 6), true)
end

local function truck(parent: Instance, cf: CFrame)
	-- An old two-tone pickup. Mostly for looking at, partly for climbing on.
	local paint = Color3.fromRGB(70, 160, 160)
	local chrome = Color3.fromRGB(215, 215, 220)
	local function b(name, size, offset, color, material)
		return part({ Name = name, Size = size, CFrame = cf * CFrame.new(offset), Color = color, Material = material or Enum.Material.SmoothPlastic, Parent = parent })
	end
	b("Chassis", Vector3.new(6.4, 1, 17), Vector3.new(0, 2.2, 0), Color3.fromRGB(30, 30, 30))
	b("Hood", Vector3.new(6, 2.2, 5.5), Vector3.new(0, 3.8, -5.3), paint, Enum.Material.Metal)
	b("Grille", Vector3.new(4, 1.8, 0.3), Vector3.new(0, 3.6, -8.1), chrome, Enum.Material.Metal)
	b("Bumper", Vector3.new(6.6, 0.6, 0.6), Vector3.new(0, 2.4, -8.5), chrome, Enum.Material.Metal)
	b("Cab", Vector3.new(6, 4.6, 4.2), Vector3.new(0, 5, -0.5), paint, Enum.Material.Metal)
	b("CabRoof", Vector3.new(6, 0.4, 4.2), Vector3.new(0, 7.5, -0.5), Color3.fromRGB(240, 238, 230), Enum.Material.Metal)
	b("Windshield", Vector3.new(5.2, 2, 0.2), Vector3.new(0, 6.1, -2.65), Color3.fromRGB(150, 175, 185), Enum.Material.Glass).Transparency = 0.4
	b("Bed", Vector3.new(6, 0.4, 7), Vector3.new(0, 3.1, 5.5), Color3.fromRGB(120, 90, 60), Enum.Material.WoodPlanks)
	for _, x in { -2.9, 2.9 } do
		b("BedSide", Vector3.new(0.3, 2.2, 7), Vector3.new(x, 4.1, 5.5), paint, Enum.Material.Metal)
		for _, z in { -5.2, 5.6 } do
			local wheel = part({ Name = "Wheel", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 3, 3), CFrame = cf * CFrame.new(x * 1.05, 1.5, z), Color = Color3.fromRGB(25, 25, 25), Material = Enum.Material.Rubber, Parent = parent })
			part({ Name = "Hubcap", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.1, 1.3, 1.3), CFrame = wheel.CFrame, Color = chrome, Material = Enum.Material.Metal, Parent = parent })
		end
	end
	b("Tailgate", Vector3.new(6, 2.2, 0.3), Vector3.new(0, 4.1, 9), paint, Enum.Material.Metal)
	for _, x in { -2.2, 2.2 } do
		local h = b("Headlight", Vector3.new(1, 1, 0.3), Vector3.new(x, 3.9, -8.1), Color3.fromRGB(255, 250, 220), Enum.Material.Neon)
		h.Shape = Enum.PartType.Cylinder
		h.Size = Vector3.new(0.3, 1.1, 1.1)
		h.CFrame = cf * CFrame.new(x, 3.9, -8.1) * CFrame.Angles(0, math.rad(90), 0)
	end
end

local function garage(parent: Instance)
	local gf = part({ Name = "GarageFloor", Size = Vector3.new(25, 0.2, 27), Position = Vector3.new(53, F - 0.1, -2), Color = Color3.fromRGB(165, 162, 155), Material = Enum.Material.Concrete, Parent = parent })
	gf:SetAttribute("IsFloor", true)
	part({ Name = "GarageCeiling", Size = Vector3.new(25, 0.4, 27), Position = Vector3.new(53, F + 10.3, -2), Color = Color3.fromRGB(200, 190, 170), Material = Enum.Material.WoodPlanks, Parent = parent })
	truck(parent, CFrame.lookAt(Vector3.new(59, F, -2), Vector3.new(59, F, 20)))
	-- Workbench and pegboard along the back wall
	Furniture.table(parent, CFrame.lookAt(Vector3.new(48, F, -13.8), Vector3.new(48, F, 0)), 10, 2.6, 3.3, Color3.fromRGB(140, 110, 75))
	part({ Name = "Pegboard", Size = Vector3.new(10, 4, 0.2), Position = Vector3.new(48, F + 6.5, -14.8), Color = Color3.fromRGB(190, 160, 120), Material = Enum.Material.Cardboard, Parent = parent })
	local rng = Random.new(5)
	for i = 0, 7 do
		part({ Name = "Tool", Size = Vector3.new(0.25, rng:NextNumber(1, 2.4), 0.2), Position = Vector3.new(44 + i * 1.1, F + 6.6, -14.6), Color = i % 2 == 0 and Color3.fromRGB(200, 40, 40) or Color3.fromRGB(80, 80, 85), Material = Enum.Material.Metal, Parent = parent })
	end
	-- Red rolling toolbox
	part({ Name = "Toolbox", Size = Vector3.new(3, 4, 2), Position = Vector3.new(55.5, F + 2, -14), Color = Color3.fromRGB(190, 30, 30), Material = Enum.Material.Metal, Parent = parent })
	for d = 0, 3 do
		part({ Name = "Drawer", Size = Vector3.new(2.6, 0.1, 0.1), Position = Vector3.new(55.5, F + 0.8 + d * 0.9, -12.95), Color = Color3.fromRGB(200, 200, 200), Material = Enum.Material.Metal, Parent = parent })
	end
	Places.spot("garage_toolbox", CFrame.new(55.5, F + 4.2, -14), "in the top drawer of the red toolbox in the garage", "garage")
	-- Shelving with paint cans
	for level = 0, 3 do
		part({ Name = "Shelf", Size = Vector3.new(2, 0.2, 10), Position = Vector3.new(64.6, F + 0.5 + level * 2.2, -9), Color = Color3.fromRGB(120, 120, 125), Material = Enum.Material.Metal, Parent = parent })
		for i = 0, 3 do
			Kit.cylinder({ Name = "PaintCan", Color = Color3.fromHSV(rng:NextNumber(), 0.6, 0.85), Material = Enum.Material.Metal, Parent = parent }, Vector3.new(64.6, F + 0.6 + level * 2.2, -12.5 + i * 2.3), 1.3, 1.2)
		end
	end
	Places.fact("paint_cans", 16)
	-- Push mower
	part({ Name = "MowerDeck", Size = Vector3.new(2.4, 1, 2.6), Position = Vector3.new(43.5, F + 0.8, 6), Color = Color3.fromRGB(200, 40, 40), Material = Enum.Material.Metal, Parent = parent })
	part({ Name = "MowerHandle", Size = Vector3.new(0.2, 3.4, 0.2), CFrame = CFrame.new(43.5, F + 2.4, 7.6) * CFrame.Angles(math.rad(30), 0, 0), Color = Color3.fromRGB(40, 40, 40), Parent = parent })
	Furniture.ceilingLight(parent, Vector3.new(47, F + 9.9, -2), 22)
	Furniture.ceilingLight(parent, Vector3.new(59, F + 9.9, -2), 22)
	Places.add("garage", CFrame.new(47, F, -3), Vector3.new(9, 1, 18), true)
end

function Interior.build(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Interior"
	folder.Parent = parent
	local rng = Random.new(42)

	local H = EAVE - F
	-- Partitions
	Building.partition(folder, Vector3.new(-8, F, -17), Vector3.new(-8, F, 17), H, { { along = 26, w = 6 }, { along = 7, w = 6 } })
	Building.partition(folder, Vector3.new(8, F, -17), Vector3.new(8, F, 17), H, { { along = 5, w = 5 } })
	Building.partition(folder, Vector3.new(-31, F, 0), Vector3.new(-8, F, 0), H, { { along = 19, w = 5 } })
	Building.partition(folder, Vector3.new(8, F, 0), Vector3.new(31, F, 0), H, { { along = 18, w = 5 } })

	hall(folder)
	living(folder, rng)
	dining(folder)
	study(folder, rng)
	kitchen(folder)
	ceilings(folder)
	attic(folder)
	sunroom(folder)
	mudroom(folder)
	garage(folder)
	return folder
end

return Interior
