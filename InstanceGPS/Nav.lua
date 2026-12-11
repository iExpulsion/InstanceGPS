-- InstanceGPS navigation: follow the active route's waypoints toward the next boss.
local _, ns = ...
local DN = ns.DN

local sqrt, huge, max, min = math.sqrt, math.huge, math.max, math.min
local atan2, abs, pi = math.atan2, math.abs, math.pi

local ARRIVE = 7          -- yards: waypoint reached
local AT_BOSS = 18        -- yards: standing at the boss
local OTHER_FLOOR = 25    -- yards of penalty for route segments on another floor
local SAME_PASS = 12      -- yards: segments this close to the best one count as candidates
local TELE_ARRIVE = 30    -- yards: counts as having used a teleporter
local LOOKAHEAD = 30      -- yards: the arrow aims this far ahead along the path, not at the next corner,
local LOOKAHEAD_MIN = 12  -- ...but on a twisty stretch only to the corner where the path has turned
local LOOKAHEAD_TURN = math.rad(45)   -- this much in total (and at least this far)

-- distance from (px,py) to segment a-b, and the projection parameter
local function segDist(px, py, ax, ay, bx, by)
	local dx, dy = bx - ax, by - ay
	local L2 = dx * dx + dy * dy
	local t = 0
	if L2 > 0 then
		t = ((px - ax) * dx + (py - ay) * dy) / L2
		t = max(0, min(1, t))
	end
	local qx, qy = ax + t * dx - px, ay + t * dy - py
	return sqrt(qx * qx + qy * qy), t
end

local LEG_SNAP = 40       -- yards: farther than this from the current leg, search the whole route

local OnFloor = DN.OnFloor

-- Each segment's distance from the player, reused by every Locate (it runs ten times a second, and only reads the
-- segments it has just written)
local segs = {}

-------------------------------------------------------------------------------- walkable graph

-- The build's walkable graph (tools/navgraph.py): a node per 12-yard cell and walkable layer. One map level can hold
-- several layers (Scholomance's entrance corridor runs over the room below it) and the client gives no height, but
-- the player can't change layers without walking the stairs between them, so following the player from node to
-- node tells the layer. Unpacked once per instance into flat arrays, work arrays included: nothing here allocates
-- after that.
local CELL = 12
local TRACK_NEAR = 1.5 * CELL   -- yards: the tracked node must stay this close, else it's found again
local REACQUIRE = 2 * CELL      -- yards: how close a node must be to be found again
local NEAR_HOPS = 3             -- a route segment through a node this many steps from the player's is near
local JUMP_HOPS = 12            -- after a long jump between ticks, search this many steps out
local AIM_REACH = 25            -- yards: off the route, aim at the farthest node of the way back this close
local TRACE_STEP = 4            -- yards between the points a route is followed at to find its nodes
local FOLLOW_AHEAD = 3          -- segments past our progress searched first while following the route
local FOLLOW_NEAR = 8           -- yards: this close to them, we're still following it

-- The grid neighbors a node's graphGrid bits name, highest bits first (tools/build.py GRAPH_DIRS)
local GRID_DX, GRID_DY = { 1, 1, 0, 1 }, { 0, 1, 1, -1 }

local function CellKey(x, y)
	return math.floor(x / CELL) * 65536 + math.floor(y / CELL)
end

-- Only the current instance's graph is kept
local graphInst, graphSerial = nil, 0

function DN:ReleaseGraph()
	if graphInst then
		graphInst.graphData, graphInst = nil, nil
		self.gGraph, self.gnode, self.lookedZ = nil, nil, nil
		if self.wayBack then self.wayBack.G = nil end
	end
end

local function Graph(inst)
	local G = inst.graphData
	if G == nil then
		if graphInst ~= inst then DN:ReleaseGraph() end
		G = false
		local s, at, masks = inst.graph, inst.graphAt, inst.graphMasks
		local mw, cw = at and at[5] or 1, at and at[6] or 2
		local stride = 3 * cw + mw
		local n = s and at and masks and #s / stride or 0
		if n > 0 then
			graphSerial = graphSerial + 1
			G = { n = n, serial = graphSerial, x = {}, y = {}, z = {}, mask = {}, adjStart = {}, adj = {},
			      dist = {}, prev = {}, seen = {}, depth = {}, queue = {}, near = {}, leg = {}, legSeg = {},
			      prefer = {}, heapN = {}, heapK = {}, heapCap = 0, path = {}, pathN = 0, pathCap = 0, segLeft = {},
			      goalX = {}, goalY = {}, goalN = 0,
			      stamp = 0, nearStamp = 0, legStamp = 0, preferStamp = 0 }
			local PV, deg = DN.PACK_VALUE, G.depth   -- depth counts out-edges here, and is cleared after
			local function read(str, i, width)
				local v = 0
				for k = i, i + width - 1 do v = v * 64 + PV[str:byte(k)] end
				return v
			end
			-- each cell's nodes in node order (head, then nextIn), to find a grid neighbor by its place in its cell
			local head, last, nextIn = {}, {}, {}
			for i = 1, n do
				local o = (i - 1) * stride + 1
				G.x[i], G.y[i] = at[1] + read(s, o, cw) + 0.5, at[2] + read(s, o + cw, cw) + 0.5
				G.z[i], G.mask[i] = at[3] + read(s, o + 2 * cw, cw) + 0.5, masks[read(s, o + 3 * cw, mw) + 1]
				deg[i], G.dist[i], G.prev[i], G.seen[i] = 0, 0, 0, 0
				G.near[i], G.leg[i], G.legSeg[i], G.prefer[i] = 0, 0, 0, 0
				local key = CellKey(G.x[i], G.y[i])
				nextIn[i] = 0
				if head[key] then nextIn[last[key]] = i else head[key] = i end
				last[key] = i
			end
			-- the edges (b negative: one way), the grid's then the listed others, read twice: counted, then linked
			local grid, listed, width = inst.graphGrid or "", inst.graphEdges or "", at[4]
			local off = 64 ^ width / 2
			local function edges(each)
				for i = 1, math.min(n, #grid / 2) do
					local g = read(grid, (i - 1) * 2 + 1, 2)
					for d = 1, 4 do
						local layer = math.floor(g / 8 ^ (4 - d)) % 8
						if layer > 0 then
							local j = head[CellKey(G.x[i], G.y[i]) + GRID_DX[d] * 65536 + GRID_DY[d]] or 0
							for _ = 2, layer do j = j ~= 0 and nextIn[j] or 0 end
							if j ~= 0 then each(i, j) end
						end
					end
				end
				for k = 1, #listed, 2 * width do
					each(read(listed, k, width) - off, read(listed, k + width, width) - off)
				end
			end
			edges(function(a, b)
				deg[a] = deg[a] + 1
				if b > 0 then deg[b] = deg[b] + 1 end
			end)
			local start, adj, pos = G.adjStart, G.adj, 1
			for i = 1, n do
				start[i], pos = pos, pos + deg[i]
				deg[i] = start[i]
			end
			start[n + 1] = pos
			for k = 1, pos - 1 do adj[k] = 0 end   -- in order, so the links below land in the array part
			edges(function(a, b)
				if b < 0 then
					b = -b   -- one way: a drop
				else
					adj[deg[b]], deg[b] = a, deg[b] + 1
				end
				adj[deg[a]], deg[a] = b, deg[a] + 1
			end)
			for i = 1, n do deg[i] = 0 end
			graphInst = inst
		end
		inst.graphData = G
	end
	return G or nil
end

-- An edge's length: the straight line between its nodes
local function EdgeLen(G, a, b)
	local dx, dy, dz = G.x[b] - G.x[a], G.y[b] - G.y[a], G.z[b] - G.z[a]
	return sqrt(dx * dx + dy * dy + dz * dz)
end
DN.EdgeLen = EdgeLen
DN.Graph = Graph

local function OnLevel(G, i, lv)
	return not lv or OnFloor(G.mask[i], lv)
end

local function D2(G, i, x, y)
	local dx, dy = G.x[i] - x, G.y[i] - y
	return dx * dx + dy * dy
end

-- The node nearest (x, y) in 2D on level lv among `from` and the nodes up to `hops` steps out from it (along
-- out-edges: a drop goes one way). A node far below `from` counts DROP_WEIGHT yards farther for each yard it lies
-- lower, so a drop is followed once the player is past the ledge, not wherever the layer below is a yard nearer.
-- With the player's height pz, nodes count farther by how far they are from it instead (HeightOff). Returns it and its
-- squared distance (nil, huge for none). Leaves the nodes it reached in G.queue[1..count], the third return.
local DROP_WEIGHT, DROP_FREE = 0.5, 3
-- A node's height is its cell's mean, so on stairs the player is a few yards off it
local HEIGHT_WEIGHT, HEIGHT_FREE = 2, 3
local HEIGHT_LOST = 9       -- yards: a node this far from the player's height isn't their layer
local HEIGHT_RETRY = 6      -- yards to move before looking for a better layer again (in the air there's none)

local function HeightOff(G, i, pz)
	return max(0, abs(G.z[i] - pz) - HEIGHT_FREE) * HEIGHT_WEIGHT
end

local function NearFrom(G, from, x, y, lv, hops, pz)
	G.stamp = G.stamp + 1
	local stamp, seen, depth, queue, start, adj = G.stamp, G.seen, G.depth, G.queue, G.adjStart, G.adj
	queue[1], seen[from], depth[from] = from, stamp, 0
	local head, tail, best, bestD, bestS, z0 = 1, 1, nil, huge, huge, G.z[from]
	while head <= tail do
		local u = queue[head]
		head = head + 1
		if OnLevel(G, u, lv) then
			local d = D2(G, u, x, y)
			local fall = z0 - G.z[u] - DROP_FREE
			local s = sqrt(d) + (pz and HeightOff(G, u, pz) or max(0, fall) * DROP_WEIGHT)
			if s < bestS then best, bestD, bestS = u, d, s end
		end
		if depth[u] < hops then
			for k = start[u], start[u + 1] - 1 do
				local v = adj[k]
				if seen[v] ~= stamp then
					tail = tail + 1
					queue[tail], seen[v], depth[v] = v, stamp, depth[u] + 1
				end
			end
		end
	end
	return best, bestD, tail
end

-- Marks the nodes within NEAR_HOPS steps of `node` (both ways) in G.near
local function MarkNear(G, node)
	G.nearStamp = G.nearStamp + 1
	local _, _, count = NearFrom(G, node, 0, 0, nil, NEAR_HOPS)
	local near, queue, s = G.near, G.queue, G.nearStamp
	for k = 1, count do near[queue[k]] = s end
end

-- The node nearest (x, y) in 2D on level lv, within REACQUIRE yards, for finding the player (or a route) again:
-- with `prefer`, nodes marked in G.prefer come first, and a node more than 3 yards below lostZ (a fall) next. With the
-- player's height pz, that decides instead.
local function Nearest(G, x, y, lv, prefer, lostZ, pz)
	local best, bestS, r2 = nil, huge, REACQUIRE * REACQUIRE
	local mark, s, X = G.prefer, G.preferStamp, G.x
	for i = 1, G.n do
		local dx = X[i] - x
		if dx <= REACQUIRE and dx >= -REACQUIRE and OnLevel(G, i, lv) then
			local d2 = D2(G, i, x, y)
			if d2 <= r2 then
				local score = sqrt(d2)
				if pz then score = score + HeightOff(G, i, pz) end
				if prefer and not pz and mark[i] == s then score = score - REACQUIRE end
				if lostZ and not pz and G.z[i] < lostZ - 3 then score = score - CELL end
				if score < bestS then best, bestS = i, score end
			end
		end
	end
	return best
end

-- The nodes each route segment passes (route.gseg[gsegStart[i] .. gsegStart[i + 1] - 1] for segment i; none when
-- it couldn't be followed, so it's never left out) and each vertex's node (route.gvnode, 0 for none), made once.
-- The build gives each vertex its node (vnode, from the vertex's height); points a server module added or recorded
-- have no height and get theirs by following the path from the last known node.
local function RouteNodes(G, route, inst)
	if route.gFor == G.serial then return end
	local p = route.path
	local n = #p / 3
	local vn = DN.VertexNodes(inst, route)
	if vn and #vn ~= n then vn = nil end
	local start, list, vnodes, k = {}, {}, {}, 0
	local cur = vn and vn[1] or 0
	if cur == 0 then cur = Nearest(G, p[1], p[2], DN.FirstFloor(p[3])) or 0 end
	vnodes[1] = cur
	local lost2 = TRACK_NEAR * TRACK_NEAR
	for i = 1, n - 1 do
		start[i] = k + 1
		local a, b = (i - 1) * 3, i * 3
		local known = vn and vn[i + 1] or 0
		if not route.teleAt[i] and cur ~= 0 then
			k = k + 1
			list[k] = cur
			local dx, dy = p[b + 1] - p[a + 1], p[b + 2] - p[a + 2]
			local steps = math.max(1, math.ceil(sqrt(dx * dx + dy * dy) / TRACE_STEP))
			for s = 1, steps do
				local qx, qy = p[a + 1] + dx * s / steps, p[a + 2] + dy * s / steps
				local nxt, d2 = NearFrom(G, cur, qx, qy, nil, 1)
				if d2 > lost2 then nxt, d2 = NearFrom(G, cur, qx, qy, nil, 3) end
				if d2 > lost2 then
					cur, k = 0, start[i] - 1   -- lost: this segment counts as near wherever the player is
					break
				end
				if nxt ~= cur then
					cur, k = nxt, k + 1
					list[k] = cur
				end
			end
			if known ~= 0 and cur ~= 0 and known ~= cur then
				k = k + 1
				list[k] = known
			end
		end
		if known ~= 0 then
			cur = known
		elseif cur == 0 or route.teleAt[i] then
			cur = Nearest(G, p[b + 1], p[b + 2], DN.FirstFloor(p[b + 3])) or 0
		end
		vnodes[i + 1] = cur
	end
	start[n] = k + 1
	route.gFor, route.gsegStart, route.gseg, route.gvnode = G.serial, start, list, vnodes
end

-- Whether route segment i passes near the player's node (G.near)
local function SegNear(G, route, i)
	local s, e = route.gsegStart[i], route.gsegStart[i + 1] - 1
	if e < s then return true end
	local near, stamp, list = G.near, G.nearStamp, route.gseg
	for k = s, e do
		if near[list[k]] == stamp then return true end
	end
	return false
end

-- What route segment i counts farther for its height, read from its node nearest the player, height included (beside a
-- lift, a segment's nodes can have one from the other end); 0 when its nodes aren't known
local function SegHeightOff(G, route, i, px, py, pz)
	local list, off, best = route.gseg, 0, huge
	for k = route.gsegStart[i], route.gsegStart[i + 1] - 1 do
		local o = HeightOff(G, list[k], pz)
		local s = sqrt(D2(G, list[k], px, py)) + o
		if s < best then off, best = o, s end
	end
	return off
end

-- Marks the nodes of the route around segment seg in G.prefer, for finding the player again
local function PreferAround(G, route, seg)
	G.preferStamp = G.preferStamp + 1
	local s, mark, list, start = G.preferStamp, G.prefer, route.gseg, route.gsegStart
	for i = math.max(1, seg - 1), math.min(#start - 1, seg + 2) do
		for k = start[i], start[i + 1] - 1 do mark[list[k]] = s end
	end
end

-- Puts the tracked node on route segment seg: its node nearest the player on level lv
function DN:AnchorNode(G, route, seg, px, py, lv)
	local list, best, bestD = route.gseg, nil, huge
	for k = route.gsegStart[seg], route.gsegStart[seg + 1] - 1 do
		local v = list[k]
		if OnLevel(G, v, lv) then
			local d = D2(G, v, px, py)
			if d < bestD then best, bestD = v, d end
		end
	end
	if best and bestD <= TRACK_NEAR * TRACK_NEAR and best ~= self.gnode then
		self.gnode = best
		MarkNear(G, best)
	end
end

-- With the player's height pz: whether the layer tracked is off it and worth looking for again, the player having moved
-- since the last look
function DN:OffLayer(G, node, px, py, pz)
	local off = node ~= nil and abs(G.z[node] - pz) > HEIGHT_LOST
	if off and self.lookedZ then
		local dx, dy, dz = px - self.lookedX, py - self.lookedY, pz - self.lookedZ
		off = dx * dx + dy * dy + dz * dz > HEIGHT_RETRY * HEIGHT_RETRY
	end
	if off then self.lookedX, self.lookedY, self.lookedZ = px, py, pz end
	return off
end

-- The player's node: followed on from the last one, else found again, preferring the route's nodes around our
-- progress, then (tracking lost moving off an edge) a lower one. With the player's height pz (nil on a stock client)
-- the height tells the layer, whatever the map level says.
function DN:TrackNode(G, route, px, py, lv, pz)
	if self.gGraph ~= G then self.gGraph, self.gnode, self.lookedZ = G, nil, nil end
	if pz then lv = nil end
	local cur, node, d2 = self.gnode, nil, nil
	if cur then
		local mx, my = px - self.gpx, py - self.gpy
		local moved = sqrt(mx * mx + my * my)
		local hops = moved <= CELL and 1 or moved <= 2 * CELL and 2 or min(JUMP_HOPS, math.ceil(moved / CELL) + 2)
		node, d2 = NearFrom(G, cur, px, py, lv, hops, pz)
		if d2 > TRACK_NEAR * TRACK_NEAR or (pz and self:OffLayer(G, node, px, py, pz)) then node = nil end
	end
	if not node then
		PreferAround(G, route, self.progressRoute == route and self.progress or 1)
		node = Nearest(G, px, py, lv, true, cur and G.z[cur], pz)
	end
	if node and node ~= self.gnode then MarkNear(G, node) end
	self.gnode, self.gpx, self.gpy = node, px, py
	return node
end

-- Walking distance along the route from vertex i to the target vertex (teleports count as 0)
local function RouteLeft(route, i, target)
	local p, left = route.path, 0
	for k = i, target - 1 do
		if not route.teleAt[k] then
			local a, b = (k - 1) * 3, k * 3
			local dx, dy = p[b + 1] - p[a + 1], p[b + 2] - p[a + 2]
			left = left + sqrt(dx * dx + dy * dy)
		end
	end
	return left
end

-- The straight line from node v to the nearest of LegWay's goals
local function GoalBound(G, v)
	local gx, gy, x, y, h = G.goalX, G.goalY, G.x[v], G.y[v], huge
	for g = 1, G.goalN do
		local dx, dy = gx[g] - x, gy[g] - y
		local d = dx * dx + dy * dy
		if d < h then h = d end
	end
	return sqrt(h)
end

-- Off the route: the walk on the graph from the player's node into the leg (segments first..last) that is shortest
-- counting the route left from where it joins to the leg's end, into G.path[1..pathN]: the nearest point of the leg
-- can be its far start (a hand-picked boss in the next room, its leg coming round from the other side). Returns the
-- node it joins at and the segment that node is on, or nil when the player's node is on the leg already or the leg
-- can't be reached.
-- Searched A* fashion: no way through a node is shorter than its walk so far plus the straight line from it to the leg's
-- end or to the start of a teleport on the leg (counted as 0), the nearest of those (G.goalX/goalY[1..goalN]). Outdoors
-- a plain search spread over most of Durnholde's 65,000 nodes.
local function LegWay(G, route, first, last, src)
	G.legStamp = G.legStamp + 1
	local ls, leg, legSeg, start, list = G.legStamp, G.leg, G.legSeg, route.gsegStart, route.gseg
	local p, segLeft, acc = route.path, G.segLeft, 0
	local gx, gy = G.goalX, G.goalY
	gx[1], gy[1] = p[last * 3 + 1], p[last * 3 + 2]
	local goals = 1
	for i = last, first, -1 do
		segLeft[i] = acc
		local a, b = (i - 1) * 3, i * 3
		if route.teleAt[i] then
			goals = goals + 1
			gx[goals], gy[goals] = p[a + 1], p[a + 2]
		else
			local dx, dy = p[b + 1] - p[a + 1], p[b + 2] - p[a + 2]
			acc = acc + sqrt(dx * dx + dy * dy)
		end
	end
	G.goalN = goals
	for i = first, last do
		for k = start[i], start[i + 1] - 1 do
			local v = list[k]
			leg[v], legSeg[v] = ls, i
		end
	end
	G.pathN = 0
	if leg[src] == ls then return nil end
	G.stamp = G.stamp + 1
	local st, seen, dist, prev, hN, hK = G.stamp, G.seen, G.dist, G.prev, G.heapN, G.heapK
	local adjStart, adj = G.adjStart, G.adj
	seen[src], dist[src], prev[src] = st, 0, 0
	hN[1], hK[1] = src, GoalBound(G, src)
	local size, join, best = 1, nil, huge
	while size > 0 and hK[1] < best do
		local u, key = hN[1], hK[1]
		local du = dist[u]
		hN[1], hK[1] = hN[size], hK[size]
		size = size - 1
		local i = 1
		while true do
			local l, r, m = i * 2, i * 2 + 1, i
			if l <= size and hK[l] < hK[m] then m = l end
			if r <= size and hK[r] < hK[m] then m = r end
			if m == i then break end
			hN[i], hK[i], hN[m], hK[m] = hN[m], hK[m], hN[i], hK[i]
			i = m
		end
		if key <= du + GoalBound(G, u) then   -- else a longer way, pushed before a shorter one was found
			if leg[u] == ls then
				-- this node, then to the end of its segment and along the rest of the leg
				local o = legSeg[u] * 3   -- vertex legSeg + 1
				local ex, ey = p[o + 1] - G.x[u], p[o + 2] - G.y[u]
				local total = du + sqrt(ex * ex + ey * ey) + segLeft[legSeg[u]]
				if total < best then join, best = u, total end
			end
			for k = adjStart[u], adjStart[u + 1] - 1 do
				local v = adj[k]
				local nd = du + EdgeLen(G, u, v)
				if seen[v] ~= st or nd < dist[v] then
					seen[v], dist[v], prev[v] = st, nd, u
					size = size + 1
					if size > G.heapCap then
						G.heapCap = size
						hN[size], hK[size] = 0, 0
					end
					local c = size
					hN[c], hK[c] = v, nd + GoalBound(G, v)
					while c > 1 do
						local pa = math.floor(c / 2)
						if hK[pa] <= hK[c] then break end
						hN[c], hK[c], hN[pa], hK[pa] = hN[pa], hK[pa], hN[c], hK[c]
						c = pa
					end
				end
			end
		end
	end
	if not join then return nil end
	local m, v = 0, join
	while v ~= 0 do
		m, v = m + 1, prev[v]
	end
	for k = G.pathCap + 1, m do G.path[k] = 0 end
	G.pathCap = max(G.pathCap, m)
	G.pathN, v = m, join
	for k = m, 1, -1 do
		G.path[k], v = v, prev[v]
	end
	return join, legSeg[join]
end

-- The way back to the leg (segments legStart..target - 1) over the graph: the point to aim at, its level mask, the
-- yards to it and to the boss, and the route vertex it leads into. The search runs again only when the player's
-- node or the leg changes.
function DN:WayBack(G, route, legStart, target, px, py, node)
	local wb = self.wayBack
	if not wb then
		wb = {}
		self.wayBack = wb
	end
	if wb.node ~= node or wb.route ~= route or wb.from ~= legStart or wb.to ~= target or wb.G ~= G then
		wb.node, wb.route, wb.from, wb.to, wb.G = node, route, legStart, target, G
		wb.join, wb.seg = LegWay(G, route, legStart, target - 1, node)
	end
	local join = wb.join
	if not join then return nil end
	local path, aim = G.path, G.path[1]
	wb.aimK = 1
	for k = 1, G.pathN do
		local v = path[k]
		if D2(G, v, px, py) > AIM_REACH * AIM_REACH then break end
		aim, wb.aimK = v, k
	end
	local p, seg = route.path, wb.seg
	local o = seg * 3   -- vertex seg + 1
	local jx, jy = p[o + 1] - G.x[join], p[o + 2] - G.y[join]
	local dist = sqrt(D2(G, aim, px, py))
	local remain = dist + G.dist[join] - G.dist[aim] + sqrt(jx * jx + jy * jy) + RouteLeft(route, seg + 1, target)
	return G.x[aim], G.y[aim], G.mask[aim], dist, remain, seg + 1
end

-- A segment's distance, on a tie the part nearest our progress `hint` winning, a step back weighing more than a step
-- ahead
local function Score(k, hint)
	if not hint then return segs[k] end
	return segs[k] + (k < hint and (hint - k) * 0.5 or (k - hint) * 0.3)
end

-- Index (1-based point number) of the route position the player is at, chosen so
-- that routes passing the same corridor twice use the pass that leads to `target`.
-- Only segments first..last are considered; with the walkable graph G, only those passing near the player's node
-- (a pass right overhead isn't the player's). With the player's height pz, and the graph H to read the route's from,
-- segments count farther by how far above or below they run, which tells the turns of a spiral stair apart.
local function Locate(route, px, py, pf, target, first, last, hint, G, H, pz)
	local p = route.path
	local n = #p / 3
	if n < 2 then return 1, 0 end
	first, last = first or 1, math.min(last or n - 1, n - 1)
	local best = huge
	for i = first, last do
		local a, b = (i - 1) * 3, i * 3
		local d
		if route.teleAt[i] or (G and not SegNear(G, route, i)) then
			d = huge   -- a teleport is not walked; never "on" it
		else
			d = segDist(px, py, p[a + 1], p[a + 2], p[b + 1], p[b + 2])
			if pf and not OnFloor(p[a + 3], pf) and not OnFloor(p[b + 3], pf) then d = d + OTHER_FLOOR end
			if H and pz then d = d + SegHeightOff(H, route, i, px, py, pz) end
		end
		segs[i] = d
		if d < best then best = d end
	end
	-- Near-best segments form "passes" (runs of consecutive segments); take the closest
	-- segment of each pass. Stacked levels (spiral stairs) look identical without the
	-- player's height, so prefer the pass nearest to where we were a moment ago; without
	-- that, the last pass before the target (else the first after it).
	local before, after, near, nearGap
	local i = first
	while i <= last do
		if segs[i] <= best + SAME_PASS then
			-- Parts of a pass can lie on top of each other: a route that turns around (out to an
			-- NPC and back), or a spiral staircase whose turns stack (Score)
			local runStart, runBest = i, i
			while i + 1 <= last and segs[i + 1] <= best + SAME_PASS do
				i = i + 1
				if Score(i, hint) < Score(runBest, hint) then runBest = i end
			end
			if runBest < target then before = runBest elseif not after then after = runBest end
			if hint then
				local gap = hint < runStart and (runStart - hint) or (hint > i and (hint - i) * 2 or 0)
				if not nearGap or gap < nearGap then near, nearGap = runBest, gap end
			end
		end
		i = i + 1
	end
	if near then return near, best end
	return before or after or 1, best
end

-- The point `dist` yards further along the route from the player's spot on segment `seg`,
-- stopping early at the target stop, a teleport or a marked drop, and on a twisty stretch
-- (waypoints close together around corners) at the corner where the path has turned
-- LOOKAHEAD_TURN, once at least LOOKAHEAD_MIN ahead: the arrow follows the bends.
local function Ahead(route, seg, px, py, target, dist)
	local p = route.path
	local a, b = (seg - 1) * 3, seg * 3
	local _, t = segDist(px, py, p[a + 1], p[a + 2], p[b + 1], p[b + 2])
	local qx, qy = p[a + 1] + (p[b + 1] - p[a + 1]) * t, p[a + 2] + (p[b + 2] - p[a + 2]) * t
	local i, walked, turned, heading = seg, 0, 0, nil
	while true do
		local o = i * 3   -- vertex i + 1
		local vx, vy = p[o + 1], p[o + 2]
		local ex, ey = vx - qx, vy - qy
		local dd = sqrt(ex * ex + ey * ey)
		if dd > 0.1 then
			local h = atan2(ey, ex)
			if heading then turned = turned + abs((h - heading + pi) % (2 * pi) - pi) end
			heading = h
		end
		if turned >= LOOKAHEAD_TURN then
			-- the path has bent enough by this corner (q): aim at it, or LOOKAHEAD_MIN along
			-- the path if it's closer than that
			local need = LOOKAHEAD_MIN - walked
			if need <= 0 then return qx, qy end
			dist = min(dist, need)
		end
		if dd >= dist then return qx + ex * dist / dd, qy + ey * dist / dd end
		dist, walked = dist - dd, walked + dd
		i = i + 1
		if i >= target or route.teleAt[i] or (route.hints and route.hints[i]) then return vx, vy end
		qx, qy = vx, vy
	end
end

-- The route from (px, py) to the next boss as a flat x, y list (at most about maxLen yards),
-- for drawing. Ends at the boss, or at a teleporter ("tele") we're meant to take.
-- Returns points, count, end kind ("boss", "tele" or nil when cut at maxLen).
function DN:PathAhead(px, py, maxLen, out)
	local w = self.wp
	local boss = w.boss
	if not w.x or not boss or not boss.x then return nil end
	out = out or {}
	out[1], out[2] = px, py
	local n = 2
	local leg, i, step = self.leg, self.navWp, self.navStep
	if w.atBoss or not leg or not i then
		out[3], out[4] = w.x, w.y
		return out, 4, "boss"
	end
	local route, target = leg.route, leg.to
	local p = route.path
	local len, lx, ly = 0, px, py
	-- off the route, the arrow's way back over the graph comes first, from the node it aims at to where it joins
	local wb = self.wayBackOn and self.wayBack
	if wb and wb.G then
		local G = wb.G
		for k = wb.aimK or 1, G.pathN do
			local v = G.path[k]
			local x, y = G.x[v], G.y[v]
			out[n + 1], out[n + 2] = x, y
			n = n + 2
			local dx, dy = x - lx, y - ly
			len, lx, ly = len + sqrt(dx * dx + dy * dy), x, y
			if len >= maxLen then return out, n end
		end
	end
	while true do
		local o = (i - 1) * 3
		local x, y = p[o + 1], p[o + 2]
		if i == target then x, y = boss.x, boss.y end
		out[n + 1], out[n + 2] = x, y
		n = n + 2
		local dx, dy = x - lx, y - ly
		len, lx, ly = len + sqrt(dx * dx + dy * dy), x, y
		if i == target then return out, n, "boss" end
		if route.teleAt[step > 0 and i or i - 1] then return out, n, "tele" end
		if len >= maxLen then return out, n end
		i = i + step
	end
end

local HINT_NEAR = 15      -- yards: a hint (drop, NPC to talk to, ...) shows this close to its spot

-- The hint of a route point first..last within HINT_NEAR of the player, if any; else one a
-- server module added at a spot of its own (Override.lua).
local function NearHint(route, px, py, first, last)
	local h, p = route.hints, route.path
	if h then
		for k = math.max(1, first), last do
			if h[k] then
				local o = (k - 1) * 3
				local dx, dy = p[o + 1] - px, p[o + 2] - py
				if dx * dx + dy * dy < HINT_NEAR * HINT_NEAR then return h[k] end
			end
		end
	end
	local extra = DN.inst and DN.inst.extraHints
	if extra then
		for _, e in ipairs(extra) do
			local dx, dy = e.x - px, e.y - py
			if dx * dx + dy * dy < HINT_NEAR * HINT_NEAR and (not e.f or not DN.pfloor or OnFloor(e.f, DN.pfloor)) then
				return e.text
			end
		end
	end
end

local HINT_AHEAD = 50     -- yards walked along the route: a hint shows this far before its spot

-- The first hint on the route from vertex wp (the one we're heading to, (px, py) away) up to `target`, within
-- HINT_AHEAD walking; a teleport ends the look. Shown as text only: the arrow still aims down the path.
local function HintAhead(route, px, py, wp, target)
	local h, p, tele = route.hints, route.path, route.teleAt
	if h then
		local o = (wp - 1) * 3
		local dx, dy = p[o + 1] - px, p[o + 2] - py
		local walked = sqrt(dx * dx + dy * dy)
		local k = wp
		while k <= target and walked <= HINT_AHEAD do
			if h[k] then return h[k] end
			if k == target or tele[k] then return nil end
			local a, b = (k - 1) * 3, k * 3
			local ex, ey = p[b + 1] - p[a + 1], p[b + 2] - p[a + 2]
			walked = walked + sqrt(ex * ex + ey * ey)
			k = k + 1
		end
	end
end

local PATROL_NEAR = 25    -- yards: a patrol warning shows this close to where the route crosses it

-- The patrols whose path crosses the route near the player, if any (inst.patrols, from the build)
function DN:NearPatrol()
	local list, px, py = self.opt.patrols and self.inst and self.inst.patrols, self.px, self.py
	if list and px then
		for _, s in ipairs(list) do
			local dx, dy = s.x - px, s.y - py
			if dx * dx + dy * dy < PATROL_NEAR * PATROL_NEAR and (not self.pfloor or OnFloor(s.f, self.pfloor)) then
				return s.text
			end
		end
	end
end

-- A boss walking a patrol (boss.patrol, x1, y1, ... from the build): within ON_PATROL yards of its path the arrow
-- leads PATROL_LEAD yards back along it, against the way the boss walks, to meet it, as QuestGPS does for creatures.
-- The points just behind and ahead of the last one led from are searched first, so a path walked out and back
-- doesn't flip the lead to the other way.
local ON_PATROL, PATROL_LEAD = 40, 60
local PATROL_BACK, PATROL_AHEAD = 8, 2

-- The point of the closed path pts nearest (x, y) among points first..last (wrapping), and its squared yards
local function NearestOnPath(pts, x, y, first, last)
	local n = #pts / 2
	local bi, best
	for j = first, last do
		local k = (j - 1) % n + 1
		local dx, dy = pts[2 * k - 1] - x, pts[2 * k] - y
		local d = dx * dx + dy * dy
		if not best or d < best then bi, best = k, d end
	end
	return bi, best
end

-- Where to lead along the boss's patrol from (x, y), and the yards from there to its path. Makes no garbage.
local function PatrolLead(boss, x, y)
	local pts, at, best = boss.patrol, nil, nil
	if boss.patrolAt then
		at, best = NearestOnPath(pts, x, y, boss.patrolAt - PATROL_BACK, boss.patrolAt + PATROL_AHEAD)
	end
	if not best or best > ON_PATROL * ON_PATROL then
		at, best = NearestOnPath(pts, x, y, 1, #pts / 2)
	end
	boss.patrolAt = at
	local n, k, walked, steps = #pts / 2, at, 0, 0
	while walked < PATROL_LEAD and steps < n do
		local j = (k - 2) % n + 1
		local dx, dy = pts[2 * j - 1] - pts[2 * k - 1], pts[2 * j] - pts[2 * k]
		walked, k, steps = walked + sqrt(dx * dx + dy * dy), j, steps + 1
	end
	return pts[2 * k - 1], pts[2 * k], sqrt(best)
end
DN.PatrolLead = PatrolLead

-- Whether the route has a hint or a teleport between vertices a and b (either order)
-- Who's escorted along vertex v of the route (route.escort: first, last, name, ...), nil off the escort's path
local function EscortAt(route, v)
	local e = route.escort
	if e then
		for i = 1, #e, 3 do
			if v >= e[i] and v <= e[i + 1] then return e[i + 2] end
		end
	end
end

local function StepsBetween(route, a, b)
	local hints, tele = route.hints, route.teleAt
	for i = min(a, b), max(a, b) do
		if tele[i] or (hints and hints[i]) then return true end
	end
	return false
end

-------------------------------------------------------------------------------- collect steps

-- A boss's "N of these first" (Data.lua `collect`, tools/config.py COLLECT): the server counts them in a world state
-- line ("Incendiary Bombs Set = 3/5"). While that line shows a count under `need`, the leg's target is the nearest
-- point not yet done, a stop like QuestGPS's: the route up to its anchor vertex, then straight out to it. Which points
-- are done the line doesn't say: a count going up marks the open point nearest the player or a group member.
local STEP_NEAR = 100    -- yards: the open point nearest the player within this (on their level) goes first, whatever
                         -- the route order (Old Hillsbrad's lodges: the closest barrel, not the next on the route)
local DONE_REACH = 20    -- yards: a count going up marks the open point this near someone in the group
local NO_STOPS = {}

-- The number in the world state line containing `text` (by `pattern`, "n/m" by default), nil while no such line shows
local function WorldStateCount(text, pattern)
	for i = 1, GetNumWorldStateUI() do
		local _, state, line = GetWorldStateUIInfo(i)
		if line and state ~= 0 and line:find(text, 1, true) then
			return tonumber(line:match(pattern or "(%d+)%s*/%s*%d+"))
		end
	end
end

local SEEN_AT, SEEN_LEFT = 4, 10   -- yards: a pooled point stood this near and then left this far is taken as empty

-- Whether point k of set c needs nothing more: done, or in a pool (c.grp) another point of which is done
local function Closed(c, k)
	return c.done[k] or (c.grp ~= nil and c.gdone[c.grp[k]] == true)
end

-- The pools (c.grp) with a point done, after the done points change
local function RefreshGroups(c)
	if c.grp then
		c.gdone = c.gdone or {}
		wipe(c.gdone)
		for k in pairs(c.done) do c.gdone[c.grp[k]] = true end
	end
end

-- The open point of set c nearest (x, y), within its reach (DONE_REACH unless the set has its own); nil for none
local function OpenNear(c, x, y)
	local best, bestD
	local p, reach = c.pts, c.reach or DONE_REACH
	for k = 1, #p / 3 do
		if not Closed(c, k) then
			local dx, dy = p[k * 3 - 2] - x, p[k * 3 - 1] - y
			local d = dx * dx + dy * dy
			if d <= reach * reach and (not bestD or d < bestD) then best, bestD = k, d end
		end
	end
	return best
end

local CAST_FRESH = 10    -- seconds: a point marked when the set's item was used waits this long for the count to rise

-- The world position of a group member (a party or raid unit), nil when the map doesn't show them
local function UnitWorld(self, unit)
	local mx, my = GetPlayerMapPosition(unit)
	if mx and (mx ~= 0 or my ~= 0) then return self:MapToWorld(self.inst, self.pfloor, mx, my) end
end

-- Someone in the group cast a spell (UNIT_SPELLCAST_SUCCEEDED): a use of a set's item marks the open point where it
-- was used at once, so the arrow moves on without waiting for the count (Old Hillsbrad, 2026-12-11), and waits in
-- c.pend for the count's rise to confirm it. The rise comes a moment later, when the player may have walked on: by
-- then the point nearest them could be the next one.
function DN:CollectCast(unit, spell)
	for _, c in ipairs(self.inst and self.inst.collect or NO_STOPS) do
		if c.item and c.done and spell == GetItemSpell(c.item) then
			local x, y
			if unit == "player" then
				x, y = self.px, self.py
			elseif unit:find("^party") or unit:find("^raid") then
				x, y = UnitWorld(self, unit)
			end
			local k = x and OpenNear(c, x, y)
			if k then
				c.done[k] = true
				RefreshGroups(c)
				c.pend = c.pend or {}
				c.pendAt = c.pendAt or {}
				c.pend[#c.pend + 1], c.pendAt[#c.pendAt + 1] = k, GetTime()
			end
		end
	end
end

-- Takes the oldest point marked by a use still waiting for its count, nil for none
local function TakePending(c)
	local k = c.pend and c.pend[1]
	if k then
		table.remove(c.pend, 1)
		table.remove(c.pendAt, 1)
	end
	return k
end

-- Points marked by a use whose count never rose (the spell went off away from a barrel): open again
local function ExpirePending(c)
	local pend = c.pend
	while pend and pend[1] and GetTime() - c.pendAt[1] > CAST_FRESH do
		c.done[TakePending(c)] = nil
		RefreshGroups(c)
	end
end

-- Marks the point a plant was made at: one already marked by its use, else the player's, else a group member's
local function MarkDone(self, c)
	if TakePending(c) then return end
	local k = self.px and OpenNear(c, self.px, self.py)
	local raid = GetNumRaidMembers()
	local n = raid > 0 and raid or GetNumPartyMembers()
	local prefix = raid > 0 and "raid" or "party"
	local i = 1
	while not k and i <= n do
		local x, y = UnitWorld(self, prefix .. i)
		k = x and OpenNear(c, x, y)
		i = i + 1
	end
	if k then
		c.done[k] = true
		RefreshGroups(c)
	end
end

-- The route's own hints at the sets' points (text -> set): once a set is complete they're left out (Arrow.lua)
DN.collectOwn = {}

-- Reads each set's count (world states changed, or a new instance or run); a count going down is a reset
function DN:ReadCollect()
	local inst, run = self.inst, self.run
	for i, c in ipairs(inst and run and inst.collect or NO_STOPS) do
		if not c.step then
			c.step = { step = true, set = c, item = c.item, name = c.name, note = c.hint, ownSet = {} }
			for _, t in ipairs(c.own) do
				c.step.ownSet[t] = true
				self.collectOwn[t] = c
			end
		end
		run.collect = run.collect or {}
		local st = run.collect[i]
		if not st then
			st = { count = 0, done = {} }
			run.collect[i] = st
		end
		local n = WorldStateCount(c.text, c.count)
		if n and c.down then n = c.need - n end   -- the line says what's left (the Oculus's constructs)
		if n and n < st.count then
			st.count, st.done, c.pend, c.pendAt, c.seen = n, {}, nil, nil, nil
		end
		c.done = st.done
		RefreshGroups(c)
		while n and st.count < n do
			MarkDone(self, c)
			st.count = st.count + 1
		end
		c.live, c.complete = n, st.count >= c.need
	end
end

DN:On("RUN_CHANGED", function() DN:ReadCollect() end)

-- Set c's step on the leg lo..hi of `route`: each point's anchor is the leg's vertex nearest it (another level
-- counting OTHER_FLOOR more), worked out once per leg
local function Anchors(c, route, lo, hi)
	if c.anchorRoute ~= route or c.anchorLo ~= lo or c.anchorHi ~= hi then
		c.anchorRoute, c.anchorLo, c.anchorHi = route, lo, hi
		c.anchors = c.anchors or {}
		local p, q = route.path, c.pts
		for k = 1, #q / 3 do
			local best, bestD = lo, huge
			for v = lo, hi do
				local o = (v - 1) * 3
				local dx, dy = p[o + 1] - q[k * 3 - 2], p[o + 2] - q[k * 3 - 1]
				local d = sqrt(dx * dx + dy * dy) + (OnFloor(p[o + 3], q[k * 3]) and 0 or OTHER_FLOOR)
				if d < bestD then best, bestD = v, d end
			end
			c.anchors[k] = best
		end
	end
	return c.anchors
end

-- For a pooled set (c.grp): the open point the player stands at (c.at), which counts as empty (c.seen) once they
-- walk off without it being done: the thing spawned at another of its pool's points
local function Visit(c, px, py)
	local q, at = c.pts, c.at
	if at then
		local dx, dy = q[at * 3 - 2] - px, q[at * 3 - 1] - py
		if Closed(c, at) then
			c.at = nil
		elseif dx * dx + dy * dy > SEEN_LEFT * SEEN_LEFT then
			c.seen = c.seen or {}
			c.seen[at], c.at = true, nil
		end
	else
		for k = 1, #q / 3 do
			local dx, dy = q[k * 3 - 2] - px, q[k * 3 - 1] - py
			if dx * dx + dy * dy <= SEEN_AT * SEEN_AT and not Closed(c, k) then c.at = k end
		end
	end
end

-- The step to take before `boss` on the leg lo..hi, nil when it has none open: the open point near the player (on
-- their level, unless the set is done flying) if any, else the first along the route
function DN:CollectStep(boss, route, lo, hi)
	local inst = self.inst
	for _, c in ipairs(inst.collect or NO_STOPS) do
		ExpirePending(c)
		if inst.bosses[c.boss] == boss and c.live and c.live < c.need then
			local anchors = Anchors(c, route, lo, hi)
			local q, px, py = c.pts, self.px, self.py
			if c.grp then Visit(c, px, py) end
			-- on a drake (fly) the map level says nothing, and the next one is further off
			local reach = max(STEP_NEAR, c.reach or 0)
			local near, nearD, first
			for k = 1, #q / 3 do
				if not Closed(c, k) and not (c.seen and c.seen[k]) then
					local dx, dy = q[k * 3 - 2] - px, q[k * 3 - 1] - py
					local d = dx * dx + dy * dy
					if d <= reach * reach and (c.fly or not self.pfloor or OnFloor(q[k * 3], self.pfloor))
						and (not nearD or d < nearD) then
						near, nearD = k, d
					end
					if not first or anchors[k] < anchors[first] then first = k end
				end
			end
			local k = near or first
			if k then
				local step = c.step
				step.x, step.y, step.f = q[k * 3 - 2], q[k * 3 - 1], q[k * 3]
				step.anchor, step.legStart, step.onRoute, step.point = anchors[k], lo, route, k
				return step
			elseif c.seen then
				-- every spot left was taken as empty, yet the count is short: look at them all again
				wipe(c.seen)
			end
		end
	end
end

-- the current leg, DN.leg: one table filled again on every tick
local legBuf = {}

-- Where to head next: the next boss, or a quest stop on the way to it (QuestGPS's objectives in this instance,
-- QuestGPS.lua). A quest stop sits off the route at its `anchor` vertex; one between the previous boss's stop and
-- the next boss's comes first. The quest focused in QuestGPS (kind "pickup": one not taken yet, such as Baron
-- Aquanis's globe) waits for its leg like the others while it's ahead, but once the route is past it (focused after
-- its bosses were down) it comes first, reached from the route's start, which finds the way back to it. A boss
-- picked by hand goes straight there.
function DN:NextTarget()
	local boss, k = self:NextBoss()
	local route = boss and k and not self.navTarget and self:ActiveRoute()
	local target = boss
	if route then
		local lo, hi = k > 1 and route.stops[k - 1] or 1, route.stops[k]
		local limit = self:QuestsLimit()
		local onLeg, behind
		for _, q in ipairs(self.questStops or NO_STOPS) do
			local open = q.onRoute == route and not self:QuestSkipped(q)
			if open and q.kind == "pickup" and q.anchor < lo then
				q.legStart = 1
				return q
			end
			if open and not onLeg and q.anchor >= lo and q.anchor <= hi then
				onLeg = q
			end
			-- Quests Only: a stop on a leg already passed (its boss killed out of order) is still to do
			if limit and open and not behind and q.anchor < lo then
				behind = q
			end
		end
		-- Quests Only: a boss after the last quest stop isn't needed, and once its leg has no stop there's no target
		local past = limit and (self:LastQuestAnchor(route) or 0) < hi
		local step = not behind and not past and self:CollectStep(boss, route, lo, hi)
		if behind then
			behind.legStart = 1
			target = behind
		elseif step and (not onLeg or step.anchor <= onLeg.anchor) then
			target = step
		elseif onLeg then
			onLeg.legStart = lo
			target = onLeg
		elseif past then
			target = nil
		end
	end
	return target
end

function DN:QuestSkipped(q)
	return self.questSkips and self.questSkips[q.key] or false
end

-- Returns the waypoint to walk to: x, y, floor, distance, boss, isBossPoint
function DN:NextWaypoint()
	local inst, px, py = self.inst, self.px, self.py
	if not inst or not px then return nil end
	local boss = self:NextTarget()
	self.remaining, self.leg, self.navWp, self.wayBackOn, self.escorting = nil, nil, nil, false, nil
	if not boss or not boss.x then return nil end
	-- prefer the active route; a boss outside it (another wing) uses its own route. A quest stop is reached by
	-- following the route to its anchor and then straight out to it (nothing to follow when the anchor is the
	-- leg's start). A collect step is reached the same way.
	local route, target, legStart = self:ActiveRoute(), nil, nil
	local stop = boss.quest or boss.step
	if stop then
		route = boss.onRoute
		if boss.anchor > boss.legStart then target, legStart = boss.anchor, boss.legStart end
	end
	for pass = 1, 2 do
		local r = pass == 1 and route or inst.routes[boss.route or 1]
		if r and not target and not stop then
			for k, bi in ipairs(r.order) do
				if inst.bosses[bi] == boss then target, legStart = r.stops[k], k > 1 and r.stops[k - 1] or 1 end
			end
			if target then route = r end
		end
	end
	if target then
		legBuf.route, legBuf.from, legBuf.to = route, legStart, target
		self.leg = legBuf
	end
	local p = route.path
	local dbx, dby = boss.x - px, boss.y - py
	local dBoss = sqrt(dbx * dbx + dby * dby)
	-- a boss with its own arrival radius (the gunship: anywhere on board) is reached by
	-- distance alone; for the rest see below, once we know where on the route we are
	if not target or (boss.r and dBoss < boss.r) then
		self.remaining = dBoss
		return boss.x, boss.y, boss.f, dBoss, boss, true
	end
	-- Follow the current leg (previous boss -> next boss) so a route that comes back the
	-- way it went doesn't send you down the other pass; off the leg, use the whole route.
	-- remember progress along the leg; a new leg (or route) starts over
	if self.progressLeg ~= target or self.progressRoute ~= route then
		-- a collect step moving on to its next point keeps our place on the same leg, short of the new target
		local keep = self.progressRoute == route and self.progressFrom == legStart and self.progress
		self.progress = keep and max(legStart, min(keep, target - 1)) or legStart
		self.progressLeg, self.progressRoute, self.progressFrom = target, route, legStart
	end
	-- the walkable layer we're on (the graph): route passes on another layer don't count, and off the leg the way
	-- back is walked on the graph
	local G = Graph(inst)
	local gnode
	if G then
		RouteNodes(G, route, inst)
		gnode = self:TrackNode(G, route, px, py, self.pfloor, self.pz)
	end
	local near = gnode and G or nil
	local seg, d
	if near and self.followLeg and self.progressRoute == route and self.progress then
		-- following the route: its next stretch from our progress is found as without the graph (progress keeps
		-- stacked passes apart), and the tracker is put back on its layer if it strayed after a long jump
		local lo, hi = max(legStart, self.progress - 1), min(target - 1, self.progress + FOLLOW_AHEAD)
		if lo <= hi then
			seg, d = Locate(route, px, py, self.pfloor, target, lo, hi, self.progress, nil, G, self.pz)
			if d <= FOLLOW_NEAR then
				if not SegNear(G, route, seg) then self:AnchorNode(G, route, seg, px, py, self.pfloor) end
			else
				seg = nil
			end
		end
	end
	if not seg then
		seg, d = Locate(route, px, py, self.pfloor, target, legStart, target - 1, self.progress, near, near, self.pz)
	end
	-- a leg that starts with a teleport or ride (gunship, wing portal): until we arrive at
	-- the other end, the job is to take it
	local t = legStart   -- the leg may repeat its start point before the teleport
	while t < target - 1 and not route.teleAt[t] do
		local a, b = (t - 1) * 3, t * 3
		local qx, qy = p[b + 1] - p[a + 1], p[b + 2] - p[a + 2]
		if qx * qx + qy * qy > 64 then break end
		t = t + 1
	end
	if route.teleAt[t] and d > LEG_SNAP then
		local o = t * 3   -- destination point (t + 1)
		local ex, ey = p[o + 1] - px, p[o + 2] - py
		if sqrt(ex * ex + ey * ey) > LEG_SNAP then
			local so = (t - 1) * 3
			local sx, sy = p[so + 1] - px, p[so + 2] - py
			self.remaining = sqrt(sx * sx + sy * sy)
			self.navWp, self.navStep = t, 1
			return p[so + 1], p[so + 2], p[so + 3], self.remaining, boss, false,
				route.teleText and route.teleText[t] or true
		end
	end
	local onLeg = d <= LEG_SNAP
	self.followLeg = onLeg
	if onLeg then
		self.progress = seg
	else
		local dr
		seg, dr = Locate(route, px, py, self.pfloor, target, nil, nil, nil, near, near, self.pz)
		if dr == huge then seg = Locate(route, px, py, self.pfloor, target) end
	end
	-- a boss on patrol is met along its path once the player is near it, on its level, with nothing left to do on
	-- the way (Atal'alarion's statues ring the pit he walks below)
	if boss.patrol and (not self.pfloor or not boss.f or OnFloor(boss.f, self.pfloor))
		and not StepsBetween(route, seg, target) then
		local lx, ly, toPath = PatrolLead(boss, px, py)
		if toPath <= ON_PATROL then
			local ex, ey = lx - px, ly - py
			self.remaining = sqrt(ex * ex + ey * ey)
			return lx, ly, boss.f, self.remaining, boss, false, "Along Its Patrol"
		end
	end
	-- Standing at the boss: near it, and near the end of the leg too. A route can pass
	-- right over or under a boss on another floor (Shadowfang Keep's tower) on its way there.
	if dBoss < AT_BOSS then
		local left = 0
		if seg < target then
			local o = seg * 3   -- vertex seg + 1
			local ex, ey = p[o + 1] - px, p[o + 2] - py
			left = sqrt(ex * ex + ey * ey)
			for i = seg + 1, target - 1 do
				if route.teleAt[i] then left = huge break end
				local a, b = (i - 1) * 3, i * 3
				local qx, qy = p[b + 1] - p[a + 1], p[b + 2] - p[a + 2]
				left = left + sqrt(qx * qx + qy * qy)
				if left > 2 * AT_BOSS then break end
			end
		end
		if left <= 2 * AT_BOSS then
			self.remaining = dBoss
			-- something to do right by the boss (strike a gong, talk to an NPC) still shows
			return boss.x, boss.y, boss.f, dBoss, boss, true, NearHint(route, px, py, legStart, target)
		end
	end
	-- off the leg: back to it the way the graph walks, not along whatever part of the route is nearest in 2D
	if not onLeg and near then
		local x, y, f, dist, remain, join = self:WayBack(G, route, legStart, target, px, py, gnode)
		if x then
			self.remaining = remain
			self.navWp, self.navStep, self.wayBackOn = join, 1, true
			return x, y, f, dist, boss, false
		end
	end
	local wp, portal
	if seg < target then
		wp = seg + 1
		while wp < target do
			local dx, dy = p[(wp - 1) * 3 + 1] - px, p[(wp - 1) * 3 + 2] - py
			if sqrt(dx * dx + dy * dy) > ARRIVE or route.teleAt[wp] then break end
			wp = wp + 1
		end
		-- waypoints we've reached count as walked, so progress only moves forward
		if onLeg and wp - 1 > self.progress then self.progress = wp - 1 end
		-- next step is a teleport: head to the teleporter until we've been moved
		if route.teleAt[wp - 1] then
			local o = (wp - 1) * 3
			local dx, dy = p[o + 1] - px, p[o + 2] - py
			if sqrt(dx * dx + dy * dy) > TELE_ARRIVE then wp, portal = wp - 1, true end
		elseif route.teleAt[wp] then
			portal = true
		end
	else
		wp = seg
		while wp > target do
			local dx, dy = p[(wp - 1) * 3 + 1] - px, p[(wp - 1) * 3 + 2] - py
			if sqrt(dx * dx + dy * dy) > ARRIVE then break end
			wp = wp - 1
		end
	end
	local o = (wp - 1) * 3
	local x, y, f = p[o + 1], p[o + 2], p[o + 3]
	if wp == target then x, y, f = boss.x, boss.y, boss.f end
	local dx, dy = x - px, y - py
	-- remaining walking distance along the route to the boss (teleports count as 0)
	local remain = sqrt(dx * dx + dy * dy)
	local step = wp < target and 1 or -1
	local i = wp
	while i ~= target do
		local seg = step > 0 and i or i - 1
		if not route.teleAt[seg] then
			local a, b = (i - 1) * 3, (i - 1 + step) * 3
			local ex, ey = p[b + 1] - p[a + 1], p[b + 2] - p[a + 2]
			remain = remain + sqrt(ex * ex + ey * ey)
		end
		i = i + step
	end
	self.remaining = remain
	-- for the path views: the route vertex we're heading to, and which way the route runs
	self.navWp, self.navStep = wp, seg < target and 1 or -1
	-- following an escort's own path (Thrall's): the arrow says so (Arrow.lua)
	self.escorting = seg < target and EscortAt(route, wp) or nil
	if portal then
		-- the teleport starts at the waypoint we're heading to; some have their own hint
		portal = route.teleText and route.teleText[wp] or true
	else
		-- a drop or an NPC to talk to at the next waypoint, or one we're at: also one the
		-- waypoints skipped past because they're bunched up (out to a cage and straight back)
		portal = route.hints and route.hints[wp] or NearHint(route, px, py, math.min(seg, wp), math.max(seg, wp))
	end
	local dist = sqrt(dx * dx + dy * dy)
	-- on an ordinary stretch, aim down the path rather than at the next corner
	if not portal and seg < target and wp < target then
		x, y = Ahead(route, seg, px, py, target, LOOKAHEAD)
		portal = HintAhead(route, px, py, wp, target)
		self.hintEarly = portal ~= nil
	else
		self.hintEarly = false
	end
	return x, y, f, dist, boss, wp == target, portal
end
