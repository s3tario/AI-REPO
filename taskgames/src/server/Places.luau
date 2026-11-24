-- Registry of named locations, hidden-clue spots and countable facts.
-- World builders fill it in; tasks read from it.
--
--   place: an area where a task can be set. cframe sits at floor level in the
--          middle of the area, size is the usable footprint (Y ignored).
--   spot:  somewhere a hidden note can be tucked (under a table, in a drawer).
--   fact:  a number about the world that observation tasks can ask about.

local Places = {}

export type Place = { name: string, cframe: CFrame, size: Vector3, indoor: boolean }
export type Spot = { name: string, cframe: CFrame, label: string, place: string }

local places: { [string]: Place } = {}
local spots: { [string]: Spot } = {}
local facts: { [string]: number } = {}

function Places.add(name: string, cframe: CFrame, size: Vector3, indoor: boolean?)
	places[name] = { name = name, cframe = cframe, size = size, indoor = indoor == true }
end

function Places.get(name: string): Place
	local p = places[name]
	assert(p, "Unknown place: " .. tostring(name))
	return p
end

function Places.has(name: string): boolean
	return places[name] ~= nil
end

-- A random point on the floor of a place, `margin` studs in from the edge.
function Places.randomPoint(name: string, rng: Random, margin: number?): Vector3
	local p = Places.get(name)
	local m = margin or 3
	local hx = math.max(p.size.X / 2 - m, 0.5)
	local hz = math.max(p.size.Z / 2 - m, 0.5)
	return (p.cframe * CFrame.new(rng:NextNumber(-hx, hx), 0, rng:NextNumber(-hz, hz))).Position
end

-- `label` is how the hiding place is described to whoever finds it.
function Places.spot(name: string, cframe: CFrame, label: string, place: string)
	spots[name] = { name = name, cframe = cframe, label = label, place = place }
end

function Places.getSpot(name: string): Spot
	local s = spots[name]
	assert(s, "Unknown clue spot: " .. tostring(name))
	return s
end

function Places.hasSpot(name: string): boolean
	return spots[name] ~= nil
end

function Places.spotNames(): { string }
	local list = {}
	for name in spots do
		table.insert(list, name)
	end
	table.sort(list)
	return list
end

function Places.fact(name: string, value: number)
	facts[name] = value
end

function Places.addFact(name: string, amount: number)
	facts[name] = (facts[name] or 0) + amount
end

function Places.getFact(name: string): number?
	return facts[name]
end

function Places.placeNames(): { string }
	local list = {}
	for name in places do
		table.insert(list, name)
	end
	table.sort(list)
	return list
end

return Places
