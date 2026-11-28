-- Real Roblox avatars built from catalog items (HumanoidDescription):
--   * the AI Taskman, sitting on his throne in the studio
--   * Pip, a human assistant with glasses and a clipboard
--   * the 20 contestant characters (see Characters.luau)
-- Item IDs live in Shared/Assets.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Assets = require(ReplicatedStorage:WaitForChild("Shared").Assets)
local Kit = require(script.Parent.Parent.Kit)

local Avatars = {}

Avatars.SIT = "rbxassetid://2506281703" -- SitV2 (Roblox)
Avatars.IDLE = "rbxassetid://507766388" -- R15Idle (Roblox)

-- spec = { skin = Color3, shirt = key, pants = key, hair = key, acc = { key, ... } }
function Avatars.describe(spec: { [string]: any }): HumanoidDescription
	local d = Instance.new("HumanoidDescription")
	local skin = spec.skin or Color3.fromRGB(234, 184, 146)
	d.HeadColor, d.TorsoColor = skin, skin
	d.LeftArmColor, d.RightArmColor = skin, skin
	d.LeftLegColor, d.RightLegColor = skin, skin
	if spec.shirt and Assets.Shirts[spec.shirt] then
		d.Shirt = Assets.Shirts[spec.shirt]
	end
	if spec.pants and Assets.Pants[spec.pants] then
		d.Pants = Assets.Pants[spec.pants]
	end
	if spec.hair and Assets.Hair[spec.hair] then
		d.HairAccessory = tostring(Assets.Hair[spec.hair])
	end
	local slots: { [string]: { string } } = {}
	for _, key in spec.acc or {} do
		local a = Assets.Accessories[key]
		if a then
			slots[a.kind] = slots[a.kind] or {}
			table.insert(slots[a.kind], tostring(a.id))
		end
	end
	if slots.Hat then
		d.HatAccessory = table.concat(slots.Hat, ",")
	end
	if slots.Face then
		d.FaceAccessory = table.concat(slots.Face, ",")
	end
	if slots.Neck then
		d.NeckAccessory = table.concat(slots.Neck, ",")
	end
	return d
end

-- An NPC avatar model, or nil if the catalog couldn't be reached.
function Avatars.makeNPC(spec: { [string]: any }, name: string): Model?
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescription(Avatars.describe(spec), Enum.HumanoidRigType.R15)
	end)
	if not ok or not model then
		warn("[Taskgames] Couldn't build avatar for " .. name .. ": " .. tostring(model))
		return nil
	end
	model.Name = name
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayName = name
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	end
	-- NPCs don't need the client-side animate script
	local animate = model:FindFirstChild("Animate")
	if animate then
		animate:Destroy()
	end
	return model
end

function Avatars.play(model: Model, animationId: string)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator", humanoid)
	local anim = Instance.new("Animation")
	anim.AnimationId = animationId
	pcall(function()
		local track = (animator :: Animator):LoadAnimation(anim)
		track.Looped = true
		track:Play()
	end)
end

-- Sit an NPC on a Seat and loop the sit animation.
function Avatars.seat(model: Model, seat: Seat)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	model:PivotTo(seat.CFrame * CFrame.new(0, 2.5, 0))
	pcall(function()
		seat:Sit(humanoid)
	end)
	Avatars.play(model, Avatars.SIT)
end

-- Stand an NPC at a CFrame (root anchored so it never wanders off).
function Avatars.stand(model: Model, cf: CFrame)
	model:PivotTo(cf)
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		root.Anchored = true
	end
	Avatars.play(model, Avatars.IDLE)
end

-- Something to hold: welded to the right hand.
function Avatars.hold(model: Model, props: { [string]: any })
	local hand = (model:FindFirstChild("RightHand") or model:FindFirstChild("Right Arm")) :: BasePart?
	if not hand then
		return
	end
	props.Anchored = false
	props.CanCollide = false
	props.Massless = true
	props.CFrame = hand.CFrame * CFrame.new(0, -0.4, -0.5) * CFrame.Angles(math.rad(-70), 0, 0)
	props.Parent = model
	local p = Kit.part(props)
	Kit.weld(hand, p)
	return p
end

-- The studio's resident cast.
Avatars.Taskman = { skin = Color3.fromRGB(241, 194, 160), shirt = "grey_suit", pants = "grey_suit", hair = "brown_charmer", acc = { "white_mustache", "bow_tie" } }
Avatars.Pip = { skin = Color3.fromRGB(198, 134, 88), shirt = "teal", pants = "black_slacks", hair = "charming_fellow", acc = { "nerd_glasses" } }

return Avatars
