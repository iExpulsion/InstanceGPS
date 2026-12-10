-- The walkable graph (Nav.lua, tools/navgraph.py): the tracker keeps the player's walkable layer where layers stack
-- on one map level, the arrow never follows a route pass on another layer, the way back to the route is walked on
-- the graph, a fall off a ledge is followed, stacked route passes keep their pass, and none of it makes garbage.
local DN = NS.DN
MOCK.now = 1000000
MOCK.Fire("ADDON_LOADED", "InstanceGPS")

local sqrt = math.sqrt

local function enter(mapId, x, y, level)
	local inst = NS.Instances[mapId]
	MOCK.inInstance, MOCK.itype, MOCK.instName, MOCK.mapFile = true, inst.type, inst.name, inst.file
	MOCK.level = level
	MOCK.mx, MOCK.my = DN:WorldToMap(inst, level, x, y)
	MOCK.Fire("ZONE_CHANGED_NEW_AREA")
	MOCK.Tick(0.2)
	return inst
end

local function place(inst, x, y, level)
	MOCK.level = level
	MOCK.mx, MOCK.my = DN:WorldToMap(inst, level, x, y)
	MOCK.Tick(0.2)
end

local function bossNamed(inst, name)
	for _, b in ipairs(inst.bosses) do
		if b.name == name then return b end
	end
end

-- The shortest walk between two nodes over the graph (breadth first is enough for a test walk), as node numbers
local function walkNodes(G, from, to)
	local prev, queue, head = { [from] = 0 }, { from }, 1
	while queue[head] and not prev[to] do
		local u = queue[head]
		head = head + 1
		for k = G.adjStart[u], G.adjStart[u + 1] - 1 do
			local v = G.adj[k]
			if not prev[v] then
				prev[v] = u
				queue[#queue + 1] = v
			end
		end
	end
	local out, v = {}, to
	while v and v ~= 0 do
		table.insert(out, 1, v)
		v = prev[v]
	end
	return out
end

-- The node nearest (x, y) whose height is closest to z
local function nodeAt(G, x, y, z)
	local best, bestD
	for i = 1, G.n do
		local dx, dy = G.x[i] - x, G.y[i] - y
		local d = sqrt(dx * dx + dy * dy) + 3 * math.abs(G.z[i] - z)
		if not bestD or d < bestD then best, bestD = i, d end
	end
	return best
end

local function segDist(px, py, ax, ay, bx, by)
	local dx, dy = bx - ax, by - ay
	local t = math.max(0, math.min(1, ((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy)))
	local qx, qy = ax + dx * t - px, ay + dy * t - py
	return sqrt(qx * qx + qy * qy)
end

-------------------------------------------------------------------------------- Scholomance

-- The 2026-11-28 run: Jandice killed, walking from her room out to (199.8, 83.5) on the bottom of three layers, right
-- under the entrance corridor (the route's first segment, 196.4, 127 to 204.4, 57)
local LEVEL = 2
local inst = enter(289, 196.4, 127, LEVEL)
local G = DN.Graph(inst)
print("graph:", G ~= nil and G.n > 100, G and G.n)
local route = DN:ActiveRoute()
local p = route.path
-- That run's route went for Kirtonos from the entrance; today's goes for Rattlegore from there, along the same
-- corridor, with Jandice later: with her down first, Rattlegore's leg starts with the corridor
local nextBoss = bossNamed(inst, "Rattlegore")
DN:MarkKilled(bossNamed(inst, "Jandice Barov"))
local walk = walkNodes(G, nodeAt(G, 268.2, 73.6, 95.9), nodeAt(G, 199.8, 83.5, 104.6))
print("walk found:", #walk > 3, #walk)

-- The old code, without the graph, at the end of the walk: led along the corridor overhead
local function overhead(x, y)
	return segDist(x, y, p[1], p[2], p[4], p[5]) < 3
end
inst.graphData = false
place(inst, 199.8, 83.5, LEVEL)
local oldBoss, oldRemain, oldX, oldY = DN.wp.boss, DN.remaining, DN.wp.x, DN.wp.y
print("old code took the corridor:", oldBoss == nextBoss and overhead(oldX, oldY),
	oldRemain and ("%.0f yd"):format(oldRemain))
inst.graphData = nil
DN.gnode = nil
G = DN.Graph(inst)

-- With the graph: walk it in 2-yard steps
place(inst, 268.2, 73.6, LEVEL)
local topLayer, tookCorridor, lastWp = 0, 0, nil
local px, py = 268.2, 73.6
for k = 2, #walk do
	local tx, ty = G.x[walk[k]], G.y[walk[k]]
	local dx, dy = tx - px, ty - py
	local steps = math.max(1, math.ceil(sqrt(dx * dx + dy * dy) / 2))
	for s = 1, steps do
		local x, y = px + dx * s / steps, py + dy * s / steps
		if k == #walk and s == steps then x, y = 199.8, 83.5 end
		place(inst, x, y, LEVEL)
		if DN.gnode and G.z[DN.gnode] > 120 then topLayer = topLayer + 1 end
		local w = DN.wp
		if w.x and overhead(w.x, w.y) then
			-- an aim on the corridor's line counts only when it isn't a node of our own layer
			local onOwn = false
			for i = 1, G.n do
				if G.x[i] == w.x and G.y[i] == w.y and math.abs(G.z[i] - 105) < 8 then onOwn = true end
			end
			if not onOwn then tookCorridor = tookCorridor + 1 end
		end
		lastWp = w
	end
	px, py = tx, ty
end
print("stayed on the bottom layer:", topLayer == 0 and DN.gnode ~= nil and math.abs(G.z[DN.gnode] - 104.6) < 6,
	DN.gnode and G.z[DN.gnode], topLayer)
print("never took the corridor overhead:", tookCorridor == 0, tookCorridor)
print("way back:", lastWp.boss == nextBoss and DN.wayBack and DN.wayBack.join ~= nil and DN.remaining ~= nil,
	DN.remaining and ("%.0f yd"):format(DN.remaining))
-- the way back climbs to the leg (stairs): every step of it moves on along the graph, never through a floor
if os.getenv("DN_VERBOSE") then
	print("  final:", DN.gnode, DN.wayBack.node, DN.wayBack.join, DN.wayBack.seg, G.pathN, DN.navWp, lastWp.x, lastWp.y)
end
local wayOk = G.pathN > 1
for k = 2, G.pathN do
	local a, b = G.path[k - 1], G.path[k]
	local linked = false
	for e = G.adjStart[a], G.adjStart[a + 1] - 1 do
		if G.adj[e] == b then linked = true end
	end
	if not linked then wayOk = false end
end
print("way back walks the graph:", wayOk, G.pathN)

-------------------------------------------------------------------------------- falls

-- A step off a ledge: from a node with a one-way drop, onto the node below it
local top, bottom
for a = 1, G.n do
	for k = G.adjStart[a], G.adjStart[a + 1] - 1 do
		local b = G.adj[k]
		local back = false
		for e = G.adjStart[b], G.adjStart[b + 1] - 1 do
			if G.adj[e] == a then back = true end
		end
		local dx, dy = G.x[b] - G.x[a], G.y[b] - G.y[a]
		if not back and G.z[a] - G.z[b] > 6 and dx * dx + dy * dy > 36 and G.mask[a] == G.mask[b] and not top then
			top, bottom = a, b
		end
	end
end
print("drop found:", top ~= nil)
-- walked from the upper node off the ledge, landing past the lower node
local dropLevel = DN.FirstFloor(G.mask[bottom])
place(inst, G.x[top], G.y[top], dropLevel)
DN.gnode = top
DN.gpx, DN.gpy = G.x[top], G.y[top]
local fx, fy = G.x[bottom] - G.x[top], G.y[bottom] - G.y[top]
local fl = sqrt(fx * fx + fy * fy)
for s = 1, math.ceil((fl + 3) / 2) do
	local t = math.min(fl + 3, s * 2) / fl
	place(inst, G.x[top] + fx * t, G.y[top] + fy * t, dropLevel)
end
print("fall followed:", DN.gnode ~= nil and G.z[DN.gnode] < G.z[top] - 4, DN.gnode and G.z[DN.gnode], G.z[top])

-- Tracking lost moving off an edge (a long way at once): found again on the lower layer
local upper, lower
for i = 1, G.n - 1 do
	for j = i + 1, G.n do
		local dx, dy = G.x[i] - G.x[j], G.y[i] - G.y[j]
		if not upper and dx * dx + dy * dy < 9 and math.abs(G.z[i] - G.z[j]) > 10 and G.mask[i] == G.mask[j] then
			upper, lower = G.z[i] > G.z[j] and i or j, G.z[i] > G.z[j] and j or i
		end
	end
end
local far
for i = 1, G.n do
	local dx, dy = G.x[i] - G.x[upper], G.y[i] - G.y[upper]
	if not far and dx * dx + dy * dy > 300 * 300 and G.z[i] > G.z[lower] + 3 then far = i end
end
DN.progress, DN.progressRoute = nil, nil
DN.gnode, DN.gpx, DN.gpy = far, G.x[far], G.y[far]
place(inst, (G.x[upper] + G.x[lower]) / 2, (G.y[upper] + G.y[lower]) / 2, DN.FirstFloor(G.mask[lower]))
print("lost, found lower:", DN.gnode == lower or (DN.gnode and G.z[DN.gnode] < G.z[upper] - 6), DN.gnode, lower, upper)

-------------------------------------------------------------------------------- garbage

-- Tracking, the way back's search and the arrow allocate nothing: back and forth off the route, so the node and the
-- search change on many ticks
local a, b = walk[#walk], walk[#walk - 3]
local function shuttle(n)
	for i = 1, n do
		local v = i % 2 == 0 and a or b
		MOCK.mx, MOCK.my = DN:WorldToMap(inst, LEVEL, G.x[v], G.y[v])
		MOCK.level = LEVEL
		MOCK.Tick(0.2)
	end
end
shuttle(50)
MOCK.lean = true
collectgarbage("collect")
collectgarbage("stop")
shuttle(10)
local before = collectgarbage("count")
local searches = DN.wayBack
shuttle(400)
local made = collectgarbage("count") - before
collectgarbage("restart")
MOCK.lean = false
print("graph ticks garbage-free:", made < 1 and searches ~= nil, ("%.1f KB"):format(made))

-------------------------------------------------------------------------------- stacked passes

-- Shadowfang Keep's tower: the route climbs it in turns that stack on one map level. Walked in 3-yard steps, the
-- located pass never jumps to another turn of the stair: progress along each leg only moves on.
local function walkRoute(mapId)
	local I = NS.Instances[mapId]
	local r1 = I.routes[1]
	local q = r1.path
	local lv = DN.FirstFloor(q[3]) or 0
	enter(mapId, q[1], q[2], lv)
	DN:ResetRun(true)
	DN.gnode, DN.progress, DN.progressLeg = nil, nil, nil
	local R = DN:ActiveRoute()
	q = R.path
	local stopAt = {}
	for k, s in ipairs(R.stops) do stopAt[s] = I.bosses[R.order[k]] end
	local back, lastProg, lastLeg = 0, 0, nil
	for i = 1, #q / 3 - 1 do
		local ax, ay, bx, by = q[i * 3 - 2], q[i * 3 - 1], q[i * 3 + 1], q[i * 3 + 2]
		local level = DN.FirstFloor(q[i * 3]) or lv
		local dx, dy = bx - ax, by - ay
		local steps = R.teleAt[i] and 1 or math.max(1, math.ceil(sqrt(dx * dx + dy * dy) / 3))
		for s = 1, steps do
			if s == steps then level = DN.FirstFloor(q[i * 3 + 3]) or level end
			place(I, ax + dx * s / steps, ay + dy * s / steps, level)
			-- a step or two back is a turn the route makes on the spot; more is another pass
			if DN.progressLeg == lastLeg and DN.progress and DN.progress < lastProg - 2 then
				back = back + 1
				if os.getenv("DN_VERBOSE") then
					print(("  back at vertex %d step %d: progress %d -> %d (leg to %d) node %s"):format(i, s, lastProg,
						DN.progress, DN.progressLeg, tostring(DN.gnode)))
				end
			end
			lastLeg, lastProg = DN.progressLeg, DN.progress or 0
		end
		local boss = stopAt[i + 1]
		if boss then DN:MarkKilled(boss) end
	end
	return back, DN.run.cleared
end
local back, cleared = walkRoute(33)
print("tower passes kept:", back == 0 and cleared ~= nil, back)
back, cleared = walkRoute(289)
print("scholomance passes kept:", back == 0 and cleared ~= nil, back)

-- A route with no vertex nodes (a server module's, or recorded) gets them by following its path from the start:
-- on Scholomance's stacked layers they match the build's, which knew each vertex's height
local I = NS.Instances[289]
local R = I.routes[1]
local built = {}
for i, v in ipairs(DN.VertexNodes(I, R)) do built[i] = v end
R.vnode, R.gFor = nil, nil
place(I, R.path[1], R.path[2], DN.FirstFloor(R.path[3]))
local same, layer = 0, 0
for i, v in ipairs(R.gvnode) do
	if v == built[i] then same = same + 1 end
	if v ~= 0 and built[i] ~= 0 and math.abs(G.z[v] - G.z[built[i]]) < 6 then layer = layer + 1 end
end
print("traced vertex nodes:", layer == #built and same >= 0.8 * #built, same, layer, #built)

-- Only the current instance's graph is kept: Shadowfang Keep's went when Scholomance's was made, and leaving the
-- instance frees Scholomance's (nothing holds it any more)
local held = setmetatable({ DN.Graph(I) }, { __mode = "v" })
local otherGone = NS.Instances[33].graphData == nil
MOCK.inInstance = false
MOCK.Fire("ZONE_CHANGED_NEW_AREA")
MOCK.Tick(0.2)
collectgarbage("collect")
print("one graph kept:", otherGone and I.graphData == nil and held[1] == nil)
print("graph test done")
