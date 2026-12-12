# WILDBOUND — File Manifest

Every delivered source, scene, resource and asset file is listed below with its
purpose. Godot-generated metadata (`.uid`, `.import`) and the local `.godot/`
import cache are intentionally not listed: Godot recreates them on first import,
and they contain no project logic. The `.godot/` folder is excluded from the
download package.

**Total listed files: 132.**

---

## Root

| File | Purpose |
|---|---|
| `README.md` | Project overview, installation, controls, features, performance and documentation map |
| `INTEGRATION.md` | Safe merge guide and existing-player swap-in contract |
| `FILE_MANIFEST.md` | This file: every delivered file and purpose |
| `TESTING.md` | Test commands, recorded results, screenshot QA and known limits |
| `LICENSE.md` | MIT license for module code and generated assets; font licensing note |
| `project.godot` | Godot project settings: Compatibility renderer, autoloads, input map, physics layers, 1600×900 window, gravity, audio buses |
| `main.tscn` | Minimal boot scene; attaches `scripts/main.gd` |
| `icon.svg` | Project icon |

---

## Scenes

| File | Purpose |
|---|---|
| `scenes/world/world.tscn` | Composed playable valley; terrain, water, vegetation, environment, wildlife, landmarks, signs, resources, player spawn and HUD |
| `scenes/world/terrain.tscn` | Terrain node with `WildTerrain` script and `TerrainConfig` resource |
| `scenes/world/water.tscn` | Water surface with `WorldWater` script |
| `scenes/world/vegetation.tscn` | Vegetation scatter node with tree, rock, grass and flower targets |
| `scenes/player/player.tscn` | Reference third-person explorer: CharacterBody3D, collision, procedural model, camera rig and interaction ray |
| `scenes/environment/day_night.tscn` | Sun, sky/environment and `DayNightCycle` script |
| `scenes/landmarks/camp.tscn` | Wilder's Camp landmark scene |
| `scenes/landmarks/stone_circle.tscn` | Elder Stones landmark scene |
| `scenes/landmarks/cabin.tscn` | Ranger's Cabin landmark scene |
| `scenes/landmarks/bridge.tscn` | Old river bridge landmark scene |
| `scenes/wildlife/deer.tscn` | Deer animal scene |
| `scenes/wildlife/rabbit.tscn` | Rabbit animal scene |
| `scenes/ui/title.tscn` | Title screen root scene |

---

## Scripts — world

| File | Purpose |
|---|---|
| `scripts/world/world.gd` | `WildboundWorld`: composes the valley, spawns the configured player at `PlayerSpawn`, sets game active, returns to title |
| `scripts/world/terrain.gd` | `WildTerrain`: deterministic height field, river/lake carving, trail flattening, bridge cuts, vertex-colour terrain mesh, height sampling, slope/trail/river queries, concave collision |
| `scripts/world/terrain_config.gd` | `TerrainConfig`: exported world size, resolution, seed, hill/mountain/river/lake/trail parameters |
| `scripts/world/water.gd` | `WorldWater`: water mesh, depth heightmap texture, shader parameters, shoreline setup |
| `scripts/world/vegetation_scatter.gd` | `VegetationScatter`: deterministic MultiMesh forests, rocks, grass and flowers with clearings, slope rules, collision for large props |
| `scripts/world/build_kit.gd` | `BuildKit`: primitive mesh, material, collider, label and light helpers used by landmarks |
| `scripts/world/interactable.gd` | `Interactable`: base class/signals for things the player can use |
| `scripts/world/resource_pickup.gd` | `ResourcePickup`: gatherable wood, stone and berry nodes with respawn |
| `scripts/world/resource_scatter.gd` | `ResourceScatter`: deterministic starter wood, berries and river stones around camp, bridge and lake |
| `scripts/world/campfire.gd` | `Campfire`: fuel, ignition, flame/light/smoke, sleep interaction and save state |
| `scripts/world/signpost.gd` | `Signpost`: readable trail sign with title/body message |
| `scripts/world/discovery_area.gd` | `DiscoveryArea`: one-time landmark trigger and story banner |
| `scripts/world/bed.gd` | `CabinBed`: rest/sleep interaction inside the cabin |
| `scripts/world/camp.gd` | `WilderCamp`: tent, fire ring, logs, lantern, supplies, camp sign and clearing |
| `scripts/world/stone_circle.gd` | `StoneCircle`: monolith ring, altar and Elder Stones lore |
| `scripts/world/cabin.gd` | `RangerCabin`: foundation, log walls, door opening, porch, stone access ramp, roof, chimney, windows, fireplace, bed and lantern |
| `scripts/world/bridge.gd` | `RiverBridge`: deck planks, abutments, ramps, railings, lanterns and bridge discovery |

---

## Scripts — player

| File | Purpose |
|---|---|
| `scripts/player/player.gd` | `WildboundPlayer`: camera-relative movement, acceleration, sprint/stamina, coyote time, jump buffering, fall damage, swimming, footsteps, interaction ray, respawn and save hooks |
| `scripts/player/third_person_camera.gd` | `ThirdPersonCamera`: mouse look, spring-arm collision, zoom, cursor capture and enable/disable |
| `scripts/player/player_model.gd` | `ExplorerModel`: procedural low-poly explorer body, walk/idle/jump animation and water pose |

---

## Scripts — environment

| File | Purpose |
|---|---|
| `scripts/environment/day_night_cycle.gd` | `DayNightCycle`: sun angle, sky shader, fog, ambient light, colour grading, weather cloudiness and lightning hooks |
| `scripts/environment/weather_system.gd` | `WeatherSystem`: clear/overcast/rain state machine, rain particles and wind response |
| `scripts/environment/ambient_soundscape.gd` | `AmbientSoundscape`: forest day/night, river and wind ambience cross-fades |

---

## Scripts — wildlife

| File | Purpose |
|---|---|
| `scripts/wildlife/animal_base.gd` | `AnimalBase`: shared wander, graze, flee, terrain grounding and animation hooks |
| `scripts/wildlife/wildlife_manager.gd` | `WildlifeManager`: deterministic deer/rabbit scatter and population management |
| `scripts/wildlife/bird_flock.gd` | `BirdFlock`: ambient bird flock motion and calls |

---

## Scripts — UI and flow

| File | Purpose |
|---|---|
| `scripts/main.gd` | Title → world → title flow, continue-save application |
| `scripts/ui/hud.gd` | `WildboundHUD`: vitals, inventory, compass, prompts, notifications, pause, settings, help, death, sleep, quick save/load |
| `scripts/ui/compass_bar.gd` | `CompassBar`: heading strip and cardinal markers |
| `scripts/ui/title_screen.gd` | `TitleScreen`: title layout, background, menu buttons, ambience and field notes |

---

## Systems (autoloads and shared helpers)

| File | Purpose |
|---|---|
| `systems/game_state.gd` | `GameState` autoload: health/stamina/hunger, inventory, discoveries, settings, signals, notifications and new-game reset |
| `systems/time_system.gd` | `TimeSystem` autoload: day/hour clock, time scale, sleep skip, phase and sun-angle helpers, serialization |
| `systems/save_system.gd` | `SaveSystem` autoload: versioned JSON save/load of vitals, inventory, time, player position/yaw and discoveries |
| `systems/audio_director.gd` | `AudioDirector` autoload: SFX pool, UI sounds, footsteps, 3D audio and bus volume settings |
| `systems/mesh_factory.gd` | `MeshFactory`: procedural pine/oak/birch trees, rocks, grass tufts, flowers and shared surface helper |

---

## Resources

| File | Purpose |
|---|---|
| `resources/terrain/wildbound_valley.tres` | `TerrainConfig` for the shipped valley: size, seed, hills, mountains, river, lake, trail and spawn |

---

## Shaders

| File | Purpose |
|---|---|
| `shaders/terrain.gdshader` | Triplanar-ish terrain colouring, slope/rock/sand palette, grass tint, height fog and trail blending |
| `shaders/water.gdshader` | Water depth tint, shore foam, wave normals, sun glints and transparency |
| `shaders/sky.gdshader` | Procedural sky with sun disc, horizon gradient, clouds and night colours |
| `shaders/foliage.gdshader` | Wind-swayed foliage with instance colour variation |
| `shaders/grass.gdshader` | Wind-swayed grass cards with alpha and instance colour |

---

## Assets — audio (procedurally generated)

| File | Purpose |
|---|---|
| `assets/audio/default_bus_layout.tres` | Master/Music/Ambience/SFX/UI bus layout |
| `assets/audio/wind_loop.ogg` | Looping wind ambience |
| `assets/audio/river_loop.ogg` | Looping river ambience near water |
| `assets/audio/forest_day.ogg` | Daytime forest ambience bed |
| `assets/audio/forest_night.ogg` | Night forest ambience bed |
| `assets/audio/rain_loop.ogg` | Rain ambience loop |
| `assets/audio/fire_loop.ogg` | Campfire loop |
| `assets/audio/fire_light.ogg` | Campfire ignition sound |
| `assets/audio/footstep_grass_1.ogg` | Grass footstep variant 1 |
| `assets/audio/footstep_grass_2.ogg` | Grass footstep variant 2 |
| `assets/audio/footstep_grass_3.ogg` | Grass footstep variant 3 |
| `assets/audio/footstep_grass_4.ogg` | Grass footstep variant 4 |
| `assets/audio/footstep_water.ogg` | Water footstep |
| `assets/audio/jump.ogg` | Jump sound |
| `assets/audio/land.ogg` | Landing sound |
| `assets/audio/hurt.ogg` | Damage sound |
| `assets/audio/eat.ogg` | Eating berries |
| `assets/audio/pickup.ogg` | Resource pickup |
| `assets/audio/discover.ogg` | Discovery banner |
| `assets/audio/sleep.ogg` | Sleep transition |
| `assets/audio/error.ogg` | Blocked/invalid action |
| `assets/audio/ui_click.ogg` | UI click |
| `assets/audio/ui_hover.ogg` | UI hover |

---

## Assets — materials

| File | Purpose |
|---|---|
| `assets/materials/terrain.tres` | Terrain material using the terrain shader |
| `assets/materials/water.tres` | Water material using the water shader |
| `assets/materials/sky.tres` | Sky material using the sky shader |
| `assets/materials/default_env.tres` | Project default environment |
| `assets/materials/bark.tres` | Generic tree bark |
| `assets/materials/bark_birch.tres` | Birch bark |
| `assets/materials/canvas.tres` | Tent/canvas fabric |
| `assets/materials/flame.tres` | Campfire flame card |
| `assets/materials/flower.tres` | Flower card material |
| `assets/materials/foliage_oak.tres` | Oak foliage |
| `assets/materials/foliage_pine.tres` | Pine foliage |
| `assets/materials/foliage_birch.tres` | Birch foliage |
| `assets/materials/grass.tres` | Grass card material |
| `assets/materials/rain.tres` | Rain particle material |
| `assets/materials/rock.tres` | Rock/cliff material |
| `assets/materials/stone.tres` | Stone landmark material |
| `assets/materials/wood.tres` | Planks, logs and camp wood |

---

## Assets — textures

| File | Purpose |
|---|---|
| `assets/textures/bark_detail.png` | Procedural bark grain detail |
| `assets/textures/rock_detail.png` | Procedural rock grain detail |
| `assets/textures/grass_detail.png` | Ground/grass detail texture |
| `assets/textures/grass_blade.png` | Alpha grass blade card |
| `assets/textures/leaf_card.png` | Alpha leaf/foliage card |
| `assets/textures/flower.png` | Alpha flower card |
| `assets/textures/flame.png` | Alpha campfire flame card |
| `assets/textures/title_bg.png` | Title screen valley vista (captured from the game) |

---

## Assets — fonts

| File | Purpose |
|---|---|
| `assets/fonts/Cinzel.ttf` | Display font for title and headings |
| `assets/fonts/Inter.ttf` | Body/UI font |
| `assets/fonts/OFL-Cinzel.txt` | SIL Open Font License text for Cinzel |
| `assets/fonts/OFL-Inter.txt` | SIL Open Font License text for Inter |

---

## Tests and QA tools

| File | Purpose |
|---|---|
| `tests/validate.gd` | Headless integration test: spawn, terrain, wildlife, campfire, pickups, HUD, day/night, save/load, landmarks |
| `tests/validate.tscn` | Scene wrapper for `validate.gd` |
| `tests/traversal.gd` | Headless movement test: bridge crossing and cabin entry |
| `tests/traversal.tscn` | Scene wrapper for `traversal.gd` |
| `tests/gameplay_capture.gd` | Graphical screenshot harness for camp, night fire, bridge, cabin, stone circle, lake and title vista |
| `tests/gameplay_capture.tscn` | Scene wrapper for the capture harness |
| `tests/title_capture.gd` | Graphical title-screen capture harness |
| `tests/title_capture.tscn` | Scene wrapper for the title capture |
| `tests/perf_probe.gd` | Runtime FPS/draw-call/primitive/memory probe |
| `tests/perf_probe.tscn` | Scene wrapper for the performance probe |
| `tests/probe.gd` | Terrain height probe for spawn, camp, cabin, bridge, lake and river |

---

## Tools

| File | Purpose |
|---|---|
| `tools/generate_audio.py` | Reproducible procedural OGG generator for all shipped audio |
| `tools/generate_textures.py` | Reproducible procedural PNG generator for all shipped textures |

---

## Documentation and screenshots

| File | Purpose |
|---|---|
| `docs/PROJECT_NOTES.md` | Build decisions, extension points and known limitations |
| `docs/screenshots/00_title.png` | Title screen QA capture |
| `docs/screenshots/10_camp_spawn.png` | Wilder's Camp from the trail |
| `docs/screenshots/11_campfire_lit.png` | Campfire at night |
| `docs/screenshots/12_bridge_deck.png` | View across the old bridge |
| `docs/screenshots/13_bridge_side.png` | Elevated bridge/river crossing view |
| `docs/screenshots/14_cabin.png` | Ranger's Cabin with access ramp |
| `docs/screenshots/15_stone_circle.png` | Elder Stones circle |
| `docs/screenshots/16_lake.png` | Lake and shoreline |
| `docs/screenshots/17_title_vista.png` | Camp and valley vista used as the title background |

---

## Godot-generated files (not shipped)

When the project is imported, Godot creates:

- `.godot/` — import cache, shader cache and editor metadata (excluded).
- `*.uid` — stable resource identifiers for scripts and shaders.
- `*.import` — import settings for images, audio and fonts.

These are regenerated automatically from the listed source files and are not
required for delivery. If your version of Godot uses different UID behavior,
letting it reimport the project is the correct fix; do not copy a `.godot`
folder between machines.
