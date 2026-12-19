# InstanceGPS

![InstanceGPS: every boss, the shortest way there](docs/images/promo.svg)

A dungeon and raid helper for WoW 3.3.5a, built on AzerothCore's data. InstanceGPS guides you through every Classic, Burning Crusade and Wrath of the Lich King dungeon and raid along the shortest route that visits every boss. It also tracks your boss kills and times your run.

Type `/igps` for the tracker and `/igps help` for every command.

![Heading for Gluth in Naxxramas: the arrow, HUD and 3D path view with a hint, the route on the minimap and the boss tracker](docs/images/hero.png)

## Installing

1. Download `InstanceGPS-<version>.zip` from the [latest release](../../releases/latest) and extract it into `World of Warcraft\Interface\AddOns`. You should end up with `Interface\AddOns\InstanceGPS\InstanceGPS.toc`.
2. Restart the game, or `/reload` if you're already logged in.

### Recommended: A Dungeon Map Patch

The 3.3.5 client has no maps for Classic and Burning Crusade instances, and without a map the game doesn't tell addons where you are inside them. Install one of these to get the arrow and the path views there:

- **[WoW Dungeon Maps (WDM)](https://github.com/Trimitor/WDM-addons):** put `patch-enUS-M.MPQ` (or your language's version) in `Data\enUS`. WDM's own addon is only needed for its optional Caverns & Mines add-on.
- **[Project Reforged](https://projectreforged.github.io/wotlk/downloads/):** its optional Patch-M (Maps & Loading Screens) includes the same maps.

Without a map patch, everything works in Wrath instances. In Classic and Burning Crusade instances you still get the boss tracker, run timer and kill counts, and the arrow says it needs the map patch.

If your client has a patch that adds a `GetPlayerWorldPosition()` function (returning `x, y, z` and the map ID), InstanceGPS uses it: it then always knows which floor you're on, and the arrow works without a map patch too.

InstanceGPS doesn't need any other addons or libraries.

### Other Addons

With QuestGPS loaded too, the two work as one inside dungeons and raids:

- **One tracker.** The boss tracker gives way to a card at the top of QuestGPS's tracker: where the arrow leads, how far, which boss of how many you're on, and what comes after. Right-click it for InstanceGPS's menu. Pick Show InstanceGPS's Tracker on the card's menu to keep InstanceGPS's own, and Merge with QuestGPS's Tracker on its menu to fold it back (or Use QuestGPS's Tracker on the Boss Tracker page). InstanceGPS's own tracker also comes back wherever QuestGPS folds or hides its tracker in dungeons.
- **Your quests on the route.** The objectives and turn-ins of the quests in your log that are inside the instance become stops on the way to the next boss (the first time the route passes them, where it passes them more than once), with the arrow leading to each and a "!" or "?" ring on the dungeon map. Click a ring, or pick Skip This Quest Stop in the menu, to skip one. Untick Quest Objectives on the Route (Route page) to leave them out.
- **One arrow.** QuestGPS's arrow leads you to the instance; inside, InstanceGPS's takes over.
- **Quests Only.** When QuestGPS's route brings you in and you're on your own, the run ends at the last quest stop instead of the last boss: the bosses on the way are still led to, the card counts the quests left, and once they're done it says Quests Done Here. Pick Full Clear on the card's or the tracker's menu to go on to every boss, or untick Quests Only When QuestGPS Leads In (Route page) to always clear.

### Server Modules

InstanceGPS follows AzerothCore's version of each instance. If your server changes some (moved or custom bosses, different events), it may have a module that adjusts InstanceGPS for it. A module can also add what your server has on top, with its own options page under InstanceGPS's. Install it next to InstanceGPS, the same way.

| Server | Module | What It Adds |
|---|---|---|
| Synastria | [InstanceGPS-Synastria](https://github.com/iExpulsion/InstanceGPS-Synastria) | Each boss's loot and drop chances in its tooltip, what's left to attune in the instance, the trash worth killing, and a count on bosses that still drop something for you |

No module for your server? Anyone can make one, without programming tools: see [docs/MODULES.md](docs/MODULES.md).

## What You Get

- **Boss tracker.** A small window that lists the instance's bosses in route order. It shows:
  - which bosses are dead, with the run time of each kill;
  - the next boss and how far away it is;
  - a run timer and kill count (e.g. `3/7 12:41`).

  It fills in automatically from the combat log. It also handles:
  - **multi-boss fights** such as The Lost Dwarves, The Four Horsemen, Iron Council or the Blood Prince Council, which count once all members are dead;
  - **fights where the boss doesn't die**, such as Hodir, Thorim, Freya, Mimiron, Algalon, Valithria or the Gunship;
  - **Violet Hold's random prisoners**, counted as the First and Second Prisoner.
- **Navigation arrow.** It points along the route and shows the next boss and the walking distance left. Green means straight ahead, yellow and orange mean turn, and red means you've arrived. It tells you when to take a teleporter (Naxxramas portals, Icecrown Citadel and Ulduar teleporters) and when the way continues on another map level.
- **Route on the dungeon map.** Open the map inside an instance to see:
  - the leg you're on as a bright dotted line, and later legs as faint dots;
  - numbered boss pins in route order: yellow for the next boss, red for the rest, green with a check mark for kills.

  Click a pin to navigate straight to that boss.

  ![The route through Wailing Caverns on the dungeon map, with the tracker](docs/images/map-wailing-caverns.jpg)

  ![Naxxramas mid-run: finished wings ticked off, the leg to Anub'Rekhan highlighted](docs/images/map-naxxramas.jpg)
- **Path to follow.** The route ahead, drawn three ways. Each can be turned on or off:
  - **On the minimap:** gold dots along the route, with a ring for the boss or teleporter at the end.
  - **HUD around your character:** a see-through radar in the middle of the screen, turned to the way you face, with chevrons along the path. You can set its size, range, opacity and height, and it hides in combat by default.
  - **3D path view (off by default):** a small panel showing the path ahead in perspective. Drag it to move it.

  Addons in 3.3.5 can't draw in the game world itself, so these are the closest an addon can get.
- **Event hints.** Where you have to do something for a boss to appear or a way to open, the arrow tells you what when you reach the spot. This covers about 100 events, for example:
  - objects to click: the Sunken Temple statues in order, the Gundrak altars, the Zul'Aman gong;
  - NPCs to talk to, with the gossip line to pick: Majordomo Executus, Barrett Ramsey, Arthas in The Culling of Stratholme;
  - escorts and events: Brann in Halls of Stone, Thrall in Old Hillsbrad, the Disciple of Naralex, the Zul'Farrak prisoners;
  - groups to kill to open a door: the Stratholme ziggurats, the Dire Maul pylons;
  - items to use: Omokk's Head at Urok's Tribute Pile, the Mudskunk Lure for Gahz'ranka, the drake essences in The
    Oculus. While you carry the item, a button beside the arrow uses it (it can't change in combat).

  ![Hints on the arrow and the 3D path view: the Gluth slime pipe and the Naxxramas portal](docs/images/hints.png)
- **Patrol warnings.** Where a patrol's path crosses the route, the arrow names it as you get there ("Patrols: Death Knight Captain x5"), so you can wait for it to pass. They come from AzerothCore's patrol paths; turn them off under Patrol Warnings in the options.
- **Bosses on patrol.** A boss that walks a path, like Lord Roccor in Blackrock Depths, is met along it: within 40 yd of its path the arrow leads back along it to meet the boss ("Along Its Patrol") instead of to the empty spot where it started. The dungeon map and the minimap show the path in light blue.
- **Hard-mode routes (off by default).** Where a hard mode changes the way through an instance, the route can follow it instead. So far that's The Obsidian Sanctum: straight to Sartharion with the three drakes left up.
- **Kill statistics.** `/igps stats` shows your lifetime kills of each boss per difficulty, read from your achievement statistics. The tracker shows the same count when you hover over a boss. Every Wrath boss has a statistic; in Classic and Burning Crusade only the raid bosses and some dungeon bosses do.
- **Your server's own changes.** A server module can remove bosses or whole instances, add custom bosses, move them, change hints or replace a route, and InstanceGPS follows it. `/igps record` records a route as you walk it, for a module or a bug report.
- **Progress that survives logging out and zoning.** A 5-man run starts over when the instance is reset or a new group forms. Raid and heroic kills follow your lockout. The ↻ button on the tracker starts a new run by hand, and `/igps saved` lists your lockouts with the bosses you killed.

## Using It

| Action | How |
|---|---|
| Navigate to a specific boss | Left-click it in the tracker (click again to go back to the route), or click its pin on the map |
| Fix a missed or wrong kill | Right-click the boss in the tracker |
| Switch wing or route | Click the "Route:" line in the tracker, or `/igps route library` |
| Options | `/igps options` opens the options window (also from Interface > AddOns > InstanceGPS); right-click the tracker title or the arrow for quick switches |
| Move frames | Drag the tracker title or the arrow (`/igps lock` to lock them) |
| Navigation only in some instances | The Instances page of the options window (`/igps instances`): click an instance to switch it, or an expansion's heading for all of them. Where it's off there's no arrow, path or hints, but the boss tracker still runs (an option on the Boss Tracker page hides it too). In the instance you're in: `/igps off` / `on`, or "Navigation Here" in the menu |

The route follows you automatically. Dire Maul, Scarlet Monastery and Blackrock Spire have separate wings, and Stratholme and Maraudon have more than one entrance (Stratholme's Service Entrance route covers the Undead side's bosses only, as the Dungeon Finder's Service Entrance does). InstanceGPS picks the route that starts where you came in and switches if you walk into another wing. Picking a route yourself turns this off; "Follow Me" in the menu turns it back on.

![The options window](docs/images/options.png)

## Route Wrong on Your Server?

If a route sends you through a wall, a closed door or the long way round, record the right one:

1. `/igps record start` where the wrong stretch begins (at the entrance, or right after a boss).
2. Walk the way you'd want others to go. Each boss kill ends a stretch; `/igps record pause` and `resume` let you step off the route to loot or regroup, and `/igps record mark <text>` leaves a hint at a spot ("Pull the lever").
3. `/igps record show` draws what you recorded on the map, in green. `/igps record undo` takes back the last few yards (or back to your last mark), and `drop` deletes the last stretch to walk it again.
4. `/igps record export` and copy the text (Ctrl+A, Ctrl+C).

Detours that come back to where they left (a dead end, running back for loot) are cut out by themselves, and the wobble is straightened. Send the export to your server's module, or [open an issue](../../issues) with it, the instance, and a screenshot of the map.

## Commands

```
/igps               toggle the boss tracker
/igps arrow         toggle the arrow
/igps map           toggle the route on the dungeon map
/igps route [name]  switch wing/route
/igps next          mark the next boss killed (if detection missed it)
/igps reset         forget this run's kills (the instance itself isn't reset)
/igps stats [name]  lifetime kills from your achievement statistics
/igps saved         lockouts with recorded kills
/igps options       the options window
/igps menu          quick options menu
/igps minimap       toggle the path on the minimap
/igps hud           toggle the path HUD around the character
/igps view          toggle the 3D path view
/igps lock          lock / unlock frames
/igps resetpos      reset frame positions
/igps off | on      switch navigation off or back on in this instance
/igps instances     choose the instances with navigation, by expansion
/igps record start            record a route (each boss kill ends a stretch)
/igps record pause | resume   step off the route and back
/igps record mark <text>      a hint at this spot
/igps record undo | drop      take back the last few yards | the last stretch
/igps record show | export    the recording on the map | as text to copy
/igps record stop             stop recording
```

## Notes

- Routes are worked out from AzerothCore's navigation data and world database, so they fit AzerothCore-based 3.3.5 servers. A server that moves bosses or changes an instance may get some wrong routes.
- Classic and Burning Crusade dungeon maps are from [WoW Dungeon Maps](https://github.com/Trimitor/WDM-addons).

## Building from Source

The routes, hints and boss data in `InstanceGPS/Data.lua` are generated from the 3.3.5a client files and AzerothCore's navmesh and world database. See [docs/BUILDING.md](docs/BUILDING.md) to rebuild them or fix a route, and [docs/ROUTES.md](docs/ROUTES.md) for how routes are worked out.

Found a route that doesn't work? See [Route Wrong on Your Server?](#route-wrong-on-your-server) above.

## Support

InstanceGPS is free. If it saves you time, you can [sponsor its development](https://github.com/sponsors/iExpulsion).

## License

GPL-2.0 or later, like AzerothCore, whose data the routes and hints are built from. See [LICENSE](LICENSE).
The game data in `InstanceGPS/Data.lua` that comes from the 3.3.5a client isn't covered by it.
`InstanceGPS/UI/Style.lua` and its skins are [MaterialCraftUI](https://github.com/iExpulsion/MaterialCraftUI) and
`InstanceGPS/RouteUtils` is RouteUtils, both MIT. The Cognac art in `InstanceGPS/UI/Skins/Cognac` is from
[AttuneNext](https://github.com/speedyrulz/AttuneNext) and isn't covered by either license.

Made by Expulsion.
