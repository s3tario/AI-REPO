-- FRAGILE CARGO
-- Carry an egg across an obstacle course. The egg breaks if you fall too
-- fast, touch the spinning bar, or drop into the goo. Broken egg = back to
-- the start with a fresh egg. Fastest delivery wins.

local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")

local ArenaKit = require(script.Parent.Parent.ArenaKit)
local part = ArenaKit.part

local BREAK_SPEED = -72 -- vertical speed (studs/s) that cracks the egg
local COURSE_COLOR = Color3.fromRGB(235, 225, 210)

local Task = {
	Id = "FragileCargo",
	Title = "Fragile Cargo",
	Brief = "Deliver your egg to the golden nest at the far end. Fastest delivery wins.\n\nThe egg breaks if you fall too far, touch the spinning bar or land in the goo. Broken egg? Back to the start. The shortcut is tempting. The shortcut is a trap. Probably.",
	Duration = 120,
	HigherIsBetter = false,
}

function Task.Format(value: number): string
	return string.format("%.1fs", value)
end

function Task.new(ctx)
	local self = {}
	local o = ctx.origin
	local active = false
	local startedAt = 0

	local eggs: { [Player]: Part } = {}
	local breaks: { [Player]: number } = {}
	local finished: { [Player]: number } = {}
	local resetting: { [Player]: boolean } = {}

	local function block(name: string, size: Vector3, offset: Vector3, color: Color3?, material: Enum.Material?)
		return part({ Name = name, Size = size, Position = o + offset, Color = color or COURSE_COLOR, Material = material or Enum.Material.SmoothPlastic, Parent = ctx.folder })
	end

	-- The course runs along +X at a base height of 30 above the goo.
	local H = 30
	local startPad = block("Start", Vector3.new(30, 2, 30), Vector3.new(0, H - 1, 0), Color3.fromRGB(120, 200, 120))
	ArenaKit.billboard(startPad, "START", Vector3.new(0, 6, 0), Color3.fromRGB(180, 255, 180))

	-- 1) Stepping stones with small gaps and gentle height changes
	local x = 15
	for i = 1, 6 do
		local y = H - 1 + ((i % 2 == 0) and 1.5 or 0)
		x += 8
		block("Stone", Vector3.new(5, 2, 10), Vector3.new(x, y, (i % 2 == 0) and 3 or -3))
	end
	x += 10

	-- 2) The spinner: round platform with a sweeping bar at shin height
	local spinCenter = o + Vector3.new(x + 20, H, 0)
	part({
		Name = "SpinPlatform",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(2, 44, 44),
		CFrame = CFrame.new(spinCenter - Vector3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = COURSE_COLOR,
		Parent = ctx.folder,
	})
	block("Bridge", Vector3.new(12, 2, 8), Vector3.new(x + 1, H - 1, 0))
	local bar = part({ Name = "SpinBar", Size = Vector3.new(42, 1.4, 1.4), CFrame = CFrame.new(spinCenter + Vector3.new(0, 0.9, 0)), Color = Color3.fromRGB(220, 60, 60), Material = Enum.Material.Neon, CanCollide = false, Parent = ctx.folder })
	part({ Name = "Hub", Shape = Enum.PartType.Cylinder, Size = Vector3.new(4, 4, 4), CFrame = CFrame.new(spinCenter + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(80, 80, 90), Parent = ctx.folder })
	x += 44

	-- 3) A long narrow beam
	block("BridgeIn", Vector3.new(6, 2, 8), Vector3.new(x + 1, H - 1, 0))
	block("Beam", Vector3.new(44, 2, 2.2), Vector3.new(x + 26, H - 1, 0), Color3.fromRGB(170, 120, 80), Enum.Material.Wood)
	x += 48

	-- 4) The descent. A staircase off to the side (safe) or straight off the
	--    end of the landing (a 20-stud drop: fast, and very bad for eggs).
	local landing = block("Landing", Vector3.new(14, 2, 40), Vector3.new(x + 7, H - 1, 0))
	local shortcutSign = block("ShortcutSign", Vector3.new(1, 4, 10), Vector3.new(x + 13, H + 2, -12), Color3.fromRGB(60, 45, 35), Enum.Material.Wood)
	ArenaKit.surfaceText(shortcutSign, "SHORTCUT", Enum.NormalId.Left, Color3.fromRGB(255, 120, 120))
	ArenaKit.billboard(landing, "SAFE STAIRS (right)", Vector3.new(0, 5, 14), Color3.fromRGB(180, 255, 180))
	block("StairBridge", Vector3.new(6, 2, 8), Vector3.new(x + 4, H - 1, 22))
	local lowY = H - 20
	for i = 1, 7 do
		block("Stair", Vector3.new(6, 2, 8), Vector3.new(x + 4 + i * 5, H - 1 - i * 2.5, 26))
	end
	local runStart = x + 14
	block("LowRun", Vector3.new(50, 2, 60), Vector3.new(runStart + 25, lowY - 1, 0))

	-- 5) The nest
	local nest = block("Nest", Vector3.new(14, 1, 14), Vector3.new(runStart + 42, lowY + 0.5, 0), Color3.fromRGB(230, 180, 60), Enum.Material.Neon)
	ArenaKit.billboard(nest, "NEST", Vector3.new(0, 6, 0), Color3.fromRGB(255, 220, 120))
	local courseEndX = runStart + 50

	-- Goo far below everything
	local goo = part({ Name = "Goo", Size = Vector3.new(courseEndX + 80, 2, 140), Position = o + Vector3.new(courseEndX / 2, lowY - 22, 0), Color = Color3.fromRGB(120, 220, 60), Material = Enum.Material.Neon, Transparency = 0.15, Parent = ctx.folder })

	-- Spawn grid on the start pad
	for i, player in ctx.players do
		local col = (i - 1) % 5
		local row = math.floor((i - 1) / 5)
		local spot = o + Vector3.new(-8 + row * 4, H + 3, (col - 2) * 5)
		ctx.setSpawn(player, CFrame.lookAt(spot, spot + Vector3.new(1, 0, 0)))
		breaks[player] = 0
	end

	local function giveEgg(player: Player)
		local root = ArenaKit.getRoot(player)
		if not root then
			return
		end
		if eggs[player] then
			eggs[player]:Destroy()
		end
		local egg = part({
			Name = "Egg",
			Size = Vector3.new(1.3, 1.7, 1.3),
			CFrame = root.CFrame * CFrame.new(0, 0.3, -1.7),
			Color = Color3.fromRGB(250, 245, 230),
			Anchored = false,
			CanCollide = false,
			Massless = true,
			Parent = ctx.folder,
		})
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = egg
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = egg
		weld.Parent = egg
		eggs[player] = egg
	end

	local function splat(position: Vector3)
		local yolk = part({ Name = "Splat", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 3, 3), CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(255, 200, 30), CanCollide = false, Parent = ctx.folder })
		Debris:AddItem(yolk, 3)
	end

	local function breakEgg(player: Player, reason: string)
		if resetting[player] or finished[player] then
			return
		end
		resetting[player] = true
		local egg = eggs[player]
		if egg then
			splat(egg.Position)
			egg:Destroy()
			eggs[player] = nil
		end
		breaks[player] += 1
		ctx.toast(player, string.format("SPLAT! %s Egg #%d lost. Back to the start.", reason, breaks[player]))
		task.delay(0.6, function()
			if not active then
				resetting[player] = nil
				return
			end
			local spawn = ctx.spawns[player]
			if spawn then
				ArenaKit.teleport(player, spawn)
			end
			task.wait(0.15)
			giveEgg(player)
			resetting[player] = nil
		end)
	end

	-- Distance from a point to the spinning bar, ignoring height.
	local function distanceToBar(position: Vector3): number
		local cf = bar.CFrame
		local axis = cf.RightVector
		local rel = position - cf.Position
		local along = math.clamp(rel:Dot(axis), -bar.Size.X / 2, bar.Size.X / 2)
		local closest = cf.Position + axis * along
		return Vector3.new(position.X - closest.X, 0, position.Z - closest.Z).Magnitude
	end

	local angle = 0
	ctx.connect(RunService.Heartbeat, function(dt)
		angle += dt * 1.6
		bar.CFrame = CFrame.new(spinCenter + Vector3.new(0, 0.9, 0)) * CFrame.Angles(0, angle, 0)

		if not active then
			return
		end
		for _, player in ctx.players do
			if not finished[player] and not resetting[player] then
				local root = ArenaKit.getRoot(player)
				if root then
					local pos = root.Position
					local vy = root.AssemblyLinearVelocity.Y
					if vy < BREAK_SPEED then
						breakEgg(player, "You fell too fast.")
					elseif pos.Y < goo.Position.Y + 6 then
						breakEgg(player, "Into the goo.")
					elseif pos.Y < spinCenter.Y + 4.2 and pos.Y > spinCenter.Y - 1 and distanceToBar(pos) < 1.8 then
						breakEgg(player, "The bar got you.")
					else
						local rel = pos - nest.Position
						if math.abs(rel.X) < nest.Size.X / 2 and math.abs(rel.Z) < nest.Size.Z / 2 and rel.Y > -1 and rel.Y < 6 and eggs[player] then
							finished[player] = os.clock() - startedAt
							local egg = eggs[player]
							egg:Destroy()
							eggs[player] = nil
							part({ Name = "DeliveredEgg", Size = Vector3.new(1.3, 1.7, 1.3), Position = nest.Position + Vector3.new(math.random(-5, 5), 1.4, math.random(-5, 5)), Color = Color3.fromRGB(250, 245, 230), Parent = ctx.folder }):SetAttribute("By", player.Name)
							ctx.toastAll(string.format("%s delivered their egg in %.1fs!", player.DisplayName, finished[player]))
						end
					end
				end
			end
		end
	end)

	function self:Start()
		startedAt = os.clock()
		for _, player in ctx.players do
			giveEgg(player)
		end
		active = true
	end

	function self:OnRespawn(player: Player)
		if not finished[player] then
			giveEgg(player)
		end
	end

	function self:Stop()
		active = false
	end

	function self:IsComplete()
		for _, player in ctx.livePlayers() do
			if not finished[player] then
				return false
			end
		end
		return true
	end

	function self:GetScores()
		local scores = {}
		for player, t in finished do
			scores[player] = math.floor(t * 10 + 0.5) / 10
		end
		return scores
	end

	function self:GetNote(player: Player)
		local count = breaks[player] or 0
		if count == 0 then
			return nil
		end
		return string.format("%d egg%s broken", count, count == 1 and "" or "s")
	end

	return self
end

return Task
