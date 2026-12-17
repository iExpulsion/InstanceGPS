-- The dungeon map overlay: boss rings in RouteUtils' looks by state (next, numbered, killed), the current leg's
-- dots bright and later legs faint, where the rings are for other addons (API.BossMarks), nothing drawn with the
-- overlay option off, and each of Karazhan's stacked floors showing only its own part of the route
local DN, R = NS.DN, NS.Route
MOCK.now = 1000000
MOCK.Fire("ADDON_LOADED", "InstanceGPS")
local inst = NS.Instances[36]
MOCK.inInstance, MOCK.itype, MOCK.instName, MOCK.mapFile = true, inst.type, inst.name, inst.file
local p = inst.routes[1].path
MOCK.level = DN.FirstFloor(p[3]) or 0
MOCK.mx, MOCK.my = DN:WorldToMap(inst, MOCK.level, p[1], p[2])
MOCK.Fire("ZONE_CHANGED_NEW_AREA"); MOCK.Tick(1.2)
WorldMapFrame.shown = true

local function rings()
	local out = {}
	for _, r in ipairs(DN.mapStops.rings) do
		if r.shown then out[r.state] = (out[r.state] or 0) + 1 end
	end
	return out
end
local function dots()
	local bright, faint = 0, 0
	for _, t in ipairs(MOCK.created[DN.mapPath.frame] or {}) do
		if t.shown and t.point then
			if t.w == R.LEG_DOT then bright = bright + 1 elseif t.w == R.LATER_DOT then faint = faint + 1 end
		end
	end
	return bright, faint
end

-- the first boss is next and gold; the others on the route are numbered
DN:RefreshMap()
local r = rings()
local bright, faint = dots()
print("next ring:", r.next == 1, "numbered rings:", (r.stop or 0) > 0)
print("leg bright, rest faint:", bright > 0 and faint > 0, bright, faint)

-- killing the first boss turns its ring green
DN:MarkKilled(DN:NextBoss())
MOCK.Tick(0.2)
DN:RefreshMap()
r = rings()
print("killed ring:", r.done == 1 and r.next == 1)

-- other addons read where the boss rings are (InstanceGPS.API.BossMarks): x and y as 0..1 of the map and the largest
-- ring's size, a ring each, for every boss on this level
local marks = { 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9 }
local n = InstanceGPS.API.BossMarks(marks)
local onLevel = 0
for _, b in ipairs(inst.bosses) do onLevel = onLevel + ((b.x and DN.OnFloor(b.f, MOCK.level)) and 1 or 0) end
local bx, by = DN:WorldToMap(inst, MOCK.level, inst.bosses[1].x, inst.bosses[1].y)
print("boss marks:", n == onLevel * 3 and #marks == n and marks[3] == R.STOP_LOOK.next[1]
	and (not DN.OnFloor(inst.bosses[1].f, MOCK.level) or (marks[1] == bx and marks[2] == by)))

-- the overlay option off draws nothing
DN.opt.mapOverlay = false
DN:RefreshMap()
r = rings()
bright, faint = dots()
print("option off:", next(r) == nil and bright == 0 and faint == 0)
print("no marks off:", InstanceGPS.API.BossMarks(marks) == 0 and marks[1] == nil)

-- Karazhan's floors are stacked, their map rectangles nested, and none of them is an overview: the leg to Attumen and
-- his ring show on Servant's Quarters (level 1) only, not on The Guest Chambers (level 4) or Master's Terrace (6)
DN.opt.mapOverlay = true
local kara = NS.Instances[532]
local kp = kara.routes[1].path
MOCK.inInstance, MOCK.itype, MOCK.instName, MOCK.mapFile = true, kara.type, kara.name, kara.file
MOCK.level = 1
MOCK.mx, MOCK.my = DN:WorldToMap(kara, 1, kp[1], kp[2])
MOCK.Fire("ZONE_CHANGED_NEW_AREA"); MOCK.Tick(1.2)
local function attumenRing()
	for _, ring in ipairs(DN.mapStops.rings) do
		if ring.shown and ring.boss == kara.bosses[1] then return true end
	end
	return false
end
local shownOn = {}
for _, level in ipairs({ 1, 4, 6 }) do
	MOCK.level = level
	DN:RefreshMap()
	bright = dots()
	shownOn[level] = bright > 0 or attumenRing()
end
print("karazhan levels:", DN.inst == kara and DN.OverviewLevels(kara) == 0 and shownOn[1] and not shownOn[4]
	and not shownOn[6], shownOn[1], shownOn[4], shownOn[6])

-- with no overview there, every route point is on one level, the path up the outside of the tower from the stables
-- (outside every building piece the game maps to a level) included
local multi = 0
for _, route in ipairs(kara.routes) do
	for i = 3, #route.path, 3 do
		local m = route.path[i]
		if m ~= 2 ^ DN.FirstFloor(m) then multi = multi + 1 end
	end
end
print("karazhan one level a point:", multi == 0, multi)
