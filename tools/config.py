"""Hand-maintained knowledge the databases don't carry: wings, boss prerequisites,
teleporters. Boss names are DungeonEncounter.dbc names."""

LINK_RADIUS = 20.0      # max hop between two spawn points (yards)
HOP_PENALTY = 40.0      # longer hops cost more (they may cut through walls)
BRIDGE_PENALTY = 3.0    # cost multiplier for forced links between disconnected areas
TELEPORT_COST = 15.0
SIMPLIFY_EPS = 2.5      # waypoint simplification tolerance (yards)

SKIP_MAPS = set()

# Maps with separate wings: each wing is its own route.
WINGS = {
    189: [  # Scarlet Monastery
        {'name': 'Graveyard', 'entrance': 45, 'bosses': ['Interrogator Vishas', 'Bloodmage Thalnos']},
        {'name': 'Library', 'entrance': 614, 'bosses': ['Houndmaster Loksey', 'Arcanist Doan']},
        {'name': 'Armory', 'entrance': 612, 'bosses': ['Herod']},
        {'name': 'Cathedral', 'entrance': 610, 'bosses': ['High Inquisitor Fairbanks', 'High Inquisitor Whitemane']},
    ],
    429: [  # Dire Maul
        {'name': 'East', 'entrance': 3183, 'bosses': ['Zevrim Thornhoof', 'Hydrospawn', 'Lethtendris', 'Alzzin the Wildshaper']},
        {'name': 'West', 'entrance': 3186, 'bosses': ['Tendris Warpwood', 'Illyanna Ravenoak', 'Magister Kalendris',
                                                      "Immol'thar", 'Prince Tortheldrin']},
        {'name': 'North', 'entrance': 3189, 'bosses': ["Guard Mol'dar", 'Stomper Kreeg', 'Guard Fengus', "Guard Slip'kik",
                                                       'Captain Kromcrush', "Cho'Rush the Observer", 'King Gordok']},
    ],
    229: [  # Blackrock Spire
        {'name': 'Lower', 'entrance': 1468, 'bosses': ['Highlord Omokk', "Shadow Hunter Vosh'gajin", 'War Master Voone',
                                                       'Mother Smolderweb', 'Urok Doomhowl', 'Quartermaster Zigris',
                                                       'Halycon', 'Gizrul the Slavener', 'Overlord Wyrmthalak']},
        {'name': 'Upper', 'entrance': 1468, 'bosses': ['Pyroguard Emberseer', 'Solakar Flamewreath',
                                                       'Warchief Rend Blackhand', 'The Beast', 'General Drakkisath']},
    ],
}

# Maps where the player may come in through different entrances: one full route per entrance.
MULTI_ENTRANCE = {329, 349}
ENTRANCE_NAMES = {2216: 'Main Gate', 2214: 'Service Entrance',
                  3133: 'Orange (Foulspore)', 3134: 'Purple (Wicked Grotto)'}
ENTRANCE_OVERRIDE = {}
# Entrances whose route takes only some bosses (by areatrigger), the rest being the other entrance's. Stratholme's
# Service Entrance is the Dungeon Finder's own dungeon of the dead side: with every boss in it, the Baron kept last
# sent the route from Barthilas back through the Live side first.
ENTRANCE_BOSSES = {
    2214: ['Magistrate Barthilas', 'Nerub\'enkan', 'Baroness Anastari', 'Maleki the Pallid', 'Ramstein the Gorger',
           'Baron Rivendare'],
}
# Bosses somewhere else when the player comes in by an entrance (by areatrigger). Opening Stratholme's Service
# Gate (GO 175368, its SmartAI sets Barthilas' data) sends Magistrate Barthilas running; the instance script then
# puts him by the gate to Slaughter Square (BarthilasPos, instance_stratholme.cpp) as his home, where he also
# respawns. From the Main Gate the Service Gate stays shut and he stays at his spawn.
ENTRANCE_POSITIONS = {
    2214: {'Magistrate Barthilas': (4068.74, -3535.97, 122.825)},
}
# Entrances with no areatrigger (a teleport lands there), each with the bosses reachable from it.
EXTRA_ENTRANCES = {
    # Maraudon: the Dungeon Finder's Pristine Waters entrance, at the foot of the one-way waterfall
    # drop into Earth Song Falls (seen in game; the Scepter of Celebras portal, spell 21128, lands
    # 110 yd further south), so only the inner bosses
    349: [{'name': 'Pristine Waters (Inner)', 'pos': (495.7, 17.3, -96.1),
           'bosses': ['Landslide', 'Tinkerer Gizlock', 'Rotgrip', 'Princess Theradras']}],
}
EXIT_IS_ENTRANCE = set()

# Event instances: bosses come strictly in encounter order.
LINEAR = {649, 650, 595, 534, 560, 269, 608, 632, 658, 668, 580, 469, 575, 616}

# Instances whose final encounter is locked until the others are done (door, event, shield...):
# the route keeps it last. Everywhere else the order is free (plus PRECEDENCE / LINEAR).
LAST_BOSS_GATED = {
    329,  # Stratholme: Baron Rivendare (ziggurats + slaughterhouse)
    289,  # Scholomance: Darkmaster Gandling (the six room bosses)
    109,  # Sunken Temple: Shade of Eranikus
    230,  # Blackrock Depths: Emperor Dagran Thaurissan
    229,  # Blackrock Spire: General Drakkisath (upper) / Wyrmthalak (lower)
    70,   # Uldaman: Archaedas
    33,   # Shadowfang Keep: Archmage Arugal
    576,  # The Nexus: Keristrasza (prison)
    599,  # Halls of Stone: Sjonnir
    578,  # The Oculus: Ley-Guardian Eregos
    574,  # Utgarde Keep: Ingvar
    557,  # Mana-Tombs: Nexus-Prince Shaffar
    552,  # The Arcatraz: Harbinger Skyriss
    585,  # Magisters' Terrace: Kael'thas
    542,  # The Blood Furnace: Keli'dan
    554,  # The Mechanar: Pathaleon
    545,  # The Steamvault: Warlord Kalithresh
    568,  # Zul'Aman: Zul'jin
    548,  # Serpentshrine Cavern: Lady Vashj
    550,  # Tempest Keep: Kael'thas
    564,  # Black Temple: Illidan
    531,  # Ahn'Qiraj Temple: C'Thun
    724,  # The Ruby Sanctum: Halion
}

# (a, b): a must be killed before b.
PRECEDENCE = {
    # Dire Maul West: the usual way through - the outer bosses (clearing pylons on the way), then
    # Immol'thar's prison, then Prince Tortheldrin's Athenaeum past it
    429: [(b, "Immol'thar") for b in ('Tendris Warpwood', 'Illyanna Ravenoak', 'Magister Kalendris')]
         + [("Immol'thar", 'Prince Tortheldrin')],
    # Zul'Farrak: Ukorz is behind the end door Weegli blows up once the pyramid event is over
    # (Nekrum and Sezz'ziz come with its last wave); Velratha and Gahz'rilla don't gate him
    209: [("Shadowpriest Sezz'ziz", 'Nekrum Gutchewer'), ('Nekrum Gutchewer', 'Chief Ukorz Sandscalp'),
          ("Shadowpriest Sezz'ziz", 'Chief Ukorz Sandscalp')]
        # Ukorz before the pools (Velratha, Gahz'rilla): no walking back from the pools to the end door
        + [('Chief Ukorz Sandscalp', b) for b in ('Hydromancer Velratha', "Ghaz'rilla")],
    # Gundrak: Gal'darah's way opens once the three altars are used (their bosses dead); heroic
    # Eck's door opens when Moorabi dies (instance_gundrak.cpp)
    604: [(b, "Gal'darah") for b in ("Slad'ran", 'Drakkari Colossus', 'Moorabi')] + [('Moorabi', 'Eck the Ferocious')],
    # The Obsidian Sanctum: a drake left alive joins Sartharion (hard mode); clear them first
    615: [(d, 'Sartharion') for d in ('Tenebron', 'Shadron', 'Vesperon')],
    43: [(b, 'Mutanus the Devourer') for b in ('Lord Cobrahn', 'Lady Anacondra', 'Lord Pythas', 'Lord Serpentis')]
        # Anacondra on the way in, then the Pit of Fangs (Cobrahn, then the ledge drop), and Kresh
        # in the river on the way back across to the east side
        + [('Lady Anacondra', 'Lord Cobrahn'), ('Lord Cobrahn', 'Kresh')]
        + [('Kresh', b) for b in ('Lord Pythas', 'Skum', 'Lord Serpentis', 'Verdan the Everliving')],
    48: [('Twilight Lord Kelris', "Aku'mai")],
    # Maraudon: Princess Theradras ends the run (Zaetar's spirit, the Dungeon Finder's completion),
    # so the others come first, except Rotgrip: his pool is a drop below her grove whose only way
    # back up is the long loop through the lower tunnels (seen in game), so he's a jump down after her
    # (the one-way walk link into his pool puts him there)
    349: [(b, 'Princess Theradras') for b in ('Noxxion', 'Razorlash', 'Lord Vyletongue', 'Celebras the Cursed',
                                              'Landslide', 'Tinkerer Gizlock')],
    533: [  # Naxxramas
        ("Anub'Rekhan", 'Grand Widow Faerlina'), ('Grand Widow Faerlina', 'Maexxna'),
        ('Noth the Plaguebringer', 'Heigan the Unclean'), ('Heigan the Unclean', 'Loatheb'),
        ('Instructor Razuvious', 'Gothik the Harvester'), ('Gothik the Harvester', 'The Four Horsemen'),
        ('Patchwerk', 'Grobbulus'), ('Grobbulus', 'Gluth'), ('Gluth', 'Thaddius'),
        ('Maexxna', 'Sapphiron'), ('Loatheb', 'Sapphiron'), ('The Four Horsemen', 'Sapphiron'), ('Thaddius', 'Sapphiron'),
        ('Sapphiron', "Kel'Thuzad"),
    ],
    603: [  # Ulduar
        ('Flame Leviathan', 'Ignis the Furnace Master'), ('Flame Leviathan', 'Razorscale'),
        ('Flame Leviathan', 'XT-002 Deconstructor'), ('XT-002 Deconstructor', 'The Iron Council'),
        ('The Iron Council', 'Kologarn'), ('Kologarn', 'Auriaya'),
        ('Kologarn', 'Hodir'), ('Kologarn', 'Thorim'), ('Kologarn', 'Freya'), ('Kologarn', 'Mimiron'),
        ('Hodir', 'General Vezax'), ('Thorim', 'General Vezax'), ('Freya', 'General Vezax'), ('Mimiron', 'General Vezax'),
        ('General Vezax', 'Yogg-Saron'),
        ('Hodir', 'Algalon the Observer'), ('Thorim', 'Algalon the Observer'),
        ('Freya', 'Algalon the Observer'), ('Mimiron', 'Algalon the Observer'),
    ],
    631: [  # Icecrown Citadel
        ('Lord Marrowgar', 'Lady Deathwhisper'), ('Lady Deathwhisper', 'Icecrown Gunship Battle'),
        ('Icecrown Gunship Battle', 'Deathbringer Saurfang'),
        ('Deathbringer Saurfang', 'Festergut'), ('Deathbringer Saurfang', 'Rotface'),
        ('Festergut', 'Professor Putricide'), ('Rotface', 'Professor Putricide'),
        ('Deathbringer Saurfang', 'Blood Council'), ('Blood Council', "Queen Lana'thel"),
        ('Deathbringer Saurfang', 'Valithria Dreamwalker'), ('Valithria Dreamwalker', 'Sindragosa'),
    ],
    409: [(b, 'Majordomo Executus') for b in ('Lucifron', 'Magmadar', 'Gehennas', 'Garr', 'Baron Geddon',
                                              'Shazzrah', 'Sulfuron Harbinger', 'Golemagg the Incinerator')],
    532: [('Attumen the Huntsman', 'Moroes'), ('Moroes', 'Maiden of the Virtue'), ('Maiden of the Virtue', 'Opera Event'),
          ('Opera Event', 'The Curator'), ('The Curator', 'Terestian Illhoof'), ('The Curator', 'Shade of Aran'),
          ('The Curator', 'Netherspite'), ('The Curator', 'Chess Event'), ('Chess Event', 'Prince Malchezaar'),
          ('Moroes', 'Nightbane')],   # the Master's Terrace opens up past Moroes
    531: [('The Prophet Skeram', b) for b in ('Silithid Royalty', 'Battleguard Sartura', 'Fankriss the Unyielding',
                                               'Viscidus', 'Princess Huhuran', 'Twin Emperors', 'Ouro')] +
         [('Battleguard Sartura', 'Fankriss the Unyielding'), ('Fankriss the Unyielding', 'Princess Huhuran'),
          ('Princess Huhuran', 'Twin Emperors'), ('Twin Emperors', 'Ouro')],
    # Blackrock Depths: Angerforge first past the walkway the Shadowforge Lock opens (BOSS_VIA)
    230: [('General Angerforge', b) for b in ('Golem Lord Argelmach', 'Hurley Blackbreath', 'Ribbly Screwspigot',
                                              'Plugger Spazzring', 'Phalanx', 'Ambassador Flamelash', 'The Seven',
                                              'Magmus', 'Emperor Dagran Thaurissan')],
    565: [('High King Maulgar', 'Gruul the Dragonkiller')],
    548: [],
    564: [("High Warlord Naj'entus", 'Supremus')],
}

TELEPORTS = {
    603: {'clique': ['Ulduar Teleporter'],
          # the tram (194675) runs from the Conservatory's platform to the Call Tram console on Mimiron's
          # side (194912); Activate Tram (194437) sets instance data 710, Call Tram (194914) clears it
          'oneway': [((2307.0, 284.6, 424.3), (2338.3, 2565.1, 419.2), [],
                      'Board the Tram and click Activate Tram to ride to Mimiron. '
                      'If the tram is gone, click Call Tram on the platform first.')]},
    631: {'clique': ['Scourge Transporter'],
          # the Frozen Throne pad is a Scourge Transporter too, but only leads to the Lich King
          'not_in_network': [(4356.93, 2769.41, 355.955)],
          'oneway': [((4356.93, 2769.41, 355.955), (529.302, -2124.49, 840.857),
                      ['Professor Putricide', "Queen Lana'thel", 'Sindragosa'], 'Step on the Frozen Throne platform'),
                     # Frostwing Halls: Valithria's exit door (west, opens when she's done) leads to an
                     # elevator (Doodad_icecrown_elevator01, 4051.8, 2484.5) down to Sindragosa's gauntlet hall
                     ((4051.8, 2484.5, 366.0), (4051.8, 2484.5, 211.0), ['Valithria Dreamwalker'],
                      "Leave through Valithria's west door and take the elevator down to Sindragosa's gauntlet"),
                     # after the gunship battle your ship drops you at Deathbringer's Rise (TaxiPath
                     # 1814 / 1818 end next to the Deathbringer's Rise transporter)
                     ((-437.3, 2436.5, 191.5), (-549.073, 2211.29, 539.223), ['Icecrown Gunship Battle'],
                      "Ride the Skybreaker to Deathbringer's Rise"),
                     ((-437.5, 1956.3, 210.5), (-549.073, 2211.29, 539.223), ['Icecrown Gunship Battle'],
                      "Ride Orgrim's Hammer to Deathbringer's Rise")]},
    533: {'oneway': [
        # wing-end portals back to the hub (open once the wing's last boss is dead), and the
        # hub orb up to Sapphiron (open once all four wings are done)
        ((2909.0, -4025.02, 273.475), (3005.51, -3434.64, 304.195), ['Loatheb'], 'Take the portal back to the entrance'),
        ((3465.16, -3940.45, 308.788), (3005.51, -3434.64, 304.195), ['Maexxna'], 'Take the portal back to the entrance'),
        ((2493.02, -2921.78, 241.193), (3005.51, -3434.64, 304.195), ['The Four Horsemen'], 'Take the portal back to the entrance'),
        ((3539.02, -2936.82, 302.476), (3005.51, -3434.64, 304.195), ['Thaddius'], 'Take the portal back to the entrance'),
        ((2997.5, -3437.73, 304.189), (3498.3, -5349.49, 144.968),
         ['Loatheb', 'Maexxna', 'The Four Horsemen', 'Thaddius'], 'Click the Orb of Naxxramas'),
    ]},
}

# Set by server modules (servers/<name>/server.py, see overlay.py); AzerothCore itself has none.
REMOVE_INSTANCES = set()
REMOVE_BOSSES = {}
EXTRA_BOSSES = {}

# Manual boss positions {(map, name): (x, y, z)} that override everything else.
POSITIONS = {
    # Rend starts on the balcony above Blackrock Stadium and rides down on Gyth once the waves are
    # done; the fight is on the arena floor (areatrigger 2026 at_blackrock_stadium, which starts it)
    (229, 'Warchief Rend Blackhand'): (153.8, -419.8, 110.5),
    # Razorfen Kraul's ward (GO 21099) opens 5 s after it loads and sets Agathelos' data, which moves him from his
    # pen's loop to beside it (SmartAI 4422 id 0, Move Point), so he's there by the time anyone arrives
    (47, 'Agathelos the Raging'): (2070.26, 2003.44, 64.0),
}

# Doors that stay shut until bosses die: {map: [((x, y, z), radius, [bosses])]}. Routes don't walk
# through them before then (navmesh polygons within `radius` yards of the door are closed). None for
# the bosses: no kill opens it, so routes never use it.
DOORS = {
    # Blackrock Spire: the stadium's exit portcullis (GO 175186, DoorData PASSAGE on Rend)
    229: [((93.0, -435.6, 111.0), 6.0, ['Warchief Rend Blackhand'])],
    # Sethekk Halls: Ikiss's exit door (GO 183398, DoorData PASSAGE on Ikiss) on the lower floor; the way to
    # him is up the stairs past Syth
    556: [((44.77, 150.72, 0.0), 6.0, ['Talon King Ikiss'])],
    # Shattered Halls: Nethekurse's front chamber door (GO 182539, lock 1662, DoorData PASSAGE on him) opens early
    # only to Lockpicking; everyone else goes through the Sewer (WALK_LINKS)
    540: [((141.5, 266.4, -11.6), 6.0, ['Grand Warlock Nethekurse'])],
}

# Floors the navmesh lacks because they're game objects: {map: [((x, y), radius, z)]}, added as a
# flat round floor joined to the navmesh along its rim (navmesh.add_floor).
ADD_FLOORS = {
    # Trial of the Crusader: the Argent Coliseum's arena floor (GO 195527, broken for Anub'arak);
    # without it the routes went round the outside of the arena
    649: [((563.7, 139.6), 62.0, 394.0)],
}

# Bosses fought in a different place per faction: {(map, name): {'Alliance': pos, 'Horde': pos}}.
# Instances with any of these get one route per faction.
FACTION_POSITIONS = {
    # Icecrown Gunship Battle: board your own ship from the Rampart of Skulls. The points are the
    # rampart edge nearest to where each ship docks (first stop of TaxiPath 1814 / 1818).
    (631, 'Icecrown Gunship Battle'): {'Alliance': (-437.3, 2436.5, 191.5),   # The Skybreaker
                                       'Horde': (-437.5, 1956.3, 210.5)},     # Orgrim's Hammer
}

# Optional z bands to pick a floor where floor rectangles overlap: map -> [(zmin, zmax, floor)]
FLOOR_Z = {}

USE_MAP_TEXTURES = True
LONG_RADIUS = 70.0      # longest hop allowed when the map texture shows open floor
LONG_NEIGHBOURS = 10    # long-hop candidates per point
LONG_PENALTY = 1.15
WALL_TOLERANCE = 4.0    # yards of non-floor pixels a hop may cross (map art noise)
MAX_ALL_GROUP = 8

# Bosses that turn friendly instead of dying: seeing them friendly marks the kill.
FRIENDLY_ON_DEFEAT = {'Hodir', 'Thorim', 'Freya', 'Mimiron', 'Algalon the Observer', 'Argent Champion',
                      'Grand Champions'}
BRIDGE_MASK_PENALTY = 1.3
MASK_MIN_ON_FLOOR = 0.6

# AzerothCore navmesh (mmaps, from the client-data Docker volume; AC_MMAPS in tools/paths.py). The spawn graph is
# the fallback.
import os as _os
import paths as _paths
USE_NAVMESH = True
MMAPS_DIR = _paths.AC_MMAPS
VMAPS_DIR = _paths.AC_VMAPS   # collision, to check ledge drops (DROP_ROUTES); without it no route drops
MAPS_DIR = _paths.AC_MAPS     # terrain heights: without them no drops onto open ground
NAV_SIMPLIFY_EPS = 1.5

# Teleporter destinations that only open once bosses are dead (from the AzerothCore gossip
# scripts/conditions): map -> [((x, y, z) of the destination teleporter, [boss names])].
# A teleport edge into a locked destination is not used until those bosses are down.
TELEPORT_UNLOCK = {
    631: [  # icecrown_citadel_teleport.cpp
        ((-503.593, 2211.47, 62.7621), ['Lord Marrowgar']),                 # Oratory of the Damned
        ((-615.146, 2211.47, 199.909), ['Lady Deathwhisper']),              # Rampart of Skulls
        ((-549.073, 2211.29, 539.223), ['Icecrown Gunship Battle']),        # Deathbringer's Rise
        ((4199.35, 2769.42, 350.977), ['Deathbringer Saurfang']),           # Upper Spire
        # Sindragosa's Lair: offered once Valithria AND the frostwing gauntlet are done
        # (icecrown_citadel_teleport.cpp); the gauntlet isn't a boss here, and on a first clear you
        # walk it to reach her, so the route never takes this teleport before she's dead
        ((4356.58, 2565.75, 220.402), ['Valithria Dreamwalker', 'Sindragosa']),
        ((4356.93, 2769.41, 355.955), ['Deathbringer Saurfang']),           # Frozen Throne pad (Upper Spire)
    ],
    603: [  # conditions for gossip menu 10389
        # Formation Grounds is always offered, but Flame Leviathan is fought in vehicles boarded at
        # the Base Camp, and a vehicle can't use the teleporter: drive there
        ((131.248, -35.3802, 409.804), ['Flame Leviathan']),
        ((553.233, -12.3247, 409.679), ['Flame Leviathan']),                # Colossal Forge
        ((926.292, -11.4635, 418.595), ['XT-002 Deconstructor']),           # Scrapyard
        ((1498.05, -24.3509, 420.966), ['XT-002 Deconstructor']),           # Antechamber
        ((1859.65, -24.9121, 448.811), ['Kologarn']),                       # Shattered Walkway
        ((2086.26, -23.9948, 421.316), ['Auriaya']),                        # Conservatory of Life
        # Spark of Imagination: offered while instance data 710 is set, i.e. once the tram has been
        # activated, so a first clear rides the tram there and only teleports back
        ((2518.16, 2569.03, 412.299), ['Mimiron']),
        ((1854.82, -11.5608, 334.175), ['General Vezax']),                  # Prison of Yogg-Saron
    ],
}

# Assign map levels from WMO groups + DungeonMapChunk.dbc (the client's method); texture/rectangle guess as fallback.
USE_WMO_FLOORS = True
# An overview level (one map of several smaller levels) holds under this share of the spawns its smaller levels hold,
# and no two of those smaller levels overlap by this share of the lesser one (Naxxramas' wings: 58%; stacked floors
# from 87%, Karazhan's mostly 100%)
OVERVIEW_MAX_OWN = 0.1
OVERVIEW_MAX_STACK = 0.75

# Level points (spawns' map levels, for quest spawns known only by position): yards between kept points on the same
# levels, a height difference counting LEVEL_HEIGHT_WEIGHT times (the addon's LEVEL_REACH and HEIGHT_WEIGHT match)
LEVEL_SPACING = 20.0
LEVEL_HEIGHT_WEIGHT = 3

# Blizzard's map data is used wherever it exists. Classic/TBC instances have no Blizzard map
# on 3.3.5; the WoW Dungeon Maps (WDM) patch adds them (Project Reforged bundles the same maps).
# True: include those maps for those instances (they only take effect for players who have the
# patch). False: Blizzard data only.
DUNGEON_MAP_PATCH = True

# Raid wings: once the route enters a wing it finishes it before moving to another.
WING_GROUPS = {
    533: [["Anub'Rekhan", 'Grand Widow Faerlina', 'Maexxna'],
          ['Noth the Plaguebringer', 'Heigan the Unclean', 'Loatheb'],
          ['Instructor Razuvious', 'Gothik the Harvester', 'The Four Horsemen'],
          ['Patchwerk', 'Grobbulus', 'Gluth', 'Thaddius']],
}

# Trial of the Crusader: every phase starts at Barrett Ramsey (34816, npc_announcer_toc10), who
# stands on the arena floor
_BARRETT = (559.2, 90.6, 395.3)
_READY = 'Talk to Barrett Ramsey: "We are ready!" '

# Passages missing from the navmesh, walked in a straight line: map -> [(from, to, oneway)], or
# (from, to, oneway, hint, cost) with the arrow hint at its start and its cost in yards.
# Points are navmesh edge points found next to each gap.
# Ledges the navmesh has no way down (navmesh.drops: an open edge of a layer with ground below just past it):
# one-way hops for the router, each costing its length plus DROP_PENALTY yards, so a route only jumps where that
# saves a lot. The navmesh can't tell a ledge from a railing too high to jump: each drop a route takes gets
# DROP_HINT and a DROP-USED report line, and one found wrong in game goes in NO_DROPS {map: [(x, y, radius)]}.
# Fall damage (Player::HandleFall) is 0.018 * height - 0.2426 of max health: none to 13.5 yd, lethal at 69 yd.
# DROP_MAX = 30 costs at most ~30%; a drop over FALL_SAFE adds the cost to its hint (DROP_HINT_HURT).
# The navmesh has no walls, so a wall with a lower room behind it reads as a ledge (Scholomance's library, "12.9 yd"
# into Jandice's room): each drop is checked against the collision (vmaps.VMap.drop_ok) and the terrain, and none
# without the collision. Something at the edge low enough to jump (vmaps.JUMP_CLEAR) gets JUMP_DROP_HINT. Drop
# routes are extra "shortcut" routes for the addon's experimental option; the plain ones stay the default.
DROP_ROUTES = True
DROP_MAX = 30.0
FALL_SAFE = 13.48
DROP_CHAIN_MAX = 40.0   # a landing at another ledge's edge: the two falls together, if one slides on (~48%)
# A fall into water deep enough to swim does no damage at any height (AzerothCore applies fall damage only on
# MSG_MOVE_FALL_LAND; landing in deep water starts a swim instead), so a ledge over a water polygon may be up to
# DROP_WATER_MAX high, with at least DROP_WATER_DEPTH yards of water under the surface in the collision. The depth
# the client needs to swim rather than land is a guess, kept on the deep side.
DROP_WATER_MAX = 60.0
DROP_WATER_DEPTH = 3.0
WATER_DROP_HINT = 'Jump down into the water'
DROP_PENALTY = 40.0
DROP_HINT = 'Drop down the ledge'
JUMP_DROP_HINT = 'Jump over the edge and drop down'
DROP_HINT_HURT = '%s (costs about %d%% of your health)'
NO_DROPS = {}

WALK_LINKS = {
    43: [
        # Wailing Caverns: from the edge of Verdan's ledge on the Crag, jump into the deep pool below
        # (riverbed -106, banks around -87) and swim back toward the entrance
        ((-47.5, 39.2, -33.0), (-47.7, 39.1, -105.8), True, 'Jump down into the water'),
        # past Lord Cobrahn, the Pit of Fangs ledge drops ~13 yd (no fall damage) to the way back to the river
        ((-96.5, 440.3, -76.8), (-94.7, 444.5, -89.6), True, 'Drop down the ledge'),
    ],
    349: [
        # Maraudon: the pool at the foot of the waterfall (-96) spills into Earth Song Falls' lake
        # 34 yd below; the navmesh only gets down by the long way round the west shore
        ((472.5, 20.7, -96.1), (466.0, 21.7, -130.5), True, 'Jump down into the lake'),
        # Rotgrip's pool (-196) lies under the shore on Theradras' level (-128), which the navmesh
        # joins to it only through the tunnels east; jump in from above his spawn (no damage: deep water; maybe not
        # Blizzard's way, but the only sensible one, user 2026-12-20)
        ((40.7, -51.1, -127.8), (42.1, -60.0, -196.4), True, 'Jump down into the water'),
    ],
    547: [
        # The Slave Pens: from Mennu the walkway climbs onto the high bridge over the central structure; its south-east
        # arm ends ~47 yd over the pool on Rokmar's side (seen in game). The navmesh only goes round the far south end
        ((-186.0, -412.0, 55.8), (-192.0, -412.0, 8.4), True, 'Jump down into the water'),
    ],
    540: [
        # The Shattered Halls: Nethekurse's front door stays shut until he dies (DOORS); the way in is down into the
        # Sewer at the end of the Hall of the Fathers (~28 yd), along it and up its ramp into his room (user, 2026-12-20)
        ((123.1, 248.3, -16.7), (120.4, 252.6, -45.1), True, 'Jump down into the Sewer'),
    ],
    576: [
        # The Nexus: the ramp up behind Ormorok ends at a ledge right over the corridor to Keristrasza, about 18.5 yd
        # down (a little fall damage; clear of walls in the collision); the navmesh only goes back round the grove
        ((337.7, -198.2, 4.5), (344.5, -198.4, -13.9), True, 'Drop down the ledge'),
    ],
    389: [
        # Ragefire Chasm: the ledge past Bazzalan drops straight down toward Jergosh
        ((-379.0, 160.2, 9.2), (-380.9, 162.6, -16.5), True, 'Drop down the ledge'),
    ],
    631: [
        # the hole in the middle of Queen Lana'thel's room drops you into the Crimson Hall below
        ((4620.7, 2760.6, 400.7), (4618.7, 2762.7, 361.2), True, 'Jump down the hole in the floor'),
    ],
    533: [
        # Grobbulus -> slime pipe -> Gluth: the pipe leaves the south-west corner of Grobbulus' room (a level tunnel)
        # and comes out in Gluth's room (ends located from an in-game map screenshot)
        ((3173.0, -3267.0, 319.2), (3254.2, -3188.4, 298.0), True, 'Go through the slime pipe'),
        # Gluth -> Thaddius: the corridor is on the navmesh up to the step up into Thaddius' room
        # (11 yd higher), which isn't; hop only that step
        ((3498.7, -2940.5, 292.8), (3503.5, -2934.0, 304.0), True),
    ],
    649: [
        # Trial of the Crusader: Barrett breaks the arena floor for Anub'arak and everyone falls into
        # the chamber below. A fall takes no walking, so it costs next to nothing (the 5th value).
        (_BARRETT, (559.2, 90.6, 141.7), True, None, 5.0),
    ],
}

# Hand-placed links for Shortcut Routes only (the drops pass): same format as WALK_LINKS. Shortcuts are for cuts off
# the usual course and risky drops; any link that's good to take, intended or not, goes in WALK_LINKS.
SHORTCUT_LINKS = {}

# Encounter names the client's DungeonEncounter.dbc misspells
BOSS_RENAME = {
    'Overlrod Tyrannus': 'Scourgelord Tyrannus',      # Pit of Saron
    'Salram the Fleshcrafter': 'Salramm the Fleshcrafter',   # Culling of Stratholme
    'Ramnstein the Gorger': 'Ramstein the Gorger',            # Stratholme
}

# Hard-mode variants of a route (the addon's "Hard-mode routes" option swaps them in): only the
# listed bosses are walked to; the others join those fights.
HARD_MODES = {
    615: {'name': 'Hard mode', 'bosses': ['Sartharion']},   # Obsidian Sanctum: Sartharion with all drakes up
}

# Bosses fought only with an item, off the way: each route holding one comes in three variants the addon picks
# from the player's bags and completed quests: "have" (an item carried), "fetch" (no item, but the quests done that
# let `fetch` drop one: that boss first) and "skip" (neither: left out; in a group it stays, optional).
# One gate per instance. `text`: the tracker's tooltip on a skipped boss. Optional: `bosses` (more bosses behind the
# same gate, left out with it), `skill` ((name, rank): a skill that opens it too), `left` (the tooltip's second
# line on a skip route). Without `fetch` there's no fetch variant.
GATES = {
    230: {'General Angerforge': {
        # the walkway into the Manufactory opens only from The Shadowforge Lock (lock 680; see BOSS_VIA), and it's
        # the only way to the city half of the dungeon
        'bosses': ['Golem Lord Argelmach', 'Hurley Blackbreath', 'Ribbly Screwspigot', 'Plugger Spazzring', 'Phalanx',
                   'Ambassador Flamelash', 'The Seven', 'Magmus', 'Emperor Dagran Thaurissan'],
        'items': [11000,      # Shadowforge Key (lock 680)
                  15872,      # Arcanite, Cobalt and Titanium Skeleton Keys open locks as Lockpicking 300, 375 and
                  43854,      # 400 do (spells 20709, 59404, 59403); Silver, Golden and Truesilver fall short
                  43853],
        'done': [],
        'skill': ('Lockpicking', 250),
        'text': 'Past the Shadowforge Lock, which takes the Shadowforge Key (quest Dark Iron Legacy, from Franclorn '
                "Forgewright at Forgewright's Tomb outside), Lockpicking 250, or an Arcanite, Cobalt or Titanium "
                'Skeleton Key.',
        'left': 'Left off the route until you can open the lock.',
    }},
    289: {'Kirtonos the Herald': {
        'items': [13523],     # Blood of Innocents, used on the Brazier of the Herald (lock 1179)
        'done': [5384],       # Kirtonos the Herald: gives one at accept; Jandice, Krastinov and the Blood Steward
                              # drop more only once it's turned in (conditions 1/x/13523, type 8)
        'fetch': 'Jandice Barov',
        'text': 'Needs the Blood of Innocents, from the quest Kirtonos the Herald (Eva Sarkhoff, Caer Darrow). '
                'Once it is turned in, Jandice Barov drops more.',
    }},
}

# Places the route has to pass on the way to a boss, in order: [((x, y, z), arrow hint or None)],
# or ((x, y, z), hint, lead) to show the hint for `lead` yards on the way there too.
# For an escort or event that makes the boss appear, or a way the navmesh gets wrong.
BOSS_VIA = {
    649: {
        'Northrend Beasts': [(_BARRETT, _READY + 'Gormok the Impaler comes in first.', 60)],
        'Lord Jaraxxus': [(_BARRETT, _READY + 'to bring in Lord Jaraxxus.', 60)],
        'Faction Champions': [(_BARRETT, _READY + 'to start the Faction Champions.', 60)],
        "Val'kyr Twins": [(_BARRETT, _READY + "to bring in the Twin Val'kyr.", 60)],
        "Anub'arak": [(_BARRETT, _READY + "(or wait about a minute): the floor breaks and drops you to Anub'arak.", 60)],
    },
    209: {
        # the pyramid event starts at the troll cages on top of the pyramid (zulfarrak.cpp, go_troll_cage)
        "Shadowpriest Sezz'ziz": [((1886.0, 1296.0, 48.2),
                                   "Open a troll cage on top of the pyramid to free Sergeant Bly's crew, then hold "
                                   "the stairs with them through three waves; Nekrum and Sezz'ziz come with the last")],
        # Weegli waits at the foot of the pyramid after the waves, then blows up the end door
        'Chief Ukorz Sandscalp': [((1877.5, 1199.6, 8.9),
                                   'Ask Weegli Blastfuse "Will you blow up that door now?" to open the way to Ukorz'),
                                  ((1857.1, 1145.7, 15.2), None)],
        "Ghaz'rilla": [((1650.9, 1171.9, 10.9),
                        "Strike the Gong of Zul'Farrak with the Mallet of Zul'Farrak to summon Gahz'rilla")],
    },
    43: {
        'Mutanus the Devourer': [((-134.97, 125.40, -78.09),
                                  'With the four Fanglords dead, tell the Disciple of Naralex "Let the event begin!" '
                                  'and protect him; Mutanus appears at the end')],
        # Pythas -> Skum: down the west side of the rock; the navmesh's shorter way along the east
        # side can't be walked (way traced on an in-game map screenshot, 2026-10-01)
        'Skum': [((2.0, -233.7, -73.8), None), ((-63.5, -213.3, -65.6), None), ((-129.1, -187.3, -67.6), None)],
    },
    329: {
        # Balnazzar is Grand Crusader Dathrohan (10812, static spawn in the chapel) until 40% health,
        # when his SmartAI turns him into 10813; the point is the chapel door both routes walk through
        'Balnazzar': [((3438.9, -3069.3, 136.6),
                       'Grand Crusader Dathrohan in this chapel is Balnazzar: he turns into him at 40% health (unless he dies first).')],
    },
    230: {
        # The walkway over the Dark Iron Highway's giant gate is the only way into the Manufactory and the city past it.
        # Its far end stays shut (BigDoorDummyCollision02, GO 161516; seen in game 2026-12-07) until someone opens The
        # Shadowforge Lock (GO 161460, lock 680: the Shadowforge Key 11000, Lockpicking 250 or Blasting 250; opened
        # with lockpicks in game), whose SmartAI also shuts the giant gate below. The key is the reward of Dark Iron
        # Legacy (3802, after 3801 from Franclorn Forgewright at Forgewright's Tomb). Angerforge is kept the first
        # boss past it (PRECEDENCE), so the route opens the lock on the way.
        'General Angerforge': [((615.6, -49.8, -60.1),
                                'Open the Shadowforge Lock to open the walkway into the Manufactory: it takes the '
                                'Shadowforge Key (quest Dark Iron Legacy, from Franclorn Forgewright at Forgewright\'s '
                                'Tomb outside), Lockpicking 250, or an Arcanite, Cobalt or Titanium Skeleton Key. It '
                                'also shuts the Dark Iron Highway\'s giant gate.')],
    },
    229: {
        # in through the stadium's entry door (GO 164726); walking in starts the event
        'Warchief Rend Blackhand': [((108.0, -420.3, 111.0),
                                     'Walk into the stadium to start the event: fight off the waves of Blackhand '
                                     'troops, then Rend rides down on Gyth. The exit gate opens when Rend dies.')],
    },
}

# Escorts: after the boss's via points, the route follows this NPC's escort path (its rows in
# the world DB's `waypoints` or `script_waypoint` table) instead of the navmesh, since that's the way the NPC walks.
# {map: {boss: entry}}, or (entry, first, last) for the waypoints first..last only (an escort spanning bosses). Via
# points on the path (within ESCORT_VIA yards of it) are hints along it, not places walked to before it.
ESCORT_VIA = 15
ESCORTS = {
    43: {'Mutanus the Devourer': 3678},   # Disciple of Naralex: entrance -> Naralex's chamber
    # Thrall (script_waypoint 17876, old_hillsbrad.cpp): 0-29 his cell to where he waits for Skarloc, 29-101 on to
    # Tarren Mill (60, the horse), Taretha (94) and outside the inn, where the Epoch Hunter comes
    560: {'Captain Skarloc': (17876, 0, 29), 'Epoch Hunter': (17876, 29, 101)},
}

# Gossip option to pick at multi-destination teleporters: map -> [((x, y, z) of the destination, text)]
TELEPORT_NAMES = {
    631: [((-17.0711, 2211.47, 30.0546), "Teleport to Light's Hammer."),
          ((-503.593, 2211.47, 62.7621), "Teleport to the Oratory of the Damned."),
          ((-615.146, 2211.47, 199.909), "Teleport to the Rampart of Skulls."),
          ((-549.073, 2211.29, 539.223), "Teleport to the Deathbringer's Rise."),
          ((4199.35, 2769.42, 350.977), "Teleport to the Upper Spire."),
          ((4356.58, 2565.75, 220.402), "Teleport to Sindragosa's Lair.")],
    603: [((-706.122, -92.6024, 429.876), "Teleport to the Expedition Base Camp."),
          ((131.248, -35.3802, 409.804), "Teleport to the Formation Grounds."),
          ((553.233, -12.3247, 409.679), "Teleport to the Colossal Forge."),
          ((926.292, -11.4635, 418.595), "Teleport to the Scrapyard."),
          ((1498.05, -24.3509, 420.966), "Teleport to the Antechamber of Ulduar."),
          ((1859.65, -24.9121, 448.811), "Teleport to the Shattered Walkway."),
          ((2086.26, -23.9948, 421.316), "Teleport to the Conservatory of Life."),
          ((2518.16, 2569.03, 412.299), "Teleport to the Spark of Imagination."),
          ((1854.82, -11.5608, 334.175), "Teleport to the Prison of Yogg-Saron.")],
}

# Fights whose end the combat log doesn't show: the creature_text lines (entry, group) that
# mark the win. The build pulls the exact text; the addon matches monster yells/says/emotes.
KILL_YELLS = {
    (631, 'Icecrown Gunship Battle'): [(36948, 13), (36939, 12)],   # Muradin / Saurfang victory
    (631, 'Valithria Dreamwalker'): [(36789, 7)],                   # "I AM RENEWED!"
    (603, 'Hodir'): [(32845, 4)],
    (603, 'Thorim'): [(32865, 9)],
    (603, 'Freya'): [(32906, 3)],
    (603, 'Mimiron'): [(33350, 13)],
    (603, 'Algalon the Observer'): [(32871, 12)],
    (595, "Mal'ganis"): [(26533, 10)],
    (599, 'Tribunal of Ages'): [(28070, 29)],                       # Brann, end of the event
    # Tirion's "Well fought!" after the Grand Champions yield. Their credit spell (68572) has no
    # target either, so it can miss the combat log just like Faction Champions' below.
    (650, 'Grand Champions'): [(33628, 24)],
    (650, 'Argent Champion'): [(34928, 6), (35119, 6)],             # Paletress / Eadric defeated
    (650, 'The Black Knight'): [(35451, 7)],                        # "No! I must not fail... again..."
    # Tirion's "A shallow and tragic victory..." once the last champion dies. The credit spell
    # (68184) is cast by Tirion on himself, up in the stands, and doesn't always reach the
    # combat log; the yell is the same for both factions and every difficulty.
    (649, 'Faction Champions'): [(34996, 12)],
}

# Arrival radius (yards) for fights that don't happen at a fixed spot.
BOSS_RADIUS = {
    (631, 'Icecrown Gunship Battle'): 120,   # the fight is on the moving ships
}

# Keep paths this far (yards) from walls/corners, at most 45% of a passage's width.
WALL_MARGIN = 5.0

# Pull paths into the middle of corridors (tools/centre.py): walls closer than this many yards
# push the path away; walls on both sides of a narrower corridor balance out in its middle.
CENTRE_PATHS = True
CENTRE_CLEARANCE = 8.0
# ...then straighten it wherever a straight line stays on the ground and this far from walls
# (or nearly as far as the centred path, in narrower spots): straight corridors look straight
STRAIGHTEN_PATHS = True
STRAIGHT_CLEARANCE = 5.0

# Places to visit right after a boss dies, on the way to whichever boss comes next:
# {map: {boss: [((x, y, z), hint or None)]}} (e.g. an altar the boss's death makes usable).
BOSS_AFTER = {}

# Event hints researched from the AzerothCore scripts (tools/hints.json: per map, boss -> points
# with hint texts, plus the source each came from). Merged into BOSS_VIA; hand-made entries above win.
def _load_hints():
    import json, os
    p = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'hints.json')
    if not os.path.exists(p):
        return
    data = json.load(open(p, encoding='utf8'))
    for e in data.get('hints', []):
        # "boss": visited on the way to that boss; "after": right after that boss dies
        table, key = (BOSS_AFTER, e['after']) if e.get('after') else (BOSS_VIA, e['boss'])
        per_map = table.setdefault(e['map'], {})
        if key in per_map:
            continue
        per_map[key] = [((pt['x'], pt['y'], pt['z']), pt.get('hint')) for pt in e['points']]
        if e.get('any_order'):
            per_map[key].append(('any-order', None))   # see navroute: visit them in the shortest order
    for o in data.get('order', []):
        PRECEDENCE.setdefault(o['map'], [])
        if (o['before'], o['after']) not in PRECEDENCE[o['map']]:
            PRECEDENCE[o['map']].append((o['before'], o['after']))


_load_hints()

# Items a hint has the player use from their bags: {(map, boss, nth hint text of that boss): [item ids]}, the boss as
# in hints.json. The arrow shows a button for the first one carried. Only items whose use casts the event's spell
# (item_template spellid_1, spelltrigger 0); keys that just unlock an object (Opening, 3366) work by clicking it.
HINT_ITEMS = {
    (229, 'Urok Doomhowl', 0): [12534],           # Omokk's Head, spell 16447 at Urok's Tribute Pile
    (309, "Gahz'ranka", 0): [19974],              # Mudskunk Lure, spell 24325 at Pagle's Point
    (578, 'Varos Cloudstrider', 0): [37860, 37815, 37859],   # Ruby, Emerald, Amber Essence: summon the drake
    **{(560, 'Lieutenant Drake', n): [25853] for n in range(2, 7)},   # Pack of Incendiary Bombs, spell 32744, barrels
    (595, 'Meathook', 1): [37888],                # Arcane Disruptor, spell 49590 on the Suspicious Grain Crates
}


# Things to do N of before a boss, counted by the server in a world state line at the top of the screen:
# {map: [{boss, text (in the line), need, name and hint (the arrow's lines), item (shown on the arrow's button, or
# None), points}]}, and optionally count (a Lua pattern capturing the number; "n/m" by default), down (the number is
# what's left, not what's done), reach (yards from the player or a group member a point is marked done in, 20 by
# default), fly (done on a drake: map levels don't matter) and groups (each point's spawn pool: one of a group's
# points has the thing, the client can't tell which; a group is done when any of its points is, and a point stood at
# and left without that is taken as empty). The line itself shows the count, so the arrow doesn't number the steps.
# While the count is under `need` the arrow leads to the nearest point not yet done, past the route's own via
# points there (their hints are the route's fallback without the line). A point is done when the count goes up with
# the player, or someone in the group, beside it.
COLLECT = {
    # instance_old_hillsbrad.cpp: any 5 of 15 barrels (GO 182589) raise WORLD_STATE_OLD_HILLSBRAD_BARRELS_PLANTED,
    # shown as "Incendiary Bombs Set = 3/5" (in game 2026-12-11). The 15 spawns are five pools (pool_template
    # 1163-1167, one of three each: pool_gameobject), so five barrels stand, one per lodge or corner, and all five are
    # needed; the client can't tell which spot of a group has it. `groups` names each point's pool.
    560: [{'boss': 'Lieutenant Drake', 'text': 'Incendiary Bombs Set', 'need': 5,
           'name': 'Barrel', 'hint': 'Each lodge has one barrel, at one of three spots: use the incendiary bombs on '
                                     'it. Lieutenant Drake comes about 18 sec after the fifth.',
           'item': 25853,
           'points': [(2213.6, 247.5, 53.6), (2226.6, 251.6, 53.8), (2199.2, 272.6, 54.0),    # 1163: 21783 21786 21788
                      (2151.7, 248.6, 53.9), (2176.0, 265.2, 53.6), (2168.7, 244.4, 53.7),    # 1164: 21780 21789 21790
                      (2067.5, 106.1, 54.6), (2056.1, 112.4, 54.6), (2078.5, 130.0, 54.3),    # 1165: 21781 21787 21791
                      (2080.2, 64.7, 53.9), (2080.1, 73.7, 53.7), (2062.7, 77.2, 53.9),       # 1166: 21784 21785 21792
                      (2100.1, 43.5, 53.6), (2108.0, 54.9, 53.7), (2119.2, 42.5, 53.8)],      # 1167: 21782 21793 21794
           'groups': [1, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 4, 5, 5, 5]}],
    # instance_culling_of_stratholme.cpp: each of the five Suspicious Grain Crates (GO 190094, spawns 67579-67583) hit
    # by the Arcane Disruptor (item 37888, spell 49590; npc_crate_helper) raises WORLD_STATE_..._CRATES_REVEALED,
    # "Plagued Crates Revealed = %3480w/5" (WorldStateUI.dbc 185). The line shows once Chromie is spoken to (state
    # 3479), hides 20 s after the fifth, and is sent hidden on entering: after a relog mid-crates the route leads.
    595: [{'boss': 'Meathook', 'text': 'Plagued Crates Revealed', 'need': 5,
           'name': 'Suspicious Grain Crate',
           'hint': 'Use the Arcane Disruptor next to a Suspicious Grain Crate. All 5 are needed; Chromie then appears '
                   'at the city gate.',
           'item': 37888,
           'points': [(1579.42, 621.446, 99.7329), (1570.92, 669.933, 102.309), (1629.68, 731.367, 112.847),
                      (1628.98, 812.142, 120.689), (1674.39, 872.307, 120.394)]}],
    # instance_oculus.cpp: each Centrifuge Construct (27641, the ten spawns 101917-102064 in three clusters by the
    # rings) that dies lowers WORLD_STATE_OCULUS_CENTRIFUGE_CONSTRUCT_AMOUNT (10 - killed), shown as "Centrifuge
    # Constructs: %3486w Remaining" (WorldStateUI.dbc 190) from Drakos's death until Varos's (also on entering then).
    # Killed from a drake at range, so a kill marks the open one nearest within 60 yd.
    578: [{'boss': 'Varos Cloudstrider', 'text': 'Centrifuge Constructs', 'count': '(%d+) Remaining', 'down': True,
           'need': 10, 'reach': 60, 'fly': True,
           'name': 'Centrifuge Construct',
           'hint': "Kill the Centrifuge Constructs around the rings from your drake. All 10 drop Varos's shield.",
           'item': None,
           'points': [(1076.91, 994.304, 432.963), (1071.59, 1103.8, 432.963), (1129.71, 993.231, 432.963),
                      (1004.94, 1202.98, 439.515), (1025.53, 1210.88, 439.515), (1023.65, 1190.88, 439.515),
                      (1124.4, 1109.75, 432.963), (1041.18, 877.575, 439.515), (1023.17, 893.271, 439.515),
                      (1045.16, 899.433, 439.515)]}],
}


def hint_items():
    """{hint text: [item ids]} for HINT_ITEMS; fails when an entry's hint has gone."""
    out = {}
    for (m, boss, n), items in sorted(HINT_ITEMS.items()):
        pts = (BOSS_VIA.get(m) or {}).get(boss) or (BOSS_AFTER.get(m) or {}).get(boss) or []
        texts = [t for p, t in pts if p != 'any-order' and t]
        if n >= len(texts):
            raise SystemExit('HINT_ITEMS %r: the boss has %d hint texts' % ((m, boss, n), len(texts)))
        out[texts[n]] = items
    return out
