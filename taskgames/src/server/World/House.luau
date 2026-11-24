-- The Taskman's house: a 1.5-storey Cape Cod.
--   Main block: white clapboard, black louvered shutters, two gabled dormers,
--               red brick chimney, cedar-shingle roof, columned portico.
--   Left wing:  grey cedar-shake sunroom with big windows.
--   Right side: shake breezeway/mudroom and a two-bay garage with a cupola.
-- The house faces +Z (towards the street).

local Kit = require(script.Parent.Parent.Kit)
local Places = require(script.Parent.Parent.Places)
local Building = require(script.Parent.Building)

local part = Kit.part
local C = Building.Colors

local House = {}

House.FLOOR = 2.4 -- top of the ground-floor finish
House.EAVE = 14.4 -- top of the ground-floor walls / attic floor

local F = House.FLOOR
local EAVE = House.EAVE

local function foundation(parent: Instance, x0: number, x1: number, z0: number, z1: number)
	part({
		Name = "Foundation",
		Size = Vector3.new(x1 - x0 + 0.6, F - 0.2, z1 - z0 + 0.6),
		Position = Vector3.new((x0 + x1) / 2, (F - 0.2) / 2, (z0 + z1) / 2),
		Color = C.Brick,
		Material = Enum.Material.Brick,
		Parent = parent,
	})
	-- Water table trim where the siding meets the brick
	part({ Name = "WaterTable", Size = Vector3.new(x1 - x0 + 1.2, 0.45, z1 - z0 + 1.2), Position = Vector3.new((x0 + x1) / 2, F - 0.05, (z0 + z1) / 2), Color = C.Trim, Parent = parent })
end

local function dormer(parent: Instance, x: number)
	local base = EAVE + 5
	local h = 8.5
	Building.wall(parent, Vector3.new(x - 4.5, base, 11), Vector3.new(x + 4.5, base, 11), h, {
		{ along = 4.5, y = 2.3, w = 3.4, h = 4.8, kind = "window", shutters = true, grid = { 3, 2 } },
	}, { style = "clapboard", seed = math.floor(x) })
	Building.wall(parent, Vector3.new(x - 4.5, base, 3), Vector3.new(x - 4.5, base, 11), h, {}, { style = "clapboard" })
	Building.wall(parent, Vector3.new(x + 4.5, base, 11), Vector3.new(x + 4.5, base, 3), h, {}, { style = "clapboard" })
	Building.gableRoof(parent, CFrame.new(x, base + h, 7) * CFrame.Angles(0, math.rad(90), 0), 8, 9, 3.2, {
		overhang = 0.8,
		rake = 0.6,
		skipGable = function(lx)
			return lx > 0
		end,
	})
end

local function chimney(parent: Instance, x: number, z: number)
	local bottom = EAVE + 10
	local top = EAVE + 23
	part({ Name = "Chimney", Size = Vector3.new(5.5, top - bottom, 4), Position = Vector3.new(x, (bottom + top) / 2, z), Color = C.Brick, Material = Enum.Material.Brick, Parent = parent })
	part({ Name = "ChimneyBand", Size = Vector3.new(6, 0.5, 4.5), Position = Vector3.new(x, top - 1.6, z), Color = C.Brick, Material = Enum.Material.Brick, Parent = parent })
	part({ Name = "ChimneyCap", Size = Vector3.new(6.3, 0.5, 4.8), Position = Vector3.new(x, top + 0.25, z), Color = Color3.fromRGB(120, 118, 112), Material = Enum.Material.Concrete, Parent = parent })
	for _, dx in { -1.2, 1.2 } do
		Kit.cylinder({ Name = "Flue", Color = Color3.fromRGB(170, 90, 60), Material = Enum.Material.Slate, Parent = parent }, Vector3.new(x + dx, top + 0.5, z), 1.4, 1.1)
	end
	-- A lazy wisp of smoke
	local emitter = part({ Name = "SmokeSource", Size = Vector3.new(1, 0.2, 1), Position = Vector3.new(x - 1.2, top + 2, z), Transparency = 1, CanCollide = false, Parent = parent })
	local smoke = Instance.new("Smoke")
	smoke.Color = Color3.fromRGB(220, 220, 220)
	smoke.Opacity = 0.08
	smoke.RiseVelocity = 3
	smoke.Size = 2
	smoke.Parent = emitter
end

local function portico(parent: Instance)
	-- Brick landing and steps
	part({ Name = "Landing", Size = Vector3.new(9.4, F, 5.4), Position = Vector3.new(0, F / 2, 20.7), Color = C.Brick, Material = Enum.Material.Brick, Parent = parent })
	part({ Name = "Step", Size = Vector3.new(10.6, 1.6, 1.5), Position = Vector3.new(0, 0.8, 24.1), Color = C.Brick, Material = Enum.Material.Brick, Parent = parent })
	part({ Name = "Step", Size = Vector3.new(11.8, 0.8, 1.5), Position = Vector3.new(0, 0.4, 25.6), Color = C.Brick, Material = Enum.Material.Brick, Parent = parent })
	Places.fact("porch_steps", 2)

	-- Columns
	local colTop = F + 9.4
	for _, x in { -3.5, 3.5 } do
		part({ Name = "ColumnBase", Size = Vector3.new(1.4, 0.5, 1.4), Position = Vector3.new(x, F + 0.25, 22.8), Color = C.Trim, Parent = parent })
		Kit.cylinder({ Name = "Column", Color = C.Trim, Parent = parent }, Vector3.new(x, F + 0.5, 22.8), colTop - F - 1, 0.95)
		part({ Name = "Capital", Size = Vector3.new(1.4, 0.5, 1.4), Position = Vector3.new(x, colTop - 0.25, 22.8), Color = C.Trim, Parent = parent })
	end
	Places.fact("porch_columns", 2)
	part({ Name = "Entablature", Size = Vector3.new(8.6, 0.9, 5.6), Position = Vector3.new(0, colTop + 0.45, 20.6), Color = C.Trim, Parent = parent })
	part({ Name = "PorchCeiling", Size = Vector3.new(8, 0.2, 5), Position = Vector3.new(0, colTop - 0.05, 20.6), Color = Color3.fromRGB(190, 215, 225), Parent = parent })
	Building.gableRoof(parent, CFrame.new(0, colTop + 0.9, 20.6) * CFrame.Angles(0, math.rad(90), 0), 5.6, 8.6, 2.8, {
		overhang = 0.6,
		rake = 0.5,
		skipGable = function(lx)
			return lx > 0
		end,
	})

	-- Hanging lantern
	local lantern = part({ Name = "Lantern", Size = Vector3.new(0.9, 1.4, 0.9), Position = Vector3.new(0, colTop - 1.2, 20.8), Color = Color3.fromRGB(25, 25, 25), Material = Enum.Material.Metal, Parent = parent })
	part({ Name = "LanternGlow", Size = Vector3.new(0.6, 0.9, 0.6), Position = lantern.Position, Color = Color3.fromRGB(255, 214, 150), Material = Enum.Material.Neon, CanCollide = false, Parent = parent })
	Kit.light(lantern, "PointLight", { Range = 14, Brightness = 1.2, Color = Color3.fromRGB(255, 210, 160), Shadows = true })

	-- Urns with flowers on the landing
	for _, x in { -4, 4 } do
		Kit.cylinder({ Name = "Urn", Color = Color3.fromRGB(70, 72, 75), Material = Enum.Material.Slate, Parent = parent }, Vector3.new(x, F, 22.6), 1.6, 1.8)
		local rng = Random.new(x * 10)
		for _ = 1, 8 do
			local flower = Color3.fromHSV(rng:NextNumber(0.9, 1.05) % 1, 0.65, 0.95)
			Kit.ball({ Name = "Bloom", Color = flower, Material = Enum.Material.SmoothPlastic, CanCollide = false, Parent = parent }, Vector3.new(x + rng:NextNumber(-0.7, 0.7), F + 2 + rng:NextNumber(0, 0.8), 22.6 + rng:NextNumber(-0.7, 0.7)), rng:NextNumber(0.5, 0.8))
		end
		Kit.ball({ Name = "Foliage", Color = Color3.fromRGB(60, 110, 50), Material = Enum.Material.Grass, CanCollide = false, Parent = parent }, Vector3.new(x, F + 1.9, 22.6), 2)
	end

	-- Doormat (a hidden-clue spot)
	part({ Name = "Doormat", Size = Vector3.new(4, 0.12, 2.2), Position = Vector3.new(0, F + 0.06, 20.2), Color = Color3.fromRGB(120, 90, 55), Material = Enum.Material.Fabric, CanCollide = false, Parent = parent })
	Places.spot("under_doormat", CFrame.new(0, F + 0.2, 20.2), "under the front doormat", "front_porch")
end

local function cupola(parent: Instance, top: Vector3)
	part({ Name = "CupolaBase", Size = Vector3.new(3.6, 1.2, 3.6), Position = top + Vector3.new(0, 0.6, 0), Color = C.Trim, Parent = parent })
	part({ Name = "CupolaBody", Size = Vector3.new(3, 2.6, 3), Position = top + Vector3.new(0, 2.5, 0), Color = C.Trim, Parent = parent })
	for _, face in { Vector3.new(0, 0, 1.52), Vector3.new(0, 0, -1.52), Vector3.new(1.52, 0, 0), Vector3.new(-1.52, 0, 0) } do
		local size = face.X ~= 0 and Vector3.new(0.06, 1.8, 2) or Vector3.new(2, 1.8, 0.06)
		part({ Name = "CupolaLouver", Size = size, Position = top + Vector3.new(0, 2.5, 0) + face, Color = Color3.fromRGB(60, 62, 64), Parent = parent })
	end
	Building.gableRoof(parent, CFrame.new(top + Vector3.new(0, 3.8, 0)), 3.4, 3.4, 1.4, { overhang = 0.3, rake = 0.2, gableColor = C.Trim })
	-- Weathervane: rod, arrow, a running rooster silhouette
	local metal = Color3.fromRGB(40, 40, 42)
	local vane = top + Vector3.new(0, 5.4, 0)
	part({ Name = "VaneRod", Size = Vector3.new(0.15, 3, 0.15), Position = vane + Vector3.new(0, 1.5, 0), Color = metal, Parent = parent })
	part({ Name = "VaneArrow", Size = Vector3.new(0.1, 0.1, 3), Position = vane + Vector3.new(0, 2.2, 0), Color = metal, Parent = parent })
	part({ Name = "VaneTail", Size = Vector3.new(0.06, 0.8, 0.7), Position = vane + Vector3.new(0, 2.2, -1.3), Color = metal, Parent = parent })
	part({ Name = "RoosterBody", Size = Vector3.new(0.08, 0.9, 1.3), Position = vane + Vector3.new(0, 3.1, 0), Color = metal, Parent = parent })
	part({ Name = "RoosterTail", Size = Vector3.new(0.08, 1.1, 0.5), CFrame = CFrame.new(vane + Vector3.new(0, 3.5, -0.7)) * CFrame.Angles(math.rad(-30), 0, 0), Color = metal, Parent = parent })
	part({ Name = "RoosterHead", Size = Vector3.new(0.08, 0.6, 0.45), Position = vane + Vector3.new(0, 3.8, 0.6), Color = metal, Parent = parent })
	for _, dir in { { 0, 1 }, { 1, 0 }, { 0, -1 }, { -1, 0 } } do
		part({ Name = "CompassPoint", Size = Vector3.new(0.4, 0.4, 0.4), Position = vane + Vector3.new(dir[1] * 0.9, 1.4, dir[2] * 0.9), Color = metal, Parent = parent })
	end
end

local function carriageDoors(parent: Instance, centerX: number, z: number)
	-- Two leaves swung open outwards, white with diagonal braces.
	for _, side in { -1, 1 } do
		local hingeX = centerX + side * 4.5
		local cf = CFrame.new(hingeX, F + 4.25, z + 0.4) * CFrame.Angles(0, side * math.rad(75), 0) * CFrame.new(-side * 2.25, 0, 0)
		part({ Name = "CarriageDoor", Size = Vector3.new(4.4, 8.4, 0.35), CFrame = cf, Color = C.Trim, Material = Enum.Material.Wood, Parent = parent })
		part({ Name = "Brace", Size = Vector3.new(0.4, 9.3, 0.15), CFrame = cf * CFrame.new(0, -1.3, 0.25) * CFrame.Angles(0, 0, side * math.rad(28)), Color = Color3.fromRGB(225, 225, 220), CanCollide = false, Parent = parent })
		part({ Name = "Window", Size = Vector3.new(3.4, 1.8, 0.1), CFrame = cf * CFrame.new(0, 3.1, 0.2), Color = C.Glass, Material = Enum.Material.Glass, Transparency = 0.4, Parent = parent })
		part({ Name = "Handle", Size = Vector3.new(0.2, 1.2, 0.2), CFrame = cf * CFrame.new(-side * 1.8, -0.5, 0.3), Color = Color3.fromRGB(30, 30, 30), Material = Enum.Material.Metal, Parent = parent })
	end
	-- Lantern sconces either side
	for _, side in { -1, 1 } do
		local l = part({ Name = "Sconce", Size = Vector3.new(0.7, 1.2, 0.6), Position = Vector3.new(centerX + side * 5.6, F + 7.5, z + 0.5), Color = Color3.fromRGB(25, 25, 25), Material = Enum.Material.Metal, Parent = parent })
		Kit.light(l, "PointLight", { Range = 10, Brightness = 0.8, Color = Color3.fromRGB(255, 210, 160) })
	end
end

function House.build(parent: Instance)
	local house = Instance.new("Model")
	house.Name = "TaskmanHouse"
	house.Parent = parent

	local exterior = Instance.new("Folder")
	exterior.Name = "Exterior"
	exterior.Parent = house

	------------------------------------------------------------------ main block
	foundation(exterior, -32, 32, -18, 18)
	local H = EAVE - F
	local win = function(along, y, w, h, grid)
		return { along = along, y = y or 2.4, w = w or 4.4, h = h or 7, kind = "window", shutters = true, grid = grid or { 3, 2 } }
	end
	-- Front (+Z): four shuttered windows and the front door
	Building.wall(exterior, Vector3.new(-32, F, 18), Vector3.new(32, F, 18), H, {
		win(8),
		win(18),
		{ along = 32, y = 0, w = 4.6, h = 8.8, kind = "door", color = Color3.fromRGB(96, 56, 30), openAngle = 85 },
		win(46),
		win(56),
	}, { style = "clapboard", seed = 1 })
	-- Back (-Z)
	Building.wall(exterior, Vector3.new(32, F, -18), Vector3.new(-32, F, -18), H, {
		{ along = 5, y = 2.4, w = 4.4, h = 7, kind = "window", shutters = true },
		{ along = 14, y = 4.6, w = 6.5, h = 4.4, kind = "window", shutters = false, grid = { 4, 1 } },
		{ along = 34, y = 0, w = 4.2, h = 8.8, kind = "door", color = Color3.fromRGB(60, 90, 70), openAngle = 80 },
		win(46),
		win(56),
	}, { style = "clapboard", seed = 2 })
	-- Left (-X): doorway into the sunroom
	Building.wall(exterior, Vector3.new(-32, F, -18), Vector3.new(-32, F, 18), H, {
		win(3),
		{ along = 17, y = 0, w = 6, h = 9, kind = "opening" },
		win(32),
	}, { style = "clapboard", seed = 3 })
	-- Right (+X): doorway into the breezeway
	Building.wall(exterior, Vector3.new(32, F, 18), Vector3.new(32, F, -18), H, {
		win(6),
		{ along = 19, y = 0, w = 4.5, h = 9, kind = "opening" },
		win(32),
	}, { style = "clapboard", seed = 4 })

	Building.gableRoof(exterior, CFrame.new(0, EAVE, 0), 64, 36, 18, { overhang = 1.6, rake = 1.2 })
	dormer(exterior, -14)
	dormer(exterior, 14)
	chimney(exterior, -20, -1.5)
	portico(exterior)

	-- Small attic windows in each gable end
	for _, x in { -32.5, 32.5 } do
		local sign = x > 0 and 1 or -1
		part({ Name = "AtticWindowTrim", Size = Vector3.new(0.3, 4.2, 3.2), Position = Vector3.new(x + sign * 0.2, EAVE + 7, 0), Color = C.Trim, Parent = exterior })
		part({ Name = "AtticWindow", Size = Vector3.new(0.2, 3.4, 2.4), Position = Vector3.new(x + sign * 0.3, EAVE + 7, 0), Color = C.Glass, Material = Enum.Material.Glass, Transparency = 0.3, Parent = exterior })
	end

	Places.fact("dormers", 2)
	Places.fact("front_windows", 6) -- four downstairs + two dormers on the main house
	Places.fact("shutters", 12)
	Places.fact("chimneys", 1)

	------------------------------------------------------------------ sunroom (left wing)
	foundation(exterior, -52, -32, -12, 10)
	local sunH = 9.5
	local big = function(along)
		return { along = along, y = 1.4, w = 5, h = 6.6, kind = "window", shutters = false, grid = { 2, 2 } }
	end
	Building.wall(exterior, Vector3.new(-52, F, 10), Vector3.new(-32, F, 10), sunH, { big(4), big(10), big(16) }, { style = "shake", seed = 11 })
	Building.wall(exterior, Vector3.new(-52, F, -12), Vector3.new(-52, F, 10), sunH, { big(4.5), big(11), big(17.5) }, { style = "shake", seed = 12 })
	Building.wall(exterior, Vector3.new(-32, F, -12), Vector3.new(-52, F, -12), sunH, { big(6), big(14) }, { style = "shake", seed = 13 })
	Building.gableRoof(exterior, CFrame.new(-42.2, F + sunH, -1), 20.4, 22, 6, {
		overhang = 1.2,
		rake = 0.8,
		gableColor = C.Shake,
		skipGable = function(lx)
			return lx > 0
		end,
	})
	Places.fact("sunroom_windows", 8)

	------------------------------------------------------------------ breezeway / mudroom
	foundation(exterior, 32, 40, -8, 6)
	Building.wall(exterior, Vector3.new(32, F, 6), Vector3.new(40, F, 6), 10, {
		{ along = 4, y = 2.6, w = 3.4, h = 5, kind = "window", shutters = false, grid = { 2, 2 } },
	}, { style = "shake", seed = 21 })
	Building.wall(exterior, Vector3.new(40, F, -8), Vector3.new(32, F, -8), 10, {
		{ along = 4, y = 0, w = 4, h = 8.6, kind = "door", color = C.Trim, openAngle = 80 },
	}, { style = "shake", seed = 22 })
	Building.gableRoof(exterior, CFrame.new(36, F + 10, -1), 8, 14, 3, { overhang = 0.8, rake = 0, gables = false, rakeTrim = false })

	------------------------------------------------------------------ garage
	foundation(exterior, 40, 66, -16, 12)
	local gH = 10.5
	Building.wall(exterior, Vector3.new(40, F, 12), Vector3.new(66, F, 12), gH, {
		{ along = 7, y = 0, w = 9, h = 8.5, kind = "opening" },
		{ along = 19, y = 0, w = 9, h = 8.5, kind = "opening" },
	}, { style = "shake", seed = 31 })
	carriageDoors(exterior, 47, 12)
	carriageDoors(exterior, 59, 12)
	Building.wall(exterior, Vector3.new(40, F, -16), Vector3.new(40, F, 12), gH, {
		{ along = 15, y = 0, w = 4, h = 8.6, kind = "opening" },
	}, { style = "shake", seed = 32 })
	Building.wall(exterior, Vector3.new(66, F, 12), Vector3.new(66, F, -16), gH, {
		{ along = 8, y = 4, w = 4, h = 4.5, kind = "window", shutters = true, grid = { 3, 1 } },
		{ along = 20, y = 4, w = 4, h = 4.5, kind = "window", shutters = true, grid = { 3, 1 } },
	}, { style = "shake", seed = 33 })
	Building.wall(exterior, Vector3.new(66, F, -16), Vector3.new(40, F, -16), gH, {
		{ along = 13, y = 4, w = 4, h = 4.5, kind = "window", shutters = false, grid = { 3, 1 } },
	}, { style = "shake", seed = 34 })
	Building.gableRoof(exterior, CFrame.new(53, F + gH, -2) * CFrame.Angles(0, math.rad(90), 0), 28, 26, 8, {
		overhang = 1.2,
		rake = 1,
		gableColor = C.Shake,
	})
	cupola(exterior, Vector3.new(53, F + gH + 8.6, -2))
	-- Concrete apron up to the garage floor
	part({ Name = "Apron", Size = Vector3.new(26, F, 4), Position = Vector3.new(53, F / 2 - 0.05, 14), Color = Color3.fromRGB(175, 172, 165), Material = Enum.Material.Concrete, Parent = exterior })
	local ramp = Instance.new("WedgePart")
	ramp.Name = "ApronRamp"
	ramp.Anchored = true
	ramp.Size = Vector3.new(26, F, 5)
	-- Tallest at local +Z; face the tall edge towards the house (-Z).
	ramp.CFrame = CFrame.new(53, F / 2 - 0.05, 18.5) * CFrame.Angles(0, math.rad(180), 0)
	ramp.Color = Color3.fromRGB(175, 172, 165)
	ramp.Material = Enum.Material.Concrete
	ramp.Parent = exterior

	return house
end

return House
