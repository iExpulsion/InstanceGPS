-- Blackrock Depths' Shadowforge Lock gate: the whole city half (Angerforge onward) behind one lock, opened by an
-- item, by Lockpicking 250, or by an item a module adds (Synastria's Ancient Skeleton Key). Covers the skip route,
-- the tooltip, the skill check, the module's item, the group rule, and no garbage from the skill check.
-- Run with DN_MODULES=fixtures/override_brd_gate.lua.
local DN = NS.DN
MOCK.now = 1000000
MOCK.Fire("ADDON_LOADED", "InstanceGPS")
local inst = NS.Instances[230]
MOCK.inInstance, MOCK.itype, MOCK.instName, MOCK.mapFile = true, inst.type, inst.name, inst.file
local p = inst.routes[1].path
MOCK.level = DN.FirstFloor(p[3]) or 0
MOCK.mx, MOCK.my = DN:WorldToMap(inst, MOCK.level, p[1], p[2])
MOCK.Fire("PLAYER_LOGIN")

local function boss(name)
	for _, b in ipairs(inst.bosses) do if b.name == name then return b end end
end
local angerforge, magmus, incendius = boss("General Angerforge"), boss("Magmus"), boss("Lord Incendius")
local function onRoute(b)
	for _, bi in ipairs(DN:ActiveRoute().order) do
		if inst.bosses[bi] == b then return true end
	end
	return false
end

-- solo, no key, no Lockpicking (the turned-in quests answered: no fetch route to fall into)
MOCK.Fire("PLAYER_ENTERING_WORLD")
MOCK.Fire("QUEST_QUERY_COMPLETE"); MOCK.Tick(0.2)

-- the build ships the gate on all ten city bosses, a have and a skip route, and no fetch route
local gated, states = 0, {}
for _, b in ipairs(inst.bosses) do
	if b.gate and b.gate.name == "General Angerforge" then gated = gated + 1 end
end
for _, r in ipairs(inst.allRoutes) do
	if r.gate and not r.shortcut then states[r.gate] = (states[r.gate] or 0) + 1 end
end
print("data:", gated == 10 and states.have == 1 and states.skip == 1 and states.fetch == nil
	and angerforge.gate.skill.name == "Lockpicking" and angerforge.gate.skill.rank == 250)

-- the module's item joined the base ones
local added = false
for _, id in ipairs(angerforge.gate.items) do if id == 60246 then added = true end end
print("module item:", added)

-- so the city half is left off
print("skip:", DN.inst == inst and DN.gateState == "skip" and onRoute(incendius) and not onRoute(angerforge)
	and not onRoute(magmus))

-- the tracker lists a city boss apart, saying what the lock takes
local lines = {}
GameTooltip.AddLine = function(_, text) lines[#lines + 1] = text end
local row
for _, fr in ipairs(MOCK.all) do
	if fr.boss == magmus and fr.shown and fr.scripts.OnEnter then row = fr end
end
if row then row.scripts.OnEnter(row) end
local said, left = false, false
for _, t in ipairs(lines) do
	if t == magmus.gate.text then said = true end
	if t == "Left off the route until you can open the lock." then left = true end
end
print("tooltip:", row ~= nil and said and left)

-- Lockpicking under 250 isn't enough; 250 opens it
MOCK.skills = { { "Lockpicking", 200 } }
MOCK.Fire("SKILL_LINES_CHANGED"); MOCK.Tick(0.2)
local low = DN.gateState == "skip"
MOCK.skills = { { "Lockpicking", 250 } }
MOCK.Fire("SKILL_LINES_CHANGED"); MOCK.Tick(0.2)
print("lockpicking:", low and DN.gateState == "have" and onRoute(angerforge) and onRoute(magmus))

-- the module's key alone opens it too
MOCK.skills = {}
MOCK.Fire("SKILL_LINES_CHANGED"); MOCK.Tick(0.2)
local back = DN.gateState == "skip"
MOCK.bags[60246] = 1
MOCK.Fire("BAG_UPDATE", 0); MOCK.Tick(0.2)
print("module key:", back and DN.gateState == "have")
MOCK.bags[60246] = nil
MOCK.Fire("BAG_UPDATE", 0); MOCK.Tick(0.2)

-- in a group someone else may open it
MOCK.party = 2
MOCK.Fire("PARTY_MEMBERS_CHANGED"); MOCK.Tick(0.2)
print("group:", DN.gateState == "have" and onRoute(magmus))
MOCK.party = nil
MOCK.Fire("PARTY_MEMBERS_CHANGED"); MOCK.Tick(0.2)

-- checking the skill list on every bag update makes no garbage
MOCK.skills = { { "Herbalism", 300 }, { "Lockpicking", 100 } }
MOCK.lean = true
collectgarbage("collect")
collectgarbage("stop")
for _ = 1, 10 do DN.gateDirty = true; DN:CheckGate() end
local start = collectgarbage("count")
for _ = 1, 500 do
	MOCK.Fire("BAG_UPDATE", 0)
	DN.gateDirty = false
	DN:CheckGate()
end
local made = collectgarbage("count") - start
collectgarbage("restart")
print("skill check garbage-free:", made < 1, ("%.1f KB"):format(made))
print("brdgate test done")
