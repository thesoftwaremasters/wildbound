# WILDBOUND — Testing and QA

This document records what was tested, how to reproduce it, and what remains
outside the reach of a headless build sandbox.

---

## 1. Test environment

| | |
|---|---|
| Godot | 4.7.2 (`/usr/local/bin/godot`) |
| Renderer | Compatibility / OpenGL 3 |
| Display for captures | Xvfb, 1600×900×24, software llvmpipe |
| OS | Ubuntu Linux sandbox |
| Audio device | None (headless / virtual display) |

The sandbox has no GPU and no physical audio device. Rendering is verified with
software OpenGL; audio assets are loaded by the game but were not audibly
monitored.

---

## 2. Automated tests

### 2.1 Import check

```bash
cd /home/ubuntu/WILDBOUND
godot --headless --editor --path . --import
```

Expected: import completes with no `SCRIPT ERROR` or `Parse Error`. This was run
after adding or changing scripts; final run passed.

### 2.2 Integration validation

```bash
godot --headless --path . res://tests/validate.tscn
```

The scene exits with the number of failures. Final recorded output:

```text
PASS: player spawned
PASS: terrain exists
PASS: player rests on terrain (y=23.72, ground=23.72)
PASS: player has floor contact
PASS: wildlife spawned (36)
PASS: campfire exists
PASS: campfire lights with wood
PASS: campfire consumes 2 wood
PASS: berry pickup exists
PASS: berry pickup adds to inventory
PASS: HUD exists
PASS: message panel opens
PASS: message panel closes
PASS: day-night cycle exists
PASS: sun is lit at noon
PASS: save writes
PASS: save reads back
PASS: save applies
PASS: landmarks present (7)
PASS: camp discovery recorded
RESULT: 0 failure(s)
```

Coverage:

- Player scene instantiates and is grounded on the terrain at spawn.
- The terrain has a collision body and the player has floor contact.
- 36 animals spawn (14 deer, 22 rabbits, plus birds).
- Campfire exists, accepts 2 wood, lights and deducts fuel.
- Berry pickup exists and adds to inventory.
- HUD exists and its message panel opens and closes.
- Day/night cycle exists and the sun is lit at noon.
- Save writes, reads back and applies without error.
- Landmarks parent exists with 7 children; camp discovery is recorded.

### 2.3 Movement / traversal validation

```bash
godot --headless --path . res://tests/traversal.tscn
```

This test does not teleport across the bridge; it sets the camera yaw and holds
`move_forward`, letting the actual `CharacterBody3D` walk. Final recorded output:

```text
bridge end: (48.87082, 1.610838, 59.81777)
PASS: player crossed the bridge (x=48.87)
PASS: player stayed on the deck (y=1.61)
cabin end: (186.0, 19.52604, 43.69093)
PASS: player entered the cabin (z=43.69)
PASS: player is on the cabin floor (y=19.53)
RESULT: 0 failure(s)
```

Coverage:

- The player can walk from the west landing pad, up the ramp, across all 22
  deck planks and onto the east landing pad without falling into the river.
- The player can climb the cabin's stone access ramp, cross the porch and walk
  through the 1.8 m door opening onto the cabin floor.

This test caught two real bugs during development:

1. **Cabin porch was unreachable.** The porch sat about 1.6 m above the downhill
   yard and the old decorative steps had no walkable geometry. A 27.8° stone
   ramp with a matching collider was added.
2. **Ramp angles were passed in radians to a degree API.** `BuildKit.box()` and
   `BuildKit.collider()` use `rotation_degrees`; the first ramp was almost flat.
   The ramp angle was corrected to degrees and the traversal test then passed.

### 2.4 Performance probe

```bash
xvfb-run -a -s "-screen 0 1600x900x24" \
  godot --path . --rendering-driver opengl3 res://tests/perf_probe.tscn
```

Final recorded output with 52,000 grass instances:

```text
Vegetation: 1400 trees
Vegetation: 260 rocks
Vegetation: 52000 grass tufts
Vegetation: 1400 flowers
PERF fps=1.0 draw_calls=1263 objects=1514 primitives=3114382 static_mem_mb=96.9
```

**Interpretation.** The 1 FPS figure is the software llvmpipe rasterizer, not a
GPU. The meaningful figures are 1,263 draw calls, 1,514 objects, ~3.1 M
primitives and ~97 MB static memory. The scene is optimized for modest desktop
GPUs with MultiMesh vegetation, one terrain mesh, one collision shape, a single
2048 px shadow map and no volumetric/SSR effects.

If you need more headroom on very low-end hardware:

- Lower `grass_target` (currently 52,000) on the Vegetation node in
  `scenes/world/vegetation.tscn`.
- Lower `tree_target` (currently 1,400) or `rock_target` (260).
- Reduce `lights_and_shadows/directional_shadow/size` from 2048 to 1024.
- Reduce grass `visibility_end` (currently 240 m) in
  `scripts/world/vegetation_scatter.gd`.
- Disable shadows on distant tree MultiMeshes.

---

## 3. Screenshot QA

All captures use the real game scene, not mock-ups. The capture harness freezes
player physics, disables camera collision for composition, and hides the player
or HUD where noted.

```bash
xvfb-run -a -s "-screen 0 1600x900x24" \
  godot --path . --rendering-driver opengl3 res://tests/gameplay_capture.tscn

xvfb-run -a -s "-screen 0 1600x900x24" \
  godot --path . --rendering-driver opengl3 res://tests/title_capture.tscn
```

| Capture | What it verifies |
|---|---|
| `00_title.png` | Title layout, background image, menu readability |
| `10_camp_spawn.png` | Camp composition: tent, fire ring, logs, lantern, sign, grass, mountains |
| `11_campfire_lit.png` | Night lighting, flame, fire light on tent and logs |
| `12_bridge_deck.png` | Deck planks, railings, player scale, river below |
| `13_bridge_side.png` | Bridge silhouette, east/west ramp cuts, trail, no floating rocks |
| `14_cabin.png` | Cabin walls, roof, porch, ramp, windows and door opening |
| `15_stone_circle.png` | Monoliths seated on terrain, altar, grass clearing |
| `16_lake.png` | Lake water, shoreline, depth tint, distant hills |
| `17_title_vista.png` | Valley vista, lit campfire, forest and mountains |

### Visual issues found and fixed

- **Floating rock slabs** on the bridge slope: distant large rocks on very steep
  terrain read as floating against fog. Rock scatter now rejects slopes above
  0.5.
- **Camp lantern in front of the tent** blocking the composition: moved to the
  tent's west side.
- **Bridge floating rocks / clutter**: added vegetation clearings at the east
  approach and reduced berry scatter radius near the bridge.
- **Cabin porch unreachable**: replaced decorative steps with a walkable stone
  ramp (see traversal test).
- **Grass density vs performance**: reduced from 80,000 to 52,000 instances and
  enlarged the tuft slightly to keep the meadow lush.

---

## 4. Manual checks performed

- Project opens in the Godot editor and imports without missing-resource errors.
- Title screen buttons render and `Begin a New Journey` enters the world.
- Player spawns on the terrain, camera orbits, mouse capture works under Xvfb.
- Player walks, sprints, jumps, swims, takes fall damage and respawns.
- Campfire lights with wood; HUD inventory updates; sleep transition works.
- Bridge and cabin are traversable (automated).
- Save/load round-trip restores vitals, inventory, time, position, yaw and
  discoveries (automated).
- Day/night lighting changes; weather states apply; ambient audio streams load.
- Landmark discoveries trigger once and show banners.
- Wildlife wanders and flees; birds circle above the valley.

---

## 5. Known limitations

- **No GPU in the build sandbox.** FPS numbers are software-renderer figures
  and should not be used as hardware benchmarks.
- **No audio output device.** Audio is verified as loaded and wired, but not
  audibly balanced in this environment. Use the in-game volume sliders and your
  own speakers/headphones for final mix checks.
- **No web export tested.** The module targets desktop Compatibility. Web export
  would require the Web export template and may need `web_nothreads` settings;
  it is not part of this delivery.
- **No existing player project to merge against.** The swap-in contract and
  merge checklist are documented, but the actual merge into
  `Documents/SoftwareMasters/WILDBOUND` must be done on the machine that holds
  that project. Back up first.
- **Procedural low-poly art style.** The assets are intentionally stylized and
  generated in-project, not photoreal scans or marketplace models.

---

## 6. Re-running everything

```bash
cd /home/ubuntu/WILDBOUND

# 1. Reimport (after adding scripts/assets)
godot --headless --editor --path . --import

# 2. Logic tests
godot --headless --path . res://tests/validate.tscn
godot --headless --path . res://tests/traversal.tscn

# 3. Performance snapshot (needs a display)
xvfb-run -a -s "-screen 0 1600x900x24" \
  godot --path . --rendering-driver opengl3 res://tests/perf_probe.tscn

# 4. Screenshots (needs a display)
xvfb-run -a -s "-screen 0 1600x900x24" \
  godot --path . --rendering-driver opengl3 res://tests/gameplay_capture.tscn
xvfb-run -a -s "-screen 0 1600x900x24" \
  godot --path . --rendering-driver opengl3 res://tests/title_capture.tscn
```

Both test scenes print `PASS`/`FAIL` lines and exit with the failure count, so
they can be wired into CI directly.
