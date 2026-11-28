-- Terrain, street, front yard (picket fence, brick walk, boxwoods, driveway),
-- back yard (patio, vegetable garden, pond and dock, shed, orchard) and the
-- back field used for the big outdoor tasks.

local Kit = require(script.Parent.Parent.Kit)
local Places = require(script.Parent.Parent.Places)
local Building = require(script.Parent.Building)
local Furniture = require(script.Parent.Furniture)
local Nature = require(script.Parent.Nature)

local part = Kit.part

local Grounds = {}

local BRICK = Color3.fromRGB(184, 66, 48)
local MULCH = Color3.fromRGB(70, 48, 35)
local WHITE = Color3.fromRGB(245, 244, 238)

local function terrain()
	local t = workspace.Terrain
	t:Clear()
	t:FillBlock(CFrame.new(0, -6, -70), Vector3.new(660, 12, 600), Enum.Material.Grass)
	-- Pond: muddy rim, then dig and fill with water
	local pond = CFrame.new(60, -1, -72)
	t:FillCylinder(pond, 2.5, 24, Enum.Material.Mud)
	t:FillCylinder(pond * CFrame.new(0, -1.6, 0), 6, 20.5, Enum.Material.Air)
	t:FillCylinder(pond * CFrame.new(0, -2.6, 0), 4, 20.5, Enum.Material.Water)
	t:FillCylinder(pond * CFrame.new(0, -5.2, 0), 1.4, 21, Enum.Material.Mud)
	-- Gentle rise along the back of the property
	for i = 0, 10 do
		t:FillBall(Vector3.new(-300 + i * 60, -18, -345), 34, Enum.Material.Grass)
	end
end

local function street(parent: Instance)
	part({ Name = "Road", Size = Vector3.new(660, 0.4, 22), Position = Vector3.new(0, 0.1, 96), Color = Color3.fromRGB(55, 57, 60), Material = Enum.Material.Asphalt, Parent = parent })
	for _, dz in { -0.35, 0.35 } do
		part({ Name = "CenterLine", Size = Vector3.new(660, 0.05, 0.3), Position = Vector3.new(0, 0.33, 96 + dz), Color = Color3.fromRGB(235, 190, 40), Parent = parent })
	end
	part({ Name = "Curb", Size = Vector3.new(660, 0.8, 0.8), Position = Vector3.new(0, 0.3, 84.6), Color = Color3.fromRGB(190, 188, 182), Material = Enum.Material.Concrete, Parent = parent })
	part({ Name = "Sidewalk", Size = Vector3.new(660, 0.3, 5), Position = Vector3.new(0, 0.15, 81.7), Color = Color3.fromRGB(200, 198, 192), Material = Enum.Material.Pavement, Parent = parent })
	-- Mailbox on a white post (a hidden-clue spot)
	part({ Name = "MailboxPost", Size = Vector3.new(0.6, 4, 0.6), Position = Vector3.new(10, 2, 80.5), Color = WHITE, Material = Enum.Material.Wood, Parent = parent })
	local box = part({ Name = "Mailbox", Size = Vector3.new(1.6, 1.6, 3), Position = Vector3.new(10, 4.6, 80.5), Color = Color3.fromRGB(30, 35, 40), Material = Enum.Material.Metal, Parent = parent })
	part({ Name = "MailboxTop", Shape = Enum.PartType.Cylinder, Size = Vector3.new(3, 1.6, 1.6), CFrame = CFrame.new(10, 5.4, 80.5) * CFrame.Angles(0, math.rad(90), 0), Color = Color3.fromRGB(30, 35, 40), Material = Enum.Material.Metal, Parent = parent })
	part({ Name = "MailboxFlag", Size = Vector3.new(0.1, 1.4, 0.4), Position = Vector3.new(10.9, 5.4, 80.2), Color = Color3.fromRGB(200, 30, 30), Material = Enum.Material.Metal, Parent = parent })
	Kit.surfaceText(box, "THE TASKMAN", Enum.NormalId.Left, WHITE)
	Places.spot("inside_mailbox", CFrame.new(10, 4.8, 80.5), "inside the mailbox by the street", "front_lawn")
	Places.add("street", CFrame.new(0, 0.3, 96), Vector3.new(200, 1, 18), false)
end

local function picketFence(parent: Instance)
	local pickets = 0
	local function run(x0: number, x1: number, z: number)
		local rails = { 1, 2.9 }
		for _, y in rails do
			part({ Name = "Rail", Size = Vector3.new(x1 - x0, 0.35, 0.3), Position = Vector3.new((x0 + x1) / 2, y, z - 0.25), Color = WHITE, Material = Enum.Material.Wood, Parent = parent })
		end
		local x = x0 + 0.4
		while x < x1 - 0.2 do
			part({ Name = "Picket", Size = Vector3.new(0.4, 3.5, 0.2), Position = Vector3.new(x, 1.75, z), Color = WHITE, Material = Enum.Material.Wood, Parent = parent })
			part({ Name = "PicketTip", Size = Vector3.new(0.28, 0.28, 0.2), CFrame = CFrame.new(x, 3.5, z) * CFrame.Angles(0, 0, math.rad(45)), Color = WHITE, Material = Enum.Material.Wood, CanCollide = false, Parent = parent })
			pickets += 1
			x += 0.95
		end
		for px = x0, x1, 8 do
			part({ Name = "Post", Size = Vector3.new(0.7, 4.2, 0.7), Position = Vector3.new(px, 2.1, z - 0.1), Color = WHITE, Material = Enum.Material.Wood, Parent = parent })
			part({ Name = "PostCap", Size = Vector3.new(0.9, 0.3, 0.9), Position = Vector3.new(px, 4.35, z - 0.1), Color = WHITE, Material = Enum.Material.Wood, Parent = parent })
		end
	end
	run(-100, -3, 78)
	run(3, 44, 78)
	-- Gate standing open, with an arbor
	part({ Name = "Gate", Size = Vector3.new(0.2, 3.4, 5.6), CFrame = CFrame.new(3, 1.8, 75.2), Color = WHITE, Material = Enum.Material.Wood, Parent = parent })
	for _, x in { -3.2, 3.2 } do
		part({ Name = "ArborPost", Size = Vector3.new(0.6, 8, 0.6), Position = Vector3.new(x, 4, 78), Color = WHITE, Material = Enum.Material.Wood, Parent = parent })
	end
	part({ Name = "ArborTop", Size = Vector3.new(7.6, 0.5, 1.6), Position = Vector3.new(0, 8.2, 78), Color = WHITE, Material = Enum.Material.Wood, Parent = parent })
	-- Short side returns
	part({ Name = "Rail", Size = Vector3.new(0.3, 0.35, 30), Position = Vector3.new(-100, 2.9, 63), Color = WHITE, Material = Enum.Material.Wood, Parent = parent })
	part({ Name = "Rail", Size = Vector3.new(0.3, 0.35, 30), Position = Vector3.new(-100, 1, 63), Color = WHITE, Material = Enum.Material.Wood, Parent = parent })
	Places.fact("pickets", pickets)
end

local function frontYard(parent: Instance, rng: Random)
	-- Brick walk from the gate to the steps, with a soldier-course edge
	part({ Name = "Walk", Size = Vector3.new(5, 0.25, 52), Position = Vector3.new(0, 0.12, 52), Color = BRICK, Material = Enum.Material.Brick, Parent = parent })
	for _, x in { -2.7, 2.7 } do
		part({ Name = "WalkEdge", Size = Vector3.new(0.5, 0.35, 52), Position = Vector3.new(x, 0.17, 52), Color = Color3.fromRGB(125, 60, 45), Material = Enum.Material.Brick, Parent = parent })
	end
	-- Driveway to the garage, edged in brick
	part({ Name = "Driveway", Size = Vector3.new(14, 0.25, 64), Position = Vector3.new(53, 0.12, 52.5), Color = Color3.fromRGB(150, 148, 142), Material = Enum.Material.Pavement, Parent = parent })
	for _, x in { 45.7, 60.3 } do
		part({ Name = "DriveEdge", Size = Vector3.new(0.6, 0.35, 64), Position = Vector3.new(x, 0.17, 52.5), Color = BRICK, Material = Enum.Material.Brick, Parent = parent })
	end
	Places.add("driveway", CFrame.new(53, 0.3, 50), Vector3.new(12, 1, 50), false)

	-- Foundation beds with brick edging, boxwoods and hydrangeas
	local boxwoods = 0
	for _, bed in { { -31, -6 }, { 6, 31 } } do
		local x0, x1 = bed[1], bed[2]
		part({ Name = "Mulch", Size = Vector3.new(x1 - x0, 0.2, 5), Position = Vector3.new((x0 + x1) / 2, 0.1, 21), Color = MULCH, Material = Enum.Material.Ground, Parent = parent })
		part({ Name = "BedEdge", Size = Vector3.new(x1 - x0, 0.5, 0.5), Position = Vector3.new((x0 + x1) / 2, 0.25, 23.6), Color = BRICK, Material = Enum.Material.Brick, Parent = parent })
		for x = x0 + 2, x1 - 1, 4.2 do
			Nature.boxwood(parent, Vector3.new(x, 0, 21), rng:NextNumber(2.6, 3.2), rng)
			boxwoods += 1
		end
	end
	Places.fact("boxwoods", boxwoods)
	Nature.hydrangea(parent, Vector3.new(-34, 0, 13), 4, rng)
	Nature.hydrangea(parent, Vector3.new(-55, 0, 12), 4.5, rng)
	Nature.hydrangea(parent, Vector3.new(-55, 0, 2), 4, rng)
	Nature.flowers(parent, Vector3.new(-30, 0.2, 22.5), Vector3.new(-7, 0.2, 22.5), 26, rng)
	Nature.flowers(parent, Vector3.new(7, 0.2, 22.5), Vector3.new(30, 0.2, 22.5), 26, rng)

	-- A brick-edged lawn bed with a birdbath
	part({ Name = "BirdbathBed", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 10, 10), CFrame = CFrame.new(-34, 0.15, 52) * CFrame.Angles(0, 0, math.rad(90)), Color = MULCH, Material = Enum.Material.Ground, Parent = parent })
	part({ Name = "BirdbathEdge", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.25, 10.8, 10.8), CFrame = CFrame.new(-34, 0.12, 52) * CFrame.Angles(0, 0, math.rad(90)), Color = BRICK, Material = Enum.Material.Brick, Parent = parent })
	Kit.cylinder({ Name = "BirdbathStand", Color = Color3.fromRGB(185, 182, 175), Material = Enum.Material.Concrete, Parent = parent }, Vector3.new(-34, 0, 52), 3, 1.2)
	Kit.cylinder({ Name = "BirdbathBowl", Color = Color3.fromRGB(185, 182, 175), Material = Enum.Material.Concrete, Parent = parent }, Vector3.new(-34, 3, 52), 0.6, 4)
	Kit.cylinder({ Name = "BirdbathWater", Color = Color3.fromRGB(120, 170, 190), Material = Enum.Material.Glass, Transparency = 0.3, Parent = parent }, Vector3.new(-34, 3.55, 52), 0.1, 3.4)
	for _, x in { -36, -32 } do
		Nature.boxwood(parent, Vector3.new(x, 0, 50), 1.8, rng)
	end

	-- Lamp posts by the gate and drive
	local lamps = 0
	for _, pos in { Vector3.new(-6, 0, 76), Vector3.new(6, 0, 76), Vector3.new(44, 0, 76) } do
		Kit.cylinder({ Name = "LampPost", Color = Color3.fromRGB(25, 25, 25), Material = Enum.Material.Metal, Parent = parent }, pos, 8, 0.5)
		local head = part({ Name = "LampHead", Size = Vector3.new(1.4, 1.8, 1.4), Position = pos + Vector3.new(0, 8.9, 0), Color = Color3.fromRGB(25, 25, 25), Material = Enum.Material.Metal, Parent = parent })
		part({ Name = "LampGlass", Size = Vector3.new(1.1, 1.3, 1.1), Position = head.Position, Color = Color3.fromRGB(255, 225, 170), Material = Enum.Material.Neon, CanCollide = false, Parent = parent })
		Kit.light(head, "PointLight", { Range = 18, Brightness = 0.8, Color = Color3.fromRGB(255, 210, 160) })
		lamps += 1
	end
	Places.fact("lamp_posts", lamps)

	-- Big shade trees framing the house
	Nature.tree(parent, Vector3.new(-70, 0, 48), 46, rng)
	Nature.tree(parent, Vector3.new(-88, 0, 10), 40, rng)
	Nature.evergreen(parent, Vector3.new(82, 0, 36), 38, rng)
	Nature.tree(parent, Vector3.new(30, 0, 60), 30, rng, Color3.fromRGB(80, 120, 55))
	Places.fact("front_trees", 4)

	Places.add("front_lawn", CFrame.new(-40, 0.3, 52), Vector3.new(80, 1, 40), false)
	Places.add("front_porch", CFrame.new(0, 2.4, 21), Vector3.new(7, 1, 3), false)
end

local function patio(parent: Instance, rng: Random)
	part({ Name = "Patio", Size = Vector3.new(30, 0.3, 17), Position = Vector3.new(15, 0.15, -27.5), Color = BRICK, Material = Enum.Material.Brick, Parent = parent })
	-- Steps down from the back door
	part({ Name = "BackStep", Size = Vector3.new(6, 1.6, 2), Position = Vector3.new(-2, 0.8, -19), Color = BRICK, Material = Enum.Material.Brick, Parent = parent })
	part({ Name = "BackStepPath", Size = Vector3.new(5, 0.3, 10), Position = Vector3.new(-2, 0.15, -24), Color = BRICK, Material = Enum.Material.Brick, Parent = parent })
	Furniture.roundTable(parent, CFrame.new(16, 0.3, -27), 5, 3.1, Color3.fromRGB(40, 40, 42))
	for i = 0, 3 do
		local a = i / 4 * math.pi * 2
		Furniture.chair(parent, CFrame.lookAt(Vector3.new(16 + math.cos(a) * 3.6, 0.3, -27 + math.sin(a) * 3.6), Vector3.new(16, 0.3, -27)), Color3.fromRGB(40, 40, 42), Color3.fromRGB(240, 240, 235))
	end
	Places.spot("under_patio_chair", CFrame.new(19.6, 2.2, -27), "taped under a patio chair", "back_patio")
	-- Umbrella
	part({ Name = "UmbrellaPole", Size = Vector3.new(0.25, 9, 0.25), Position = Vector3.new(16, 4.8, -27), Color = Color3.fromRGB(200, 200, 200), Material = Enum.Material.Metal, Parent = parent })
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		part({
			Name = "UmbrellaPanel",
			Size = Vector3.new(4.4, 0.1, 4),
			CFrame = CFrame.new(16, 9, -27) * CFrame.Angles(0, a, 0) * CFrame.new(0, -0.6, -2.2) * CFrame.Angles(math.rad(-15), 0, 0),
			Color = i % 2 == 0 and Color3.fromRGB(30, 90, 140) or WHITE,
			Material = Enum.Material.Fabric,
			CanCollide = false,
			Parent = parent,
		})
	end
	-- Kettle grill
	Kit.ball({ Name = "Grill", Color = Color3.fromRGB(20, 20, 22), Material = Enum.Material.Metal, Parent = parent }, Vector3.new(27, 3.4, -32), 2.6)
	for i = 0, 2 do
		local a = i / 3 * math.pi * 2
		part({ Name = "GrillLeg", Size = Vector3.new(0.15, 3, 0.15), Position = Vector3.new(27 + math.cos(a) * 0.9, 1.6, -32 + math.sin(a) * 0.9), Color = Color3.fromRGB(20, 20, 22), Parent = parent })
	end
	Furniture.plant(parent, Vector3.new(2, 0.3, -21), 1.6)
	Furniture.plant(parent, Vector3.new(29, 0.3, -21), 1.6)
	Places.add("back_patio", CFrame.new(15, 0.3, -29), Vector3.new(26, 1, 12), false)
end

local function vegetableGarden(parent: Instance, rng: Random)
	local beds = 0
	for row = 0, 1 do
		for col = 0, 2 do
			local c = Vector3.new(-95 + col * 13, 0, -36 - row * 14)
			part({ Name = "RaisedBed", Size = Vector3.new(10, 1.6, 6), Position = c + Vector3.new(0, 0.8, 0), Color = Color3.fromRGB(140, 100, 65), Material = Enum.Material.WoodPlanks, Parent = parent })
			part({ Name = "Soil", Size = Vector3.new(9.4, 0.2, 5.4), Position = c + Vector3.new(0, 1.65, 0), Color = MULCH, Material = Enum.Material.Ground, Parent = parent })
			for i = 0, 5 do
				local crop = (row * 3 + col) % 3
				local p = c + Vector3.new(-3.8 + i * 1.5, 2.2, rng:NextNumber(-1.2, 1.2))
				if crop == 0 then
					Kit.ball({ Name = "Cabbage", Color = Color3.fromRGB(110, 170, 80), Material = Enum.Material.LeafyGrass, CanCollide = false, Parent = parent }, p, 1.2)
				elseif crop == 1 then
					Kit.ball({ Name = "TomatoPlant", Color = Color3.fromRGB(60, 120, 50), Material = Enum.Material.LeafyGrass, CanCollide = false, Parent = parent }, p + Vector3.new(0, 0.6, 0), 1.4)
					Kit.ball({ Name = "Tomato", Color = Color3.fromRGB(220, 50, 40), CanCollide = false, Parent = parent }, p + Vector3.new(0.5, 0.4, 0.4), 0.5)
				else
					part({ Name = "CornStalk", Size = Vector3.new(0.3, 4, 0.3), Position = p + Vector3.new(0, 1.6, 0), Color = Color3.fromRGB(110, 150, 60), CanCollide = false, Parent = parent })
				end
			end
			beds += 1
		end
	end
	Places.fact("raised_beds", beds)
	-- Scarecrow
	local s = Vector3.new(-70, 0, -43)
	part({ Name = "ScarecrowPole", Size = Vector3.new(0.4, 8, 0.4), Position = s + Vector3.new(0, 4, 0), Color = Color3.fromRGB(110, 80, 50), Material = Enum.Material.Wood, Parent = parent })
	part({ Name = "ScarecrowArms", Size = Vector3.new(6, 0.35, 0.35), Position = s + Vector3.new(0, 6, 0), Color = Color3.fromRGB(110, 80, 50), Material = Enum.Material.Wood, Parent = parent })
	part({ Name = "ScarecrowShirt", Size = Vector3.new(3, 3, 1.2), Position = s + Vector3.new(0, 5.2, 0), Color = Color3.fromRGB(170, 50, 50), Material = Enum.Material.Fabric, Parent = parent })
	Kit.ball({ Name = "ScarecrowHead", Color = Color3.fromRGB(230, 200, 140), Material = Enum.Material.Fabric, Parent = parent }, s + Vector3.new(0, 7.6, 0), 1.6)
	part({ Name = "ScarecrowHat", Size = Vector3.new(2.6, 0.2, 2.6), Position = s + Vector3.new(0, 8.4, 0), Color = Color3.fromRGB(200, 170, 90), Material = Enum.Material.Fabric, Parent = parent })
	-- Birdhouse on a post (hidden-clue spot)
	part({ Name = "BirdhousePost", Size = Vector3.new(0.5, 6, 0.5), Position = Vector3.new(-60, 3, -62), Color = WHITE, Material = Enum.Material.Wood, Parent = parent })
	part({ Name = "Birdhouse", Size = Vector3.new(1.8, 2, 1.8), Position = Vector3.new(-60, 7, -62), Color = Color3.fromRGB(80, 130, 170), Material = Enum.Material.Wood, Parent = parent })
	Building.gableRoof(parent, CFrame.new(-60, 8, -62), 1.8, 1.8, 0.9, { overhang = 0.3, rake = 0.2, color = Color3.fromRGB(150, 40, 40), gableColor = Color3.fromRGB(80, 130, 170) })
	Places.spot("in_birdhouse", CFrame.new(-60, 7, -62), "inside the blue birdhouse by the vegetable garden", "vegetable_garden")
	Places.add("vegetable_garden", CFrame.new(-82, 0.3, -43), Vector3.new(40, 1, 30), false)
end

local function shed(parent: Instance, rng: Random)
	local x, z = -78, -100
	local base = 0.5
	part({ Name = "ShedFloor", Size = Vector3.new(14, 0.6, 12), Position = Vector3.new(x, 0.25, z), Color = Color3.fromRGB(150, 120, 90), Material = Enum.Material.WoodPlanks, Parent = parent })
	Building.wall(parent, Vector3.new(x - 7, base, z + 6), Vector3.new(x + 7, base, z + 6), 8, {
		{ along = 7, y = 0, w = 4.4, h = 7, kind = "door", color = Color3.fromRGB(160, 40, 40), openAngle = 95 },
	}, { style = "shake", seed = 51 })
	Building.wall(parent, Vector3.new(x + 7, base, z - 6), Vector3.new(x - 7, base, z - 6), 8, {}, { style = "shake", seed = 52 })
	Building.wall(parent, Vector3.new(x - 7, base, z - 6), Vector3.new(x - 7, base, z + 6), 8, {
		{ along = 6, y = 3, w = 3, h = 3, kind = "window", shutters = false, grid = { 2, 2 } },
	}, { style = "shake", seed = 53 })
	Building.wall(parent, Vector3.new(x + 7, base, z + 6), Vector3.new(x + 7, base, z - 6), 8, {}, { style = "shake", seed = 54 })
	Building.gableRoof(parent, CFrame.new(x, base + 8, z), 14, 12, 4.5, { overhang = 0.8, rake = 0.6, gableColor = Building.Colors.Shake })
	for level = 0, 2 do
		part({ Name = "ShedShelf", Size = Vector3.new(12, 0.25, 1.8), Position = Vector3.new(x, base + 1 + level * 2.2, z - 4.8), Color = Color3.fromRGB(140, 110, 75), Material = Enum.Material.Wood, Parent = parent })
	end
	for i = 0, 4 do
		part({ Name = "FlowerPot", Size = Vector3.new(1, 1, 1), Position = Vector3.new(x - 4 + i * 2, base + 3.8, z - 4.8), Color = Color3.fromRGB(180, 100, 65), Material = Enum.Material.Slate, Parent = parent })
	end
	Places.spot("shed_shelf", CFrame.new(x + 3, base + 1.5, z - 4.8), "on the bottom shelf in the garden shed", "shed_yard")
	-- Wheelbarrow outside (hidden-clue spot)
	local wb = Vector3.new(x + 10, 0, z + 9)
	part({ Name = "WheelbarrowTub", Size = Vector3.new(3, 1.4, 4), CFrame = CFrame.new(wb + Vector3.new(0, 1.8, 0)) * CFrame.Angles(math.rad(-8), 0, 0), Color = Color3.fromRGB(40, 110, 60), Material = Enum.Material.Metal, Parent = parent })
	part({ Name = "WheelbarrowWheel", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 1.6, 1.6), CFrame = CFrame.new(wb + Vector3.new(0, 0.8, -2.4)), Color = Color3.fromRGB(25, 25, 25), Material = Enum.Material.Rubber, Parent = parent })
	for _, dx in { -1.1, 1.1 } do
		part({ Name = "WheelbarrowHandle", Size = Vector3.new(0.2, 0.2, 4), Position = wb + Vector3.new(dx, 1.6, 2.6), Color = Color3.fromRGB(140, 110, 75), Material = Enum.Material.Wood, Parent = parent })
	end
	Places.spot("in_wheelbarrow", CFrame.new(wb + Vector3.new(0, 2.2, 0)), "in the green wheelbarrow by the shed", "shed_yard")
	Places.add("shed_yard", CFrame.new(x + 6, 0.3, z + 18), Vector3.new(30, 1, 16), false)
	Nature.tree(parent, Vector3.new(x - 16, 0, z - 10), 34, rng)
end

local function pond(parent: Instance)
	-- Dock out into the pond with a bench at the end
	local deckY = 0.9
	part({ Name = "Dock", Size = Vector3.new(5, 0.4, 16), Position = Vector3.new(60, deckY, -56), Color = Color3.fromRGB(150, 120, 90), Material = Enum.Material.WoodPlanks, Parent = parent })
	for _, dz in { -7, -1, 5 } do
		for _, dx in { -2.3, 2.3 } do
			Kit.cylinder({ Name = "Piling", Color = Color3.fromRGB(110, 90, 70), Material = Enum.Material.Wood, Parent = parent }, Vector3.new(60 + dx, -4, -56 + dz), 5.6, 0.6)
		end
	end
	part({ Name = "DockBench", Size = Vector3.new(4, 0.4, 1.4), Position = Vector3.new(60, deckY + 1.8, -62.4), Color = Color3.fromRGB(110, 80, 55), Material = Enum.Material.Wood, Parent = parent })
	for _, dx in { -1.6, 1.6 } do
		part({ Name = "BenchLeg", Size = Vector3.new(0.3, 1.6, 1.2), Position = Vector3.new(60 + dx, deckY + 0.9, -62.4), Color = Color3.fromRGB(110, 80, 55), Parent = parent })
	end
	Places.spot("under_dock_bench", CFrame.new(60, deckY + 1.4, -62.4), "under the bench at the end of the dock", "pond")
	-- Rowboat pulled up on the bank
	part({ Name = "Rowboat", Size = Vector3.new(4, 1.5, 10), CFrame = CFrame.new(40, 0.8, -60) * CFrame.Angles(0, math.rad(30), math.rad(4)), Color = Color3.fromRGB(200, 70, 50), Material = Enum.Material.Wood, Parent = parent })
	-- Cattails round the rim
	local rng = Random.new(9)
	for i = 0, 22 do
		local a = i / 23 * math.pi * 2
		if math.abs(a - math.pi / 2 * 3) > 0.4 then
			local p = Vector3.new(60 + math.cos(a) * 21.5, 0, -72 + math.sin(a) * 21.5)
			part({ Name = "Reed", Size = Vector3.new(0.15, 4, 0.15), Position = p + Vector3.new(0, 2, 0), Color = Color3.fromRGB(110, 140, 60), CanCollide = false, Parent = parent })
			part({ Name = "Cattail", Size = Vector3.new(0.35, 0.9, 0.35), Position = p + Vector3.new(rng:NextNumber(-0.1, 0.1), 4, 0), Color = Color3.fromRGB(100, 65, 40), CanCollide = false, Parent = parent })
		end
	end
	Places.add("pond", CFrame.new(60, 0.3, -42), Vector3.new(30, 1, 8), false)
end

local function orchard(parent: Instance, rng: Random)
	local count = 0
	for i = 0, 2 do
		for j = 0, 3 do
			local fruit = (i + j) % 3 == 0 and Color3.fromRGB(240, 200, 60) or Color3.fromRGB(200, 40, 35)
			Nature.fruitTree(parent, Vector3.new(-150 + i * 18 + rng:NextNumber(-1.5, 1.5), 0, -50 - j * 20 + rng:NextNumber(-1.5, 1.5)), rng, fruit)
			count += 1
		end
	end
	Places.fact("orchard_trees", count)
	Places.add("orchard", CFrame.new(-132, 0.3, -80), Vector3.new(44, 1, 70), false)
end

local function backYard(parent: Instance, rng: Random)
	-- Gravel path from the patio to the barn
	part({ Name = "Path", Size = Vector3.new(6, 0.25, 100), Position = Vector3.new(20, 0.12, -86), Color = Color3.fromRGB(190, 180, 160), Material = Enum.Material.Pebble, Parent = parent })
	-- Tire swing on a big oak
	local oak = Nature.tree(parent, Vector3.new(-20, 0, -118), 44, rng)
	part({ Name = "SwingBranch", Size = Vector3.new(14, 1.2, 1.2), Position = Vector3.new(-13, 20, -118), Color = Color3.fromRGB(95, 78, 62), Material = Enum.Material.Wood, Parent = oak })
	part({ Name = "SwingRope", Size = Vector3.new(0.15, 13, 0.15), Position = Vector3.new(-9, 13.5, -118), Color = Color3.fromRGB(200, 180, 130), Material = Enum.Material.Fabric, Parent = oak })
	part({ Name = "Tire", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 3.2, 3.2), CFrame = CFrame.new(-9, 6.5, -118), Color = Color3.fromRGB(25, 25, 25), Material = Enum.Material.Rubber, Parent = oak })

	-- Tree line around the property
	for i = 0, 14 do
		Nature.tree(parent, Vector3.new(-280 + i * 40 + rng:NextNumber(-8, 8), 0, -340 + rng:NextNumber(-10, 10)), rng:NextNumber(40, 60), rng)
	end
	for i = 0, 7 do
		for _, x in { -230, 230 } do
			local fn = rng:NextNumber() < 0.4 and Nature.evergreen or Nature.tree
			fn(parent, Vector3.new(x + rng:NextNumber(-12, 12), 0, 40 - i * 45), rng:NextNumber(38, 56), rng)
		end
	end
	for _, p in { Vector3.new(-50, 0, -28), Vector3.new(95, 0, -30), Vector3.new(110, 0, -110), Vector3.new(-190, 0, -150), Vector3.new(-40, 0, -200) } do
		Nature.tree(parent, p, rng:NextNumber(36, 48), rng)
	end
	Places.add("back_lawn", CFrame.new(-8, 0.3, -70), Vector3.new(70, 1, 50), false)
end

local function backField(parent: Instance)
	-- Split-rail fence around the back field
	local x0, x1, z0, z1 = -150, 150, -320, -205
	local function rail(a: Vector3, b: Vector3)
		local mid = (a + b) / 2
		for _, y in { 1.6, 3.2 } do
			part({ Name = "SplitRail", Size = Vector3.new(0.5, 0.5, (b - a).Magnitude), CFrame = CFrame.lookAt(mid + Vector3.new(0, y, 0), b + Vector3.new(0, y, 0)), Color = Color3.fromRGB(130, 105, 80), Material = Enum.Material.Wood, Parent = parent })
		end
	end
	local corners = { Vector3.new(x0, 0, z1), Vector3.new(x1, 0, z1), Vector3.new(x1, 0, z0), Vector3.new(x0, 0, z0) }
	for i = 1, 4 do
		local a, b = corners[i], corners[i % 4 + 1]
		local steps = math.floor((b - a).Magnitude / 12)
		for s = 0, steps - 1 do
			local pa = a:Lerp(b, s / steps)
			local pb = a:Lerp(b, (s + 1) / steps)
			-- leave a gate gap in the middle of the near side
			if not (i == 1 and math.abs((pa.X + pb.X) / 2) < 10) then
				rail(pa, pb)
			end
			part({ Name = "FencePost", Size = Vector3.new(0.7, 4.4, 0.7), Position = pa + Vector3.new(0, 2.2, 0), Color = Color3.fromRGB(120, 95, 70), Material = Enum.Material.Wood, Parent = parent })
		end
	end
	-- Mown field: a slightly lighter grass mat so it reads as "the arena"
	part({ Name = "MownField", Size = Vector3.new(x1 - x0 - 4, 0.1, z1 - z0 - 4), Position = Vector3.new((x0 + x1) / 2, 0.05, (z0 + z1) / 2), Color = Color3.fromRGB(100, 190, 66), Material = Enum.Material.Grass, Parent = parent })
	Places.add("back_field", CFrame.new(0, 0.1, -262), Vector3.new(290, 1, 108), false)
end

-- Soft glowing motes drifting over a place (pollen by day, fireflies at dusk).
local function motes(parent: Instance, center: Vector3, size: Vector3, color: Color3)
	local p = part({ Name = "Motes", Size = size, Position = center, Transparency = 1, CanCollide = false, CanTouch = false, CanQuery = false, Parent = parent })
	local e = Instance.new("ParticleEmitter")
	e.Color = ColorSequence.new(color)
	e.LightEmission = 1
	e.Size = NumberSequence.new(0.18)
	e.Transparency = NumberSequence.new(0.2, 1)
	e.Lifetime = NumberRange.new(4, 7)
	e.Rate = 6
	e.Speed = NumberRange.new(0.5, 1.5)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Parent = p
end

function Grounds.build(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Grounds"
	folder.Parent = parent
	local rng = Random.new(2024)
	terrain()
	street(folder)
	picketFence(folder)
	frontYard(folder, rng)
	patio(folder, rng)
	vegetableGarden(folder, rng)
	shed(folder, rng)
	pond(folder)
	orchard(folder, rng)
	backYard(folder, rng)
	backField(folder)
	motes(folder, Vector3.new(-30, 4, 50), Vector3.new(90, 6, 40), Color3.fromRGB(255, 240, 170))
	motes(folder, Vector3.new(0, 4, -70), Vector3.new(90, 6, 60), Color3.fromRGB(255, 230, 140))
	motes(folder, Vector3.new(60, 2.5, -72), Vector3.new(40, 3, 40), Color3.fromRGB(170, 255, 200))
	return folder
end

return Grounds
