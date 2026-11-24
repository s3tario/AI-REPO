-- Architectural building blocks: clad walls with openings, windows with
-- muntins and louvered shutters, doors, gable roofs.
--
-- Walls are described by two floor-level endpoints. Local axes of a wall:
--   +X along the wall from `a` to `b`, +Y up, +Z out of the building.
-- Openings are given as { along = distance from `a`, y = sill height above
-- the wall base, w = width, h = height, kind = "window" | "door" | "opening" }.

local Kit = require(script.Parent.Parent.Kit)

local part = Kit.part

local Building = {}

Building.Colors = {
	WhiteSiding = Color3.fromRGB(236, 233, 224),
	Trim = Color3.fromRGB(246, 245, 240),
	Shutter = Color3.fromRGB(34, 38, 40),
	Shake = Color3.fromRGB(139, 131, 120),
	Roof = Color3.fromRGB(92, 88, 86),
	Brick = Color3.fromRGB(150, 70, 52),
	Plaster = Color3.fromRGB(240, 236, 226),
	Glass = Color3.fromRGB(150, 175, 185),
	DoorWood = Color3.fromRGB(110, 62, 34),
}

local TILT = math.rad(-4) -- lap boards: bottom edge kicks out

type Opening = { along: number, y: number, w: number, h: number, kind: string?, shutters: boolean?, grid: { number }? }

local function wallFrame(a: Vector3, b: Vector3): (CFrame, number)
	local dir = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local length = dir.Magnitude
	local mid = (a + b) / 2
	return CFrame.fromMatrix(mid, dir.Unit, Vector3.yAxis), length
end

-- Split a wall face into solid rectangles around the openings.
local function solidRects(length: number, height: number, openings: { Opening })
	local rects = {}
	local sorted = table.clone(openings)
	table.sort(sorted, function(p, q)
		return p.along < q.along
	end)
	local cursor = 0
	for _, o in sorted do
		local left, right = o.along - o.w / 2, o.along + o.w / 2
		if left > cursor + 0.01 then
			table.insert(rects, { cursor, left, 0, height })
		end
		if o.y > 0.01 then
			table.insert(rects, { left, right, 0, o.y })
		end
		if o.y + o.h < height - 0.01 then
			table.insert(rects, { left, right, o.y + o.h, height })
		end
		cursor = right
	end
	if cursor < length - 0.01 then
		table.insert(rects, { cursor, length, 0, height })
	end
	return rects
end

local function clapboard(parent: Instance, cf: CFrame, length: number, r, color: Color3)
	local x0, x1, y0, y1 = r[1] - length / 2, r[2] - length / 2, r[3], r[4]
	local step = 0.8
	local k = math.floor(y0 / step)
	while k * step < y1 do
		local bottom = math.max(k * step, y0)
		local top = math.min(k * step + 0.9, y1)
		if top - bottom > 0.05 then
			part({
				Name = "Clapboard",
				Size = Vector3.new(x1 - x0, top - bottom, 0.2),
				CFrame = cf * CFrame.new((x0 + x1) / 2, (bottom + top) / 2, 0.12) * CFrame.Angles(TILT, 0, 0),
				Color = color,
				Material = Enum.Material.Wood,
				CanCollide = false,
				Parent = parent,
			})
		end
		k += 1
	end
end

local function shakes(parent: Instance, cf: CFrame, length: number, r, color: Color3, rng: Random)
	local x0, x1, y0, y1 = r[1] - length / 2, r[2] - length / 2, r[3], r[4]
	local step = 1.0
	local k = math.floor(y0 / step)
	while k * step < y1 do
		local bottom = math.max(k * step, y0)
		local top = math.min(k * step + 1.15, y1)
		local x = x0 - (k % 2) * 0.7
		while x < x1 do
			local w = rng:NextNumber(1.1, 2.4)
			local sx0, sx1 = math.max(x, x0), math.min(x + w, x1)
			if sx1 - sx0 > 0.1 and top - bottom > 0.05 then
				part({
					Name = "Shake",
					Size = Vector3.new(sx1 - sx0 - 0.06, top - bottom, 0.22),
					CFrame = cf * CFrame.new((sx0 + sx1) / 2, (bottom + top) / 2, 0.13) * CFrame.Angles(TILT * 1.4, 0, 0),
					Color = Kit.vary(color, 0.06, rng),
					Material = Enum.Material.Wood,
					CanCollide = false,
					Parent = parent,
				})
			end
			x += w
		end
		k += 1
	end
end

-- A window filling an opening rectangle (local coordinates of the wall).
function Building.window(parent: Instance, cf: CFrame, cx: number, y: number, w: number, h: number, opts: { [string]: any }?)
	local o = opts or {}
	local trim = Building.Colors.Trim
	local casing = 0.55
	-- Casing
	part({ Name = "Casing", Size = Vector3.new(w + casing * 2, casing, 0.35), CFrame = cf * CFrame.new(cx, y + h + casing / 2, 0.2), Color = trim, Parent = parent })
	part({ Name = "Sill", Size = Vector3.new(w + casing * 2 + 0.5, 0.35, 0.7), CFrame = cf * CFrame.new(cx, y - 0.18, 0.35), Color = trim, Parent = parent })
	for _, side in { -1, 1 } do
		part({ Name = "Casing", Size = Vector3.new(casing, h, 0.35), CFrame = cf * CFrame.new(cx + side * (w / 2 + casing / 2), y + h / 2, 0.2), Color = trim, Parent = parent })
	end
	-- Jambs (depth of the wall opening)
	part({ Name = "Jamb", Size = Vector3.new(w, 0.2, 1), CFrame = cf * CFrame.new(cx, y + h - 0.1, -0.5), Color = trim, Parent = parent })
	part({ Name = "Jamb", Size = Vector3.new(w, 0.2, 1), CFrame = cf * CFrame.new(cx, y + 0.1, -0.5), Color = trim, Parent = parent })
	-- Glass
	part({
		Name = "Glass",
		Size = Vector3.new(w - 0.1, h - 0.1, 0.1),
		CFrame = cf * CFrame.new(cx, y + h / 2, -0.35),
		Color = Building.Colors.Glass,
		Material = Enum.Material.Glass,
		Transparency = 0.55,
		Reflectance = 0.12,
		CastShadow = false,
		Parent = parent,
	})
	-- Sashes and muntins: grid = { columns, rows } per sash, two sashes stacked
	local grid = o.grid or { 3, 2 }
	local cols, rowsPerSash = grid[1], grid[2]
	local rows = rowsPerSash * 2
	local bar = 0.14
	part({ Name = "MeetingRail", Size = Vector3.new(w, 0.3, 0.2), CFrame = cf * CFrame.new(cx, y + h / 2, -0.28), Color = trim, Parent = parent })
	for c = 1, cols - 1 do
		part({ Name = "Muntin", Size = Vector3.new(bar, h, 0.12), CFrame = cf * CFrame.new(cx - w / 2 + c * w / cols, y + h / 2, -0.28), Color = trim, CastShadow = false, Parent = parent })
	end
	for r = 1, rows - 1 do
		if r ~= rowsPerSash then
			part({ Name = "Muntin", Size = Vector3.new(w, bar, 0.12), CFrame = cf * CFrame.new(cx, y + r * h / rows, -0.28), Color = trim, CastShadow = false, Parent = parent })
		end
	end
	-- Louvered shutters
	if o.shutters ~= false then
		local sw = w / 2 + 0.1
		for _, side in { -1, 1 } do
			local sx = cx + side * (w / 2 + casing + sw / 2 + 0.05)
			local shutter = Building.Colors.Shutter
			part({ Name = "ShutterStile", Size = Vector3.new(0.25, h + 0.6, 0.2), CFrame = cf * CFrame.new(sx - sw / 2 + 0.125, y + h / 2, 0.25), Color = shutter, Parent = parent })
			part({ Name = "ShutterStile", Size = Vector3.new(0.25, h + 0.6, 0.2), CFrame = cf * CFrame.new(sx + sw / 2 - 0.125, y + h / 2, 0.25), Color = shutter, Parent = parent })
			part({ Name = "ShutterRail", Size = Vector3.new(sw, 0.3, 0.2), CFrame = cf * CFrame.new(sx, y + h / 2, 0.25), Color = shutter, Parent = parent })
			part({ Name = "ShutterBack", Size = Vector3.new(sw, h + 0.6, 0.08), CFrame = cf * CFrame.new(sx, y + h / 2, 0.14), Color = shutter, Parent = parent })
			local slats = math.floor((h + 0.4) / 0.42)
			for s = 0, slats - 1 do
				local sy = y - 0.2 + (s + 0.5) * (h + 0.4) / slats
				if math.abs(sy - (y + h / 2)) > 0.25 then
					part({
						Name = "Louver",
						Size = Vector3.new(sw - 0.45, 0.32, 0.06),
						CFrame = cf * CFrame.new(sx, sy, 0.24) * CFrame.Angles(math.rad(-35), 0, 0),
						Color = shutter,
						CanCollide = false,
						CastShadow = false,
						Parent = parent,
					})
				end
			end
		end
	end
end

-- A paneled door, hinged on the left of the opening, standing open inward.
function Building.door(parent: Instance, cf: CFrame, cx: number, w: number, h: number, color: Color3?, openAngle: number?)
	local trim = Building.Colors.Trim
	part({ Name = "DoorCasing", Size = Vector3.new(w + 1.4, 0.7, 0.4), CFrame = cf * CFrame.new(cx, h + 0.35, 0.2), Color = trim, Parent = parent })
	for _, side in { -1, 1 } do
		part({ Name = "DoorCasing", Size = Vector3.new(0.7, h, 0.4), CFrame = cf * CFrame.new(cx + side * (w / 2 + 0.35), h / 2, 0.2), Color = trim, Parent = parent })
	end
	local hinge = cf * CFrame.new(cx - w / 2, h / 2, -0.8) * CFrame.Angles(0, math.rad(openAngle or 80), 0)
	local slabCf = hinge * CFrame.new(w / 2 - 0.1, 0, 0)
	local doorColor = color or Building.Colors.DoorWood
	local slab = part({ Name = "Door", Size = Vector3.new(w - 0.2, h - 0.1, 0.3), CFrame = slabCf, Color = doorColor, Material = Enum.Material.Wood, Parent = parent })
	-- Raised panels on both faces
	for _, face in { -1, 1 } do
		for _, py in { -h * 0.22, h * 0.2 } do
			for _, px in { -w * 0.22, w * 0.22 } do
				part({ Name = "Panel", Size = Vector3.new(w * 0.32, h * 0.32, 0.08), CFrame = slabCf * CFrame.new(px, py, face * 0.18), Color = Kit.vary(doorColor, 0.03), Material = Enum.Material.Wood, CanCollide = false, Parent = parent })
			end
		end
		part({ Name = "Knob", Shape = Enum.PartType.Ball, Size = Vector3.new(0.35, 0.35, 0.35), CFrame = slabCf * CFrame.new(w / 2 - 0.5, -0.3, face * 0.28), Color = Color3.fromRGB(196, 160, 80), Material = Enum.Material.Metal, CanCollide = false, Parent = parent })
	end
	return slab
end

-- Build a clad wall with openings. Returns the wall CFrame and length.
function Building.wall(parent: Instance, a: Vector3, b: Vector3, height: number, openings: { Opening }, opts: { [string]: any }?)
	local o = opts or {}
	local cf, length = wallFrame(a, b)
	cf = cf * CFrame.new(0, 0, 0) -- base at floor level
	local base = CFrame.new(cf.Position) * cf.Rotation
	local thickness = o.thickness or 1
	local style = o.style or "clapboard"
	local color = o.color or (style == "shake" and Building.Colors.Shake or Building.Colors.WhiteSiding)
	local interior = o.interior or Building.Colors.Plaster
	local rng = Random.new(o.seed or 7)

	for _, r in solidRects(length, height, openings) do
		local x0, x1, y0, y1 = r[1] - length / 2, r[2] - length / 2, r[3], r[4]
		part({
			Name = "WallCore",
			Size = Vector3.new(x1 - x0, y1 - y0, thickness),
			CFrame = base * CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, -thickness / 2),
			Color = interior,
			Material = Enum.Material.Plaster,
			Parent = parent,
		})
		if style == "clapboard" then
			clapboard(parent, base, length, r, color)
		elseif style == "shake" then
			shakes(parent, base, length, r, color, rng)
		elseif style == "plaster" then
			-- interior partition: plaster both faces, nothing extra
		else
			part({ Name = "Face", Size = Vector3.new(x1 - x0, y1 - y0, 0.2), CFrame = base * CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, 0.1), Color = color, Material = o.material or Enum.Material.Wood, Parent = parent })
			if style == "batten" then
				-- Board-and-batten: narrow vertical strips every 2.2 studs
				local bx = math.ceil(x0 / 2.2) * 2.2
				while bx < x1 - 0.2 do
					part({ Name = "Batten", Size = Vector3.new(0.35, y1 - y0, 0.18), CFrame = base * CFrame.new(bx, (y0 + y1) / 2, 0.28), Color = Kit.vary(color, 0.03, rng), Material = Enum.Material.Wood, CanCollide = false, Parent = parent })
					bx += 2.2
				end
			end
		end
	end

	-- Corner boards
	if style ~= "plaster" and o.cornerBoards ~= false then
		for _, x in { -length / 2 + 0.35, length / 2 - 0.35 } do
			part({ Name = "CornerBoard", Size = Vector3.new(0.7, height, 0.45), CFrame = base * CFrame.new(x, height / 2, 0.22), Color = Building.Colors.Trim, Parent = parent })
		end
	end

	for _, op in openings do
		local cx = op.along - length / 2
		if op.kind == "door" then
			Building.door(parent, base, cx, op.w, op.h, op.color, op.openAngle)
		elseif op.kind == "window" then
			Building.window(parent, base, cx, op.y, op.w, op.h, { shutters = op.shutters, grid = op.grid })
		end
	end
	return base, length
end

-- Gable roof. `cf` sits at eave height in the middle of the building with the
-- ridge running along its local X. width = length along the ridge, depth =
-- eave-to-eave distance, rise = ridge height above the eaves.
function Building.gableRoof(parent: Instance, cf: CFrame, width: number, depth: number, rise: number, opts: { [string]: any }?)
	local o = opts or {}
	local overhang = o.overhang or 1.5
	local rake = o.rake or 1
	local color = o.color or Building.Colors.Roof
	local trim = o.trim or Building.Colors.Trim
	local half = depth / 2
	local angle = math.atan2(rise, half)
	local slope = math.sqrt(half * half + rise * rise)
	local len = slope + overhang
	local t = 0.8
	for _, s in { 1, -1 } do
		local rot = CFrame.Angles(s * angle, 0, 0)
		-- centre of the slope line, shifted down-slope by half the overhang
		local down = Vector3.new(0, -math.sin(angle), s * math.cos(angle))
		local mid = Vector3.new(0, rise / 2, s * half / 2) + down * (overhang / 2)
		local normal = (rot * CFrame.new(0, 1, 0)).Position
		local slabCf = cf * CFrame.new(mid + normal * (t / 2)) * rot
		part({ Name = "RoofSlab", Size = Vector3.new(width + rake * 2, t, len), CFrame = slabCf, Color = color, Material = Enum.Material.RoofShingles, Parent = parent })
		-- Fascia along the eave
		local eave = cf * CFrame.new(Vector3.new(0, 0, s * half) + down * overhang + Vector3.new(0, -0.1, 0))
		part({ Name = "Fascia", Size = Vector3.new(width + rake * 2, 0.9, 0.3), CFrame = eave * CFrame.Angles(0, 0, 0), Color = trim, Parent = parent })
		-- Rake boards along the gable edges
		if o.rakeTrim ~= false then
			for _, x in { -(width / 2 + rake), width / 2 + rake } do
				part({ Name = "Rake", Size = Vector3.new(0.3, t + 0.5, len), CFrame = slabCf * CFrame.new(x, -0.1, 0), Color = trim, Parent = parent })
			end
		end
	end
	part({ Name = "RidgeCap", Size = Vector3.new(width + rake * 2, 0.5, 1.3), CFrame = cf * CFrame.new(0, rise + t + 0.1, 0), Color = Kit.vary(color, 0.04), Material = Enum.Material.RoofShingles, Parent = parent })

	-- Gable-end triangles
	if o.gables ~= false then
		for _, x in { -width / 2, width / 2 } do
			if not (o.skipGable and o.skipGable(x)) then
				local gcf = cf * CFrame.new(x, 0, 0) * CFrame.Angles(0, math.rad(90), 0)
				Kit.triangle(parent, gcf, depth, rise, 0.9, {
					Name = "Gable",
					Color = o.gableColor or Building.Colors.WhiteSiding,
					Material = o.gableMaterial or Enum.Material.Wood,
				})
			end
		end
	end
end

-- Simple flat box with a bevelled top edge for steps, plinths, etc.
function Building.box(parent: Instance, center: Vector3, size: Vector3, color: Color3, material: Enum.Material?, name: string?)
	return part({ Name = name or "Box", Size = size, Position = center, Color = color, Material = material or Enum.Material.SmoothPlastic, Parent = parent })
end

-- Interior partition wall with doorways (openings use kind = "opening").
function Building.partition(parent: Instance, a: Vector3, b: Vector3, height: number, doorways: { { along: number, w: number, h: number? } }, color: Color3?)
	local openings = {}
	for _, d in doorways do
		table.insert(openings, { along = d.along, y = 0, w = d.w, h = d.h or 9, kind = "opening" })
	end
	local cf, length = wallFrame(a, b)
	for _, r in solidRects(length, height, openings) do
		local x0, x1, y0, y1 = r[1] - length / 2, r[2] - length / 2, r[3], r[4]
		part({
			Name = "Partition",
			Size = Vector3.new(x1 - x0, y1 - y0, 0.6),
			CFrame = cf * CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, 0),
			Color = color or Building.Colors.Plaster,
			Material = Enum.Material.Plaster,
			Parent = parent,
		})
	end
	-- Door casings on both faces
	for _, d in doorways do
		local cx = d.along - length / 2
		local h = d.h or 9
		for _, face in { -1, 1 } do
			part({ Name = "Casing", Size = Vector3.new(d.w + 1, 0.5, 0.15), CFrame = cf * CFrame.new(cx, h + 0.25, face * 0.37), Color = Building.Colors.Trim, Parent = parent })
			for _, side in { -1, 1 } do
				part({ Name = "Casing", Size = Vector3.new(0.5, h, 0.15), CFrame = cf * CFrame.new(cx + side * (d.w / 2 + 0.25), h / 2, face * 0.37), Color = Building.Colors.Trim, Parent = parent })
			end
		end
	end
	-- Baseboards
	for _, face in { -1, 1 } do
		local cursor = 0
		local sorted = table.clone(doorways)
		table.sort(sorted, function(p, q)
			return p.along < q.along
		end)
		local segments = {}
		for _, d in sorted do
			table.insert(segments, { cursor, d.along - d.w / 2 })
			cursor = d.along + d.w / 2
		end
		table.insert(segments, { cursor, length })
		for _, seg in segments do
			if seg[2] - seg[1] > 0.2 then
				part({ Name = "Baseboard", Size = Vector3.new(seg[2] - seg[1], 0.7, 0.12), CFrame = cf * CFrame.new((seg[1] + seg[2]) / 2 - length / 2, 0.35, face * 0.36), Color = Building.Colors.Trim, CanCollide = false, Parent = parent })
			end
		end
	end
	return cf, length
end

return Building
