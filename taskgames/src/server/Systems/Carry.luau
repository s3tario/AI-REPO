-- Carrying props: walk up to a prop, press the prompt to lift it over your
-- head, press F / the DROP button to put it down. Props stack above your
-- head when you can carry more than one.

local Kit = require(script.Parent.Parent.Kit)

local Carry = {}
Carry.__index = Carry

type Options = {
	label: string?,
	owner: Player?,
	canPick: ((Player, Model) -> (boolean, string?))?,
	onPick: ((Player, Model) -> ())?,
	onDrop: ((Player, Model) -> ())?,
}

function Carry.new(ctx, defaultCapacity: number?)
	local self = setmetatable({}, Carry)
	self.ctx = ctx
	self.defaultCapacity = defaultCapacity or 1
	self.capacity = {} :: { [Player]: number }
	self.held = {} :: { [Player]: { Model } }
	self.options = {} :: { [Model]: Options }
	self.welds = {} :: { [Model]: WeldConstraint }
	self.enabled = false
	self.prompts = {} :: { ProximityPrompt }
	return self
end

function Carry:setCapacity(player: Player, n: number)
	self.capacity[player] = n
end

function Carry:capacityOf(player: Player): number
	return self.capacity[player] or self.defaultCapacity
end

function Carry:heldBy(player: Player): { Model }
	return self.held[player] or {}
end

function Carry:holder(model: Model): Player?
	for player, list in self.held do
		if table.find(list, model) then
			return player
		end
	end
	return nil
end

local function setCarriedPhysics(model: Model, carried: boolean)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			if carried then
				d:SetAttribute("WasCollide", d.CanCollide)
				d.CanCollide = false
				d.Massless = true
			else
				local was = d:GetAttribute("WasCollide")
				if was ~= nil then
					d.CanCollide = was
				end
				d.Massless = false
			end
		end
	end
end

local function updateAttribute(self, player: Player)
	local n = #(self.held[player] or {})
	player:SetAttribute("Carrying", n > 0 and n or nil)
end

-- Make a prop carriable. The model must have a PrimaryPart with everything welded to it.
function Carry:add(model: Model, opts: Options?)
	local o = opts or {}
	self.options[model] = o
	local primary = model.PrimaryPart :: BasePart
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = o.label or "Pick up"
	prompt.ObjectText = o.owner and (o.owner.DisplayName .. "'s") or ""
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Enabled = self.enabled
	prompt.Parent = primary
	table.insert(self.prompts, prompt)
	self.ctx.connect(prompt.Triggered, function(player: Player)
		self:pick(player, model)
	end)
end

function Carry:enable(on: boolean)
	self.enabled = on
	for _, prompt in self.prompts do
		if prompt.Parent then
			local model = prompt.Parent.Parent
			prompt.Enabled = on and not (model and self:holder(model :: Model))
		end
	end
end

function Carry:pick(player: Player, model: Model): boolean
	if not self.enabled or not model.Parent or not self.ctx.isParticipant(player) then
		return false
	end
	if self:holder(model) then
		return false
	end
	local o = self.options[model] or {}
	if o.owner and o.owner ~= player then
		self.ctx.toast(player, "That one isn't yours.")
		return false
	end
	if o.canPick then
		local ok, msg = o.canPick(player, model)
		if not ok then
			if msg then
				self.ctx.toast(player, msg)
			end
			return false
		end
	end
	local list = self.held[player] or {}
	if #list >= self:capacityOf(player) then
		self.ctx.toast(player, "Your hands are full. Drop something first (F).")
		return false
	end
	local root = Kit.getRoot(player)
	if not root then
		return false
	end
	local primary = model.PrimaryPart :: BasePart
	primary.Anchored = false
	setCarriedPhysics(model, true)
	-- Stack above the head
	local height = 2.8
	for _, other in list do
		local _, size = other:GetBoundingBox()
		height += size.Y + 0.1
	end
	local _, mySize = model:GetBoundingBox()
	model:PivotTo(root.CFrame * CFrame.new(0, height + mySize.Y / 2, 0))
	local weld = Kit.weld(root, primary)
	self.welds[model] = weld
	table.insert(list, model)
	self.held[player] = list
	local prompt = primary:FindFirstChildOfClass("ProximityPrompt")
	if prompt then
		prompt.Enabled = false
	end
	updateAttribute(self, player)
	if o.onPick then
		o.onPick(player, model)
	end
	return true
end

-- Release a held model without placing it anywhere special (removed from hands).
function Carry:release(player: Player, model: Model)
	local list = self.held[player]
	local i = list and table.find(list, model)
	if not i then
		return
	end
	table.remove(list, i)
	local weld = self.welds[model]
	if weld then
		weld:Destroy()
		self.welds[model] = nil
	end
	setCarriedPhysics(model, false)
	updateAttribute(self, player)
end

-- Drop the top-most held model in front of the player (or at `place`).
function Carry:drop(player: Player, place: CFrame?): Model?
	local list = self.held[player]
	if not list or #list == 0 then
		return nil
	end
	local model = list[#list]
	self:release(player, model)
	local root = Kit.getRoot(player)
	if place then
		model:PivotTo(place)
	elseif root then
		local look = root.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		flat = flat.Magnitude > 0.01 and flat.Unit or Vector3.new(0, 0, -1)
		local _, size = model:GetBoundingBox()
		local pos = root.Position + flat * (math.max(size.X, size.Z) / 2 + 2.6) + Vector3.new(0, 1, 0)
		model:PivotTo(CFrame.lookAt(pos, pos + flat))
	end
	local primary = model.PrimaryPart :: BasePart
	primary.AssemblyLinearVelocity = Vector3.zero
	primary.AssemblyAngularVelocity = Vector3.zero
	pcall(function()
		primary:SetNetworkOwner(nil)
	end)
	local prompt = primary:FindFirstChildOfClass("ProximityPrompt")
	if prompt then
		prompt.Enabled = self.enabled
	end
	local o = self.options[model]
	if o and o.onDrop then
		o.onDrop(player, model)
	end
	return model
end

-- Drop everything (used when a task ends or a player respawns).
function Carry:dropAll(player: Player?)
	local targets = player and { player } or {}
	if not player then
		for p in self.held do
			table.insert(targets, p)
		end
	end
	for _, p in targets do
		-- Use the plain drop (not any per-task override) so this always empties the hands.
		while self.held[p] and #self.held[p] > 0 do
			Carry.drop(self, p)
		end
	end
end

-- Stop carrying and freeze everything in place (end of task).
function Carry:freeze()
	self:enable(false)
	for player, list in self.held do
		for _, model in table.clone(list) do
			self:release(player, model)
			if model.PrimaryPart then
				model.PrimaryPart.Anchored = true
			end
		end
	end
end

return Carry
