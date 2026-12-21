# Dawn of Eldoria — Godot 4 RPG

A self-contained 2D top-down fantasy action RPG prototype, written in GDScript and focused on Android phones in landscape orientation. The current art is drawn procedurally in a pixel-art style, so no external asset packs are required.

## Current features

- Five explorable areas: village, forest, Shadow Shrine, Crystal Cave, and Inferno Caldera.
- Procedural pixel-art hero, Elder NPC, and village merchant.
- Real-time melee combat, enemy health bars, and three unique dungeon bosses with distinct stats and rewards.
- Crystal Cave: Crystal Wisps and the Crystal Guardian; boss reward is a Crystal Heart, 220 Gold, 300 XP, and +25 maximum Mana.
- Inferno Caldera: Ember Hounds and the Inferno King; boss reward is an Inferno Sigil, 400 Gold, 500 XP, and +30 maximum HP.
- Shadow Shrine boss reward remains the Boss Core, 100 Gold, and 150 XP. Defeating it unlocks Crystal Cave; defeating the Crystal Guardian unlocks Inferno Caldera.
- Dungeon unlock flags persist in the on-device save file. Crystal Shards and Ember Scales can drop from their respective dungeon monsters.
- Character progression: HP, level, XP, gold, mana, and skill points.
- Active Fireball and Heal spells, regenerating mana, and an upgradeable magic skill tree.
- Village merchant with a buy/sell interface designed for Android landscape touch.
- Buy Potions for 25 Gold and upgrade weapon, armor, helmet, and accessory using the existing escalating upgrade prices.
- Sell monster materials one item per transaction: Slime Gel for 4 Gold, Forest Herb for 8 Gold, and Boss Core for 75 Gold.
- Transaction checks prevent purchases without enough Gold and sales without stock; Gold and inventory counts update and save immediately.
- Quest to defeat five forest Slimes, then unlock the dungeon; boss reward and persistent save data.
- On-device save file at `user://eldoria_save.json`, including equipment, inventory, magic progression, currency, and each dungeon boss completion flag.
- Android touch joystick, attack, talk/interact, inventory, Fireball, Heal, and skill-tree controls.
- Procedurally generated looping fantasy background music and sound effects for sword hits, Fireball, Heal, and level-ups; audio is synthesized locally at runtime, so no external audio downloads are required.
- Combat feedback includes enemy hit flashes, expanding impact rings, and the existing sword-swing and spell effects.
- Android performance defaults: GL Compatibility renderer, 60 FPS cap, 60 physics ticks per second, pixel snapping, nearest-style pixel-art presentation, and landscape aspect preservation.
- Procedural audio is intentionally lightweight and uses short mono 22.05 kHz WAV streams; three SFX players allow brief effects to overlap.

## Android-first development status

The game is designed for Android phones in landscape orientation and uses the GL Compatibility renderer. Character and environment art are currently procedural; the animation pass does not yet use imported sprite sheets or Godot SpriteFrames resources. The Android touch hitboxes were separated and overlapping menu actions were guarded. Save loading now validates the saved area and player position. The project still requires a successful Godot editor import and a physical Android device test before it can be called release-ready. The soundtrack and sound effects are synthesized at runtime rather than imported audio assets.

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
| Talk / interact | Gold button (near Elder or merchant) |
| Open inventory | Blue bag button |
| Cast Fireball / Heal | Blue / green magic buttons |
| Background music / effects | Automatic; device media volume controls playback |
| Open skill tree | Tap **SKILL** near the top of the screen |
| Use potion | Inventory panel |
| Merchant transactions | Stand near the PEDAGANG NPC, tap the gold interact button, then tap a shop row |

Keyboard input remains available for editor-side development: WASD/arrow keys to move, Space to attack, E to interact with nearby NPCs, I to open inventory, Q to cast Fireball, F to cast Heal, K to open/close the skill tree, H to use a potion, and F5 to save. Escape closes open panels.

## Progression route

1. Speak with the Elder in the village.
2. Visit the merchant near the center-right of the village to buy supplies or sell collected materials.
3. Enter the forest through the eastern gate.
4. Defeat five Slimes and return to the Elder.
5. Collect the quest reward; the northern dungeon gate unlocks.
6. Enter the Shadow Shrine, defeat the Shadow Boss, and collect the Boss Core.
7. Use the eastern passage to reach Crystal Cave; defeat the Crystal Guardian to earn the Crystal Heart and unlock the Inferno Caldera.
8. Explore Inferno Caldera, defeat the Inferno King, and claim the Inferno Sigil.
9. Return to the village through the southern exits and sell gathered materials to the merchant.

## Project structure

- `project.godot` — Godot project configuration.
- `scenes/main.tscn` — main scene.
- `scripts/game.gd` — game loop, procedural visuals, combat, magic, merchant economy, inventory, upgrades, quest, and save/load.

## Android export

- `export_presets.cfg` contains an Android debug APK preset (`com.ekaseptiawan.dawnofeldoria`) for arm64-v8a, landscape orientation, and immersive display.
- `.github/workflows/android-apk.yml` builds a debug APK automatically on pushes to `new-rpg-game` and can also be run manually from the GitHub Actions tab.
- The workflow uploads `DawnOfEldoria-debug.apk` as the `Dawn-of-Eldoria-Android-debug` artifact when the build succeeds.
- This is a debug-signed APK for direct device testing, not a production Play Store release. A private release keystore must be configured separately for a distributable release build.
- The build workflow uses Godot 4.3, Java 17, and the Android SDK. See the official [Godot 4.3 Android export guide](https://docs.godotengine.org/en/4.3/tutorials/export/exporting_for_android.html) and [command-line export guide](https://docs.godotengine.org/en/4.3/tutorials/editor/command_line_tutorial.html).
