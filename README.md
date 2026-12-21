# Dawn of Eldoria — Godot 4 RPG

A self-contained 2D top-down fantasy action RPG prototype, written in GDScript and focused on Android phones in landscape orientation. The current art is drawn procedurally in a pixel-art style, so no external asset packs are required.

## Current features

- Three explorable areas: village, forest, and shadow dungeon.
- Procedural pixel-art hero with four-direction facing, a four-frame walk cycle, idle state, and a directional sword-swing effect; NPC visuals are also procedural.
- Real-time combat, enemy health bars, and a large dungeon boss.
- Character progression: HP, level, XP, gold.
- Android inventory/equipment panel showing equipped gear, attack, defense, HP, gold, and potion count.
- Potion healing and four equipment slots: weapon, armor, helmet, and accessory. Equipment upgrades affect attack/defense and add visible character details.
- Quest to defeat five forest Slimes, then unlock the dungeon.
- Boss reward and persistent save data in `user://eldoria_save.json`.
- Android touch joystick, attack, talk, and inventory controls. Keyboard input remains available for editor-side development.

## Android-first development status\n\nThe current animation pass is procedural and does not yet use an imported sprite-sheet texture or Godot SpriteFrames resource. This keeps the prototype asset-free while establishing the directional animation states; dedicated sprite-sheet artwork is a follow-on task. The project uses the GL Compatibility renderer for broad Android support.\n\n## Open the project

1. Install Godot 4.x.
2. Download the ZIP from the `new-rpg-game` branch or clone this repository.
3. In Godot Project Manager choose **Import** and select `project.godot`.
4. Open the project and press **Run**.

## Controls

| Action | Desktop | Android |
|---|---|---|
| Move | WASD / Arrow keys | Virtual joystick |
| Attack | Space | Red attack button |
| Talk / interact | E | Gold button |
| Open inventory | I | Blue bag button |
| Use potion | H | Inventory button |
| Upgrade weapon | 1 | Inventory button |
| Upgrade armor | 2 | Inventory button |
| Save | F5 / auto-save | Auto-save on pause/close |

## Progression route

1. Speak with the Elder in the village.
2. Enter the forest through the eastern gate.
3. Defeat five Slimes and return to the Elder.
4. Collect the quest reward; the northern dungeon gate unlocks.
5. Enter the dungeon, defeat the Shadow Boss, and collect the Boss Core.

## Project structure

- `project.godot` — Godot project configuration.
- `scenes/main.tscn` — main scene.
- `scripts/game.gd` — game loop, procedural visuals, combat, zones, inventory, upgrades, quest, and save/load.

## Android export

This repository contains the editable Godot source project, not a prebuilt APK. Configure an Android export preset in Godot and install the Android build template, SDK, and JDK as described in the official [Godot Android export documentation](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html).

## Development notes

The visual characters and environment are currently drawn from GDScript primitives in a pixel-art style. Dedicated sprite sheets, frame-based animation resources, sound effects, richer collision/physics, and more quest content can be added in later iterations. This source has not yet been run through the Godot editor in this environment, so please open it in Godot 4.x and check the debugger before exporting.
