-- Prop factory. Props.make(kind, cframe, opts) returns a Model whose parts are
-- welded to its PrimaryPart. cframe is where the bottom-centre of the prop sits.
-- opts.anchored (default true), opts.color (tint override), opts.scale.

local Kit = require(script.Parent.Kit)

local Props = {}

type Builder = (add: (shape: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material?) -> BasePart, color: Color3?) -> ()

local SMOOTH = Enum.Material.SmoothPlastic
local WOOD = Enum.Material.Wood
local METAL = Enum.Material.Metal

local function at(x: number, y: number, z: number): CFrame
	return CFrame.new(x, y, z)
end

local builders: { [string]: { height: number, build: Builder } } = {}

local function def(name: string, height: number, build: Builder)
	builders[name] = { height = height, build = build }
end

-- Rubber ducks ---------------------------------------------------------------
local function duck(color: Color3, brows: boolean, shiny: boolean): Builder
	return function(add)
		local mat = shiny and Enum.Material.Neon or SMOOTH
		add("ball", Vector3.new(2.2, 2.2, 2.2), at(0, 1.1, 0), color, mat)
		add("ball", Vector3.new(1.4, 1.4, 1.4), at(0, 2.3, -0.6), color, mat)
		add("block", Vector3.new(0.7, 0.3, 0.7), at(0, 2.2, -1.4), Color3.fromRGB(255, 130, 30))
		add("ball", Vector3.new(1, 0.6, 1.2), at(0, 1.7, 0.9), color, mat)
		for _, x in { -0.32, 0.32 } do
			add("ball", Vector3.new(0.22, 0.22, 0.22), at(x, 2.5, -1.2), Color3.new(0, 0, 0))
			if brows then
				add("block", Vector3.new(0.4, 0.08, 0.08), at(x, 2.75, -1.18) * CFrame.Angles(0, 0, x > 0 and 0.5 or -0.5), Color3.fromRGB(60, 40, 20))
			end
		end
	end
end
def("duck", 3, duck(Color3.fromRGB(255, 215, 40), false, false))
def("golden_duck", 3, duck(Color3.fromRGB(255, 185, 0), false, true))
def("fraud_duck", 3, duck(Color3.fromRGB(255, 205, 70), true, false))

-- Food -------------------------------------------------------------------------
def("egg", 1.8, function(add)
	local p = add("block", Vector3.new(1.3, 1.7, 1.3), at(0, 0.85, 0), Color3.fromRGB(250, 245, 230))
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
end)
def("golden_egg", 1.8, function(add)
	local p = add("block", Vector3.new(1.3, 1.7, 1.3), at(0, 0.85, 0), Color3.fromRGB(255, 200, 40), Enum.Material.Neon)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
end)
def("watermelon", 2.6, function(add)
	local p = add("block", Vector3.new(3.6, 2.6, 2.6), at(0, 1.3, 0), Color3.fromRGB(60, 130, 50))
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	for i = -1, 1 do
		local s = add("block", Vector3.new(3.62, 2.62, 0.3), at(0, 1.3, i * 0.7), Color3.fromRGB(40, 95, 40))
		local m2 = Instance.new("SpecialMesh")
		m2.MeshType = Enum.MeshType.Sphere
		m2.Scale = Vector3.new(1, 1, 1)
		m2.Parent = s
	end
end)
def("pumpkin", 2.6, function(add)
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		add("ball", Vector3.new(2.2, 2.2, 2.2), at(math.cos(a) * 0.55, 1.2, math.sin(a) * 0.55), Color3.fromRGB(235, 125, 30))
	end
	add("cylinder", Vector3.new(0.8, 0.4, 0.4), at(0, 2.5, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(90, 110, 40))
end)
local function fruit(color: Color3, size: number, stem: boolean): Builder
	return function(add)
		add("ball", Vector3.new(size, size, size), at(0, size / 2, 0), color)
		if stem then
			add("block", Vector3.new(0.12, 0.4, 0.12), at(0, size + 0.1, 0), Color3.fromRGB(90, 60, 30))
			add("block", Vector3.new(0.35, 0.06, 0.2), at(0.2, size + 0.15, 0), Color3.fromRGB(60, 140, 50))
		end
	end
end
def("apple", 1.2, fruit(Color3.fromRGB(200, 30, 35), 1.1, true))
def("golden_apple", 1.2, fruit(Color3.fromRGB(255, 200, 40), 1.1, true))
def("rotten_apple", 1.2, fruit(Color3.fromRGB(110, 90, 40), 1.1, true))
def("lemon", 1, fruit(Color3.fromRGB(250, 225, 60), 0.9, false))
def("orange", 1.1, fruit(Color3.fromRGB(245, 140, 30), 1, false))
def("tomato", 1.1, fruit(Color3.fromRGB(220, 40, 30), 1, true))
def("donut", 0.7, function(add)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		add("ball", Vector3.new(0.7, 0.7, 0.7), at(math.cos(a) * 0.55, 0.35, math.sin(a) * 0.55), Color3.fromRGB(225, 130, 170))
	end
end)
def("hot_dog", 0.8, function(add)
	add("cylinder", Vector3.new(2.2, 0.8, 0.8), at(0, 0.4, 0), Color3.fromRGB(225, 180, 110))
	add("cylinder", Vector3.new(2.5, 0.5, 0.5), at(0, 0.75, 0), Color3.fromRGB(180, 70, 50))
	add("block", Vector3.new(2, 0.08, 0.15), at(0, 1.02, 0), Color3.fromRGB(245, 200, 40))
end)
def("pie", 0.8, function(add)
	add("cylinder", Vector3.new(0.6, 2.4, 2.4), at(0, 0.3, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(220, 170, 100))
	add("cylinder", Vector3.new(0.15, 2.1, 2.1), at(0, 0.65, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(150, 40, 60))
end)
def("jellybean", 0.4, function(add)
	add("ball", Vector3.new(0.35, 0.35, 0.35), at(0, 0.18, 0), Color3.fromHSV(math.random(), 0.7, 0.95))
end)

-- Household --------------------------------------------------------------------
def("crate", 3.6, function(add, color)
	local c = color or Color3.fromRGB(175, 130, 80)
	add("block", Vector3.new(3.6, 3.6, 3.6), at(0, 1.8, 0), c, Enum.Material.WoodPlanks)
	for _, y in { 0.25, 3.35 } do
		add("block", Vector3.new(3.7, 0.4, 3.7), at(0, y, 0), Kit.vary(c, 0.08), WOOD)
	end
end)
def("book", 0.6, function(add, color)
	local c = color or Color3.fromHSV(math.random(), 0.6, 0.6)
	add("block", Vector3.new(2, 0.5, 1.5), at(0, 0.25, 0), c)
	add("block", Vector3.new(1.9, 0.42, 1.42), at(0.07, 0.25, 0), Color3.fromRGB(245, 240, 225))
end)
def("can", 1.6, function(add, color)
	local c = color or Color3.fromRGB(200, 40, 40)
	add("cylinder", Vector3.new(1.6, 1.1, 1.1), at(0, 0.8, 0) * CFrame.Angles(0, 0, math.rad(90)), c, METAL)
	add("cylinder", Vector3.new(0.7, 1.12, 1.12), at(0, 0.8, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(240, 240, 240))
end)
def("pillow", 1, function(add, color)
	add("block", Vector3.new(3, 0.9, 2), at(0, 0.45, 0), color or Color3.fromRGB(240, 235, 225), Enum.Material.Fabric)
end)
def("hay_bale", 2.4, function(add)
	add("block", Vector3.new(4, 2.4, 2.6), at(0, 1.2, 0), Color3.fromRGB(215, 185, 100), Enum.Material.Fabric)
	for _, x in { -1, 1 } do
		add("block", Vector3.new(0.12, 2.45, 2.65), at(x, 1.2, 0), Color3.fromRGB(150, 110, 60), Enum.Material.Fabric)
	end
end)
def("sock", 0.6, function(add, color)
	local c = color or Color3.fromHSV(math.random(), 0.5, 0.85)
	add("block", Vector3.new(0.7, 0.4, 2), at(0, 0.2, 0), c, Enum.Material.Fabric)
	add("block", Vector3.new(0.7, 0.4, 0.9), at(0, 0.2, -1.2), c, Enum.Material.Fabric)
	add("block", Vector3.new(0.72, 0.42, 0.3), at(0, 0.2, 0.9), Color3.new(1, 1, 1), Enum.Material.Fabric)
end)
def("toilet_roll", 1.2, function(add)
	add("cylinder", Vector3.new(1.2, 1.2, 1.2), at(0, 0.6, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(250, 250, 250), Enum.Material.Fabric)
end)
def("teapot", 1.6, function(add)
	add("ball", Vector3.new(1.6, 1.4, 1.6), at(0, 0.7, 0), Color3.fromRGB(240, 240, 245), Enum.Material.Marble)
	add("block", Vector3.new(0.25, 0.25, 1), at(0, 0.8, -1) * CFrame.Angles(math.rad(-30), 0, 0), Color3.fromRGB(240, 240, 245), Enum.Material.Marble)
	add("ball", Vector3.new(0.4, 0.4, 0.4), at(0, 1.5, 0), Color3.fromRGB(80, 120, 180))
end)
def("teacup", 0.8, function(add)
	add("cylinder", Vector3.new(0.7, 1, 1), at(0, 0.35, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(240, 240, 245), Enum.Material.Marble)
	add("cylinder", Vector3.new(0.1, 1.5, 1.5), at(0, 0.05, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(240, 240, 245), Enum.Material.Marble)
end)
def("bucket", 2, function(add, color)
	add("cylinder", Vector3.new(2, 1.8, 1.8), at(0, 1, 0) * CFrame.Angles(0, 0, math.rad(90)), color or Color3.fromRGB(60, 120, 200), METAL)
	add("block", Vector3.new(1.9, 0.1, 0.1), at(0, 2.3, 0), Color3.fromRGB(120, 120, 120), METAL)
end)
def("sponge", 0.6, function(add)
	add("block", Vector3.new(1.2, 0.6, 0.8), at(0, 0.3, 0), Color3.fromRGB(250, 220, 70), Enum.Material.Fabric)
end)
def("spoon", 0.3, function(add, color)
	local c = color or Color3.fromRGB(255, 200, 40)
	add("block", Vector3.new(0.2, 0.1, 1.4), at(0, 0.15, 0.4), c, METAL)
	add("ball", Vector3.new(0.6, 0.2, 0.8), at(0, 0.15, -0.5), c, METAL)
end)
def("glasses", 0.4, function(add)
	for _, x in { -0.45, 0.45 } do
		add("cylinder", Vector3.new(0.08, 0.7, 0.7), at(x, 0.35, 0) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(20, 20, 20))
	end
	add("block", Vector3.new(0.3, 0.06, 0.06), at(0, 0.45, 0), Color3.fromRGB(20, 20, 20))
end)
def("bolt", 0.5, function(add)
	add("cylinder", Vector3.new(0.3, 0.8, 0.8), at(0, 0.15, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(170, 170, 175), METAL)
	add("cylinder", Vector3.new(1, 0.35, 0.35), at(0, 0.5, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(170, 170, 175), METAL)
end)
def("key", 0.3, function(add)
	add("cylinder", Vector3.new(0.12, 0.6, 0.6), at(0, 0.1, -0.4) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(220, 180, 60), METAL)
	add("block", Vector3.new(0.18, 0.1, 1), at(0, 0.1, 0.3), Color3.fromRGB(220, 180, 60), METAL)
end)
def("trophy", 2, function(add)
	add("block", Vector3.new(1, 0.4, 1), at(0, 0.2, 0), Color3.fromRGB(60, 40, 30), WOOD)
	add("block", Vector3.new(0.3, 0.8, 0.3), at(0, 0.8, 0), Color3.fromRGB(230, 180, 50), METAL)
	add("cylinder", Vector3.new(0.9, 1.1, 1.1), at(0, 1.6, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(230, 180, 50), METAL)
end)
def("chair", 4.6, function(add, color)
	local c = color or Color3.fromRGB(200, 200, 195)
	add("block", Vector3.new(2, 0.3, 2), at(0, 2, 0), c, WOOD)
	add("block", Vector3.new(2, 2.4, 0.25), at(0, 3.4, 0.9), c, WOOD)
	for _, x in { -0.85, 0.85 } do
		for _, z in { -0.85, 0.85 } do
			add("block", Vector3.new(0.2, 1.9, 0.2), at(x, 0.95, z), c, WOOD)
		end
	end
end)

-- Garden / outdoors -----------------------------------------------------------------
def("gnome", 2.6, function(add)
	add("block", Vector3.new(1.2, 0.3, 1.2), at(0, 0.15, 0), Color3.fromRGB(90, 90, 90), Enum.Material.Slate)
	add("block", Vector3.new(1.1, 1.1, 1), at(0, 0.85, 0), Color3.fromRGB(50, 90, 170))
	add("ball", Vector3.new(0.9, 0.9, 0.9), at(0, 1.7, 0), Color3.fromRGB(240, 200, 170))
	add("block", Vector3.new(0.8, 0.6, 0.3), at(0, 1.4, -0.4), Color3.fromRGB(240, 240, 240))
	local hat = add("block", Vector3.new(0.9, 1, 0.9), at(0, 2.4, 0), Color3.fromRGB(200, 30, 30))
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Wedge
	m.Parent = hat
end)
def("cone", 2.4, function(add)
	add("block", Vector3.new(1.8, 0.2, 1.8), at(0, 0.1, 0), Color3.fromRGB(240, 110, 30))
	for i = 0, 3 do
		local s = 1.3 - i * 0.28
		add("cylinder", Vector3.new(0.55, s, s), at(0, 0.45 + i * 0.5, 0) * CFrame.Angles(0, 0, math.rad(90)), i == 2 and Color3.new(1, 1, 1) or Color3.fromRGB(240, 110, 30))
	end
end)
def("flag", 6, function(add, color)
	add("block", Vector3.new(0.2, 6, 0.2), at(0, 3, 0), Color3.fromRGB(230, 230, 230), METAL)
	add("block", Vector3.new(0.1, 1.6, 2.4), at(0, 5, -1.2), color or Color3.fromRGB(220, 40, 40), Enum.Material.Fabric)
end)
def("bell", 2, function(add)
	add("block", Vector3.new(0.4, 2, 0.4), at(0, 1, 0), Color3.fromRGB(60, 40, 30), WOOD)
	add("ball", Vector3.new(1.4, 1.4, 1.4), at(0, 2.4, 0), Color3.fromRGB(230, 180, 50), METAL)
end)
def("sheep", 3, function(add)
	add("ball", Vector3.new(3, 2.2, 3.8), at(0, 1.8, 0), Color3.fromRGB(245, 245, 240), Enum.Material.Fabric)
	add("block", Vector3.new(0.9, 1, 1.2), at(0, 2, -2), Color3.fromRGB(40, 40, 40))
	for _, x in { -0.8, 0.8 } do
		for _, z in { -1, 1 } do
			add("block", Vector3.new(0.35, 1.1, 0.35), at(x, 0.55, z), Color3.fromRGB(40, 40, 40))
		end
	end
end)
def("tire", 3.2, function(add)
	add("cylinder", Vector3.new(1.2, 3.2, 3.2), at(0, 1.6, 0), Color3.fromRGB(25, 25, 25), Enum.Material.Rubber)
	add("cylinder", Vector3.new(1.25, 1.6, 1.6), at(0, 1.6, 0), Color3.fromRGB(160, 160, 165), METAL)
end)
def("barrel", 4, function(add, color)
	add("cylinder", Vector3.new(4, 3, 3), at(0, 2, 0) * CFrame.Angles(0, 0, math.rad(90)), color or Color3.fromRGB(130, 85, 50), WOOD)
	for _, y in { 0.6, 3.4 } do
		add("cylinder", Vector3.new(0.3, 3.1, 3.1), at(0, y, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(60, 60, 60), METAL)
	end
end)
def("balloon", 3.5, function(add, color)
	add("ball", Vector3.new(2, 2.4, 2), at(0, 2.7, 0), color or Color3.fromRGB(230, 40, 60))
	add("block", Vector3.new(0.05, 1.6, 0.05), at(0, 0.8, 0), Color3.new(1, 1, 1))
end)
def("star", 1, function(add)
	add("block", Vector3.new(1, 1, 0.3), at(0, 0.5, 0) * CFrame.Angles(0, 0, math.rad(45)), Color3.fromRGB(255, 220, 60), Enum.Material.Neon)
	add("block", Vector3.new(1, 1, 0.3), at(0, 0.5, 0), Color3.fromRGB(255, 220, 60), Enum.Material.Neon)
end)
def("coin", 0.2, function(add)
	add("cylinder", Vector3.new(0.15, 0.9, 0.9), at(0, 0.1, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(240, 190, 50), METAL)
end)
def("rubber_chicken", 1, function(add)
	add("block", Vector3.new(0.7, 0.7, 2.8), at(0, 0.35, 0), Color3.fromRGB(250, 220, 90), Enum.Material.Rubber)
	add("block", Vector3.new(0.3, 0.5, 0.3), at(0, 0.8, -1.3), Color3.fromRGB(220, 40, 40), Enum.Material.Rubber)
end)

-- Balls -------------------------------------------------------------------------
def("bowling_ball", 2, function(add)
	add("ball", Vector3.new(2, 2, 2), at(0, 1, 0), Color3.fromRGB(40, 40, 90), Enum.Material.Glass)
end)
def("beach_ball", 3, function(add)
	add("ball", Vector3.new(3, 3, 3), at(0, 1.5, 0), Color3.fromRGB(240, 240, 240))
	add("ball", Vector3.new(3.02, 3.02, 1), at(0, 1.5, 0), Color3.fromRGB(230, 50, 50))
	add("ball", Vector3.new(1, 3.02, 3.02), at(0, 1.5, 0), Color3.fromRGB(50, 110, 220))
end)
def("golf_ball", 0.5, function(add)
	add("ball", Vector3.new(0.5, 0.5, 0.5), at(0, 0.25, 0), Color3.fromRGB(250, 250, 250))
end)
def("football", 1, function(add)
	local p = add("block", Vector3.new(1, 1, 1.8), at(0, 0.5, 0), Color3.fromRGB(130, 70, 35), Enum.Material.Leather)
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	add("block", Vector3.new(0.08, 0.05, 0.8), at(0, 1.0, 0), Color3.new(1, 1, 1))
end)
def("marble", 0.4, function(add)
	add("ball", Vector3.new(0.4, 0.4, 0.4), at(0, 0.2, 0), Color3.fromHSV(math.random(), 0.6, 0.9), Enum.Material.Glass)
end)

-- Targets -------------------------------------------------------------------------
def("gong", 14, function(add)
	add("cylinder", Vector3.new(0.6, 9, 9), at(0, 8, 0) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(220, 170, 50), METAL)
	for _, x in { -5.5, 5.5 } do
		add("block", Vector3.new(0.8, 13, 0.8), at(x, 6.5, 0), Color3.fromRGB(70, 30, 20), WOOD)
	end
	add("block", Vector3.new(12, 0.8, 0.8), at(0, 13, 0), Color3.fromRGB(70, 30, 20), WOOD)
end)
def("hoop", 10, function(add)
	add("block", Vector3.new(0.5, 10, 0.5), at(0, 5, 0.8), Color3.fromRGB(80, 80, 85), METAL)
	add("block", Vector3.new(4, 3, 0.2), at(0, 10, 0.6), Color3.new(1, 1, 1))
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2
		add("block", Vector3.new(0.15, 0.15, 0.6), at(math.cos(a) * 1.1, 9, -0.6 + math.sin(a) * 1.1) * CFrame.Angles(0, -a, 0), Color3.fromRGB(240, 110, 30), METAL)
	end
end)
def("target", 0.3, function(add)
	for i, c in { Color3.fromRGB(240, 240, 240), Color3.fromRGB(220, 40, 40), Color3.fromRGB(240, 240, 240), Color3.fromRGB(220, 40, 40) } do
		local d = 10 - (i - 1) * 2.5
		add("cylinder", Vector3.new(0.1 + i * 0.02, d, d), at(0, 0.05 + i * 0.02, 0) * CFrame.Angles(0, 0, math.rad(90)), c)
	end
end)
def("jar", 3, function(add)
	local glass = add("cylinder", Vector3.new(3, 2.6, 2.6), at(0, 1.5, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(200, 230, 240), Enum.Material.Glass)
	glass.Transparency = 0.6
	add("cylinder", Vector3.new(0.3, 2.7, 2.7), at(0, 3.1, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(230, 180, 50), METAL)
end)

---------------------------------------------------------------------------

function Props.has(kind: string): boolean
	return builders[kind] ~= nil
end

function Props.kinds(): { string }
	local list = {}
	for k in builders do
		table.insert(list, k)
	end
	table.sort(list)
	return list
end

function Props.height(kind: string): number
	local b = builders[kind]
	return b and b.height or 1
end

-- Detailed models that replace a built-in prop (filled by Systems/PropModels).
Props.templates = {} :: { [string]: Model }

-- Build a prop from a detailed template: scaled to the prop's height, sat on
-- its bottom-centre, with an invisible box as the PrimaryPart so carrying,
-- touching and physics behave exactly like the built-in props.
local function fromTemplate(kind: string, template: Model, cf: CFrame, height: number, o: { [string]: any }): Model?
	local copy = template:Clone()
	local parts = {}
	for _, d in copy:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parts, d)
		end
	end
	if #parts == 0 then
		copy:Destroy()
		return nil
	end
	local box, size = copy:GetBoundingBox()
	if size.Y <= 0.01 then
		copy:Destroy()
		return nil
	end
	local k = height / size.Y
	local bottom = box * CFrame.new(0, -size.Y / 2, 0)
	local target = cf
	for _, d in parts do
		local rel = bottom:ToObjectSpace(d.CFrame)
		d.Size *= k
		d.CFrame = target * (CFrame.new(rel.Position * k) * rel.Rotation)
		d.Anchored = true
		d.CanCollide = false
		d.Massless = true
		local mesh = d:FindFirstChildOfClass("SpecialMesh")
		if mesh then
			mesh.Scale *= k
		end
	end
	local model = Instance.new("Model")
	model.Name = kind
	local hit = Instance.new("Part")
	hit.Name = "PropHitbox"
	hit.Size = size * k
	hit.CFrame = target * CFrame.new(0, size.Y * k / 2, 0)
	hit.Transparency = 1
	hit.Anchored = true
	hit.Parent = model
	for _, d in parts do
		d.Parent = model
	end
	copy:Destroy()
	model.PrimaryPart = hit
	Kit.rig(model, o.anchored ~= false)
	model:SetAttribute("PropKind", kind)
	if o.parent then
		model.Parent = o.parent
	end
	return model
end

function Props.make(kind: string, cf: CFrame, opts: { [string]: any }?): Model
	local o = opts or {}
	local b = builders[kind]
	assert(b, "Unknown prop: " .. tostring(kind))
	local template = Props.templates[kind]
	if template and o.color == nil and not o.builtIn then
		local ok, made = pcall(fromTemplate, kind, template, cf, b.height * (o.scale or 1), o)
		if ok and made then
			return made
		end
	end
	local model = Instance.new("Model")
	model.Name = kind
	local scale = o.scale or 1
	local first: BasePart? = nil
	local function add(shape: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material?): BasePart
		local p = Instance.new("Part")
		if shape == "ball" then
			p.Shape = Enum.PartType.Ball
		elseif shape == "cylinder" then
			p.Shape = Enum.PartType.Cylinder
		end
		p.Size = size * scale
		local scaled = CFrame.new(offset.Position * scale) * offset.Rotation
		p.CFrame = cf * scaled
		p.Color = color
		p.Material = material or SMOOTH
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Anchored = true
		p.Parent = model
		if not first then
			first = p
		end
		return p
	end
	b.build(add, o.color)
	model.PrimaryPart = first
	Kit.rig(model, o.anchored ~= false)
	model:SetAttribute("PropKind", kind)
	if o.parent then
		model.Parent = o.parent
	end
	return model
end

return Props
