-- Furniture built from parts. Every function takes a CFrame at floor level
-- (the piece's footprint centre) facing the direction the piece "faces"
-- (a chair faces where you look when sitting in it; LookVector = -Z local).

local Kit = require(script.Parent.Parent.Kit)

local part = Kit.part

local Furniture = {}

Furniture.Wood = Color3.fromRGB(122, 82, 50)
Furniture.DarkWood = Color3.fromRGB(70, 45, 30)
Furniture.Oak = Color3.fromRGB(176, 132, 84)

local function p(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, extra: { [string]: any }?)
	local props = { Name = name, Size = size, CFrame = cf, Color = color, Material = material or Enum.Material.SmoothPlastic, Parent = parent }
	if extra then
		for k, v in extra do
			props[k] = v
		end
	end
	return part(props)
end

function Furniture.table(parent: Instance, cf: CFrame, w: number, d: number, h: number, color: Color3?, top: Color3?)
	local c = color or Furniture.Wood
	local model = Instance.new("Model")
	model.Name = "Table"
	model.Parent = parent
	p(model, "Top", Vector3.new(w, 0.35, d), cf * CFrame.new(0, h - 0.175, 0), top or c, Enum.Material.Wood)
	p(model, "Apron", Vector3.new(w - 0.6, 0.6, d - 0.6), cf * CFrame.new(0, h - 0.65, 0), c, Enum.Material.Wood)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			p(model, "Leg", Vector3.new(0.35, h - 0.35, 0.35), cf * CFrame.new(sx * (w / 2 - 0.45), (h - 0.35) / 2, sz * (d / 2 - 0.45)), c, Enum.Material.Wood)
		end
	end
	return model
end

function Furniture.roundTable(parent: Instance, cf: CFrame, diameter: number, h: number, color: Color3?)
	local c = color or Furniture.Wood
	local model = Instance.new("Model")
	model.Name = "RoundTable"
	model.Parent = parent
	p(model, "Top", Vector3.new(0.35, diameter, diameter), cf * CFrame.new(0, h - 0.175, 0) * CFrame.Angles(0, 0, math.rad(90)), c, Enum.Material.Wood, { Shape = Enum.PartType.Cylinder })
	p(model, "Pedestal", Vector3.new(h - 0.6, 0.6, 0.6), cf * CFrame.new(0, (h - 0.35) / 2 + 0.2, 0) * CFrame.Angles(0, 0, math.rad(90)), c, Enum.Material.Wood, { Shape = Enum.PartType.Cylinder })
	p(model, "Foot", Vector3.new(0.3, diameter * 0.45, diameter * 0.45), cf * CFrame.new(0, 0.15, 0) * CFrame.Angles(0, 0, math.rad(90)), c, Enum.Material.Wood, { Shape = Enum.PartType.Cylinder })
	return model
end

function Furniture.chair(parent: Instance, cf: CFrame, color: Color3?, seat: Color3?)
	local c = color or Furniture.Wood
	local model = Instance.new("Model")
	model.Name = "Chair"
	model.Parent = parent
	local s = Instance.new("Seat")
	s.Name = "Seat"
	s.Anchored = true
	s.Size = Vector3.new(1.9, 0.3, 1.9)
	s.CFrame = cf * CFrame.new(0, 2.05, 0)
	s.Color = seat or c
	s.Material = Enum.Material.Wood
	s.TopSurface = Enum.SurfaceType.Smooth
	s.Parent = model
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			p(model, "Leg", Vector3.new(0.22, 1.9, 0.22), cf * CFrame.new(sx * 0.8, 0.95, sz * 0.8), c, Enum.Material.Wood)
		end
		p(model, "BackPost", Vector3.new(0.22, 2.4, 0.22), cf * CFrame.new(sx * 0.8, 3.4, 0.85), c, Enum.Material.Wood)
	end
	for i = 0, 2 do
		p(model, "BackRail", Vector3.new(1.6, 0.18, 0.12), cf * CFrame.new(0, 2.8 + i * 0.75, 0.85), c, Enum.Material.Wood)
	end
	return model
end

function Furniture.sofa(parent: Instance, cf: CFrame, w: number, fabric: Color3, cushion: Color3?)
	local model = Instance.new("Model")
	model.Name = "Sofa"
	model.Parent = parent
	local fab = Enum.Material.Fabric
	p(model, "Base", Vector3.new(w, 1.4, 3.4), cf * CFrame.new(0, 0.9, 0), fabric, fab)
	p(model, "Back", Vector3.new(w, 2.6, 0.9), cf * CFrame.new(0, 2.6, 1.25), fabric, fab)
	for _, sx in { -1, 1 } do
		p(model, "Arm", Vector3.new(0.9, 1.4, 3.4), cf * CFrame.new(sx * (w / 2 - 0.45), 2.3, 0), fabric, fab)
		for _, sz in { -1, 1 } do
			p(model, "Foot", Vector3.new(0.3, 0.2, 0.3), cf * CFrame.new(sx * (w / 2 - 0.4), 0.1, sz * 1.4), Furniture.DarkWood, Enum.Material.Wood)
		end
	end
	local n = math.max(math.floor((w - 1.8) / 2.6), 1)
	local cw = (w - 1.8) / n
	for i = 1, n do
		local x = -w / 2 + 0.9 + (i - 0.5) * cw
		local seat = Instance.new("Seat")
		seat.Name = "Cushion"
		seat.Anchored = true
		seat.Size = Vector3.new(cw - 0.1, 0.6, 2.4)
		seat.CFrame = cf * CFrame.new(x, 1.9, -0.3)
		seat.Color = cushion or fabric
		seat.Material = fab
		seat.TopSurface = Enum.SurfaceType.Smooth
		seat.Parent = model
		p(model, "BackCushion", Vector3.new(cw - 0.2, 1.8, 0.6), cf * CFrame.new(x, 3, 0.6) * CFrame.Angles(math.rad(-10), 0, 0), cushion or fabric, fab)
	end
	-- Throw pillows
	p(model, "Pillow", Vector3.new(1.2, 1.2, 0.4), cf * CFrame.new(-w / 2 + 1.5, 2.8, 0.1) * CFrame.Angles(math.rad(-15), 0, math.rad(8)), Color3.fromRGB(190, 60, 50), fab, { CanCollide = false })
	p(model, "Pillow", Vector3.new(1.2, 1.2, 0.4), cf * CFrame.new(w / 2 - 1.5, 2.8, 0.1) * CFrame.Angles(math.rad(-15), 0, math.rad(-8)), Color3.fromRGB(230, 220, 190), fab, { CanCollide = false })
	return model
end

function Furniture.armchair(parent: Instance, cf: CFrame, fabric: Color3)
	return Furniture.sofa(parent, cf, 4, fabric)
end

-- Returns the top surface (for a pattern, see Decor.rug).
function Furniture.rug(parent: Instance, cf: CFrame, w: number, d: number, color: Color3, border: Color3?): BasePart
	local top = p(parent, "Rug", Vector3.new(w, 0.08, d), cf * CFrame.new(0, 0.04, 0), color, Enum.Material.Fabric, { CanCollide = false })
	if border then
		p(parent, "RugBorder", Vector3.new(w - 1, 0.1, d - 1), cf * CFrame.new(0, 0.05, 0), border, Enum.Material.Fabric, { CanCollide = false })
		top = p(parent, "RugField", Vector3.new(w - 1.6, 0.12, d - 1.6), cf * CFrame.new(0, 0.06, 0), color, Enum.Material.Fabric, { CanCollide = false })
	end
	return top
end

function Furniture.lamp(parent: Instance, cf: CFrame, height: number, shade: Color3?)
	local base = p(parent, "LampBase", Vector3.new(0.3, 1.2, 1.2), cf * CFrame.new(0, 0.15, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(50, 50, 52), Enum.Material.Metal, { Shape = Enum.PartType.Cylinder })
	p(parent, "LampPole", Vector3.new(height, 0.2, 0.2), cf * CFrame.new(0, height / 2, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(180, 150, 90), Enum.Material.Metal, { Shape = Enum.PartType.Cylinder })
	local shadePart = p(parent, "LampShade", Vector3.new(1.3, 1.7, 1.7), cf * CFrame.new(0, height + 0.4, 0) * CFrame.Angles(0, 0, math.rad(90)), shade or Color3.fromRGB(245, 235, 210), Enum.Material.Fabric, { Shape = Enum.PartType.Cylinder, CanCollide = false })
	Kit.light(shadePart, "PointLight", { Range = 14, Brightness = 0.9, Color = Color3.fromRGB(255, 215, 170), Shadows = true })
	return base
end

function Furniture.ceilingLight(parent: Instance, position: Vector3, range: number?)
	local fixture = p(parent, "CeilingLight", Vector3.new(0.4, 1.6, 1.6), CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(255, 240, 215), Enum.Material.Neon, { Shape = Enum.PartType.Cylinder, CanCollide = false })
	Kit.light(fixture, "PointLight", { Range = range or 26, Brightness = 1.1, Color = Color3.fromRGB(255, 226, 190), Shadows = true })
	return fixture
end

-- Bookshelf against a wall, filled with books. Returns the number of books.
function Furniture.bookshelf(parent: Instance, cf: CFrame, w: number, h: number, rng: Random): number
	local wood = Furniture.DarkWood
	p(parent, "ShelfBack", Vector3.new(w, h, 0.2), cf * CFrame.new(0, h / 2, 0.8), wood, Enum.Material.Wood)
	for _, sx in { -1, 1 } do
		p(parent, "ShelfSide", Vector3.new(0.25, h, 1.8), cf * CFrame.new(sx * (w / 2 - 0.12), h / 2, 0), wood, Enum.Material.Wood)
	end
	local shelves = math.max(math.floor(h / 2.2), 2)
	local books = 0
	for i = 0, shelves do
		local y = i * (h / shelves)
		p(parent, "Shelf", Vector3.new(w - 0.5, 0.2, 1.7), cf * CFrame.new(0, math.max(y, 0.1), 0), wood, Enum.Material.Wood)
		if i < shelves then
			local x = -w / 2 + 0.35
			while x < w / 2 - 0.6 do
				local bw = rng:NextNumber(0.18, 0.4)
				local bh = rng:NextNumber(1.1, 1.8)
				if rng:NextNumber() < 0.9 then
					local color = Color3.fromHSV(rng:NextNumber(), rng:NextNumber(0.3, 0.7), rng:NextNumber(0.3, 0.8))
					p(parent, "Book", Vector3.new(bw, bh, rng:NextNumber(1, 1.4)), cf * CFrame.new(x + bw / 2, y + 0.1 + bh / 2, 0.05), color, Enum.Material.SmoothPlastic, { CanCollide = false, CastShadow = false })
					books += 1
				end
				x += bw + 0.02
			end
		end
	end
	return books
end

function Furniture.plant(parent: Instance, position: Vector3, size: number, potColor: Color3?)
	Kit.cylinder({ Name = "Pot", Color = potColor or Color3.fromRGB(170, 95, 60), Material = Enum.Material.Slate, Parent = parent }, position, size * 0.8, size * 0.9)
	local rng = Random.new(math.floor(position.X * 7 + position.Z * 13))
	for _ = 1, 5 do
		local off = Vector3.new(rng:NextNumber(-0.4, 0.4), rng:NextNumber(0.6, 1.4), rng:NextNumber(-0.4, 0.4)) * size
		Kit.ball({ Name = "Leaves", Color = Kit.vary(Color3.fromRGB(70, 120, 55), 0.08, rng), Material = Enum.Material.Grass, CanCollide = false, Parent = parent }, position + Vector3.new(0, size * 0.8, 0) + off, size * rng:NextNumber(0.6, 0.9))
	end
end

function Furniture.bed(parent: Instance, cf: CFrame, quilt: Color3)
	local model = Instance.new("Model")
	model.Name = "Bed"
	model.Parent = parent
	p(model, "Frame", Vector3.new(6, 1.4, 8), cf * CFrame.new(0, 0.9, 0), Furniture.Wood, Enum.Material.Wood)
	p(model, "Mattress", Vector3.new(5.6, 0.9, 7.6), cf * CFrame.new(0, 2, 0), Color3.fromRGB(245, 245, 240), Enum.Material.Fabric)
	p(model, "Quilt", Vector3.new(5.8, 0.3, 5.4), cf * CFrame.new(0, 2.5, -1.1), quilt, Enum.Material.Fabric)
	p(model, "Headboard", Vector3.new(6.2, 4, 0.5), cf * CFrame.new(0, 2, 4), Furniture.Wood, Enum.Material.Wood)
	for _, x in { -1.4, 1.4 } do
		p(model, "Pillow", Vector3.new(2.2, 0.6, 1.3), cf * CFrame.new(x, 2.7, 3), Color3.new(1, 1, 1), Enum.Material.Fabric)
	end
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			p(model, "Leg", Vector3.new(0.4, 0.4, 0.4), cf * CFrame.new(sx * 2.7, 0.2, sz * 3.7), Furniture.DarkWood, Enum.Material.Wood)
		end
	end
	return model
end

function Furniture.cabinetRun(parent: Instance, cf: CFrame, w: number, body: Color3, counter: Color3)
	p(parent, "BaseCabinet", Vector3.new(w, 3, 2.3), cf * CFrame.new(0, 1.5, 0), body, Enum.Material.Wood)
	p(parent, "Toe", Vector3.new(w, 0.4, 2.2), cf * CFrame.new(0, 0.2, 0.1), Color3.fromRGB(40, 40, 40))
	p(parent, "Counter", Vector3.new(w + 0.2, 0.25, 2.6), cf * CFrame.new(0, 3.12, -0.1), counter, Enum.Material.Marble)
	local doors = math.max(math.floor(w / 2), 1)
	for i = 1, doors do
		local x = -w / 2 + (i - 0.5) * (w / doors)
		p(parent, "CabinetDoor", Vector3.new(w / doors - 0.2, 2.1, 0.1), cf * CFrame.new(x, 1.5, -1.17), Kit.vary(body, 0.02), Enum.Material.Wood, { CanCollide = false })
		p(parent, "Pull", Vector3.new(0.6, 0.1, 0.12), cf * CFrame.new(x, 2.3, -1.25), Color3.fromRGB(180, 170, 150), Enum.Material.Metal, { CanCollide = false })
	end
end

return Furniture
