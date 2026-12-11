-- InstanceGPS alongside QuestGPS (run with DN_BEFORE=fixtures/questgps_mock.lua): the boss tracker steps aside for
-- a card on QuestGPS's tracker; quest objectives near the route become stops the arrow leads to before the next
-- boss, with rings on the map; skipping one, finishing one and the options that turn both parts off; and the
-- arrow only inside the instance, where QuestGPS's has no position.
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

-- an objective just off the route between the first and second boss, a turn-in by the entrance, and one too far
-- from the route to lead to
local mid = math.floor((route.stops[1] + route.stops[2]) / 2)
local mx, my = vertex(mid)
local sx, sy = vertex(1)
-- (heights 0: unknown, as for data a QuestGPS module added)
QuestGPS.objectives[MAP] = {
	{ id = "214:1", qid = 214, index = 1, title = "Red Silk Bandanas", text = "Red Silk Bandana: 0/10", kind = "objective",
		points = { mx + 500, my + 500, mx + 8, my + 6 }, heights = { 0, 0 } },
	{ id = "166:0", qid = 166, index = 0, title = "The Defias Brotherhood", text = "Turn In The Defias Brotherhood",
		kind = "turnin", points = { sx + 5, sy }, heights = { 0 }, where = "Gryan Stoutmantle" },
	{ id = "373:1", qid = 373, index = 1, title = "The Unsent Letter", text = "Letter: 0/1", kind = "objective",
		points = { sx + 900, sy + 900 }, heights = { 0 } },
}

MOCK.inInstance, MOCK.itype, MOCK.instName, MOCK.mapFile = true, inst.type, inst.name, inst.file
place(vertex(1))
MOCK.Fire("ZONE_CHANGED_NEW_AREA")
place(vertex(2))

-- one card on QuestGPS's tracker in place of the boss tracker
local card = QuestGPS.Card()
print("card:", #QuestGPS.cards == 1 and card ~= nil and not DN.tracker.shown and card.where:find("Boss 1 of") ~= nil
	and type(card.menu) == "function")

-- the two objectives near the route are stops, in route order; the far one isn't
local stops = DN.questStops
print("quest stops:", #stops == 2 and stops[1].kind == "turnin" and stops[2].name == "Red Silk Bandana: 0/10"
	and stops[2].x == mx + 8)

-- the turn-in by the entrance comes before the first boss: the arrow and the card lead there
print("turn-in first:", DN.wp.boss == stops[1] and card.title == "Turn In The Defias Brotherhood"
	and InstanceGPSArrow.title.text == "Turn In The Defias Brotherhood")

-- the card names who's there in place of the instance, with the run's progress after it
print("card where:", card.where:find("^Gryan Stoutmantle  ·  Boss 1 of %d+$") ~= nil)

-- QuestGPS's route card leaves the stops on the route to the card: the turn-in and the bandanas, not the far letter
local covered = QuestGPS.covers ~= nil and QuestGPS.covers("166:0") and QuestGPS.covers("214:1")
	and not QuestGPS.covers("373:1")

-- skipping it moves the arrow on to the first boss; the card's menu offers the skip while it's the target
local changedBefore = QuestGPS.stopsChanged
local skip
for _, item in ipairs(card.menu()) do if item.text == "Skip This Quest Stop" then skip = item end end
skip.action()
MOCK.Tick(0.2)
local first = DN:NextBoss()
print("skipped:", DN.wp.boss == first and DN:QuestSkipped(stops[1]))
-- ...and a skipped stop goes back to QuestGPS's route card, which is told to redraw
print("covers:", covered and not QuestGPS.covers("166:0") and QuestGPS.stopsChanged > changedBefore)

-- with the first boss down, the objective on the way to the second comes next, with a gold ring on the map
DN:MarkKilled(first)
MOCK.Tick(0.2)
local objective = DN.questStops[2]
WorldMapFrame.shown = true
MOCK.level = DN.FirstFloor(objective.f) or 0
DN:RefreshMap()
local ring
for _, r in ipairs(DN.mapStops.rings) do if r.shown and r.quest == objective then ring = r end end
print("objective next:", DN.wp.boss == objective and ring ~= nil and ring.state == "next" and ring.num.text == "!")
WorldMapFrame.shown = false

-- standing at it, the arrow says so
place(objective.x, objective.y, objective.f)
print("arrived:", DN.wp.boss == objective and DN.wp.atBoss == true)
-- ...and points down at the player, bobbing, rather than at a spot underfoot
local bobbed, here = false, InstanceGPSArrow.Here
InstanceGPSArrow.Here = function(self) bobbed = true return here(self) end
MOCK.Tick(0.2)
InstanceGPSArrow.Here = here
print("points down:", bobbed)

-- a skip stays with the objective as its count goes up: stops are keyed on QuestGPS's id, not the text
local bandanas = QuestGPS.objectives[MAP][1]
DN:SkipQuest(objective)
bandanas.text = "Red Silk Bandana: 3/10"
QuestGPS.Fire("QGPS_STATE_CHANGED")
MOCK.Tick(0.2)
local counted = DN.questStops[2]
print("skip kept:", counted.name == "Red Silk Bandana: 3/10" and DN:QuestSkipped(counted) and DN.wp.boss ~= counted)
DN:SkipQuest(counted)

-- finished in QuestGPS, it drops off and the arrow goes on to the second boss
QuestGPS.objectives[MAP] = { QuestGPS.objectives[MAP][2] }
QuestGPS.Fire("QGPS_STATE_CHANGED")
MOCK.Tick(0.2)
print("finished:", #DN.questStops == 1 and DN.wp.boss == DN:NextBoss() and not DN.wp.boss.quest)

-- a spawn's height picks its map level: one by Gilnid, down on the second level, is on that level whatever
-- the route nearby says; without a height it takes the route's level
local gilnid = inst.bosses[3]
table.insert(QuestGPS.objectives[MAP], { id = "168:1", qid = 168, index = 1, title = "Collecting Memories",
	text = "Miners' Union Card: 0/4", kind = "objective", points = { gilnid.x + 3, gilnid.y }, heights = { 19 } })
QuestGPS.Fire("QGPS_STATE_CHANGED")
local cards
for _, q in ipairs(DN.questStops) do if q.qid == 168 then cards = q end end
local turnin = DN.questStops[1]
print("levels:", cards ~= nil and DN.OnFloor(cards.f, 2) and not DN.OnFloor(cards.f, 1)
	and turnin.f == p[turnin.anchor * 3])
table.remove(QuestGPS.objectives[MAP])
QuestGPS.Fire("QGPS_STATE_CHANGED")

-- the card redraws only QuestGPS's cards when it changes, not on every tick, and never the whole tracker
local before, beforeFull = QuestGPS.cardRefreshes, QuestGPS.refreshes
MOCK.Tick(1.1)
MOCK.Tick(1.1)
print("card refreshes:", QuestGPS.cardRefreshes - before <= 1 and QuestGPS.refreshes == beforeFull)

-- QuestGPS hiding its tracker in dungeons, or the option off, brings InstanceGPS's own back
QuestGPS.trackerInDungeon = false
DN:RefreshTracker()
local hidden = DN.tracker.shown and QuestGPS.Card() == nil
QuestGPS.trackerInDungeon = true
DN.opt.questTracker = false
DN:RefreshTracker()
print("own tracker back:", hidden and DN.tracker.shown and QuestGPS.Card() == nil)
DN.opt.questTracker = true

-- the quest stops option off leaves only the bosses
DN.opt.questStops = false
DN:UpdateQuestStops()
MOCK.Tick(0.2)
print("stops off:", #DN.questStops == 0)

-- inside, InstanceGPS's arrow leading claims the guide: QuestGPS's arrow steps aside
local claimed = QuestGPS.guide ~= nil and QuestGPS.guide() == true

-- outside, at the instance's door, InstanceGPS's arrow is gone: QuestGPS's leads there
MOCK.inInstance = false
MOCK.Fire("ZONE_CHANGED_NEW_AREA")
MOCK.Tick(0.2)
print("outside:", DN.inst == nil and not DN.arrow.shown and QuestGPS.Card() == nil)
print("guide claimed inside, released outside:", claimed and QuestGPS.guide() == false)
print("questgps test done")
