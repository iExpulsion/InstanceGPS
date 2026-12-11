-- The Oculus's Centrifuge Constructs as a collect step that counts down: "Centrifuge Constructs: n Remaining" leads
-- to the construct near the player, a kill marks the open one nearest within 60 yd (killed at range from a drake,
-- past the usual 20), and none remaining leads on to Varos
local DN = NS.DN
MOCK.now = 1000000
MOCK.Fire("ADDON_LOADED", "InstanceGPS")
local inst = NS.Instances[578]
local c = inst.collect[1]
local varos = inst.bosses[c.boss]
MOCK.inInstance, MOCK.itype, MOCK.instName, MOCK.mapFile = true, inst.type, inst.name, inst.file
local p = inst.routes[1].path

local function standAt(x, y, f)
	MOCK.level = DN.FirstFloor(f) or 0
	MOCK.mx, MOCK.my = DN:WorldToMap(inst, MOCK.level, x, y)
	MOCK.Tick(0.2)
end
local function construct(k) return c.pts[k * 3 - 2], c.pts[k * 3 - 1], c.pts[k * 3] end
local function remaining(n)
	MOCK.worldStates = { ("Centrifuge Constructs: %d Remaining"):format(n) }
	MOCK.Fire("UPDATE_WORLD_STATES")
	MOCK.Tick(0.2)
end

standAt(p[1], p[2], p[3])
MOCK.Fire("PLAYER_LOGIN")
MOCK.Fire("PLAYER_ENTERING_WORLD"); MOCK.Tick(0.2)
for _, bi in ipairs(inst.routes[1].order) do
	if inst.bosses[bi] == varos then break end
	DN:MarkKilled(inst.bosses[bi], "manual")
end
MOCK.Tick(0.2)
print("varos next:", DN:NextBoss() == varos)

-- Drakos down: ten remaining, the arrow leads to a construct
remaining(10)
print("construct step:", DN.wp.boss.step == true and DN.wp.boss.name == "Centrifuge Construct"
	and DN.run.collect[1].count == 0)

-- 30 yd off the first construct (the next nearest is 60 off): it's the one led to, and a kill marks it though the
-- player isn't beside it
local x, y, f = construct(1)
standAt(x, y - 30, f)
print("nearest construct:", DN.wp.boss.point == 1 and math.abs(DN.py - (y - 30)) < 1)
remaining(9)
print("killed at range:", DN.run.collect[1].done[1] == true and DN.run.collect[1].count == 1
	and DN.wp.boss.point ~= 1)

-- the other nine: on to Varos
for k = 2, 10 do
	standAt(construct(k))
	remaining(10 - k)
end
print("on to Varos:", DN.wp.boss == varos and DN.run.collect[1].count == 10)
print("collect oculus test done")
