-- Quests Only (run with DN_BEFORE=fixtures/questgps_mock.lua): a run QuestGPS's route leads into, solo, ends at the
-- last quest stop on the route. The mode is decided on entering and kept by the run; the card counts quests and says
-- what comes next; bosses past the end aren't targets; with nothing left the card says "Quests Done Here" and the
-- arrow is idle; the menu switches to Full Clear and back; an objective off the route keeps the bosses as targets.
local DN = NS.DN
MOCK.now = 1000000
MOCK.Fire("ADDON_LOADED", "InstanceGPS")
local MAP = 36   -- Deadmines
local inst = NS.Instances[MAP]
local route = inst.routes[1]
local p = route.path
local function vertex(i) return p[i * 3 - 2], p[i * 3 - 1], p[i * 3] end
local function place(x, y, f)
	MOCK.level = DN.FirstFloor(f) or 0
	MOCK.mx, MOCK.my = DN:WorldToMap(inst, MOCK.level, x, y)
	MOCK.Tick(0.2)
end
local function enter()
	MOCK.inInstance, MOCK.itype, MOCK.instName, MOCK.mapFile = true, inst.type, inst.name, inst.file
	place(vertex(1))
	MOCK.Fire("ZONE_CHANGED_NEW_AREA")
	place(vertex(2))
end
local function leave()
	MOCK.inInstance = false
	MOCK.Fire("ZONE_CHANGED_NEW_AREA")
	MOCK.Tick(0.2)
end

-- one objective just off the route between the second and third boss
local mid = math.floor((route.stops[2] + route.stops[3]) / 2)
local mx, my = vertex(mid)
QuestGPS.objectives[MAP] = {
	{ id = "168:1", qid = 168, index = 1, title = "Collecting Memories", text = "Miners' Union Card: 0/4",
		kind = "objective", points = { mx + 6, my + 4 }, heights = { 0 }, where = "Defias Miner" },
}

-- entering on its own, the run is a Full Clear
enter()
print("own run full:", DN.run.mode == "full" and not DN:QuestsOnly())
leave()

-- a new run entered grouped, with the route leading in, is still a Full Clear
QuestGPS.leadsInto = MAP
DN.char.runs[MAP] = nil
MOCK.party = 1
enter()
print("grouped full:", DN.run.mode == "full")
MOCK.party = 0
leave()

-- a new run entered solo with the route leading in: Quests Only, kept by the run even once the route no longer
-- leads here
DN.char.runs[MAP] = nil
enter()
local auto = DN.run.mode == "quests" and DN:QuestsLimit()
QuestGPS.leadsInto = nil
leave()
enter()
print("solo quests only, kept:", auto and DN.run.mode == "quests")

-- the first boss is still led to (the stop is past it), and the card counts the quest and names the next boss
local first = DN:NextBoss()
local card = QuestGPS.Card()
print("boss on the way:", DN:NextTarget() == first and card.where == inst.name .. ", 1 Quest Left")

-- the bosses after the stop aren't needed: the tracker's rows and the map leave them out
print("past bosses:", not DN:PastQuests(route, 2) and DN:PastQuests(route, 3) and DN:PastQuests(route, #route.order))

-- with the first two bosses down, the stop is next, the card naming who's there and "Then Leave"
DN:MarkKilled(first)
DN:MarkKilled(DN:NextBoss())
MOCK.Tick(0.2)
local stop = DN.questStops[1]
card = QuestGPS.Card()
print("stop next:", DN.wp.boss == stop and card.title == "Miners' Union Card: 0/4"
	and card.where == "Defias Miner  ·  1 Quest Left" and card.later == "Then Leave")

-- done in QuestGPS: no target, the arrow idle with "Quests Done Here", the card saying so with the bosses down
QuestGPS.objectives[MAP] = {}
QuestGPS.Fire()
MOCK.Tick(0.2)
card = QuestGPS.Card()
print("quests done:", DN:QuestsDone() and DN:NextTarget() == nil and DN.wp.x == nil
	and InstanceGPSArrow.title.text == "Quests Done Here" and card.title == "Quests Done Here"
	and card.where:find("2 of %d+ Bosses Down$") ~= nil and card.right == "" and card.later == "")

-- with nothing left, the core's tick makes no garbage (after a warm-up), as garbage_ticks.lua holds it on a route
MOCK.lean = true
local made
for _ = 1, 2 do
	for _ = 1, 50 do MOCK.now = MOCK.now + 0.1 DN.scripts.OnUpdate(DN, 0.1) end
	collectgarbage("collect")
	collectgarbage("stop")
	local before = collectgarbage("count")
	for _ = 1, 600 do MOCK.now = MOCK.now + 0.1 DN.scripts.OnUpdate(DN, 0.1) end
	made = math.min(made or math.huge, collectgarbage("count") - before)
	collectgarbage("restart")
end
MOCK.lean = false
print("done ticks garbage:", made == 0, ("%.2f KB"):format(made))

-- Full Clear from the card's menu brings the next boss back; Quests Only from it ends the run again
local function pick(text)
	for _, item in ipairs(QuestGPS.Card().menu()) do
		if item.text == text and not item.disabled then item.action() return true end
	end
	return false
end
local full = pick("Full Clear")
MOCK.Tick(0.2)
local bossBack = DN.run.mode == "full" and DN:NextTarget() == DN:NextBoss() and DN:NextBoss() ~= nil
local back = pick("Quests Only")
MOCK.Tick(0.2)
print("menu switch:", full and bossBack and back and DN:QuestsDone() and not pick("Quests Only"))

-- a stop that comes up later opens the run again
QuestGPS.objectives[MAP] = {
	{ id = "168:1", qid = 168, index = 1, title = "Collecting Memories", text = "Miners' Union Card: 3/4",
		kind = "objective", points = { mx + 6, my + 4 }, heights = { 0 } },
}
QuestGPS.Fire()
MOCK.Tick(0.2)
print("reopened:", not DN:QuestsDone() and DN.wp.boss == DN.questStops[1])

-- an objective QuestGPS has in here that's off the route keeps the bosses as targets, so the player still gets there
QuestGPS.objectives[MAP] = {
	{ id = "373:1", qid = 373, index = 1, title = "The Unsent Letter", text = "Letter: 0/1", kind = "objective",
		points = { mx + 900, my + 900 }, heights = { 0 } },
}
QuestGPS.Fire()
MOCK.Tick(0.2)
print("off route keeps bosses:", DN.questsUnplaced == 1 and not DN:QuestsLimit() and DN:NextTarget() == DN:NextBoss())
print("questsonly test done")
