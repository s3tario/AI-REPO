-- Runs one task: builds its context, puts the task card on a table at the
-- start place, hides the clue note (if any), runs the mechanic, collects
-- results.
--
-- Task definition fields (see TaskList/*):
--   id, title, kind, place, front, back?, hidden? { spot, text, effect? },
--   duration, params, higherIsBetter?, unit?, decimals?
-- Clue effects: { type = "info" } | { type = "bonus", amount = n }
--   | { type = "capacity", amount = n } | { type = "multiplier", amount = x }
--   | { type = "time", amount = seconds }  (taken off a lower-is-better time)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = require(ReplicatedStorage:WaitForChild("Shared").Net)
local Kit = require(script.Parent.Kit)
local Places = require(script.Parent.Places)
local Props = require(script.Parent.Props)
local Carry = require(script.Parent.Systems.Carry)

local TaskRunner = {}

local mechanics: { [string]: any } = {}
for _, module in script.Parent.Mechanics:GetChildren() do
	if module:IsA("ModuleScript") then
		local m = require(module)
		mechanics[m.kind] = m
	end
end
TaskRunner.mechanics = mechanics

function TaskRunner.mechanic(kind: string)
	return mechanics[kind]
end

-- How a raw score is shown, e.g. "12.4 studs", "3 ducks".
-- A mechanic may define scoring(params) -> { higherIsBetter?, unit?, decimals? }
-- for tasks whose scoring depends on their parameters.
local function scoring(def)
	local m = mechanics[def.kind]
	local s = (m and m.scoring) and m.scoring(def.params or {}) or {}
	return m, s
end

function TaskRunner.format(def, value: number): string
	local m, s = scoring(def)
	local decimals = def.decimals or s.decimals or (m and m.decimals) or 0
	local unit = def.unit or s.unit or (m and m.unit) or ""
	local text = decimals > 0 and string.format("%." .. decimals .. "f", value) or tostring(math.floor(value + 0.5))
	return unit ~= "" and (text .. " " .. unit) or text
end

function TaskRunner.higherIsBetter(def): boolean
	if def.higherIsBetter ~= nil then
		return def.higherIsBetter
	end
	local m, s = scoring(def)
	if s.higherIsBetter ~= nil then
		return s.higherIsBetter
	end
	return m ~= nil and m.higherIsBetter ~= false
end

function TaskRunner.isJudged(def): boolean
	local m = mechanics[def.kind]
	return m ~= nil and m.judged == true
end

local function cardProp(parent: Instance, cf: CFrame): (Model, BasePart)
	local model = Instance.new("Model")
	model.Name = "TaskCardTable"
	local top = Kit.part({ Name = "TableTop", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 3.2, 3.2), CFrame = cf * CFrame.new(0, 3.1, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(120, 80, 50), Material = Enum.Material.Wood, Parent = model })
	Kit.part({ Name = "Pedestal", Shape = Enum.PartType.Cylinder, Size = Vector3.new(3, 0.5, 0.5), CFrame = cf * CFrame.new(0, 1.5, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(90, 60, 40), Material = Enum.Material.Wood, Parent = model })
	Kit.part({ Name = "Foot", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.25, 1.8, 1.8), CFrame = cf * CFrame.new(0, 0.12, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(90, 60, 40), Material = Enum.Material.Wood, Parent = model })
	-- The card: cream stock, gold border, gold star with "TG"
	local card = Kit.part({ Name = "TaskCard", Size = Vector3.new(1.8, 0.08, 1.2), CFrame = cf * CFrame.new(0, 3.3, 0) * CFrame.Angles(0, math.rad(12), 0), Color = Color3.fromRGB(246, 236, 210), Material = Enum.Material.Fabric, Parent = model })
	Kit.part({ Name = "CardBorder", Size = Vector3.new(1.9, 0.06, 1.3), CFrame = card.CFrame * CFrame.new(0, -0.02, 0), Color = Color3.fromRGB(214, 170, 70), Material = Enum.Material.Metal, Parent = model })
	local star = Kit.part({ Name = "CardStar", Size = Vector3.new(0.5, 0.1, 0.5), CFrame = card.CFrame * CFrame.new(0, 0.04, 0) * CFrame.Angles(0, math.rad(45), 0), Color = Color3.fromRGB(214, 170, 70), Material = Enum.Material.Metal, Parent = model })
	Kit.part({ Name = "CardStar2", Size = Vector3.new(0.5, 0.1, 0.5), CFrame = card.CFrame * CFrame.new(0, 0.04, 0), Color = Color3.fromRGB(214, 170, 70), Material = Enum.Material.Metal, Parent = model })
	model.PrimaryPart = top
	model.Parent = parent
	local glow = Instance.new("PointLight")
	glow.Range = 6
	glow.Brightness = 0.6
	glow.Color = Color3.fromRGB(255, 230, 170)
	glow.Parent = star
	local sparkle = Instance.new("ParticleEmitter")
	sparkle.Color = ColorSequence.new(Color3.fromRGB(255, 220, 90), Color3.fromRGB(255, 120, 200))
	sparkle.LightEmission = 1
	sparkle.Size = NumberSequence.new(0.25, 0)
	sparkle.Lifetime = NumberRange.new(1, 1.6)
	sparkle.Rate = 8
	sparkle.Speed = NumberRange.new(1, 2.5)
	sparkle.SpreadAngle = Vector2.new(40, 40)
	sparkle.Parent = star
	return model, card
end

local function clueNote(parent: Instance, cf: CFrame): BasePart
	local note = Kit.part({ Name = "ClueNote", Size = Vector3.new(0.9, 0.06, 0.7), CFrame = cf * CFrame.Angles(0, math.rad(20), 0), Color = Color3.fromRGB(255, 250, 235), Material = Enum.Material.Fabric, CanCollide = false, Parent = parent })
	Kit.part({ Name = "NoteTape", Size = Vector3.new(0.5, 0.07, 0.18), CFrame = note.CFrame * CFrame.new(0, 0.01, 0), Color = Color3.fromRGB(230, 220, 170), Transparency = 0.3, CanCollide = false, Parent = parent })
	return note
end

-- Build a context and mechanic instance for `def`. Returns ctx, inst.
function TaskRunner.prepare(def, contestants: { Player }, observers: { Player })
	local folder = Instance.new("Folder")
	folder.Name = "ActiveTask"
	folder.Parent = workspace

	local start = Places.get(def.place)
	local ctx = {
		def = def,
		params = def.params or {},
		players = contestants,
		observers = observers,
		folder = folder,
		rng = Random.new(),
		start = start,
		spawns = {} :: { [Player]: CFrame },
		connections = {} :: { RBXScriptConnection },
		active = false,
		startedAt = 0,
		endedAt = nil :: number?,
		found = {} :: { [Player]: boolean },
		clueEffect = def.hidden and def.hidden.effect or nil,
		carrier = nil,
		hudText = {} :: { [Player]: string },
		Props = Props,
		Kit = Kit,
		Places = Places,
	}

	function ctx.place(name: string)
		return Places.get(name)
	end
	function ctx.isParticipant(p: Player): boolean
		return table.find(ctx.players, p) ~= nil
	end
	function ctx.livePlayers(): { Player }
		local list = {}
		for _, p in ctx.players do
			if p.Parent then
				table.insert(list, p)
			end
		end
		return list
	end
	function ctx.connect(signal: RBXScriptSignal, fn: (...any) -> ()): RBXScriptConnection
		local c = signal:Connect(fn)
		table.insert(ctx.connections, c)
		return c
	end
	function ctx.toast(p: Player, text: string)
		if p.Parent then
			Net.GameEvent:FireClient(p, "Toast", { text = text })
		end
	end
	function ctx.toastAll(text: string)
		for _, p in ctx.players do
			ctx.toast(p, text)
		end
		for _, p in ctx.observers do
			ctx.toast(p, text)
		end
	end
	function ctx.hud(p: Player, text: string)
		ctx.hudText[p] = text
		if p.Parent then
			Net.GameEvent:FireClient(p, "TaskHud", { text = text })
		end
	end
	function ctx.setSpawn(p: Player, cf: CFrame)
		ctx.spawns[p] = cf
	end
	function ctx.useCarry(capacity: number?)
		if not ctx.carrier then
			ctx.carrier = Carry.new(ctx, capacity)
			if ctx.clueEffect and ctx.clueEffect.type == "capacity" then
				for p in ctx.found do
					ctx.carrier:setCapacity(p, ctx.clueEffect.amount)
				end
			end
		end
		return ctx.carrier
	end
	function ctx.hasClue(p: Player): boolean
		return ctx.found[p] == true
	end
	function ctx.input(p: Player, spec: { [string]: any })
		if p.Parent then
			Net.GameEvent:FireClient(p, "TaskInput", spec)
		end
	end
	function ctx.inputAll(spec: { [string]: any })
		for _, p in ctx.players do
			ctx.input(p, spec)
		end
	end
	function ctx.elapsed(): number
		if ctx.startedAt <= 0 then
			return 0
		end
		return (ctx.endedAt or os.clock()) - ctx.startedAt
	end
	function ctx.makeProp(kind: string, cf: CFrame, opts: { [string]: any }?): Model
		local o = opts or {}
		o.parent = o.parent or folder
		return Props.make(kind, cf, o)
	end
	-- The long axis of the start place, as a direction away from the card
	-- table plus how far you can go along it before leaving the place.
	function ctx.lane(): (Vector3, number)
		local cf, size = start.cframe, start.size
		if size.X > size.Z then
			return -cf.RightVector, size.X / 2 - 6
		end
		return cf.LookVector, size.Z / 2 - 6
	end
	function ctx.every(interval: number, fn: (number) -> ())
		local acc = 0
		ctx.connect(RunService.Heartbeat, function(dt)
			acc += dt
			if acc >= interval then
				local step = acc
				acc = 0
				fn(step)
			end
		end)
	end
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	function ctx.groundAt(pos: Vector3): Vector3
		local exclude = { folder }
		for _, p in Players:GetPlayers() do
			if p.Character then
				table.insert(exclude, p.Character)
			end
		end
		rayParams.FilterDescendantsInstances = exclude
		local hit = workspace:Raycast(pos + Vector3.new(0, 25, 0), Vector3.new(0, -60, 0), rayParams)
		return hit and hit.Position or Vector3.new(pos.X, pos.Y, pos.Z)
	end
	function ctx.randomPoint(placeName: string?, margin: number?): Vector3
		return ctx.groundAt(Places.randomPoint(placeName or def.place, ctx.rng, margin))
	end

	-- Card table at the start place; contestants start in a ring round it.
	local cardCf = start.cframe
	ctx.cardCFrame = cardCf
	local _, card = cardProp(folder, cardCf)
	ctx.cardPart = card
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Read the task"
	prompt.ObjectText = "Task card"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = card
	ctx.connect(prompt.Triggered, function(p: Player)
		TaskRunner.sendCard(ctx, p, false)
	end)
	local ring = Kit.ring(cardCf.Position, 7, math.max(#contestants, 1), 3)
	for i, p in contestants do
		ctx.spawns[p] = ring[i]
	end

	-- Hidden clue note
	if def.hidden and Places.hasSpot(def.hidden.spot) then
		local spot = Places.getSpot(def.hidden.spot)
		local note = clueNote(folder, spot.cframe)
		local look = Instance.new("ProximityPrompt")
		look.ActionText = "Look"
		look.ObjectText = "Something tucked away"
		look.HoldDuration = 0.4
		look.MaxActivationDistance = 8
		look.RequiresLineOfSight = false
		look.Style = Enum.ProximityPromptStyle.Default
		look.Parent = note
		ctx.connect(look.Triggered, function(p: Player)
			if not ctx.isParticipant(p) or ctx.found[p] then
				return
			end
			ctx.found[p] = true
			Net.GameEvent:FireClient(p, "ClueFound", { text = def.hidden.text, where = spot.label })
			local e = ctx.clueEffect
			if e and e.type == "capacity" and ctx.carrier then
				ctx.carrier:setCapacity(p, e.amount)
			end
		end)
	end

	local m = mechanics[def.kind]
	assert(m, "No mechanic for kind " .. tostring(def.kind))
	local inst = m.new(ctx)
	return ctx, inst
end

function TaskRunner.sendCard(ctx, p: Player, auto: boolean)
	local def = ctx.def
	Net.GameEvent:FireClient(p, "TaskCard", {
		title = def.title,
		front = TaskRunner.cardText(ctx, def.front),
		back = TaskRunner.cardText(ctx, def.back or ""),
		place = def.place,
		duration = ctx.duration,
		auto = auto,
	})
end

-- Fill placeholders such as {T} (a random target time chosen for this run).
function TaskRunner.cardText(ctx, text: string): string
	local out = string.gsub(text, "{T}", tostring(ctx.target or "?"))
	return out
end

-- Route a TaskAction from a contestant.
function TaskRunner.action(ctx, inst, player: Player, action: string, payload: any)
	if action == "Drop" and ctx.carrier then
		ctx.carrier:drop(player)
		return
	end
	if inst.OnAction then
		inst:OnAction(player, action, payload)
	end
end

function TaskRunner.respawned(ctx, inst, player: Player)
	if ctx.carrier then
		ctx.carrier:dropAll(player)
	end
	if inst.OnRespawn then
		inst:OnRespawn(player)
	end
	if ctx.hudText[player] then
		ctx.hud(player, ctx.hudText[player])
	end
end

-- Apply clue effects to raw auto scores.
function TaskRunner.applyClueEffects(ctx, scores: { [Player]: number }, higherIsBetter: boolean)
	local e = ctx.clueEffect
	if not e then
		return
	end
	for p, v in scores do
		if ctx.found[p] then
			if e.type == "multiplier" and higherIsBetter then
				scores[p] = v * e.amount
			elseif e.type == "time" and not higherIsBetter then
				scores[p] = math.max(0, v - e.amount)
			end
		end
	end
end

function TaskRunner.cleanup(ctx)
	ctx.active = false
	for _, c in ctx.connections do
		c:Disconnect()
	end
	table.clear(ctx.connections)
	if ctx.folder then
		ctx.folder:Destroy()
	end
	for _, p in ctx.players do
		if p.Parent then
			Kit.stripTaskTools(p)
			p:SetAttribute("Carrying", nil)
			p:SetAttribute("TaskColor", nil)
			Net.GameEvent:FireClient(p, "TaskHud", { text = "" })
			Net.GameEvent:FireClient(p, "TaskInput", { mode = "close" })
			local h = Kit.getHumanoid(p)
			if h then
				h.WalkSpeed = 16
				h.JumpPower = 50
			end
		end
	end
end

return TaskRunner
