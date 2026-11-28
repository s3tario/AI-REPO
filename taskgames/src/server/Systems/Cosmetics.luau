-- Passes, the Envelope shop and everything you wear.
--
-- Pass perks (Config.PassInfo):
--   VIP      seat choice, custom seat color, 5,000 Envelopes (once), crown chat tag
--   Season   this season's chairs, hats, trail and pet
--   GOLD     VIP + golden throne + GOLD chat tag + gold name
--   STAR     GOLD + STAR chat tag + every item and season forever + Custom Outfit
--   Custom Outfit  keep your own clothes instead of your random character's look
-- Shop items (Config.ShopItems) are bought with Envelopes, or unlocked by the
-- Season Pass for season items. Choices are saved in the player's profile.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)
local Net = require(ReplicatedStorage:WaitForChild("Shared").Net)

local Kit = require(script.Parent.Parent.Kit)
local PlayerData = require(script.Parent.PlayerData)
local Roles = require(script.Parent.Roles)
local Characters = require(script.Parent.Characters)

local Cosmetics = {}

Cosmetics.ItemsById = {}
for _, item in Config.ShopItems do
	Cosmetics.ItemsById[item.id] = item
end

local function clear(parent: Instance, name: string)
	local old = parent:FindFirstChild(name)
	if old then
		old:Destroy()
	end
end

-- Build a part welded to `anchor`, positioned relative to it.
local function piece(model: Model, anchor: BasePart, props: { [string]: any }, offset: CFrame): BasePart
	props.Anchored = false
	props.CanCollide = false
	props.CanTouch = false
	props.Massless = true
	props.CFrame = anchor.CFrame * offset
	props.Parent = model
	local p = Kit.part(props)
	Kit.weld(anchor, p)
	return p
end

local GOLD = Color3.fromRGB(230, 185, 70)

local HAT_BUILDERS: { [string]: (Model, BasePart, number) -> () } = {
	cowboy = function(m, head, top)
		local brown = Color3.fromRGB(120, 80, 45)
		piece(m, head, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.15, 3.4, 3.4), Color = brown, Material = Enum.Material.Leather }, CFrame.new(0, top + 0.05, 0) * CFrame.Angles(0, 0, math.rad(90)))
		piece(m, head, { Size = Vector3.new(1.5, 0.9, 1.3), Color = brown, Material = Enum.Material.Leather }, CFrame.new(0, top + 0.5, 0))
		piece(m, head, { Size = Vector3.new(1.55, 0.18, 1.35), Color = Color3.fromRGB(40, 30, 25), Material = Enum.Material.Fabric }, CFrame.new(0, top + 0.2, 0))
	end,
	top_hat = function(m, head, top)
		local black = Color3.fromRGB(25, 25, 28)
		piece(m, head, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, 2.3, 2.3), Color = black, Material = Enum.Material.Fabric }, CFrame.new(0, top + 0.05, 0) * CFrame.Angles(0, 0, math.rad(90)))
		piece(m, head, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.6, 1.4, 1.4), Color = black, Material = Enum.Material.Fabric }, CFrame.new(0, top + 0.85, 0) * CFrame.Angles(0, 0, math.rad(90)))
		piece(m, head, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.25, 1.42, 1.42), Color = Color3.fromRGB(170, 30, 40), Material = Enum.Material.Fabric }, CFrame.new(0, top + 0.25, 0) * CFrame.Angles(0, 0, math.rad(90)))
	end,
	cap = function(m, head, top)
		local red = Color3.fromRGB(190, 35, 40)
		piece(m, head, { Shape = Enum.PartType.Ball, Size = Vector3.new(1.5, 1.5, 1.5), Color = red, Material = Enum.Material.Fabric }, CFrame.new(0, top - 0.25, 0))
		piece(m, head, { Size = Vector3.new(1.2, 0.1, 0.9), Color = red, Material = Enum.Material.Fabric }, CFrame.new(0, top - 0.05, -0.95))
	end,
	propeller = function(m, head, top)
		for i, c in { Color3.fromRGB(220, 50, 50), Color3.fromRGB(240, 200, 40), Color3.fromRGB(50, 120, 220), Color3.fromRGB(70, 170, 80) } do
			piece(m, head, { Size = Vector3.new(0.75, 0.6, 0.75), Color = c, Material = Enum.Material.Fabric }, CFrame.new(((i - 1) % 2 - 0.5) * 0.74, top + 0.05, (math.floor((i - 1) / 2) - 0.5) * 0.74))
		end
		piece(m, head, { Size = Vector3.new(0.12, 0.5, 0.12), Color = Color3.fromRGB(60, 60, 60), Material = Enum.Material.Metal }, CFrame.new(0, top + 0.55, 0))
		piece(m, head, { Size = Vector3.new(1.8, 0.06, 0.25), Color = Color3.fromRGB(240, 200, 40), Material = Enum.Material.SmoothPlastic }, CFrame.new(0, top + 0.8, 0) * CFrame.Angles(0, math.rad(30), 0))
	end,
	chef = function(m, head, top)
		local white = Color3.fromRGB(250, 250, 250)
		piece(m, head, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 1.3, 1.3), Color = white, Material = Enum.Material.Fabric }, CFrame.new(0, top + 0.25, 0) * CFrame.Angles(0, 0, math.rad(90)))
		for _, o in { Vector3.new(0, 0.95, 0), Vector3.new(0.35, 0.85, 0.2), Vector3.new(-0.35, 0.85, -0.2) } do
			piece(m, head, { Shape = Enum.PartType.Ball, Size = Vector3.new(1.1, 1.1, 1.1), Color = white, Material = Enum.Material.Fabric }, CFrame.new(o + Vector3.new(0, top, 0)))
		end
	end,
	party = function(m, head, top)
		-- A cone from stacked, shrinking discs with a pom-pom on top
		for i = 0, 5 do
			local d = 1.1 - i * 0.17
			piece(m, head, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, d, d), Color = i % 2 == 0 and Color3.fromRGB(150, 80, 200) or Color3.fromRGB(240, 200, 40), Material = Enum.Material.SmoothPlastic }, CFrame.new(0, top + 0.15 + i * 0.28, 0) * CFrame.Angles(0, 0, math.rad(90)))
		end
		piece(m, head, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.4, 0.4, 0.4), Color = GOLD, Material = Enum.Material.Neon }, CFrame.new(0, top + 1.85, 0))
	end,
}

---------------------------------------------------------------------------
-- Ownership
---------------------------------------------------------------------------

function Cosmetics.owns(player: Player, item: { [string]: any }): boolean
	if Roles.has(player, "Star") then
		return true
	end
	local profile = PlayerData.get(player)
	if not profile then
		return false
	end
	if item.season then
		return profile.seasons[item.season] == true or (item.season == Config.Season.id and Roles.has(player, "Season"))
	end
	return profile.items[item.id] == true
end

function Cosmetics.ownedIds(player: Player): { string }
	local list = {}
	for _, item in Config.ShopItems do
		if Cosmetics.owns(player, item) then
			table.insert(list, item.id)
		end
	end
	return list
end

-- The item equipped in a slot, if the player still owns it.
local function equipped(player: Player, kind: string): { [string]: any }?
	local profile = PlayerData.get(player)
	local id = profile and profile.cosmetics[kind]
	local item = id and Cosmetics.ItemsById[id]
	if item and item.kind == kind and Cosmetics.owns(player, item) then
		return item
	end
	return nil
end

-- One-time grants that come with passes.
function Cosmetics.grantPassPerks(player: Player)
	local profile = PlayerData.get(player)
	if not profile then
		return
	end
	if Roles.has(player, "VIP") and not profile.vipGranted then
		profile.vipGranted = true
		PlayerData.addEnvelopes(player, Config.VipEnvelopes)
		Net.GameEvent:FireClient(player, "Toast", { text = string.format("VIP bonus: +%d Envelopes!", Config.VipEnvelopes) })
		PlayerData.saveNow(player)
	end
	-- Season Pass holders keep this season's items for good.
	if Roles.has(player, "Season") and not profile.seasons[Config.Season.id] then
		profile.seasons[Config.Season.id] = true
		PlayerData.markDirty(player)
	end
end

---------------------------------------------------------------------------
-- Wearing things
---------------------------------------------------------------------------

local function applyHat(player: Player, character: Model)
	clear(character, "TaskgamesHat")
	local head = character:FindFirstChild("Head") :: BasePart?
	local item = equipped(player, "hat")
	local build = item and HAT_BUILDERS[item.look]
	if not (head and build) then
		return
	end
	-- A shop hat replaces the character's own hat
	local look = character:FindFirstChild("CastLook")
	if look then
		for _, d in look:GetChildren() do
			if d.Name == "Hat" or d.Name == "Cap" or d.Name == "CapBill" or d.Name == "Beret" then
				d:Destroy()
			end
		end
	end
	local model = Instance.new("Model")
	model.Name = "TaskgamesHat"
	local top = head.Size.Y / 2 + (character:FindFirstChild("ChampionCrown") and 1.2 or 0)
	build(model, head, top)
	model.Parent = character
end

local function applyPet(player: Player, character: Model)
	clear(character, "PetPip")
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local item = equipped(player, "pet")
	if not (root and item) then
		return
	end
	local golden = item.look == "goldpip"
	local body = golden and Color3.fromRGB(230, 185, 70) or Color3.fromRGB(90, 170, 220)
	local mat = golden and Enum.Material.Foil or Enum.Material.Metal
	local m = Instance.new("Model")
	m.Name = "PetPip"
	local off = CFrame.new(2.4, 1.8, 1.2)
	piece(m, root, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.1, 0.8, 0.8), Color = body, Material = mat }, off * CFrame.Angles(0, 0, math.rad(90)))
	piece(m, root, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.75, 0.75, 0.75), Color = golden and body or Color3.fromRGB(220, 225, 235), Material = mat }, off * CFrame.new(0, 0.9, 0))
	piece(m, root, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.28, 0.28, 0.28), Color = Color3.fromRGB(80, 255, 200), Material = Enum.Material.Neon }, off * CFrame.new(0, 0.95, -0.32))
	piece(m, root, { Size = Vector3.new(0.06, 0.4, 0.06), Color = Color3.fromRGB(60, 60, 60) }, off * CFrame.new(0, 1.45, 0))
	local tip = piece(m, root, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.18, 0.18, 0.18), Color = Color3.fromRGB(255, 80, 80), Material = Enum.Material.Neon }, off * CFrame.new(0, 1.7, 0))
	Kit.light(tip, "PointLight", { Range = 5, Brightness = 0.6, Color = Color3.fromRGB(255, 120, 120) })
	m.Parent = character
end

local function applyTrail(player: Player, character: Model)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	for _, n in { "CosmeticTrail", "TrailA0", "TrailA1" } do
		clear(root, n)
	end
	local item = equipped(player, "trail")
	if not item then
		return
	end
	local a0 = Instance.new("Attachment")
	a0.Name = "TrailA0"
	a0.Position = Vector3.new(0, 0.9, 0)
	a0.Parent = root
	local a1 = Instance.new("Attachment")
	a1.Name = "TrailA1"
	a1.Position = Vector3.new(0, -0.9, 0)
	a1.Parent = root
	local trail = Instance.new("Trail")
	trail.Name = "CosmeticTrail"
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = 0.6
	if item.look == "rainbow" then
		trail.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(230, 60, 60)),
			ColorSequenceKeypoint.new(0.33, Color3.fromRGB(240, 210, 60)),
			ColorSequenceKeypoint.new(0.66, Color3.fromRGB(70, 180, 90)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(70, 110, 230)),
		})
	else
		trail.Color = ColorSequence.new(GOLD, Color3.new(1, 1, 1))
	end
	trail.Transparency = NumberSequence.new(0.2, 1)
	trail.LightEmission = 0.6
	trail.Parent = root
end

-- Overhead name tag with pass flair, and the chat tag attribute the client reads.
local function applyNametag(player: Player, character: Model)
	clear(character, "PassTag")
	local tag = Roles.has(player, "Star") and "STAR" or Roles.has(player, "Gold") and "GOLD" or Roles.has(player, "VIP") and "VIP" or nil
	player:SetAttribute("ChatTag", tag)
	local head = character:FindFirstChild("Head")
	if not (head and tag) then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		-- our own tag shows the name instead
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "PassTag"
	gui.Size = UDim2.fromOffset(240, 46)
	gui.StudsOffset = Vector3.new(0, 2.8, 0)
	gui.MaxDistance = 90
	gui.Adornee = head
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextStrokeTransparency = 0.3
	local name = Kit.nameOf(player)
	if tag == "STAR" then
		label.Text = "\u{2B50} " .. name .. " \u{2B50}"
		label.TextColor3 = GOLD
	elseif tag == "GOLD" then
		label.Text = name
		label.TextColor3 = GOLD
	else
		label.Text = "\u{1F451} " .. name
		label.TextColor3 = Color3.new(1, 1, 1)
	end
	label.Parent = gui
	gui.Parent = character
end

function Cosmetics.apply(player: Player)
	local character = player.Character
	if not character then
		return
	end
	local profile = PlayerData.get(player)
	player:SetAttribute("KeepOutfit", (Roles.has(player, "CustomOutfit") and (not profile or profile.cosmetics.ownOutfit ~= false)) or nil)
	Characters.reapply(player)
	applyHat(player, character)
	applyPet(player, character)
	applyTrail(player, character)
	applyNametag(player, character)
end

-- Confetti burst for every task winner.
function Cosmetics.celebrate(player: Player)
	local root = Kit.getRoot(player)
	if not root then
		return
	end
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "Confetti"
	emitter.Color = ColorSequence.new(GOLD, Color3.fromRGB(220, 60, 60))
	emitter.Size = NumberSequence.new(0.35)
	emitter.Lifetime = NumberRange.new(1, 2)
	emitter.Speed = NumberRange.new(18, 30)
	emitter.SpreadAngle = Vector2.new(60, 60)
	emitter.Acceleration = Vector3.new(0, -30, 0)
	emitter.Rate = 0
	emitter.Parent = root
	emitter:Emit(60)
	task.delay(3, function()
		emitter:Destroy()
	end)
end

---------------------------------------------------------------------------
-- Studio seats
---------------------------------------------------------------------------

-- How this player's studio chair looks: { style, color? }
function Cosmetics.seatLook(player: Player): { style: string, color: Color3?, gold: boolean, champion: boolean? }
	local profile = PlayerData.get(player)
	local chair = equipped(player, "chair")
	local choice = profile and profile.cosmetics.seatColor
	local gold = Roles.has(player, "Gold") and (choice == nil or choice == "gold")
	local color = nil
	if not gold and Roles.has(player, "VIP") and type(choice) == "number" and Config.SeatColors[choice] then
		color = Config.SeatColors[choice].color
	end
	return { style = chair and chair.look or "armchair", color = gold and GOLD or color, gold = gold }
end

-- VIP seat choice: preferred seat number (1-6) or nil.
function Cosmetics.seatPreference(player: Player): number?
	local profile = PlayerData.get(player)
	local seat = profile and profile.cosmetics.seat
	if Roles.has(player, "VIP") and type(seat) == "number" and seat >= 1 and seat <= 6 then
		return seat
	end
	return nil
end

---------------------------------------------------------------------------
-- Requests from the SHOP tab
---------------------------------------------------------------------------

local function toast(player: Player, text: string)
	Net.GameEvent:FireClient(player, "Toast", { text = text })
end

function Cosmetics.handle(player: Player, kind: string, payload: any): boolean
	local profile = PlayerData.get(player)
	if kind == "BuyItem" then
		local item = type(payload) == "string" and Cosmetics.ItemsById[payload]
		if item and profile then
			if Cosmetics.owns(player, item) then
				toast(player, "You already own " .. item.name .. ".")
			elseif item.season then
				toast(player, item.name .. " comes with the Season Pass.")
			elseif PlayerData.spend(player, item.price) then
				profile.items[item.id] = true
				profile.cosmetics[item.kind] = item.id
				toast(player, "Bought " .. item.name .. "!")
				PlayerData.saveNow(player)
			else
				toast(player, string.format("Not enough Envelopes: %s costs %d.", item.name, item.price))
			end
		end
	elseif kind == "Equip" and type(payload) == "table" and profile then
		local slot = payload.kind
		if slot == "hat" or slot == "trail" or slot == "pet" or slot == "chair" then
			if payload.id == "none" then
				profile.cosmetics[slot] = "none"
			else
				local item = Cosmetics.ItemsById[payload.id]
				if item and item.kind == slot and Cosmetics.owns(player, item) then
					profile.cosmetics[slot] = item.id
				end
			end
			PlayerData.markDirty(player)
		end
	elseif kind == "SetSeat" and profile then
		if Roles.has(player, "VIP") then
			profile.cosmetics.seat = (type(payload) == "number" and payload >= 1 and payload <= 6) and math.floor(payload) or nil
			PlayerData.markDirty(player)
		else
			toast(player, "Seat choice comes with VIP.")
		end
	elseif kind == "SetSeatColor" and profile then
		if payload == "gold" and Roles.has(player, "Gold") then
			profile.cosmetics.seatColor = "gold"
		elseif type(payload) == "number" and Config.SeatColors[payload] and Roles.has(player, "VIP") then
			profile.cosmetics.seatColor = payload
		elseif payload == nil and Roles.has(player, "VIP") then
			profile.cosmetics.seatColor = nil
		else
			toast(player, "Seat colors come with VIP (gold with GOLD PASS).")
		end
		PlayerData.markDirty(player)
	elseif kind == "SetOutfit" and profile and type(payload) == "boolean" then
		if Roles.has(player, "CustomOutfit") then
			profile.cosmetics.ownOutfit = payload
			PlayerData.markDirty(player)
			if player:GetAttribute("CharacterId") then
				-- reload so their own clothes come back, or the character's look goes on
				pcall(function()
					player:LoadCharacter()
				end)
			end
		else
			toast(player, "Custom Outfit is a pass.")
		end
	else
		return false
	end
	Cosmetics.apply(player)
	Roles.sendState(player)
	if Cosmetics.onSeatsChanged then
		Cosmetics.onSeatsChanged()
	end
	return true
end

Cosmetics.onSeatsChanged = nil :: (() -> ())?

function Cosmetics.init()
	local function hook(player: Player)
		player.CharacterAdded:Connect(function(character)
			character:WaitForChild("Head", 5)
			task.wait(0.3)
			Cosmetics.apply(player)
		end)
		task.spawn(function()
			-- wait for the profile, then hand out pass perks
			for _ = 1, 40 do
				if PlayerData.get(player) then
					break
				end
				task.wait(0.25)
			end
			Cosmetics.grantPassPerks(player)
			Cosmetics.apply(player)
			Roles.sendState(player)
		end)
	end
	Players.PlayerAdded:Connect(hook)
	for _, p in Players:GetPlayers() do
		hook(p)
	end
end

return Cosmetics
