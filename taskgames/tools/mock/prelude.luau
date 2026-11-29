--!nocheck
-- A small mock of the Roblox API, just enough to execute Taskgames' code
-- outside Roblox and catch runtime errors (nil indexing, bad maths, missing
-- places/props, UI code paths). It is NOT a physics engine.

local MOCK = { warnings = {}, errors = {}, isServer = true, deferred = {}, main = coroutine.running(), now = 0 }
-- Virtual clock: task.wait on the main thread advances it (and fires Heartbeat).
local realOs = os
local os = setmetatable({
	clock = function()
		return MOCK.now
	end,
	time = function()
		return 1700000000 + math.floor(MOCK.now)
	end,
}, { __index = realOs })

---------------------------------------------------------------------------
-- Vector3 / Vector2
---------------------------------------------------------------------------
local Vector3 = {}
local V3 = {}
V3.__index = function(v, k)
	if k == "Magnitude" then
		return math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z)
	elseif k == "Unit" then
		local m = math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z)
		if m == 0 then
			return Vector3.new(0 / 0, 0 / 0, 0 / 0)
		end
		return Vector3.new(v.X / m, v.Y / m, v.Z / m)
	end
	return V3[k]
end
local function isV3(x)
	return type(x) == "table" and getmetatable(x) == V3
end
function Vector3.new(x, y, z)
	return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, V3)
end
V3.__add = function(a, b)
	assert(isV3(a) and isV3(b), "Vector3 + non-Vector3")
	return Vector3.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z)
end
V3.__sub = function(a, b)
	assert(isV3(a) and isV3(b), "Vector3 - non-Vector3")
	return Vector3.new(a.X - b.X, a.Y - b.Y, a.Z - b.Z)
end
V3.__mul = function(a, b)
	if type(a) == "number" then
		return Vector3.new(a * b.X, a * b.Y, a * b.Z)
	elseif type(b) == "number" then
		return Vector3.new(a.X * b, a.Y * b, a.Z * b)
	end
	assert(isV3(a) and isV3(b), "bad Vector3 multiply")
	return Vector3.new(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end
V3.__div = function(a, b)
	if type(b) == "number" then
		return Vector3.new(a.X / b, a.Y / b, a.Z / b)
	end
	return Vector3.new(a.X / b.X, a.Y / b.Y, a.Z / b.Z)
end
V3.__unm = function(a)
	return Vector3.new(-a.X, -a.Y, -a.Z)
end
V3.__eq = function(a, b)
	return a.X == b.X and a.Y == b.Y and a.Z == b.Z
end
V3.__tostring = function(a)
	return string.format("%g, %g, %g", a.X, a.Y, a.Z)
end
function V3.Dot(a, b)
	return a.X * b.X + a.Y * b.Y + a.Z * b.Z
end
function V3.Cross(a, b)
	return Vector3.new(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X)
end
function V3.Lerp(a, b, t)
	return a + (b - a) * t
end
function V3.Abs(a)
	return Vector3.new(math.abs(a.X), math.abs(a.Y), math.abs(a.Z))
end
Vector3.zero = Vector3.new(0, 0, 0)
Vector3.one = Vector3.new(1, 1, 1)
Vector3.xAxis = Vector3.new(1, 0, 0)
Vector3.yAxis = Vector3.new(0, 1, 0)
Vector3.zAxis = Vector3.new(0, 0, 1)

local Vector2 = {}
local V2 = {}
V2.__index = function(v, k)
	if k == "Magnitude" then
		return math.sqrt(v.X * v.X + v.Y * v.Y)
	end
	return V2[k]
end
function Vector2.new(x, y)
	return setmetatable({ X = x or 0, Y = y or 0 }, V2)
end
V2.__add = function(a, b)
	return Vector2.new(a.X + b.X, a.Y + b.Y)
end
V2.__sub = function(a, b)
	return Vector2.new(a.X - b.X, a.Y - b.Y)
end
V2.__mul = function(a, b)
	if type(b) == "number" then
		return Vector2.new(a.X * b, a.Y * b)
	end
	return Vector2.new(a.X * b.X, a.Y * b.Y)
end
Vector2.zero = Vector2.new(0, 0)

---------------------------------------------------------------------------
-- CFrame (position + 3x3 rotation, columns = right, up, back)
---------------------------------------------------------------------------
local CFrame = {}
local CF = {}
local function isCF(x)
	return type(x) == "table" and getmetatable(x) == CF
end
local function mk(p, r)
	-- r = { r00, r01, r02, r10, r11, r12, r20, r21, r22 } row-major
	for i = 1, 9 do
		assert(r[i] == r[i], "CFrame rotation NaN")
	end
	assert(p.X == p.X and p.Y == p.Y and p.Z == p.Z, "CFrame position NaN")
	return setmetatable({ p = p, r = r }, CF)
end
local function matmul(a, b)
	local c = {}
	for i = 0, 2 do
		for j = 0, 2 do
			local s = 0
			for k = 0, 2 do
				s += a[i * 3 + k + 1] * b[k * 3 + j + 1]
			end
			c[i * 3 + j + 1] = s
		end
	end
	return c
end
local function rotv(r, v)
	return Vector3.new(r[1] * v.X + r[2] * v.Y + r[3] * v.Z, r[4] * v.X + r[5] * v.Y + r[6] * v.Z, r[7] * v.X + r[8] * v.Y + r[9] * v.Z)
end
local function transpose(r)
	return { r[1], r[4], r[7], r[2], r[5], r[8], r[3], r[6], r[9] }
end
local I = { 1, 0, 0, 0, 1, 0, 0, 0, 1 }
local function fromColumns(p, x, y, z)
	return mk(p, { x.X, y.X, z.X, x.Y, y.Y, z.Y, x.Z, y.Z, z.Z })
end
function CFrame.new(a, b, c, ...)
	if a == nil then
		return mk(Vector3.zero, I)
	end
	if isV3(a) then
		if isV3(b) then
			return CFrame.lookAt(a, b)
		end
		return mk(a, I)
	end
	assert(type(a) == "number", "CFrame.new: bad argument")
	return mk(Vector3.new(a, b, c), I)
end
function CFrame.lookAt(pos, target, up)
	up = up or Vector3.yAxis
	local look = target - pos
	assert(look.Magnitude > 0, "CFrame.lookAt with identical points")
	local back = -look.Unit
	local right = up:Cross(back)
	if right.Magnitude < 1e-6 then
		right = Vector3.xAxis
	end
	right = right.Unit
	local newUp = back:Cross(right)
	return fromColumns(pos, right, newUp, back)
end
function CFrame.fromMatrix(pos, vx, vy, vz)
	vz = vz or vx:Cross(vy)
	return fromColumns(pos, vx, vy, vz)
end
local function rx(a)
	local c, s = math.cos(a), math.sin(a)
	return { 1, 0, 0, 0, c, -s, 0, s, c }
end
local function ry(a)
	local c, s = math.cos(a), math.sin(a)
	return { c, 0, s, 0, 1, 0, -s, 0, c }
end
local function rz(a)
	local c, s = math.cos(a), math.sin(a)
	return { c, -s, 0, s, c, 0, 0, 0, 1 }
end
function CFrame.Angles(x, y, z)
	return mk(Vector3.zero, matmul(matmul(rx(x or 0), ry(y or 0)), rz(z or 0)))
end
CFrame.fromEulerAnglesXYZ = CFrame.Angles
function CFrame.fromEulerAnglesYXZ(x, y, z)
	return mk(Vector3.zero, matmul(matmul(ry(y or 0), rx(x or 0)), rz(z or 0)))
end
CFrame.identity = mk(Vector3.zero, I)
CF.__index = function(cf, k)
	if k == "Position" or k == "p" then
		return cf.p
	elseif k == "X" then
		return cf.p.X
	elseif k == "Y" then
		return cf.p.Y
	elseif k == "Z" then
		return cf.p.Z
	elseif k == "LookVector" then
		return Vector3.new(-cf.r[3], -cf.r[6], -cf.r[9])
	elseif k == "RightVector" then
		return Vector3.new(cf.r[1], cf.r[4], cf.r[7])
	elseif k == "UpVector" then
		return Vector3.new(cf.r[2], cf.r[5], cf.r[8])
	elseif k == "Rotation" then
		return mk(Vector3.zero, cf.r)
	end
	return CF[k]
end
CF.__mul = function(a, b)
	if isCF(b) then
		return mk(a.p + rotv(a.r, b.p), matmul(a.r, b.r))
	elseif isV3(b) then
		return a.p + rotv(a.r, b)
	end
	error("CFrame * " .. typeof(b))
end
CF.__add = function(a, b)
	assert(isV3(b), "CFrame + non-Vector3")
	return mk(a.p + b, a.r)
end
CF.__sub = function(a, b)
	return mk(a.p - b, a.r)
end
CF.__eq = function(a, b)
	return a.p == b.p
end
function CF.Inverse(cf)
	local rt = transpose(cf.r)
	return mk(-rotv(rt, cf.p), rt)
end
function CF.PointToObjectSpace(cf, v)
	return rotv(transpose(cf.r), v - cf.p)
end
function CF.PointToWorldSpace(cf, v)
	return cf * v
end
function CF.VectorToWorldSpace(cf, v)
	return rotv(cf.r, v)
end
function CF.VectorToObjectSpace(cf, v)
	return rotv(transpose(cf.r), v)
end
function CF.ToObjectSpace(cf, other)
	return cf:Inverse() * other
end
function CF.ToWorldSpace(cf, other)
	return cf * other
end
function CF.ToEulerAnglesYXZ(cf)
	local r = cf.r
	local x = math.asin(-math.clamp(r[6], -1, 1))
	local y = math.atan2(r[3], r[9])
	local z = math.atan2(r[4], r[5])
	return x, y, z
end
function CF.Lerp(a, b, t)
	return mk(a.p:Lerp(b.p, t), t < 0.5 and a.r or b.r)
end
function CF.GetComponents(cf)
	local r = cf.r
	return cf.p.X, cf.p.Y, cf.p.Z, r[1], r[2], r[3], r[4], r[5], r[6], r[7], r[8], r[9]
end

---------------------------------------------------------------------------
-- Color3, UDim, UDim2, Enum, Random, misc datatypes
---------------------------------------------------------------------------
local Color3 = {}
local C3 = {}
C3.__index = C3
function Color3.new(r, g, b)
	return setmetatable({ R = r or 0, G = g or 0, B = b or 0 }, C3)
end
function Color3.fromRGB(r, g, b)
	return Color3.new((r or 0) / 255, (g or 0) / 255, (b or 0) / 255)
end
function Color3.fromHSV(h, s, v)
	assert(h == h and s == s and v == v, "HSV NaN")
	local i = math.floor(h * 6)
	local f = h * 6 - i
	local p, q, t = v * (1 - s), v * (1 - f * s), v * (1 - (1 - f) * s)
	local m = i % 6
	local r, g, b
	if m == 0 then
		r, g, b = v, t, p
	elseif m == 1 then
		r, g, b = q, v, p
	elseif m == 2 then
		r, g, b = p, v, t
	elseif m == 3 then
		r, g, b = p, q, v
	elseif m == 4 then
		r, g, b = t, p, v
	else
		r, g, b = v, p, q
	end
	return Color3.new(r, g, b)
end
function Color3.fromHex(hex)
	assert(type(hex) == "string", "fromHex expects string")
	hex = string.gsub(hex, "#", "")
	assert(#hex == 6, "bad hex " .. hex)
	return Color3.fromRGB(tonumber(string.sub(hex, 1, 2), 16), tonumber(string.sub(hex, 3, 4), 16), tonumber(string.sub(hex, 5, 6), 16))
end
function C3.ToHSV(c)
	local mx, mn = math.max(c.R, c.G, c.B), math.min(c.R, c.G, c.B)
	local d = mx - mn
	local h = 0
	if d > 0 then
		if mx == c.R then
			h = ((c.G - c.B) / d) % 6
		elseif mx == c.G then
			h = (c.B - c.R) / d + 2
		else
			h = (c.R - c.G) / d + 4
		end
		h /= 6
	end
	return h, mx == 0 and 0 or d / mx, mx
end
function C3.ToHex(c)
	return string.format("%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end
function C3.Lerp(a, b, t)
	return Color3.new(a.R + (b.R - a.R) * t, a.G + (b.G - a.G) * t, a.B + (b.B - a.B) * t)
end

local UDim = {}
function UDim.new(s, o)
	return { Scale = s or 0, Offset = o or 0 }
end
local UDim2 = {}
local U2 = {}
U2.__index = U2
function UDim2.new(xs, xo, ys, yo)
	return setmetatable({ X = UDim.new(xs, xo), Y = UDim.new(ys, yo), Width = UDim.new(xs, xo), Height = UDim.new(ys, yo) }, U2)
end
function UDim2.fromScale(x, y)
	return UDim2.new(x, 0, y, 0)
end
function UDim2.fromOffset(x, y)
	return UDim2.new(0, x, 0, y)
end
U2.__add = function(a, b)
	return UDim2.new(a.X.Scale + b.X.Scale, a.X.Offset + b.X.Offset, a.Y.Scale + b.Y.Scale, a.Y.Offset + b.Y.Offset)
end

local enumCache = {}
local Enum = setmetatable({}, {
	__index = function(_, enumType)
		enumCache[enumType] = enumCache[enumType] or setmetatable({}, {
			__index = function(t, name)
				local item = { Name = name, EnumType = enumType, Value = 0 }
				rawset(t, name, item)
				return item
			end,
		})
		return enumCache[enumType]
	end,
})

local Random = {}
function Random.new(seed)
	local state = seed or 12345
	local function next01()
		state = (state * 1103515245 + 12345) % 2147483648
		return state / 2147483648
	end
	return {
		NextNumber = function(_, a, b)
			a, b = a or 0, b or 1
			return a + (b - a) * next01()
		end,
		NextInteger = function(_, a, b)
			assert(a <= b, "NextInteger: min > max")
			return a + math.floor(next01() * (b - a + 1))
		end,
	}
end

local function TweenInfo_new(...)
	return { ... }
end
local TweenInfo = { new = TweenInfo_new }

local PhysicalProperties = { new = function(...)
	return { ... }
end }

local RaycastParams = { new = function()
	return { FilterType = nil, FilterDescendantsInstances = {}, RespectCanCollide = false, IgnoreWater = false }
end }
local OverlapParams = RaycastParams

local ColorSequence = { new = function(...)
	return { ... }
end }
local NumberSequence = ColorSequence
local ColorSequenceKeypoint = ColorSequence

local NumberRange = { new = function(a, b)
	return { Min = a, Max = b or a }
end }

---------------------------------------------------------------------------
-- Signals
---------------------------------------------------------------------------
local Signal = {}
Signal.__index = Signal
function Signal.new(name)
	return setmetatable({ name = name, handlers = {} }, Signal)
end
function Signal:Connect(fn)
	assert(type(fn) == "function", "Connect expects a function (" .. tostring(self.name) .. ")")
	local h = { fn = fn, connected = true }
	table.insert(self.handlers, h)
	return {
		Disconnect = function()
			h.connected = false
		end,
		Connected = true,
	}
end
Signal.Once = Signal.Connect
function Signal:Fire(...)
	for _, h in table.clone(self.handlers) do
		if h.connected then
			local co = coroutine.create(h.fn)
			local ok, err = coroutine.resume(co, ...)
			if not ok then
				table.insert(MOCK.errors, "[" .. tostring(self.name) .. "] " .. tostring(err) .. "\n" .. debug.traceback(co))
			end
		end
	end
end
function Signal:Wait()
	if coroutine.running() ~= MOCK.main and coroutine.isyieldable() then
		return coroutine.yield()
	end
end

local EVENTS = {
	Touched = true, TouchEnded = true, Triggered = true, Activated = true, Changed = true, ChildAdded = true, ChildRemoved = true,
	Destroying = true, InputBegan = true, InputEnded = true, InputChanged = true, MouseEnter = true, MouseLeave = true,
	MouseButton1Down = true, MouseButton1Up = true, MouseButton1Click = true, Completed = true, OnServerEvent = true,
	OnClientEvent = true, PlayerAdded = true, PlayerRemoving = true, CharacterAdded = true, Heartbeat = true,
	RenderStepped = true, Stepped = true, FocusLost = true, PromptGamePassPurchaseFinished = true, Died = true,
	StateChanged = true, Equipped = true, Unequipped = true, AncestryChanged = true, DescendantAdded = true,
}

---------------------------------------------------------------------------
-- Instances
---------------------------------------------------------------------------
local ISA = {
	BasePart = { Part = true, WedgePart = true, Seat = true, SpawnLocation = true, MeshPart = true, Terrain = true },
	Light = { PointLight = true, SpotLight = true, SurfaceLight = true },
	GuiObject = { Frame = true, TextLabel = true, TextButton = true, TextBox = true, ImageLabel = true, ImageButton = true, ScrollingFrame = true, ViewportFrame = true },
	GuiButton = { TextButton = true, ImageButton = true },
	LayerCollector = { ScreenGui = true, SurfaceGui = true, BillboardGui = true },
	PVInstance = { Model = true, Part = true, WedgePart = true, Seat = true, SpawnLocation = true, WorldModel = true },
	Model = { WorldModel = true },
	LuaSourceContainer = { Script = true, LocalScript = true, ModuleScript = true },
	ValueBase = { IntValue = true, NumberValue = true, StringValue = true },
	Instance = {},
}

local Instance = {}
local IM = {}
local allInstances = setmetatable({}, { __mode = "k" })

local function isA(inst, class)
	local c = rawget(inst, "_class")
	if c == class or class == "Instance" then
		return true
	end
	local group = ISA[class]
	return group ~= nil and group[c] == true
end

local function defaults(inst, class)
	local p = rawget(inst, "_props")
	if isA(inst, "BasePart") then
		p.Size = Vector3.new(4, 1.2, 2)
		p.CFrame = CFrame.new()
		p.Color = Color3.new(0.6, 0.6, 0.6)
		p.Transparency = 0
		p.Anchored = false
		p.CanCollide = true
		p.CanTouch = true
		p.AssemblyLinearVelocity = Vector3.zero
		p.AssemblyAngularVelocity = Vector3.zero
		p.Material = Enum.Material.Plastic
	end
	if class == "HumanoidDescription" then
		for _, f in { "Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg", "Face", "Shirt", "Pants", "IdleAnimation", "WalkAnimation", "RunAnimation", "JumpAnimation", "FallAnimation", "ClimbAnimation", "SwimAnimation" } do
			p[f] = 0
		end
		p.HeightScale, p.WidthScale, p.DepthScale, p.HeadScale, p.ProportionScale, p.BodyTypeScale = 1, 1, 1, 1, 0, 0
		p.HairAccessory, p.HatAccessory, p.FaceAccessory, p.NeckAccessory = "", "", "", ""
	end
	if class == "Humanoid" then
		p.Health = 100
		p.WalkSpeed = 16
		p.JumpPower = 50
		p.FloorMaterial = Enum.Material.Plastic
	end
	if isA(inst, "GuiObject") then
		p.Size = UDim2.new()
		p.Position = UDim2.new()
		p.Visible = true
		p.AbsolutePosition = Vector2.new(0, 0)
		p.AbsoluteSize = Vector2.new(100, 100)
		p.Text = ""
		p.BackgroundColor3 = Color3.new(1, 1, 1)
		p.TextColor3 = Color3.new(0, 0, 0)
	end
	if isA(inst, "ValueBase") then
		p.Value = class == "StringValue" and "" or 0
	end
	if class == "Camera" then
		p.CFrame = CFrame.new()
	end
end

function Instance.new(class, parent)
	assert(type(class) == "string", "Instance.new expects a class name")
	local inst = setmetatable({ _class = class, _props = { Name = class }, _children = {}, _attrs = {}, _signals = {}, _parent = nil, _destroyed = false }, IM)
	allInstances[inst] = true
	defaults(inst, class)
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function signalOf(inst, name)
	local s = rawget(inst, "_signals")
	s[name] = s[name] or Signal.new(name)
	return s[name]
end

local methods = {}

IM.__index = function(inst, k)
	if k == "ClassName" then
		return rawget(inst, "_class")
	elseif k == "Parent" then
		return rawget(inst, "_parent")
	end
	local m = methods[k]
	if m then
		return m
	end
	local props = rawget(inst, "_props")
	local v = props[k]
	if v ~= nil then
		return v
	end
	if isA(inst, "BasePart") then
		if k == "Position" then
			return props.CFrame.Position
		elseif k == "Orientation" then
			return Vector3.zero
		elseif k == "Rotation" then
			return Vector3.zero
		end
	end
	if EVENTS[k] then
		return signalOf(inst, k)
	end
	local child = methods.FindFirstChild(inst, k)
	if child then
		return child
	end
	return nil
end

IM.__newindex = function(inst, k, v)
	assert(not rawget(inst, "_destroyed") or k == "Parent", "setting " .. tostring(k) .. " on a destroyed " .. rawget(inst, "_class"))
	if k == "Parent" then
		local old = rawget(inst, "_parent")
		if old then
			local list = rawget(old, "_children")
			local i = table.find(list, inst)
			if i then
				table.remove(list, i)
			end
		end
		rawset(inst, "_parent", v)
		if v then
			assert(getmetatable(v) == IM, "Parent must be an Instance")
			table.insert(rawget(v, "_children"), inst)
			signalOf(v, "ChildAdded"):Fire(inst)
		end
		return
	end
	local props = rawget(inst, "_props")
	if isA(inst, "BasePart") then
		if k == "Position" then
			assert(isV3(v), "Position must be a Vector3")
			props.CFrame = props.CFrame.Rotation + v
			return
		elseif k == "CFrame" then
			assert(isCF(v), "CFrame must be a CFrame")
		elseif k == "Size" then
			assert(isV3(v), "Size must be a Vector3")
			assert(v.X == v.X and v.Y == v.Y and v.Z == v.Z, "Size NaN")
		end
	end
	if k == "Name" then
		assert(type(v) == "string", "Name must be a string")
	end
	props[k] = v
	local s = rawget(inst, "_signals")["__prop_" .. k]
	if s then
		s:Fire()
	end
end

IM.__tostring = function(inst)
	return rawget(inst, "_props").Name
end

function methods.IsA(inst, class)
	return isA(inst, class)
end
function methods.GetChildren(inst)
	return table.clone(rawget(inst, "_children"))
end
function methods.GetDescendants(inst)
	local out = {}
	local function walk(x)
		for _, c in rawget(x, "_children") do
			table.insert(out, c)
			walk(c)
		end
	end
	walk(inst)
	return out
end
function methods.FindFirstChild(inst, name, recursive)
	for _, c in rawget(inst, "_children") do
		if rawget(c, "_props").Name == name then
			return c
		end
	end
	if recursive then
		for _, c in rawget(inst, "_children") do
			local f = methods.FindFirstChild(c, name, true)
			if f then
				return f
			end
		end
	end
	return nil
end
function methods.FindFirstChildOfClass(inst, class)
	for _, c in rawget(inst, "_children") do
		if rawget(c, "_class") == class then
			return c
		end
	end
	return nil
end
function methods.FindFirstChildWhichIsA(inst, class)
	for _, c in rawget(inst, "_children") do
		if isA(c, class) then
			return c
		end
	end
	return nil
end
function methods.FindFirstAncestorOfClass(inst, class)
	local p = rawget(inst, "_parent")
	while p do
		if rawget(p, "_class") == class then
			return p
		end
		p = rawget(p, "_parent")
	end
	return nil
end
function methods.FindFirstAncestor(inst, name)
	local p = rawget(inst, "_parent")
	while p do
		if rawget(p, "_props").Name == name then
			return p
		end
		p = rawget(p, "_parent")
	end
	return nil
end
function methods.IsDescendantOf(inst, ancestor)
	local p = rawget(inst, "_parent")
	while p do
		if p == ancestor then
			return true
		end
		p = rawget(p, "_parent")
	end
	return false
end
function methods.WaitForChild(inst, name)
	local c = methods.FindFirstChild(inst, name)
	assert(c, "WaitForChild would hang: " .. tostring(inst) .. "." .. tostring(name))
	return c
end
function methods.Destroy(inst)
	signalOf(inst, "Destroying"):Fire()
	for _, c in table.clone(rawget(inst, "_children")) do
		methods.Destroy(c)
	end
	inst.Parent = nil
	rawset(inst, "_destroyed", true)
end
methods.Remove = methods.Destroy
function methods.ClearAllChildren(inst)
	for _, c in table.clone(rawget(inst, "_children")) do
		methods.Destroy(c)
	end
end
function methods.Clone(inst)
	local c = Instance.new(rawget(inst, "_class"))
	for k, v in rawget(inst, "_props") do
		rawget(c, "_props")[k] = v
	end
	for _, child in rawget(inst, "_children") do
		methods.Clone(child).Parent = c
	end
	return c
end
function methods.SetAttribute(inst, k, v)
	assert(type(k) == "string", "attribute name must be a string")
	local t = MOCK.typeof(v)
	assert(v == nil or t == "string" or t == "number" or t == "boolean" or t == "Vector3" or t == "Color3" or t == "CFrame", "bad attribute type " .. t .. " for " .. k)
	rawget(inst, "_attrs")[k] = v
	local s = rawget(inst, "_signals")["__attr_" .. k]
	if s then
		s:Fire()
	end
end
function methods.GetAttribute(inst, k)
	return rawget(inst, "_attrs")[k]
end
function methods.GetAttributes(inst)
	return table.clone(rawget(inst, "_attrs"))
end
function methods.GetAttributeChangedSignal(inst, k)
	return signalOf(inst, "__attr_" .. k)
end
function methods.GetPropertyChangedSignal(inst, k)
	return signalOf(inst, "__prop_" .. k)
end
function methods.GetFullName(inst)
	local parts = {}
	local x = inst
	while x do
		table.insert(parts, 1, rawget(x, "_props").Name)
		x = rawget(x, "_parent")
	end
	return table.concat(parts, ".")
end

-- Parts / models
local function partsOf(model)
	local list = {}
	for _, d in methods.GetDescendants(model) do
		if isA(d, "BasePart") then
			table.insert(list, d)
		end
	end
	return list
end
function methods.GetBoundingBox(model)
	local list = partsOf(model)
	if isA(model, "BasePart") then
		table.insert(list, model)
	end
	assert(#list > 0, "GetBoundingBox on an empty model")
	local mn = Vector3.new(math.huge, math.huge, math.huge)
	local mx = -mn
	for _, p in list do
		local pos, s = p.Position, p.Size / 2
		mn = Vector3.new(math.min(mn.X, pos.X - s.X), math.min(mn.Y, pos.Y - s.Y), math.min(mn.Z, pos.Z - s.Z))
		mx = Vector3.new(math.max(mx.X, pos.X + s.X), math.max(mx.Y, pos.Y + s.Y), math.max(mx.Z, pos.Z + s.Z))
	end
	return CFrame.new((mn + mx) / 2), mx - mn
end
function methods.GetPivot(inst)
	if isA(inst, "BasePart") then
		return inst.CFrame
	end
	local primary = rawget(inst, "_props").PrimaryPart
	if primary then
		return primary.CFrame
	end
	return (methods.GetBoundingBox(inst))
end
function methods.PivotTo(inst, cf)
	assert(isCF(cf), "PivotTo expects a CFrame")
	local delta = cf * methods.GetPivot(inst):Inverse()
	if isA(inst, "BasePart") then
		inst.CFrame = cf
		return
	end
	for _, p in partsOf(inst) do
		p.CFrame = delta * p.CFrame
	end
end
function methods.SetNetworkOwner(inst)
	assert(not inst.Anchored, "SetNetworkOwner on an anchored part")
end
function methods.GetMass()
	return 1
end
function methods.ApplyImpulse() end
function methods.Sit() end
function methods.GetTouchingParts()
	return {}
end
function methods.BreakJoints() end

-- UI / misc
function methods.TweenSize() end
function methods.CaptureFocus() end
function methods.ReleaseFocus() end
function methods.Play() end
function methods.Stop() end
function methods.LoadAnimation()
	return { Play = function() end, Stop = function() end }
end

-- Remotes
function methods.FireServer(remote, ...)
	table.insert(MOCK.sentToServer, { name = remote.Name, args = { ... } })
end
function methods.FireClient(remote, player, kind, data)
	assert(player and rawget(player, "_class") == "Player", "FireClient needs a Player")
	table.insert(MOCK.sentToClient, { name = remote.Name, kind = kind, data = data })
end
function methods.FireAllClients(remote, kind, data)
	table.insert(MOCK.sentToClient, { name = remote.Name, kind = kind, data = data, all = true })
end

-- Players / characters
function methods.GetPlayers(players)
	return table.clone(MOCK.players)
end
function methods.GetPlayerByUserId(_, id)
	for _, p in MOCK.players do
		if p.UserId == id then
			return p
		end
	end
	return nil
end
function methods.GetPlayerFromCharacter(_, model)
	for _, p in MOCK.players do
		if rawget(p, "_props").Character == model then
			return p
		end
	end
	return nil
end
function methods.IsFriendsWith()
	return true
end
function methods.GetMouse()
	return { Hit = CFrame.new(0, 0, -20), TargetFilter = nil, Target = nil }
end
function methods.GetJoinData()
	return {}
end
function methods.LoadCharacter() end

-- Prompts
function methods.InputHoldBegin() end
function methods.InputHoldEnd() end

-- Workspace / terrain
function methods.Raycast(_, origin, dir, params)
	assert(isV3(origin) and isV3(dir), "Raycast expects Vector3s")
	if dir.Y < 0 and origin.Y > 0 and origin.Y + dir.Y <= 0 then
		return { Position = Vector3.new(origin.X, 0, origin.Z), Instance = MOCK.terrain, Material = Enum.Material.Grass, Normal = Vector3.yAxis, Distance = origin.Y }
	end
	return nil
end
function methods.GetServerTimeNow()
	return os.clock()
end
function methods.GetPartsInPart()
	return {}
end
function methods.GetPartBoundsInBox()
	return {}
end
function methods.FillBlock(_, cf, size, material)
	assert(isCF(cf) and isV3(size), "FillBlock(CFrame, Vector3, Material)")
end
function methods.FillBall(_, center, radius, material)
	assert(isV3(center) and type(radius) == "number", "FillBall(Vector3, number, Material)")
end
function methods.FillCylinder(_, cf, height, radius, material)
	assert(isCF(cf) and type(height) == "number" and type(radius) == "number", "FillCylinder(CFrame, number, number, Material)")
end
function methods.Clear() end
function methods.SetMaterialColor(_, material, color)
	assert(type(material) == "table" and MOCK.typeof(color) == "Color3", "SetMaterialColor(Material, Color3)")
end
function methods.ViewportPointToRay(_, x, y)
	return { Origin = Vector3.new(0, 10, 0), Direction = Vector3.new(0, -1, 0) }
end
methods.ScreenPointToRay = methods.ViewportPointToRay


-- Assets / avatars (offline stand-ins)
function methods.LoadAsset(_, id)
	assert(type(id) == "number", "LoadAsset expects a number")
	local m = Instance.new("Model")
	m.Name = "Asset" .. id
	local v = Instance.new("MaterialVariant", m)
	v.Name = "Variant" .. id
	rawget(v, "_props").BaseMaterial = id % 2 == 0 and Enum.Material.Grass or Enum.Material.Brick
	local body = Instance.new("Part", m)
	body.Name = "Mesh"
	body.Size = Vector3.new(2, 4, 2)
	body.CFrame = CFrame.new(10, 2, 10)
	return m
end
function methods.SetBaseMaterialOverride(_, material, name)
	assert(type(material) == "table" and type(name) == "string", "SetBaseMaterialOverride(Material, string)")
end
function methods.RegisterCollisionGroup(_, name)
	assert(type(name) == "string", "RegisterCollisionGroup(string)")
end
function methods.CollisionGroupSetCollidable(_, a, b, on)
	assert(type(a) == "string" and type(b) == "string" and type(on) == "boolean", "CollisionGroupSetCollidable(string, string, boolean)")
end
function methods.CreateHumanoidModelFromDescription(_, desc, rig)
	assert(desc and rawget(desc, "_class") == "HumanoidDescription", "CreateHumanoidModelFromDescription needs a HumanoidDescription")
	local m = Instance.new("Model")
	m.Name = "Avatar"
	local root = Instance.new("Part", m)
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 2, 1)
	root.CFrame = CFrame.new(0, 3, 0)
	for _, n in { "Head", "UpperTorso", "LowerTorso", "RightHand", "LeftHand" } do
		local limb = Instance.new("Part", m)
		limb.Name = n
		limb.Size = Vector3.new(1, 1, 1)
		limb.CFrame = CFrame.new(0, 3, 0)
	end
	local h = Instance.new("Humanoid", m)
	Instance.new("Animator", h)
	local animate = Instance.new("LocalScript", m)
	animate.Name = "Animate"
	m.PrimaryPart = root
	return m
end
function methods.GetAppliedDescription()
	return Instance.new("HumanoidDescription")
end
function methods.ApplyDescription(_, desc)
	assert(desc and rawget(desc, "_class") == "HumanoidDescription", "ApplyDescription needs a HumanoidDescription")
end
function methods.HasAppearanceLoaded()
	return true
end

-- Services
function methods.GetService(dm, name)
	local s = MOCK.services[name]
	assert(s, "Unknown service " .. tostring(name))
	return s
end
function methods.BindToClose() end
function methods.IsServer()
	return MOCK.isServer
end
function methods.IsClient()
	return not MOCK.isServer
end
function methods.IsStudio()
	return true
end
function methods.Create(_, inst, info, goals)
	assert(inst and info and type(goals) == "table", "TweenService:Create(instance, TweenInfo, goals)")
	for k, v in goals do
		inst[k] = v
	end
	return { Play = function() end, Cancel = function() end, Completed = Signal.new("Completed") }
end
function methods.AddItem() end
function methods.FilterStringAsync(_, text, userId, context)
	assert(type(text) == "string" and type(userId) == "number", "FilterStringAsync(text, userId)")
	return {
		GetNonChatStringForBroadcastAsync = function()
			return text
		end,
	}
end
function methods.UserOwnsGamePassAsync()
	return false
end
function methods.PromptGamePassPurchase() end
local function memoryStore(ordered)
	local data = {}
	return {
		GetAsync = function(_, k)
			return data[k]
		end,
		SetAsync = function(_, k, v)
			if ordered then
				assert(type(v) == "number" and v == math.floor(v), "OrderedDataStore values must be integers")
			end
			data[k] = v
		end,
		UpdateAsync = function(_, k, fn)
			local v = fn(data[k])
			if v ~= nil then
				if ordered then
					assert(type(v) == "number" and v == math.floor(v), "OrderedDataStore values must be integers")
				end
				data[k] = v
			end
			return data[k]
		end,
		GetSortedAsync = function(_, ascending, pageSize)
			assert(type(ascending) == "boolean" and type(pageSize) == "number", "GetSortedAsync(ascending, pageSize)")
			local list = {}
			for k, v in data do
				table.insert(list, { key = k, value = v })
			end
			table.sort(list, function(a, b)
				if ascending then
					return a.value < b.value
				end
				return a.value > b.value
			end)
			while #list > pageSize do
				table.remove(list)
			end
			return { GetCurrentPage = function()
				return list
			end, IsFinished = true }
		end,
	}
end
MOCK.stores = {}
function methods.GetDataStore(_, name)
	MOCK.stores["ds:" .. name] = MOCK.stores["ds:" .. name] or memoryStore(false)
	return MOCK.stores["ds:" .. name]
end
function methods.GetOrderedDataStore(_, name)
	MOCK.stores["ods:" .. name] = MOCK.stores["ods:" .. name] or memoryStore(true)
	return MOCK.stores["ods:" .. name]
end
function methods.GetNameFromUserIdAsync(_, id)
	return "User" .. tostring(id)
end
function methods.Emit() end
function methods.GetHashMap()
	return {
		GetAsync = function()
			return nil
		end,
		SetAsync = function() end,
	}
end
function methods.ReserveServer()
	return "code", "psid"
end
function methods.TeleportAsync() end
function methods.JSONEncode(_, t)
	return "{}"
end
function methods.JSONDecode(_, s)
	return {}
end
function methods.GetSecret()
	error("secrets unavailable in mock")
end
function methods.RequestAsync()
	return { Success = false, StatusCode = 0, Body = "" }
end
function methods.BindAction(_, name, fn, touch, ...)
	assert(type(name) == "string" and type(fn) == "function", "BindAction(name, fn, ...)")
end
function methods.UnbindAction() end
function methods.GetMouseLocation()
	return Vector2.new(100, 100)
end
function methods.GetGuiInset()
	return Vector2.new(0, 58), Vector2.new(0, 0)
end
function methods.PromptGameInvite() end
function methods.GetUserIdFromNameAsync()
	return 1
end

---------------------------------------------------------------------------
-- Globals: game, workspace, task, typeof, etc.
---------------------------------------------------------------------------
local game = Instance.new("DataModel")
game.Name = "Game"
rawget(game, "_props").PlaceId = 0
rawget(game, "_props").PrivateServerId = ""
rawget(game, "_props").PrivateServerOwnerId = 0
local workspace = Instance.new("Workspace", game)
workspace.Name = "Workspace"
rawget(workspace, "_props").Gravity = 196.2
local terrain = Instance.new("Terrain", workspace)
terrain.Name = "Terrain"
MOCK.terrain = terrain
local camera = Instance.new("Camera", workspace)
rawget(workspace, "_props").CurrentCamera = camera

MOCK.services = { Workspace = workspace }
for _, name in { "Players", "ReplicatedStorage", "ServerScriptService", "ServerStorage", "RunService", "Lighting", "TweenService", "Debris", "TextService", "MarketplaceService", "DataStoreService", "MemoryStoreService", "TeleportService", "HttpService", "ContextActionService", "UserInputService", "GuiService", "SocialService", "StarterPlayer", "StarterGui", "SoundService", "CollectionService", "PhysicsService", "TextChatService", "InsertService", "MaterialService" } do
	local s = Instance.new(name, game)
	s.Name = name
	MOCK.services[name] = s
end
local Lighting = MOCK.services.Lighting

MOCK.players = {}
MOCK.sentToServer = {}
MOCK.sentToClient = {}

function MOCK.makePlayer(id, name)
	local p = Instance.new("Player", MOCK.services.Players)
	p.Name = name
	rawget(p, "_props").UserId = id
	rawget(p, "_props").DisplayName = name
	local character = Instance.new("Model", workspace)
	character.Name = name
	local root = Instance.new("Part", character)
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 2, 1)
	root.CFrame = CFrame.new(0, 3, 0)
	local head = Instance.new("Part", character)
	head.Name = "Head"
	head.Size = Vector3.new(2, 1, 1)
	head.CFrame = CFrame.new(0, 4.5, 0)
	for _, n in { "UpperTorso", "LowerTorso", "LeftUpperArm", "RightUpperArm", "LeftLowerArm", "RightLowerArm", "LeftHand", "RightHand", "LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg", "LeftFoot", "RightFoot" } do
		local limb = Instance.new("Part", character)
		limb.Name = n
		limb.Size = Vector3.new(1, 1, 1)
		limb.CFrame = CFrame.new(0, 2, 0)
	end
	Instance.new("Shirt", character)
	local acc = Instance.new("Accessory", character)
	acc.Name = "HairAccessory"
	local hum = Instance.new("Humanoid", character)
	character.PrimaryPart = root
	rawget(p, "_props").Character = character
	local backpack = Instance.new("Backpack", p)
	backpack.Name = "Backpack"
	local pg = Instance.new("PlayerGui", p)
	pg.Name = "PlayerGui"
	table.insert(MOCK.players, p)
	return p
end

local function typeof_(v)
	local t = type(v)
	if t == "table" then
		local mt = getmetatable(v)
		if mt == V3 then
			return "Vector3"
		elseif mt == V2 then
			return "Vector2"
		elseif mt == CF then
			return "CFrame"
		elseif mt == C3 then
			return "Color3"
		elseif mt == IM then
			return "Instance"
		elseif mt == U2 then
			return "UDim2"
		end
	end
	return t
end

MOCK.typeof = typeof_

local task = {}
function task.wait(t)
	if coroutine.running() ~= MOCK.main and coroutine.isyieldable() then
		coroutine.yield()
		return t or 0
	end
	local dt = math.max(t or 0.03, 0.03)
	MOCK.now += dt
	signalOf(MOCK.services.RunService, "Heartbeat"):Fire(dt)
	MOCK.runDeferred()
	return dt
end
function MOCK.fireRender(dt)
	signalOf(MOCK.services.RunService, "RenderStepped"):Fire(dt)
end
function task.spawn(fn, ...)
	local co = type(fn) == "thread" and fn or coroutine.create(fn)
	local ok, err = coroutine.resume(co, ...)
	if not ok then
		table.insert(MOCK.errors, "[task.spawn] " .. tostring(err) .. "\n" .. debug.traceback(co))
	end
	return co
end
task.defer = task.spawn
function task.delay(t, fn, ...)
	table.insert(MOCK.deferred, { fn = fn, args = { ... }, due = MOCK.now + (t or 0) })
end
function task.cancel() end

function MOCK.runDeferred(all)
	local keep, run = {}, {}
	for _, d in MOCK.deferred do
		if all or d.due <= MOCK.now then
			table.insert(run, d)
		else
			table.insert(keep, d)
		end
	end
	MOCK.deferred = keep
	for _, d in run do
		task.spawn(d.fn, table.unpack(d.args))
	end
end

local function warn_(...)
	local parts = {}
	for _, v in { ... } do
		table.insert(parts, tostring(v))
	end
	table.insert(MOCK.warnings, table.concat(parts, " "))
end

local function wait_(t)
	return task.wait(t)
end

-- Module system (filled by the bundler)
local moduleCache = {}
local function require_(mod)
	assert(getmetatable(mod) == IM, "require expects a ModuleScript instance")
	if moduleCache[mod] ~= nil then
		return moduleCache[mod]
	end
	local fn = rawget(mod, "_fn")
	assert(fn, "No source for module " .. methods.GetFullName(mod))
	local result = fn(mod, require_)
	moduleCache[mod] = result
	return result
end

local function node(path, class, fn)
	local parent = game
	local partsList = string.split(path, "/")
	for i, name in partsList do
		local existing = methods.FindFirstChild(parent, name)
		if i == #partsList then
			if existing then
				rawset(existing, "_class", class)
				rawset(existing, "_fn", fn)
				return existing
			end
			local inst = Instance.new(class, parent)
			inst.Name = name
			rawset(inst, "_fn", fn)
			return inst
		end
		if not existing then
			local svc = parent == game and MOCK.services[name]
			existing = svc or Instance.new("Folder", parent)
			existing.Name = name
		end
		parent = existing
	end
	return parent
end
MOCK.node = node
MOCK.require = require_
