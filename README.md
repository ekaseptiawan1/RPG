# Dawn of Eldoria — Godot 4 RPG

A self-contained 2D top-down fantasy action RPG prototype, written in GDScript and focused on Android phones in landscape orientation. The current art is drawn procedurally in a pixel-art style, so no external asset packs are required.

## Current features

- Three explorable areas: village, forest, and shadow dungeon.
- Procedural pixel-art hero with four-direction facing, a four-frame walk cycle, idle state, and directional sword-swing effect.
- Real-time melee combat, enemy health bars, and a large dungeon boss.
- Character progression: HP, level, XP, gold, and skill points.
- Magic system with a regenerating mana pool and an on-screen mana bar.
- Active Fireball spell: automatically targets the nearest enemy within range, deals skill-level-scaled damage, and uses mana and a cooldown.
- Active Heal spell: restores skill-level-scaled HP, using mana and a cooldown.
- Touch-accessible magic buttons for Android landscape play.
- Magic skill tree: spend one earned skill point to upgrade Fireball or Heal, each up to level 5.
- Mana capacity increases when the character levels up; each level also grants one skill point.
- Android inventory/equipment panel with weapon, armor, helmet, accessory, attack, defense, HP, gold, and potion count.
- Four equipment slots with upgrades that affect attack/defense and add visible character details.
- Quest to defeat five forest Slimes, then unlock the dungeon; boss reward and persistent save data.
- On-device save file at `user://eldoria_save.json`, including mana, spell levels, and unspent skill points.
- Android touch joystick, attack, talk, inventory, Fireball, Heal, and skill-tree controls.

## Android-first development status

The current animation pass is procedural and does not yet use an imported sprite-sheet texture or Godot SpriteFrames resource. The project uses the GL Compatibility renderer for broad Android support. The source has not yet been run through the Godot editor in this environment; open it in Godot 4.x and check the debugger before exporting.

## Open the project

1. Install Godot 4.x.
2. Download the ZIP from the `new-rpg-game` branch or clone this repository.
3. In Godot Project Manager choose **Import** and select `project.godot`.
4. Open the project and press **Run**.

## Controls

| Action | Android |
|---|---|
| Move | Virtual joystick |
| Attack | Red attack button |
| Talk / interact | Gold button |
| Open inventory | Blue bag button |
| Cast Fireball | Blue magic button |
| Cast Heal | Green magic button |
| Open skill tree | Tap **SKILL** near the top of the screen |
| Upgrade a spell | Tap its row in the skill-tree panel |
| Use potion | Inventory panel |

Keyboard input remains available for editor-side development: WASD/arrow keys to move, Space to attack, E to interact, I to open inventory, Q to cast Fireball, F to cast Heal, K to open/close the skill tree, H to use a potion, and F5 to save.

## Progression route

1. Speak with the Elder in the village.
2. Enter the forest through the eastern gate.
3. Defeat five Slimes and return to the Elder.
4. Collect the quest reward; the northern dungeon gate unlocks.
5. Enter the dungeon, defeat the Shadow Boss, and collect the Boss Core.
6. Defeat enemies to gain XP. Each character level grants one skill point and increases maximum mana.
7. Open the skill tree and spend points to strengthen Fireball or Heal.

## Project structure

- `project.godot` — Godot project configuration.
- `scenes/main.tscn` — main scene.
- `scripts/game.gd` — game loop, procedural visuals, combat, magic, skill tree, zones, inventory, upgrades, quest, and save/load.

## Android export

This repository contains the editable Godot source project, not a prebuilt APK. Configure an Android export preset in Godot and install the Android build template, SDK, and JDK as described in the official [Godot Android export documentation](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html).
