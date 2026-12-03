-- The player's height from GetPlayerWorldPosition(), which a client patch can add: it tells stacked layers apart with
-- nothing tracked before (login, /reload, a teleport), works without a map position, is ignored on another map, and
-- makes no garbage. Without the function nothing changes, which every other test covers.
local DN = NS.DN
MOCK.now = 1000000
MOCK.Fire("ADDON_LOADED", "InstanceGPS")

local abs, sqrt = math.abs, math.sqrt
local LEVEL = 2
local inst = NS.Instances[289]
local here = { map = 289 }
local function position() return here.x, here.y, here.z, here.map end

local function place(x, y, z)
	here.x, here.y, here.z = x, y, z
	MOCK.level = LEVEL
	MOCK.mx, MOCK.my = DN:WorldToMap(inst, LEVEL, x, y)
	MOCK.Tick(0.2)
end

-- As right after a /reload: nothing tracked, no progress
local function cold(x, y, z)
	DN.gnode, DN.lookedZ, DN.progress, DN.progressLeg, DN.followLeg = nil, nil, nil, nil, nil
	place(x, y, z)
	return DN.gnode and DN.Graph(inst).z[DN.gnode]
end

MOCK.inInstance, MOCK.itype, MOCK.instName, MOCK.mapFile = true, inst.type, inst.name, inst.file
MOCK.level = LEVEL
MOCK.mx, MOCK.my = DN:WorldToMap(inst, LEVEL, 196.4, 127)
MOCK.Fire("ZONE_CHANGED_NEW_AREA")
MOCK.Tick(0.2)
local G = DN.Graph(inst)

-- The spot under the entrance corridor, both on one map level: each is found by its height alone
GetPlayerWorldPosition = position
local low, high = cold(199.8, 83.5, 104.6), cold(199.8, 83.5, 128.5)
print("layers told apart:", abs(low - 104.6) < 6 and abs(high - 128.5) < 6, low, high)

-- Every place in Scholomance with another layer over or under it: found on its own layer, where the map alone can't say
local function stackedRight()
	local right, count = 0, 0
	for i = 1, G.n do
		local stacked = false
		for j = 1, G.n do
			local dx, dy = G.x[i] - G.x[j], G.y[i] - G.y[j]
			stacked = stacked or (dx * dx + dy * dy < 100 and abs(G.z[i] - G.z[j]) > 9)
		end
		if stacked then
			local z = cold(G.x[i], G.y[i], G.z[i])
			count = count + 1
			right = right + (z and abs(z - G.z[i]) < 6 and 1 or 0)
		end
	end
	return right, count
end
local right, count = stackedRight()
GetPlayerWorldPosition = nil
local without = stackedRight()
print("stacked places found:", count > 50 and right == count and without < count,
	("%d of %d, %d without the height"):format(right, count, without))

-- Tracked on the wrong layer (a lift, a teleport straight up): put right at the next look
GetPlayerWorldPosition = position
cold(199.8, 83.5, 104.6)
place(199.8, 83.5, 128.5)
print("moved straight up:", abs(G.z[DN.gnode] - 128.5) < 6, G.z[DN.gnode])

-- No map position (an instance without its map installed): the arrow still leads, on the right layer
MOCK.mx, MOCK.my = 0, 0
here.x, here.y, here.z = 196.4, 127, 128.5
DN.px = nil
wipe(DN.wp)
MOCK.Tick(0.2)
print("no map position:", DN.px == 196.4 and DN.py == 127 and DN.pfloor == nil and DN.wp.x ~= nil, DN.px, DN.wp.x)

-- Another map's position (still loading in) isn't this instance's
here.map = 0
DN.px = nil
wipe(DN.wp)
MOCK.Tick(0.2)
print("other map ignored:", DN.px == nil, DN.px)
here.map = 289

-- Walking, and hanging in the air with no layer at that height, allocate nothing
local function shuttle(n, z)
	for i = 1, n do
		place(199.8 + i % 12, 83.5, z)
	end
end
shuttle(50, 104.6)
MOCK.lean = true
collectgarbage("collect")
collectgarbage("stop")
shuttle(10, 104.6)
local before = collectgarbage("count")
shuttle(200, 104.6)
shuttle(200, 175)
local made = collectgarbage("count") - before
collectgarbage("restart")
MOCK.lean = false
print("height ticks garbage-free:", made < 1, ("%.1f KB"):format(made))
print("height test done")
