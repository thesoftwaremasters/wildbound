# WILDBOUND — Integration Guide

This guide covers two situations:

1. **Using WILDBOUND as a module inside an existing Godot project.**
2. **Swapping the included reference player for your existing player.**

The design goal is that WILDBOUND never edits or overwrites your player. The
world owns the environment and instantiates *your* player scene at a marker.

---

## 1. What the world needs

The world scene is `scenes/world/world.tscn`. Its root (`WildboundWorld`) has:

| Export | Default | Meaning |
|---|---|---|
| `player_scene` | `res://scenes/player/player.tscn` | PackedScene instantiated at spawn |
| `spawn_path` | `PlayerSpawn` | Marker used for the starting position |
| `start_camera_yaw` | `2.12` | Initial camera yaw passed to the player |
| `show_intro` | `true` | Shows the “You wake at Wilder’s Camp” notification |

The player contract is intentionally small:

**Required**

- Root node is a `Node3D` (normally `CharacterBody3D`).
- The node is in the **`player`** group.
- The player scene handles its own input, movement and camera.
- The player collides with the world. At minimum set
  `collision_mask` to include **World** (bit 1); the reference player uses
  `1 | 4 | 16` (World + Wildlife + Props).
- The player has a camera (or accepts that WILDBOUND's HUD will not show
  third-person interaction prompts).

**Optional hooks (called only if present)**

| Member | Called by | Purpose |
|---|---|---|
| `set_camera_yaw(yaw: float)` | World spawn, save load | Face the player/camera on spawn or load |
| `set_velocity_safe(v: Vector3)` | World spawn | Zero inherited velocity after teleport |
| `camera_yaw` property | SaveSystem | Saved and restored as the player's yaw |
| `spawn_point: Vector3` | World spawn | Reference player respawn point; ignored by custom players |
| `controls_enabled: bool` | HUD pause | HUD toggles this when pausing; optional |
| `interaction_changed(prompt, target)` signal | HUD | Drives the “E — Gather” prompt; optional |
| `try_interact()` | — | The reference player calls this on `E`; custom players use their own interaction |

If your player does not implement the optional members, WILDBOUND still runs.
The HUD simply won't display vitals-specific prompts for that player, and save
files will not store a camera yaw for it. Everything else (terrain, water,
wildlife, landmarks, time, weather, ambient audio, discovery triggers) works.

---

## 2. Swap in your existing player (recommended path)

1. **Back up your project.** Use version control or a zip copy before merging.
2. Open `scenes/world/world.tscn` in Godot.
3. Select the **World** root node.
4. In the Inspector, find **Player Scene**.
5. Drag your existing player's `.tscn` from the FileSystem dock onto that slot,
   or click the slot and choose **Quick Load**.
6. Make sure your player scene root:
   - is a `Node3D` / `CharacterBody3D`,
   - is in the `player` group,
   - has a collision shape,
   - has its own camera and input handling.
7. Run the world. The world instantiates your scene at `PlayerSpawn`
   (`(92, 24, -8)`), places it on the terrain, and calls the optional hooks.

Your original player files are **not modified**. The bundled
`scenes/player/player.tscn` stays as a fallback; to restore it, assign that
scene back to `player_scene`.

### Alternative: place the player under PlayerSpawn

If you prefer to keep the player as a permanent child of the world:

1. Set `player_scene` to **empty**.
2. Add your player instance under `PlayerSpawn` in `world.tscn`.
3. Ensure it is in the `player` group **before** the world's `_ready()` runs.

With `player_scene` empty, `WildboundWorld._spawn_player()` falls back to the
first node in the `player` group and then grounds it at `PlayerSpawn`. This path
is less deterministic than assigning `player_scene`, so it is not the
recommended option for a production merge.

---

## 3. Using the module in an existing project

WILDBOUND is a self-contained Godot project. To use it as a module:

### 3.1 Copy without overwriting

Copy these folders into a new subfolder of your project, for example
`res://WILDBOUND/`:

```text
scenes/  scripts/  systems/  assets/  shaders/  resources/
```

Do **not** copy WILDBOUND's `project.godot` over your own. Instead, merge the
settings listed below. Do not copy `main.tscn` over your main scene; instantiate
`scenes/world/world.tscn` from your own flow.

### 3.2 Required project settings

| Setting | Value | Why |
|---|---|---|
| Rendering method | `gl_compatibility` | The shaders and materials are authored for Compatibility |
| Autoload `GameState` | `*res://systems/game_state.gd` | Vitals, inventory, discoveries, settings |
| Autoload `TimeSystem` | `*res://systems/time_system.gd` | Clock, day/night, sleep |
| Autoload `AudioDirector` | `*res://systems/audio_director.gd` | SFX pool and audio buses |
| Autoload `SaveSystem` | `*res://systems/save_system.gd` | JSON save/load |
| Input actions | `move_forward`, `move_back`, `move_left`, `move_right`, `jump`, `sprint`, `interact`, `eat`, `pause`, `toggle_help`, `quick_save`, `quick_load` | Player and HUD bindings |
| Physics layers 1–7 | World, Player, Wildlife, Water, Props, Interactable, CameraObstacle | Landmark and interaction queries |
| Default gravity | `24.0` | Matches player jump/fall tuning |

Copy the relevant blocks from WILDBOUND's `project.godot`, or use Godot's
**Project → Project Settings → Input Map** and **Layer Names → 3D Physics** to
add them manually.

### 3.3 Physics layers

| Bit | Name | Used by |
|---|---|---|
| 1 | World | Terrain, props, bridge, cabin |
| 2 | Player | Player body |
| 3 | Wildlife | Deer, rabbits |
| 4 | Water | Reserved for water bodies |
| 5 | Props | Trees, rocks, camp props |
| 6 | Interactable | Resource pickups, campfire, bed, signs |
| 7 | CameraObstacle | Camera collision geometry |

The reference player uses `collision_layer = 2` and
`collision_mask = 1 | 4 | 16` (21). Its interaction ray uses
`collision_mask = 1 | 5 | 6` (49) and `collide_with_areas = true`. The camera
spring arm uses `collision_mask = 17` (World + CameraObstacle).

### 3.4 World flow

`scripts/main.gd` is only a wrapper:

- `show_title()` instantiates `scenes/ui/title.tscn`.
- `_start_game()` instantiates `scenes/world/world.tscn`.
- `return_to_title()` tears the world down and shows the title again.

If your project already has a menu flow, skip `main.gd` and instantiate
`world.tscn` directly. `World` sets `GameState.game_active = true` and handles
the player spawn. To return to your menu, call `GameState.end_game()` and free
the world instance.

### 3.5 Save compatibility

Save data lives at `user://wildbound_save.json` and is versioned (`SAVE_VERSION
= 1`). The save contains:

- vitals and inventory,
- time/day,
- player position and `camera_yaw`,
- discoveries,
- world seed metadata.

`SaveSystem.apply_save()` searches for a node in the `player` group, sets its
position and calls `set_camera_yaw()` if available. Your existing player can
ignore the rest; no player script needs to be rewritten.

### 3.6 HUD compatibility

`WildboundHUD` finds the player through the `player` group. It:

- displays GameState vitals and inventory,
- shows interaction prompts when the player emits `interaction_changed`,
- handles pause, settings, help, quick save/load, death and sleep.

If your existing player does not emit `interaction_changed`, the HUD simply
won't show the contextual prompt. You can hide the HUD by removing the `HUD`
node from the world scene, or keep it for vitals and notifications. No errors
are raised for a custom player that lacks the optional members.

---

## 4. Merge checklist

Use this before copying files into `Documents/SoftwareMasters/WILDBOUND`:

- [ ] Back up the existing project (zip or git commit).
- [ ] Read `project.godot` settings and add only the WILDBOUND autoloads,
      input actions and physics layer names.
- [ ] Do not overwrite existing `player.gd`, `player.tscn`, `main.tscn` or
      `project.godot`.
- [ ] Copy WILDBOUND folders under a subfolder, or merge non-conflicting files.
- [ ] Open `scenes/world/world.tscn`; assign your player scene to
      `World.player_scene`.
- [ ] Confirm your player is in the `player` group and has a collision shape.
- [ ] Run `tests/validate.tscn` and `tests/traversal.tscn` headless.
- [ ] Run the game and walk across the bridge, into the cabin and around camp.
- [ ] Save with F5, quit, relaunch, and load with F9.

If something fails:

| Symptom | Check |
|---|---|
| Player falls through terrain | Player `collision_mask` includes World (1); terrain body exists |
| Player spawns in the air/at origin | `player_scene` root is Node3D; `PlayerSpawn` marker exists |
| Camera clips through hills | Camera spring arm mask includes World (1) and CameraObstacle (64) |
| No interaction prompts | Player emits `interaction_changed`; ray mask includes Interactable (32) |
| HUD vitals missing | HUD is present; GameState autoload exists |
| Save has no yaw | Player exposes `camera_yaw` or `set_camera_yaw()` |
| Shaders look wrong | Rendering method must be Compatibility, not Forward+ |

---

## 5. File ownership and preservation

The module uses namespaced class names (`WildboundPlayer`, `WildTerrain`,
`WildboundWorld`, `WildboundHUD`, etc.) to avoid collisions with existing
classes. If your project already defines a class with one of those names,
rename one side before merging.

No file in this delivery writes to your project on disk. The only runtime write
is the save file at `user://wildbound_save.json`, which Godot stores in the
user data directory, never inside the project folder.
