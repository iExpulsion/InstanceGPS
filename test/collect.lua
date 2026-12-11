-- Collect steps (Old Hillsbrad's barrels, five pools of three spots with one barrel each): with no count line the
-- route leads as before; with "Incendiary Bombs Set = n/5" the arrow leads to the open spot near the player, a plant
-- (the bombs' use, or the count going up beside the player or a group member) marks its pool done, a spot stood at
-- and left is taken as empty, the step's own lines replace the route's barrel hints, the run keeps what's done, five
-- lead on to Lieutenant Drake, a count going down starts over, and the ticks make no garbage
local DN = NS.DN
MOCK.now = 1000000
MOCK.Fire("ADDON_LOADED", "InstanceGPS")
local inst = NS.Instances[560]
local c = inst.collect[1]
local drake = inst.bosses[c.boss]
MOCK.inInstance, MOCK.itype, MOCK.instName, MOCK.mapFile = true, inst.type, inst.name, inst.file
local p = inst.routes[1].path
MOCK.level = DN.FirstFloor(p[3]) or 0

local function standAt(x, y)
	MOCK.mx, MOCK.my = DN:WorldToMap(inst, MOCK.level, x, y)
	MOCK.Tick(0.2)
end
local function barrel(k) return c.pts[k * 3 - 2], c.pts[k * 3 - 1] end
local function setCount(n)
	MOCK.worldStates = { ("Incendiary Bombs Set = %d/5"):format(n) }
	MOCK.Fire("UPDATE_WORLD_STATES")
	MOCK.Tick(0.2)
end

standAt(p[1], p[2])
MOCK.Fire("PLAYER_LOGIN")
MOCK.Fire("PLAYER_ENTERING_WORLD"); MOCK.Tick(0.2)

-- no count line (before the event, or a client that doesn't show it): the route leads to Drake as before
print("no line, the route:", DN.wp.boss == drake)

-- a hint shows once its spot is within 50 yd walked along the route (Erozion's): at 40 yd before it, not at 80
local route = inst.routes[1]
local erozion
for k, t in pairs(route.hints) do
	if t:find("Erozion", 1, true) and (not erozion or k < erozion) then erozion = k end
end
local function before(k, yards)
	local i = k
	while i > 1 do
		local a, b = (i - 2) * 3, (i - 1) * 3
		local len = math.sqrt((p[b + 1] - p[a + 1]) ^ 2 + (p[b + 2] - p[a + 2]) ^ 2)
		if len >= yards then
			local t = yards / len
			return p[b + 1] + (p[a + 1] - p[b + 1]) * t, p[b + 2] + (p[a + 2] - p[b + 2]) * t
		end
		yards, i = yards - len, i - 1
	end
	return p[1], p[2]
end
standAt(before(erozion, 80))
local far = DN.wp.portal
standAt(before(erozion, 40))
print("hint ahead:", far ~= route.hints[erozion] and DN.wp.portal == route.hints[erozion])

-- the line at 0/5 from the start: the first barrel along the route, reached by following the route past Erozion
setCount(0)
local step = DN.wp.boss
print("step at the start:", step.step == true and step.name == "Barrel" and step.anchor > 10
	and DN.leg ~= nil and DN.leg.to == step.anchor)

-- the step's own line stands in for the route's barrel hints (one text at all five lodges)
local own = 0
for _ in pairs(step.ownSet) do own = own + 1 end
print("own hints:", own == 1 and step.note == c.hint and step.ownSet[c.hint] == true)

-- the spots: five pools of three (1-3, 4-6, ... 13-15), one barrel each
local function pool(k) return c.grp[k] end

-- standing by spot 5 (pool 2): it's the one to plant, whatever the route order
standAt(barrel(5))
print("nearest barrel:", DN.wp.boss.point == 5)

-- planted: marked, and its whole pool is done: the arrow moves on to another pool
setCount(1)
local st = DN.run.collect[1]
print("marked:", st.done[5] == true and st.count == 1 and DN.wp.boss.step == true and pool(DN.wp.boss.point) ~= 2)

-- a group member plants spot 2 (pool 1) while the player stands away from every spot: theirs is marked
standAt(2133, 216)
MOCK.party = 1
MOCK.unitPos = { party1 = { DN:WorldToMap(inst, MOCK.level, barrel(2)) } }
setCount(2)
print("group member's:", st.done[2] == true and st.count == 2)
MOCK.party, MOCK.unitPos = nil, nil

-- beside a spot in the south lodges, off the route (11, pool 4): that one, not the next on the route
standAt(barrel(11))
local south = DN.wp.boss.point == 11
setCount(3)
print("south barrel:", south and st.done[11] == true)

-- spot 13 (pool 5) stood at and left without a plant: taken as empty, so the arrow tries its pool's next spot
standAt(barrel(13))
local tried = DN.wp.boss.point == 13
standAt(barrel(14))
print("empty spot skipped:", tried and c.seen and c.seen[13] == true and DN.wp.boss.point == 14)

-- bombs used at spot 14: marked at once (pool 5 done), the arrow moves on before the count rises
MOCK.itemSpells[25853] = "Planting Incendiary Bomb"
MOCK.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Planting Incendiary Bomb", "")
MOCK.Tick(0.2)
print("marked when used:", st.done[14] == true and st.count == 3 and pool(DN.wp.boss.point) == 3)

-- on to spot 7 (pool 3), then the count rises: that confirms spot 14, spot 7 stays open
standAt(barrel(7))
setCount(4)
print("rise confirms it:", st.done[14] == true and not st.done[7] and st.count == 4)

-- standing at spot 7, still open: it's the one ("Here")
print("last one:", DN.wp.boss.step == true and DN.wp.boss.point == 7 and DN.wp.atBoss == true)

-- the arrow points at a targeted spot 8 yd off rather than showing "Here" (only within 3 yd)
local arrow = DN.arrow
local here, pointed
local Here, Point = arrow.Here, arrow.Point
arrow.Here = function() here = true end
arrow.Point = function() pointed = true end
local bx, by = barrel(7)
standAt(bx + 8, by)
here, pointed = false, false
arrow.scripts.OnUpdate(arrow, 0.05)
local aimed = pointed and not here and DN.wp.boss.point == 7
standAt(bx + 1, by)
here, pointed = false, false
arrow.scripts.OnUpdate(arrow, 0.05)
print("points until close:", aimed and here and not pointed)
arrow.Here, arrow.Point = Here, Point

-- bombs used with no rise in the count within 10 sec (missed the barrel): spot 7 is open again
MOCK.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Planting Incendiary Bomb", "")
MOCK.Tick(0.2)
local marked = st.done[7] == true
MOCK.now = MOCK.now + 11
MOCK.Tick(0.2)
print("unconfirmed undone:", marked and not st.done[7] and DN.wp.boss.point == 7)

-- the steady ticks while the step leads make no garbage
local function frames(n)
	for _ = 1, n do
		MOCK.Tick(0.05)
		arrow.scripts.OnUpdate(arrow, 0.05)
	end
end
frames(50)
MOCK.lean = true
collectgarbage("collect")
collectgarbage("stop")
frames(10)
local kb = collectgarbage("count")
frames(300)
local made = collectgarbage("count") - kb
collectgarbage("restart")
print("step ticks garbage-free:", made < 1, ("%.1f KB"):format(made))

-- the fifth: on to Lieutenant Drake
standAt(barrel(DN.wp.boss.point)); setCount(5)
print("on to Drake:", DN.wp.boss == drake)

-- the line gone (after the barrels the server stops sending it): still Drake, the run keeps its count
MOCK.worldStates = {}
MOCK.Fire("UPDATE_WORLD_STATES"); MOCK.Tick(0.2)
print("line gone:", DN.wp.boss == drake and st.count == 5)

-- done: standing at a barrel the route visits, its hint is left out (nothing more to plant)
standAt(barrel(1))
arrow.scripts.OnUpdate(arrow, 0.05)
local hintText = MOCK.fonts[arrow][3].text or ""
print("barrel hint gone:", DN.wp.portal == c.hint and not hintText:find("incendiary", 1, true))

-- a count going down (the instance reset): the marks start over
setCount(0)
print("reset:", st.count == 0 and next(st.done) == nil and DN.wp.boss.step == true)
print("collect test done")
