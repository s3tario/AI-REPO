-- Decor: real images on the walls and floors of the house.
--   * wallpaper per room (tiled and aligned across wall segments, so the
--     pattern lines up around windows and doors), with painted wainscoting
--     and a chair rail where a room has one
--   * framed paintings with a gilded moulding, linen liner and picture light
--   * patterned rugs, a kitchen chalkboard and the Taskman's portrait
-- Images are Creator Store decals shown through rbxthumb, so nothing has to
-- be uploaded. If an image can't be fetched the surface just shows its
-- painted colour underneath.

local Kit = require(script.Parent.Parent.Kit)
local House = require(script.Parent.House)

local part = Kit.part
local F = House.FLOOR
local EAVE = House.EAVE

local Decor = {}

Decor.Images = {
	-- wallpaper
	cream_stripe = 2182184289,
	blue_floral = 5164239736,
	floral_stripe = 11558104728,
	green_stripe = 14368374206,
	-- paintings (public-domain landscapes and seascapes)
	hay_wain = 1349450620,
	river_landscape = 1349450074,
	field_path = 7186903515,
	mountain_autumn = 7186927398,
	red_lighthouse = 1555480928,
	lighthouse_storm = 1555480418,
	world_map = 11623938114,
	-- rugs
	rug_medallion = 7039400451,
	rug_green = 730059326,
	rug_red = 95917023201767,
	rug_terracotta = 140984187,
	-- other
	chalk_menu = 3256195117,
	flag = 34968646,
}

function Decor.url(id: number, size: number?): string
	local s = size or 420
	return string.format("rbxthumb://type=Asset&id=%d&w=%d&h=%d", id, s, s)
end

local FACE_NORMAL = {
	[Enum.NormalId.Front] = function(cf: CFrame)
		return cf.LookVector
	end,
	[Enum.NormalId.Back] = function(cf: CFrame)
		return -cf.LookVector
	end,
	[Enum.NormalId.Top] = function(cf: CFrame)
		return cf.UpVector
	end,
	[Enum.NormalId.Bottom] = function(cf: CFrame)
		return -cf.UpVector
	end,
	[Enum.NormalId.Right] = function(cf: CFrame)
		return cf.RightVector
	end,
	[Enum.NormalId.Left] = function(cf: CFrame)
		return -cf.RightVector
	end,
}

-- A lit SurfaceGui on one face of a part.
function Decor.surface(p: BasePart, face: Enum.NormalId, pixelsPerStud: number?): SurfaceGui
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Decor_" .. face.Name
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = pixelsPerStud or 24
	gui.LightInfluence = 1
	gui.Brightness = 1
	gui.MaxDistance = 260
	gui.ClipsDescendants = true
	gui.Parent = p
	return gui
end

-- One image filling (or tiling) a face.
function Decor.image(p: BasePart, face: Enum.NormalId, id: number, opts: { [string]: any }?): ImageLabel
	local o = opts or {}
	local gui = Decor.surface(p, face, o.pixelsPerStud)
	local img = Instance.new("ImageLabel")
	img.Name = "Image"
	img.BackgroundTransparency = 1
	img.Size = UDim2.fromScale(1, 1)
	img.Image = Decor.url(id)
	img.ImageColor3 = o.tint or Color3.new(1, 1, 1)
	img.ImageTransparency = o.transparency or 0
	if o.tileStuds then
		local px = o.tileStuds * gui.PixelsPerStud
		img.ScaleType = Enum.ScaleType.Tile
		img.TileSize = UDim2.fromOffset(px, px)
	else
		img.ScaleType = o.fit and Enum.ScaleType.Fit or (o.stretch and Enum.ScaleType.Stretch or Enum.ScaleType.Crop)
	end
	img.Parent = gui
	return img
end

---------------------------------------------------------------------------
-- Wallpaper
---------------------------------------------------------------------------

export type Room = { name: string, x0: number, x1: number, z0: number, z1: number, paper: number, tile: number, tint: Color3?, wainscot: Color3?, rail: Color3? }

Decor.Rooms = {
	{ name = "living_room", x0 = -31, x1 = -8, z0 = 0, z1 = 17, paper = Decor.Images.cream_stripe, tile = 7 },
	{ name = "dining_room", x0 = -31, x1 = -8, z0 = -17, z1 = 0, paper = Decor.Images.blue_floral, tile = 6, wainscot = Color3.fromRGB(236, 232, 222), rail = Color3.fromRGB(220, 214, 200) },
	{ name = "front_hall", x0 = -8, x1 = 8, z0 = -17, z1 = 17, paper = Decor.Images.floral_stripe, tile = 7, wainscot = Color3.fromRGB(240, 236, 226), rail = Color3.fromRGB(224, 218, 204) },
	{ name = "study", x0 = 8, x1 = 31, z0 = 0, z1 = 17, paper = Decor.Images.green_stripe, tile = 6, wainscot = Color3.fromRGB(92, 60, 40), rail = Color3.fromRGB(70, 45, 30) },
} :: { Room }

local WAINSCOT_HEIGHT = 3.4
local PPS = 16

local function roomAt(p: Vector3): Room?
	if p.Y < F or p.Y > EAVE then
		return nil
	end
	for _, r in Decor.Rooms do
		if p.X > r.x0 and p.X < r.x1 and p.Z > r.z0 and p.Z < r.z1 then
			return r
		end
	end
	return nil
end

-- Paper one face of a wall segment, pattern phase-aligned to world coordinates.
local function paperFace(p: BasePart, face: Enum.NormalId, room: Room)
	local cf, size = p.CFrame, p.Size
	local gui = Decor.surface(p, face, PPS)
	local tilePx = room.tile * PPS
	-- Which way is "right" for someone looking at this face?
	local right = face == Enum.NormalId.Front and -cf.RightVector or cf.RightVector
	local leftEdge = cf.Position - right * (size.X / 2)
	local u0 = leftEdge:Dot(right)
	local topY = cf.Position.Y + size.Y / 2
	local phaseX = (u0 % room.tile) * PPS
	local phaseY = ((EAVE - topY) % room.tile) * PPS
	local img = Instance.new("ImageLabel")
	img.Name = "Wallpaper"
	img.BackgroundTransparency = 1
	img.Image = Decor.url(room.paper)
	img.ImageColor3 = room.tint or Color3.new(1, 1, 1)
	img.ScaleType = Enum.ScaleType.Tile
	img.TileSize = UDim2.fromOffset(tilePx, tilePx)
	img.Position = UDim2.fromOffset(-phaseX, -phaseY)
	img.Size = UDim2.new(1, tilePx, 1, tilePx)
	img.Parent = gui
	if room.wainscot then
		local railY = F + WAINSCOT_HEIGHT
		local bottomY = cf.Position.Y - size.Y / 2
		if bottomY < railY then
			local fromTop = math.max(0, (topY - railY) * PPS)
			local panel = Instance.new("Frame")
			panel.Name = "Wainscot"
			panel.BorderSizePixel = 0
			panel.BackgroundColor3 = room.wainscot
			panel.Position = UDim2.fromOffset(0, fromTop)
			panel.Size = UDim2.new(1, 0, 1, -fromTop)
			panel.ZIndex = 2
			panel.Parent = gui
			-- raised panels: a slightly darker outline every 3 studs
			local count = math.max(1, math.floor(size.X / 3))
			for i = 0, count - 1 do
				local inset = Instance.new("Frame")
				inset.Name = "Panel"
				inset.BackgroundTransparency = 1
				inset.AnchorPoint = Vector2.new(0, 1)
				inset.Position = UDim2.new(i / count, 6, 1, -14)
				inset.Size = UDim2.new(1 / count, -12, 0, math.max(0, (railY - math.max(bottomY, F)) * PPS - 34))
				inset.ZIndex = 3
				local stroke = Instance.new("UIStroke")
				stroke.Color = room.wainscot:Lerp(Color3.new(0, 0, 0), 0.18)
				stroke.Thickness = 2
				stroke.Parent = inset
				inset.Parent = panel
			end
			if fromTop > 0 then
				local rail = Instance.new("Frame")
				rail.Name = "ChairRail"
				rail.BorderSizePixel = 0
				rail.BackgroundColor3 = room.rail or room.wainscot
				rail.Position = UDim2.fromOffset(0, fromTop - 4)
				rail.Size = UDim2.new(1, 0, 0, 8)
				rail.ZIndex = 4
				rail.Parent = gui
			end
		end
	end
end

-- Paper every interior wall face that looks into one of Decor.Rooms.
function Decor.wallpaper(root: Instance): number
	local count = 0
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") and (d.Name == "WallCore" or d.Name == "Partition") then
			for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
				local n = FACE_NORMAL[face](d.CFrame)
				local probe = d.Position + n * (d.Size.Z / 2 + 0.6)
				local room = roomAt(probe)
				if room and d.Size.X > 0.5 and d.Size.Y > 0.5 then
					paperFace(d, face, room)
					count += 1
				end
			end
		end
	end
	return count
end

---------------------------------------------------------------------------
-- Paintings
---------------------------------------------------------------------------

local GILT = Color3.fromRGB(196, 158, 84)
local GILT_DARK = Color3.fromRGB(128, 96, 44)
local LINEN = Color3.fromRGB(226, 216, 190)

-- `cf` is the centre of the picture on the wall surface, LookVector pointing
-- into the room. w, h = canvas size in studs.
function Decor.frame(parent: Instance, cf: CFrame, w: number, h: number, opts: { [string]: any }?): (Model, BasePart)
	local o = opts or {}
	local m = Instance.new("Model")
	m.Name = o.name or "Painting"
	local mould = o.moulding or 0.45
	local liner = o.liner == false and 0 or 0.22
	local gilt = o.gilt or GILT
	-- backing board
	part({ Name = "FrameBack", Size = Vector3.new(w + 2 * (mould + liner), h + 2 * (mould + liner), 0.12), CFrame = cf * CFrame.new(0, 0, -0.06), Color = GILT_DARK, Material = Enum.Material.Wood, CanCollide = false, Parent = m })
	-- moulding: four bevelled rails, a raised lip and a darker inner step
	local outerW, outerH = w + 2 * (mould + liner), h + 2 * (mould + liner)
	for _, side in { -1, 1 } do
		part({ Name = "Moulding", Size = Vector3.new(outerW, mould, 0.28), CFrame = cf * CFrame.new(0, side * (outerH - mould) / 2, -0.14 + 0.28), Color = gilt, Material = Enum.Material.Metal, CanCollide = false, Parent = m })
		part({ Name = "Moulding", Size = Vector3.new(mould, outerH, 0.28), CFrame = cf * CFrame.new(side * (outerW - mould) / 2, 0, -0.14 + 0.28), Color = gilt, Material = Enum.Material.Metal, CanCollide = false, Parent = m })
		part({ Name = "Lip", Size = Vector3.new(outerW, 0.09, 0.08), CFrame = cf * CFrame.new(0, side * (outerH / 2 - 0.05), 0.32), Color = gilt:Lerp(Color3.new(1, 1, 1), 0.25), Material = Enum.Material.Metal, CanCollide = false, Parent = m })
		part({ Name = "Lip", Size = Vector3.new(0.09, outerH, 0.08), CFrame = cf * CFrame.new(side * (outerW / 2 - 0.05), 0, 0.32), Color = gilt:Lerp(Color3.new(1, 1, 1), 0.25), Material = Enum.Material.Metal, CanCollide = false, Parent = m })
		part({ Name = "Step", Size = Vector3.new(w + 2 * liner + 0.1, 0.07, 0.2), CFrame = cf * CFrame.new(0, side * (h / 2 + liner + 0.03), 0.12), Color = GILT_DARK, Material = Enum.Material.Metal, CanCollide = false, Parent = m })
		part({ Name = "Step", Size = Vector3.new(0.07, h + 2 * liner + 0.1, 0.2), CFrame = cf * CFrame.new(side * (w / 2 + liner + 0.03), 0, 0.12), Color = GILT_DARK, Material = Enum.Material.Metal, CanCollide = false, Parent = m })
	end
	if liner > 0 then
		part({ Name = "Liner", Size = Vector3.new(w + 2 * liner, h + 2 * liner, 0.06), CFrame = cf * CFrame.new(0, 0, 0.03), Color = LINEN, Material = Enum.Material.Fabric, CanCollide = false, Parent = m })
	end
	local canvas = part({ Name = "Canvas", Size = Vector3.new(w, h, 0.05), CFrame = cf * CFrame.new(0, 0, 0.08), Color = o.canvasColor or Color3.fromRGB(70, 80, 70), Material = Enum.Material.Fabric, CanCollide = false, Parent = m })
	-- brass picture light above
	if o.light ~= false then
		local arm = part({ Name = "PictureLightArm", Size = Vector3.new(0.12, 0.12, 0.7), CFrame = cf * CFrame.new(0, outerH / 2 + 0.25, 0.35), Color = Color3.fromRGB(190, 150, 80), Material = Enum.Material.Metal, CanCollide = false, Parent = m })
		local hood = part({ Name = "PictureLight", Shape = Enum.PartType.Cylinder, Size = Vector3.new(math.min(w * 0.6, 3), 0.32, 0.32), CFrame = cf * CFrame.new(0, outerH / 2 + 0.2, 0.75), Color = Color3.fromRGB(190, 150, 80), Material = Enum.Material.Metal, CanCollide = false, Parent = m })
		local glow = Kit.light(hood, "SpotLight", { Range = h + 3, Brightness = 1.2, Angle = 80, Face = Enum.NormalId.Bottom, Color = Color3.fromRGB(255, 226, 180), Shadows = false })
		local _ = arm and glow
	end
	m.Parent = parent
	return m, canvas
end

function Decor.painting(parent: Instance, cf: CFrame, w: number, h: number, imageId: number, opts: { [string]: any }?): Model
	local m, canvas = Decor.frame(parent, cf, w, h, opts)
	-- the canvas's front face points into the room (same as cf)
	Decor.image(canvas, Enum.NormalId.Front, imageId, { pixelsPerStud = 60 })
	return m
end

-- The Taskman's portrait, painted with shapes: a dark varnished background,
-- the man himself in a grey suit and bow tie, and a brass name plate.
function Decor.portrait(canvas: BasePart, face: Enum.NormalId)
	for _, c in canvas:GetChildren() do
		if c:IsA("SurfaceGui") then
			c:Destroy()
		end
	end
	local gui = Decor.surface(canvas, face, 60)
	local function shape(props: { [string]: any }, radius: number?): Frame
		local f = Instance.new("Frame")
		f.BorderSizePixel = 0
		for k, v in props do
			(f :: any)[k] = v
		end
		if radius then
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(radius, 0)
			c.Parent = f
		end
		return f
	end
	local bg = shape({ Name = "Varnish", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(40, 52, 44), Parent = gui })
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(Color3.fromRGB(150, 150, 120), Color3.fromRGB(40, 40, 36))
	g.Rotation = 90
	g.Parent = bg
	-- shoulders and suit
	shape({ Name = "Suit", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1.08), Size = UDim2.fromScale(0.86, 0.42), BackgroundColor3 = Color3.fromRGB(78, 80, 86), Parent = gui }, 0.45)
	shape({ Name = "Shirt", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1.02), Size = UDim2.fromScale(0.2, 0.34), BackgroundColor3 = Color3.fromRGB(236, 232, 222), Rotation = 0, Parent = gui }, 0.1)
	shape({ Name = "Lapel", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.41, 1), Size = UDim2.fromScale(0.1, 0.32), BackgroundColor3 = Color3.fromRGB(62, 64, 70), Rotation = -14, Parent = gui })
	shape({ Name = "Lapel", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.59, 1), Size = UDim2.fromScale(0.1, 0.32), BackgroundColor3 = Color3.fromRGB(62, 64, 70), Rotation = 14, Parent = gui })
	shape({ Name = "BowTie", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.7), Size = UDim2.fromScale(0.16, 0.05), BackgroundColor3 = Color3.fromRGB(20, 20, 24), Parent = gui }, 0.4)
	-- head
	shape({ Name = "Neck", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.7), Size = UDim2.fromScale(0.14, 0.12), BackgroundColor3 = Color3.fromRGB(214, 170, 136), Parent = gui })
	shape({ Name = "Head", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.44), Size = UDim2.fromScale(0.34, 0.3), BackgroundColor3 = Color3.fromRGB(232, 190, 154), Parent = gui }, 0.48)
	shape({ Name = "Hair", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.32), Size = UDim2.fromScale(0.36, 0.1), BackgroundColor3 = Color3.fromRGB(92, 62, 40), Parent = gui }, 0.5)
	for _, x in { 0.43, 0.57 } do
		shape({ Name = "Eye", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 0.43), Size = UDim2.fromScale(0.035, 0.022), BackgroundColor3 = Color3.fromRGB(30, 26, 24), Parent = gui }, 0.5)
		shape({ Name = "Brow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 0.395), Size = UDim2.fromScale(0.07, 0.012), BackgroundColor3 = Color3.fromRGB(80, 56, 36), Rotation = x < 0.5 and 8 or -8, Parent = gui })
	end
	shape({ Name = "Mustache", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.16, 0.03), BackgroundColor3 = Color3.fromRGB(235, 232, 225), Parent = gui }, 0.5)
	-- a bit of varnish shine and the brass name plate
	shape({ Name = "Shine", Position = UDim2.fromScale(0.06, 0.05), Size = UDim2.fromScale(0.3, 0.12), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.88, Rotation = -18, Parent = gui }, 0.5)
	local plate = shape({ Name = "NamePlate", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.97), Size = UDim2.fromScale(0.5, 0.07), BackgroundColor3 = Color3.fromRGB(196, 158, 84), Parent = gui }, 0.1)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.Merriweather
	t.TextScaled = true
	t.TextColor3 = Color3.fromRGB(50, 36, 20)
	t.Text = "THE TASKMAN"
	t.Parent = plate
end

---------------------------------------------------------------------------
-- Rugs
---------------------------------------------------------------------------

-- Put a patterned image on top of a rug part (see Furniture.rug).
function Decor.rug(rugPart: BasePart, imageId: number, tileStuds: number?)
	Decor.image(rugPart, Enum.NormalId.Top, imageId, { pixelsPerStud = 24, tileStuds = tileStuds, stretch = tileStuds == nil })
end

---------------------------------------------------------------------------
-- Flag
---------------------------------------------------------------------------

-- A white flagpole with a gold ball and a flag that ripples: the flag is cut
-- into strips, each showing its slice of the image at a slightly different angle.
function Decor.flagpole(parent: Instance, base: Vector3, facing: Vector3)
	local m = Instance.new("Model")
	m.Name = "Flagpole"
	local height = 24
	part({ Name = "PoleBase", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 2.4, 2.4), CFrame = CFrame.new(base + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(150, 150, 150), Material = Enum.Material.Concrete, Parent = m })
	part({ Name = "Pole", Shape = Enum.PartType.Cylinder, Size = Vector3.new(height, 0.45, 0.45), CFrame = CFrame.new(base + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(240, 240, 236), Material = Enum.Material.Metal, Parent = m })
	part({ Name = "Finial", Shape = Enum.PartType.Ball, Size = Vector3.new(0.9, 0.9, 0.9), Position = base + Vector3.new(0, height + 0.4, 0), Color = Color3.fromRGB(214, 178, 96), Material = Enum.Material.Metal, Parent = m })
	local dir = Vector3.new(facing.X, 0, facing.Z).Unit
	local w, h, strips = 8, 4.4, 8
	local top = base + Vector3.new(0, height - 0.6 - h / 2, 0)
	local stripW = w / strips
	local x = 0
	local prev = top + dir * 0.25
	for i = 0, strips - 1 do
		local angle = math.sin(i * 1.1) * math.rad(14)
		local d = (CFrame.Angles(0, angle, 0) * CFrame.new(Vector3.zero, dir)).LookVector
		local centre = prev + d * (stripW / 2) - Vector3.new(0, i * 0.05, 0)
		local strip = part({ Name = "FlagStrip", Size = Vector3.new(stripW + 0.02, h, 0.05), CFrame = CFrame.lookAt(centre, centre + d) * CFrame.Angles(0, math.rad(90), 0), Color = Color3.fromRGB(200, 200, 205), Material = Enum.Material.Fabric, CanCollide = false, Parent = m })
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local gui = Decor.surface(strip, face, 40)
			local img = Instance.new("ImageLabel")
			img.BackgroundTransparency = 1
			img.Image = Decor.url(Decor.Images.flag)
			img.ScaleType = Enum.ScaleType.Stretch
			img.Size = UDim2.new(strips, 0, 1, 0)
			-- the back face sees the image mirrored, as a real flag would be
			local slice = face == Enum.NormalId.Front and i or (strips - 1 - i)
			img.Position = UDim2.new(-slice, 0, 0, 0)
			img.Parent = gui
		end
		prev = centre + d * (stripW / 2)
		x += stripW
	end
	m.Parent = parent
	return m
end

return Decor
