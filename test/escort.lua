-- The arrow's escort line: off the escort's path (the walk from Drake to Thrall's cell) it says nothing of the
-- escort, and along Thrall's own path (Old Hillsbrad's Epoch Hunter leg) it says "Escorting Thrall" where no hint is up
local DN = NS.DN
MOCK.now = 1000000
MOCK.Fire("ADDON_LOADED", "InstanceGPS")
local inst = NS.Instances[560]
MOCK.inInstance, MOCK.itype, MOCK.instName, MOCK.mapFile = true, inst.type, inst.name, inst.file
local route = inst.routes[1]
local p = route.path
MOCK.level = DN.FirstFloor(p[3]) or 0

local function standAt(v)
	MOCK.mx, MOCK.my = DN:WorldToMap(inst, MOCK.level, p[v * 3 - 2], p[v * 3 - 1])
	MOCK.Tick(0.2)
	DN.arrow.scripts.OnUpdate(DN.arrow, 0.05)
end

standAt(1)
MOCK.Fire("PLAYER_LOGIN")
MOCK.Fire("PLAYER_ENTERING_WORLD"); MOCK.Tick(0.2)
DN.arrow.shown = true

-- the escort stretches the build tagged: two of Thrall's (his cell to Skarloc, then on to the inn)
local e = route.escort
print("tagged:", e ~= nil and #e == 6 and e[3] == "Thrall" and e[6] == "Thrall")

-- Drake down: on the walk from his spot to Thrall's cell, before the escort starts, no escort line
DN:MarkKilled(inst.bosses[route.order[1]], "manual")
standAt(e[1] - 5)
print("off the escort:", DN.wp.boss == inst.bosses[route.order[2]] and DN.escorting == nil)

-- Skarloc down too: on the Epoch Hunter leg, midway along Thrall's ride, with no hint up
DN:MarkKilled(inst.bosses[route.order[2]], "manual")
local epoch = inst.bosses[route.order[3]]
local found
for v = e[4] + 5, e[5] - 5 do
	standAt(v)
	if DN.wp.boss == epoch and DN.wp.portal == nil then
		found = v
		break
	end
end
local hint = MOCK.fonts[DN.arrow][3].text or ""
print("escorting:", found ~= nil and DN.escorting == "Thrall" and hint == "Escorting Thrall")
print("escort test done")
