# WILDBOUND

**Build Your World. Survive Your Story.**

An original, modular 3D open-world wilderness survival/adventure module for
Godot 4, built for **Software Masters**. WILDBOUND ships a complete playable
valley plus reusable world, survival, atmosphere, wildlife and UI systems. The
included explorer is a reference player; the world exposes a documented
integration point for an existing player scene.

![WILDBOUND title screen](docs/screenshots/00_title.png)

---

## Status

| | |
|---|---|
| Engine | Godot 4.x, tested with **Godot 4.7.2** |
| Renderer | **Compatibility** (`gl_compatibility`) |
| Language | Typed GDScript, no C#, no plugins |
| Main scene | `res://main.tscn` |
| World scene | `res://scenes/world/world.tscn` |
| Module version | 0.1.0 |
| Test status | `validate`: 20 PASS / 0 FAIL · `traversal`: 4 PASS / 0 FAIL |

> **Important — no pre-existing project was available in the build sandbox.**
> The requested `Documents/SoftwareMasters/WILDBOUND` project was not present
> in this environment, so this delivery is a complete standalone Godot project
> with a reference player, rather than an in-place patch of your existing
> project. Nothing here overwrites an existing installation by itself. Follow
> the merge checklist in [INTEGRATION.md](INTEGRATION.md), and back up your
> project before copying files into it.

---

## What is included

- A 768 m × 768 m procedural valley with rolling meadow, mountain rim, forests,
  a river, a lake, trails, grass, flowers and rocks.
- A complete title → world → pause/settings → death/sleep loop.
- Third-person reference player with camera-relative movement, sprint and
  stamina, coyote time, jump buffering, fall damage, swimming, footsteps and
  interaction ray.
- Day/night cycle, dynamic sky, fog, weather (clear/overcast/rain), ambient
  soundscape and procedural audio.
- Survival basics: health, stamina, hunger, berries, wood, stone, eating,
  campfire lighting, sleeping and save/load.
- Four hand-built landmark areas: Wilder's Camp, the Elder Stones, the Ranger's
  Cabin and the old river bridge, plus trail signs and discovery banners.
- Wildlife-ready architecture with deer, rabbits and birds already roaming.
- Modular scenes, scripts, materials, shaders and a single documented player
  swap-in point.

---

## Quick start

1. Install **Godot 4.4 or newer** (4.7.2 recommended). No export templates or
   plugins are required to run the project from the editor.
2. Open `project.godot` in Godot. Let Godot finish importing assets.
3. Press **F5** (or the Play button). The title screen appears.
4. Choose **Begin a New Journey**.

If you are copying this folder into a larger project, do **not** overwrite your
existing `project.godot`, player scene or player scripts. See
[INTEGRATION.md](INTEGRATION.md) for the safe merge procedure.

### Command-line run

```bash
# from the folder containing project.godot
godot --path . --editor          # open in the editor
godot --path .                   # run the title screen
```

For CI or a machine without a display:

```bash
godot --headless --editor --path . --import
godot --headless --path . res://tests/validate.tscn
```

---

## Controls

| Action | Default binding |
|---|---|
| Move | `W` `A` `S` `D` |
| Sprint | `Shift` |
| Jump | `Space` |
| Look / camera | Mouse |
| Camera distance | Mouse wheel |
| Interact / gather / rest | `E` |
| Eat wild berries | `F` |
| Help / field notes | `H` |
| Pause / settings | `Esc` |
| Quick save | `F5` |
| Quick load | `F9` |

Bindings live in `project.godot` under `[input]` and can be remapped without
touching scripts.

---

## Feature tour

### The valley

The terrain is generated from a deterministic `TerrainConfig`
(`resources/terrain/wildbound_valley.tres`) and streamed into one optimized
`ArrayMesh` with vertex colours, plus a concave collision mesh. The same height
function is shared by the player, vegetation, water, landmarks and wildlife, so
everything sits on the ground consistently. The river and lake are carved into
the height field and rendered by a single water surface with depth tint, foam,
shore blending and sun glints.

![Camp at morning](docs/screenshots/10_camp_spawn.png)

### Survival loop

Gather fallen branches, river stones and berries; light the campfire with wood;
eat berries to restore hunger; rest at the campfire or cabin bed to pass time.
Health, stamina and hunger are owned by the `GameState` autoload, so future
systems can react through signals instead of polling.

### Landmarks and discovery

| Landmark | World position | What it adds |
|---|---|---|
| Wilder's Camp | `(82, -2)` | Tent, fire ring, log seats, lantern, starting supplies |
| Elder Stones | `(-168, 52)` | Monolith circle, altar, lore discovery |
| Ranger's Cabin | `(186, 46)` | Enterable cabin, porch ramp, bed, fireplace, warm windows |
| Old River Bridge | `(32, 60)` | Walkable plank bridge, lanterns, river crossing |

![The old river bridge](docs/screenshots/13_bridge_side.png)

Each landmark has a `DiscoveryArea` trigger that records a one-time discovery in
`GameState.discoveries` and shows a story banner. Signposts provide diegetic
directions without a quest marker.

### Atmosphere

`DayNightCycle` drives the sun, sky shader, fog, ambient light and colour
grading across dawn, day, dusk and night. `WeatherSystem` layers clear,
overcast and rain states on top, with rain particles and wind. `AmbientSoundscape`
cross-fades forest day/night beds, river and wind loops. All audio is generated
by `tools/generate_audio.py`; all textures by `tools/generate_textures.py`, so
the module has no runtime downloads or paid asset dependency.

![Stone circle](docs/screenshots/15_stone_circle.png)

### Wildlife-ready architecture

`AnimalBase` implements shared wander/graze/flee behaviour, terrain grounding
and simple avoidance. `WildlifeManager` scatters deer and rabbits across the
valley; `BirdFlock` adds ambient birds. New species can extend `AnimalBase` and
register with the manager without changing the world scene. Animals are on the
**Wildlife** physics layer and do not block the player.

---

## Project structure

```text
WILDBOUND/
├── project.godot                 # settings, autoloads, input, layers, renderer
├── main.tscn / scripts/main.gd   # title → world → title flow
├── scenes/
│   ├── world/                    # terrain, water, vegetation, world composition
│   ├── player/                   # reference player scene
│   ├── environment/              # day/night scene
│   ├── landmarks/                # camp, stone circle, cabin, bridge
│   ├── wildlife/                 # deer and rabbit scenes
│   └── ui/                       # title screen
├── scripts/
│   ├── world/                    # terrain, water, vegetation, landmarks, interaction
│   ├── player/                   # controller, camera, procedural model
│   ├── environment/              # day/night, weather, ambience
│   ├── wildlife/                 # animal base, manager, birds
│   └── ui/                       # HUD, compass, title
├── systems/                      # GameState, TimeSystem, SaveSystem, AudioDirector, MeshFactory
├── resources/terrain/            # TerrainConfig resource
├── assets/                       # generated textures, materials, audio, fonts
├── shaders/                      # terrain, water, foliage, grass, sky
├── tests/                        # headless validation, traversal, captures, perf
├── tools/                        # reproducible asset generators
└── docs/                         # screenshots and delivery notes
```

All gameplay scripts are independent scenes or autoloads. The world composes
them; it does not contain hard-coded copies of their logic. That keeps the
module expandable: add a new landmark as its own scene, add a new animal as an
`AnimalBase` subclass, or add a new survival system as an autoload that listens
to `GameState` signals.

---

## Player integration (short version)

Open `scenes/world/world.tscn`, select the **World** root, and assign your
existing player's `PackedScene` to the exported **`player_scene`** property. The
world instantiates it at the `PlayerSpawn` marker, grounds it on the terrain and
calls optional `set_camera_yaw()` / `set_velocity_safe()` hooks. Your player must
be a `Node3D` (normally `CharacterBody3D`) in the `player` group and should
collide with the **World** layer.

That is the whole swap. The included `scenes/player/player.tscn` remains
untouched as a fallback and reference. Full details, the optional API contract,
collision layers and a merge checklist are in **[INTEGRATION.md](INTEGRATION.md)**.

---

## Performance

WILDBOUND targets modest desktop hardware with the Compatibility renderer:

- Terrain is one mesh; collision is one concave shape.
- Trees, rocks, grass and flowers are **MultiMesh** instances.
- Grass uses 52,000 instances with a 240 m visibility range and no shadow pass.
- 1,400 trees, 260 rocks, 1,400 flowers and 36 animals are active in the full
  valley.
- Shadows use one 2048 px directional shadow map; grass and flowers do not cast
  shadows.
- No SDFGI, volumetric fog, SSR or other costly Compatibility-incompatible
  features.

Measured in the build sandbox (software llvmpipe, 1600×900):

```text
Vegetation: 1400 trees, 260 rocks, 52000 grass tufts, 1400 flowers
PERF draw_calls=1263 objects=1514 primitives=3114382 static_mem_mb=96.9
```

The sandbox has **no GPU**, so its 1 FPS reading under llvmpipe is not a
hardware benchmark. Draw calls and primitive counts are the useful figures; a
normal integrated GPU should render this scene comfortably at 1080p. If you
need more headroom, lower `grass_target` or `tree_target` on the Vegetation
node in `scenes/world/vegetation.tscn`, or lower the shadow map size in
`project.godot`.

---

## Testing

The repository includes automated checks that run without a display:

```bash
godot --headless --path . res://tests/validate.tscn
godot --headless --path . res://tests/traversal.tscn
```

`validate` covers spawning, terrain contact, wildlife, campfire fuel, pickups,
HUD messages, day/night lighting, save/load round-trip and landmark discovery.
`traversal` physically walks the player across the bridge and through the cabin
door, checking that neither route falls through or blocks.

The last recorded runs both finish with **0 failures**. Screenshot QA,
performance capture and reproduction commands are documented in
**[TESTING.md](TESTING.md)**.

---

## Documentation map

| Document | Contents |
|---|---|
| [README.md](README.md) | This overview, install, controls, features, performance |
| [INTEGRATION.md](INTEGRATION.md) | Safe merge and existing-player swap-in contract |
| [FILE_MANIFEST.md](FILE_MANIFEST.md) | Every delivered source/asset file and its purpose |
| [TESTING.md](TESTING.md) | Test commands, results, screenshot QA, known limits |
| [docs/PROJECT_NOTES.md](docs/PROJECT_NOTES.md) | Build decisions and extension notes |

---

## Compatibility and licensing

- Godot 4.4+ (developed and tested on 4.7.2), Compatibility renderer.
- No paid plugins, marketplace assets or network services.
- Code and generated assets in this module are released under the MIT license;
  see [LICENSE.md](LICENSE.md).
- **Cinzel** and **Inter** fonts are licensed under the SIL Open Font License;
  the license texts are included in `assets/fonts/`.

---

*WILDBOUND — a Software Masters module. Build your world. Survive your story.*
