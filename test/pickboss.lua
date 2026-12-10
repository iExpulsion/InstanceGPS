-- A boss picked by hand from anywhere in Scholomance: the arrow's walk there is close to the shortest walk on the
-- graph (it joins the boss's leg where the walk plus the route left is shortest, not at the leg's nearest point),
-- and the path dots start along the same way back the arrow takes
local DN = NS.DN
MOCK.now = 1000000
MOCK.Fire("ADDON_LOADED", "InstanceGPS")
local sqrt = math.sqrt

local inst = NS.Instances[289]
MOCK.inInstance, MOCK.itype, MOCK.instName, MOCK.mapFile = true, inst.type, inst.name, inst.file
local function place(x, y, f)
	MOCK.level = DN.FirstFloor(f) or 0
	MOCK.mx, MOCK.my = DN:WorldToMap(inst, MOCK.level, x, y)
	MOCK.Tick(0.2)
end
local start = inst.routes[1].path
place(start[1], start[2], start[3])
MOCK.Fire("ZONE_CHANGED_NEW_AREA"); MOCK.Tick(0.2)
local G = DN.Graph(inst)
local route = DN:ActiveRoute()

-- the shortest walk from node `from` to every node, over the graph's edge lengths
local function walkFrom(from)
	local dist, done = { [from] = 0 }, {}
	while true do
		local u, du
		for v, d in pairs(dist) do
			if not done[v] and (not du or d < du) then u, du = v, d end
		end
		if not u then return dist end
		done[u] = true
		for k = G.adjStart[u], G.adjStart[u + 1] - 1 do
			local v = G.adj[k]
			local nd = du + DN.EdgeLen(G, u, v)
			if not dist[v] or nd < dist[v] then dist[v] = nd end
		end
	end
end
local function nodeAt(x, y, z)
	local best, bestD
	for i = 1, G.n do
		local dx, dy = G.x[i] - x, G.y[i] - y
		local d = sqrt(dx * dx + dy * dy) + 3 * math.abs(G.z[i] - z)
		if not bestD or d < bestD then best, bestD = i, d end
	end
	return best
end

local p = route.path
local cases, long, worst, dotsOff, wayBacks = 0, 0, 0, 0, 0
local pts = {}
for i = 1, #p / 3, 6 do
	local x, y, f = p[(i - 1) * 3 + 1], p[(i - 1) * 3 + 2], p[(i - 1) * 3 + 3]
	for _, bi in ipairs(route.order) do
		local b = inst.bosses[bi]
		DN.navTarget, DN.progress, DN.followLeg = b, nil, false
		place(x, y, f)
		local dist = DN.gnode and walkFrom(DN.gnode)[nodeAt(b.x, b.y, b.z)]
		if dist and DN.remaining and dist > 60 then
			cases = cases + 1
			local over = DN.remaining - dist
			if over > worst then worst = over end
			-- on the boss's own leg the arrow follows the route, which can be longer than the graph's walk (it takes
			-- no drops off ledges): listed, not counted
			if DN.remaining > 1.5 * dist and over > 60 then
				if DN.wayBackOn then long = long + 1 end
				print(("  long: vertex %d to %s, %.0f yd against %.0f, %s"):format(
					i, b.name, DN.remaining, dist, DN.wayBackOn and "way back" or "on the leg"))
			end
		end
		if DN.wayBackOn then
			wayBacks = wayBacks + 1
			local list = DN:PathAhead(DN.px, DN.py, 200, pts)
			local dx, dy = list[3] - DN.wp.x, list[4] - DN.wp.y
			if dx * dx + dy * dy > 1 then dotsOff = dotsOff + 1 end
		end
	end
end
DN.navTarget = nil
print(("picked %d times, %d far longer than the shortest walk, worst %.0f yd over, %d ways back")
	:format(cases, long, worst, wayBacks))
print("picked bosses walk short:", cases > 50 and long == 0)
print("dots follow the way back:", wayBacks > 0 and dotsOff == 0)
print("pickboss test done")
