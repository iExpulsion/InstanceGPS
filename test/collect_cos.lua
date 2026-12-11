-- Culling of Stratholme's crates as a collect step: "Plagued Crates Revealed = n/5" leads to the crate near the
-- player, a revealed crate is marked and the next one is led to, the disruptor is on the arrow's button, and all
-- five lead on to Meathook
local DN = NS.DN
MOCK.now = 1000000
MOCK.Fire("ADDON_LOADED", "InstanceGPS")
local inst = NS.Instances[595]
local c = inst.collect[1]
local meathook = inst.bosses[c.boss]
MOCK.inInstance, MOCK.itype, MOCK.instName, MOCK.mapFile = true, inst.type, inst.name, inst.file
local p = inst.routes[1].path

local function standAt(x, y, f)
	MOCK.level = DN.FirstFloor(f) or 0
	MOCK.mx, MOCK.my = DN:WorldToMap(inst, MOCK.level, x, y)
	MOCK.Tick(0.2)
end
local function crate(k) return c.pts[k * 3 - 2], c.pts[k * 3 - 1], c.pts[k * 3] end
local function setCount(n)
	MOCK.worldStates = { ("Plagued Crates Revealed = %d/5"):format(n) }
	MOCK.Fire("UPDATE_WORLD_STATES")
	MOCK.Tick(0.2)
end

standAt(p[1], p[2], p[3])
MOCK.Fire("PLAYER_LOGIN")
MOCK.Fire("PLAYER_ENTERING_WORLD"); MOCK.Tick(0.2)
print("meathook first:", meathook.name == "Meathook" and DN.wp.boss == meathook)

-- Chromie spoken to: the line shows 0/5, the arrow leads to a crate
setCount(0)
print("crate step:", DN.wp.boss.step == true and DN.wp.boss.name == "Suspicious Grain Crate")

-- at the fourth crate: it's the one; the disruptor carried shows on the button
MOCK.bags[37888] = 1
local arrow = DN.arrow
arrow.GetRight = function() return 500 end
arrow.GetCenter = function() return 470, 300 end
arrow.shown = true
standAt(crate(4))
arrow.scripts.OnUpdate(arrow, 0.05)
local b = DN.itemButton
print("nearest crate:", DN.wp.boss.point == 4 and b.shown and b:GetAttribute("item") == "item:37888")

-- revealed: marked, on to another crate
setCount(1)
print("revealed:", DN.run.collect[1].done[4] == true and DN.wp.boss.step == true and DN.wp.boss.point ~= 4)

-- the other four: on to Meathook
for _, k in ipairs({ 1, 2, 3, 5 }) do
	standAt(crate(k))
	setCount(DN.run.collect[1].count + 1)
end
print("on to Meathook:", DN.wp.boss == meathook and DN.run.collect[1].count == 5)
print("collect cos test done")
