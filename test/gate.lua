-- Gated bosses (Kirtonos the Herald in Scholomance, who needs the Blood of Innocents): the route variant picked from
-- the bags, the turned-in quests and the group; the swap when the Blood drops mid-run; the tracker tooltip; and no
-- garbage from bag update storms
local DN = NS.DN
MOCK.now = 1000000
MOCK.Fire("ADDON_LOADED", "InstanceGPS")
local inst = NS.Instances[289]
MOCK.inInstance, MOCK.itype, MOCK.instName, MOCK.mapFile = true, inst.type, inst.name, inst.file
local p = inst.routes[1].path
MOCK.level = DN.FirstFloor(p[3]) or 0
MOCK.mx, MOCK.my = DN:WorldToMap(inst, MOCK.level, p[1], p[2])
MOCK.Fire("PLAYER_LOGIN")

local kirtonos, jandice, rattlegore
for _, b in ipairs(inst.bosses) do
	if b.name == "Kirtonos the Herald" then kirtonos = b end
	if b.name == "Jandice Barov" then jandice = b end
	if b.name == "Rattlegore" then rattlegore = b end
end
local BLOOD, QUEST = 13523, 5384

local function onRoute(b)
	for _, bi in ipairs(DN:ActiveRoute().order) do
		if inst.bosses[bi] == b then return true end
	end
	return false
end
local function before(a, b)
	local ia, ib
	for k, bi in ipairs(DN:ActiveRoute().order) do
		if inst.bosses[bi] == a then ia = k end
		if inst.bosses[bi] == b then ib = k end
	end
	return ia ~= nil and ib ~= nil and ia < ib
end

-- the build ships one gate with three variants (beside their shortcut twins)
local plain = 0
for _, r in ipairs(inst.routes) do
	if not r.shortcut then plain = plain + 1 end
end
print("data:", kirtonos.gate ~= nil and kirtonos.gate.items[1] == BLOOD and kirtonos.gate.done[1] == QUEST
	and plain == 3)

-- solo, no Blood, quest not done: Kirtonos left off, the turned-in quests asked for on entry
MOCK.Fire("PLAYER_ENTERING_WORLD"); MOCK.Tick(0.2)
print("skip:", DN.inst == inst and DN.gateState == "skip" and #inst.routes == 1 and not onRoute(kirtonos)
	and MOCK.queried == 1)

-- the tracker lists him apart, and his tooltip says what he needs
local lines = {}
GameTooltip.AddLine = function(_, text) lines[#lines + 1] = text end
local row
for _, fr in ipairs(MOCK.all) do
	if fr.boss == kirtonos and fr.shown and fr.scripts.OnEnter then row = fr end
end
if row then row.scripts.OnEnter(row) end
local said, left = false, false
for _, t in ipairs(lines) do
	if t == kirtonos.gate.text then said = true end
	if t == "Left off the route until you carry one." then left = true end
end
print("tooltip:", row ~= nil and said and left)

-- the quest turned in (the server's answer arrives): Jandice first, to drop the Blood
MOCK.questsDone[QUEST] = true
MOCK.Fire("QUEST_QUERY_COMPLETE"); MOCK.Tick(0.2)
print("fetch:", DN.gateState == "fetch" and onRoute(kirtonos) and before(jandice, kirtonos))

-- mid-run: Rattlegore and Jandice dead, the Blood looted: Kirtonos is next, the kills kept
DN:MarkKilled(rattlegore); DN:MarkKilled(jandice)
MOCK.bags[BLOOD] = 1
MOCK.Fire("BAG_UPDATE", 0); MOCK.Fire("BAG_UPDATE", 1); MOCK.Tick(0.2)
print("have:", DN.gateState == "have" and DN:NextBoss() == kirtonos and DN:IsKilled(jandice) and DN:IsKilled(rattlegore))

-- carrying the Blood, the tooltip doesn't nag
wipe(lines)
if row then row.scripts.OnEnter(row) end
local nag = false
for _, t in ipairs(lines) do if t == kirtonos.gate.text then nag = true end end
print("carried, no note:", not nag)

-- used on the brazier, on a character without the quest (turned-in quests never go back, so the answer is reset):
-- back to skip solo, but in a group someone else may carry one
MOCK.bags[BLOOD] = nil
MOCK.questsDone[QUEST] = nil
DN.questsDone = nil
MOCK.Fire("QUEST_QUERY_COMPLETE")
MOCK.Fire("BAG_UPDATE", 0); MOCK.Tick(0.2)
local solo = DN.gateState == "skip" and not onRoute(kirtonos)
MOCK.party = 2
MOCK.Fire("PARTY_MEMBERS_CHANGED"); MOCK.Tick(0.2)
print("group keeps him:", solo and DN.gateState == "have" and onRoute(kirtonos))
MOCK.party = nil
MOCK.Fire("PARTY_MEMBERS_CHANGED"); MOCK.Tick(0.2)

-- bag updates that change nothing make no garbage
for _ = 1, 20 do MOCK.Fire("BAG_UPDATE", 0); MOCK.Tick(0.2) end
MOCK.lean = true
collectgarbage("collect")
collectgarbage("stop")
for _ = 1, 10 do MOCK.Fire("BAG_UPDATE", 0); DN.gateDirty = true; DN:CheckGate() end
local start = collectgarbage("count")
for _ = 1, 500 do
	MOCK.Fire("BAG_UPDATE", 0)
	DN.gateDirty = false
	DN:CheckGate()
end
local made = collectgarbage("count") - start
collectgarbage("restart")
print("bag updates garbage-free:", made < 1, ("%.1f KB"):format(made))
print("gate test done")
