# Changelog

## 1.7.0

### Themes

- **DragonUI:** With DragonUI installed, the **Theme** option on the General options page offers a DragonUI theme:
  metal-framed windows on rock, red buttons, and DragonUI's own dropdowns, checkboxes and scroll bars.
- **Cognac:** Scroll bars have a gold capsule for their thumb, and button labels sit centered on their plates.
- **A Missing Theme Stays Picked:** If a theme you picked comes from another addon, such as DragonUI, and that addon
  is off for a session, InstanceGPS draws its default theme meanwhile and goes back to yours once it's back.
- **Themes from Other Addons:** Theme pack addons can add their own themes to the **Theme** option.

### Menus

- **Boss Tracker Menu:** The boss tracker's right-click menu grows to fit its longest entry, so long instance names
  are no longer cut off. Dropdown menus fit their longest choice too.
- **Dropdown Tooltips:** Hovering a dropdown shows its choice in a tooltip only when the choice is cut off.
- **Option Tooltips:** The tooltips on the options pages are shorter.

## 1.6.0

### Bosses on Patrol

- **Patrol Paths:** Bosses that walk a patrol route are now met along it. Near the path, the arrow leads you along
  it toward the boss instead of to their empty starting spot.
- **Dungeon Map and Minimap:** The next boss's patrol path shows in blue on the dungeon map and, with Path on the
  Minimap on, on the minimap. The minimap's gold line ends where the arrow leads.

### Stratholme

- **Service Entrance:** The route from the Service Entrance now stays on the Undead side: Barthilas, the three
  ziggurats, Ramstein and Baron Rivendare. The Main Gate route still covers every boss.
- **Barthilas:** From the Service Entrance, the arrow takes you to where Barthilas runs once you open the Service
  Gate, not to where he first stands.

### Razorfen Kraul

- **Agathelos the Raging:** The route meets him beside the ward that calls him out of his pen, a much shorter walk.

### Map Levels

- **Blackrock Spire and Shadowfang Keep:** Each floor of these dungeons now counts as its own level, so the arrow can
  tell you when your target is above or below you. Scholomance, Blackwing Lair and the Oculus are improved the same
  way.
- **Quest Stops:** Quest stops now land on the right level and on the route whose boss is closest in height.

### Arrow

- **Right-Click Menu:** Right-clicking the arrow or the 3D view now offers only what affects where it leads: Skip This
  Quest Stop, the route or wing to follow, Turn Off Navigation Here and Options. The display switches stay on the
  tracker title's menu and the Options page.

### Fixes

- **UI Scale Addons:** With an addon that sets its own UI scale, such as DragonUI, InstanceGPS's windows came up at
  the wrong size after a login or reload. They now follow the UI scale whenever it changes.
