-- The experimental Shortcut Routes option (Route page): off by default, the plain routes; on, each route with a twin
-- that drops off ledges swaps to it (Scholomance), with a drop hint on the way; off again, back to the plain one
local DN = NS.DN
MOCK.now = 1000000
MOCK.Fire("ADDON_LOADED", "InstanceGPS")
local inst = NS.Instances[289]
MOCK.inInstance, MOCK.itype, MOCK.instName, MOCK.mapFile = true, inst.type, inst.name, inst.file
local p = inst.routes[1].path
MOCK.level = DN.FirstFloor(p[3]) or 0
MOCK.mx, MOCK.my = DN:WorldToMap(inst, MOCK.level, p[1], p[2])
MOCK.Fire("PLAYER_LOGIN")
MOCK.Fire("PLAYER_ENTERING_WORLD"); MOCK.Tick(0.2)

local function hasDrop(route)
	for _, t in pairs(route.hints or {}) do
		if type(t) == "string" and t:find("^Drop down the ledge") then return true end
	end
	return false
end

-- off by default: the plain route, no drops
local plain = DN:ActiveRoute()
print("off by default:", DN.opt.shortcutRoutes == false and not plain.shortcut and not hasDrop(plain))

-- ticked on the Route page: the twin for the same gate state, shorter, with a drop on the way
DN:OpenOptions()
DN.Options.Open("route")
local check = DN.Options.Row("route", "Shortcut Routes (Experimental)").control
check.scripts.OnClick(check)
MOCK.Tick(0.2)
local twin = DN:ActiveRoute()
print("shortcut on:", DN.opt.shortcutRoutes == true and twin.shortcut == true and twin.gate == plain.gate
	and twin.length < plain.length and hasDrop(twin))

-- off again: back to the plain route
check.scripts.OnClick(check)
MOCK.Tick(0.2)
print("back to plain:", DN:ActiveRoute() == plain)
print("shortcut test done")
