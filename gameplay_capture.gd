extends Node3D
## Developer utility: places the player at key landmarks and captures screenshots.
## Run with:
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 res://tests/gameplay_capture.tscn
##
## This is a QA / marketing tool, not part of the shipped gameplay loop. It
## disables camera collision so shots can be composed freely.

@export var capture_dir := "res://docs/screenshots/"
@export var width := 1600
@export var height := 900

var world: WildboundWorld
var player: WildboundPlayer
var terrain: WildTerrain
var hud: WildboundHUD


func _ready() -> void:
	get_window().size = Vector2i(width, height)
	world = $World as WildboundWorld
	# Pre-mark discoveries so the capture is not covered by banners.
	for id in ["camp", "ranger_cabin", "elder_stones", "old_bridge"]:
		GameState.discoveries[id] = true
	await get_tree().create_timer(1.2).timeout
	player = get_tree().get_first_node_in_group("player") as WildboundPlayer
	terrain = get_tree().get_first_node_in_group("terrain") as WildTerrain
	hud = world.get_node_or_null("HUD") as WildboundHUD
	if player == null or terrain == null:
		print("capture failed: missing player or terrain")
		get_tree().quit()
		return
	player.controls_enabled = false
	player.set_physics_process(false)
	player.camera_rig.set_enabled(false)
	# The rig normally pulls in when terrain or a prop is behind the player.
	# For composed shots we want the full arm length every time.
	player.camera_rig.spring_arm.collision_mask = 0
	if hud != null:
		hud.suppress_overlays()

	var shots := [
		{"name": "10_camp_spawn", "pos": Vector2(89, -5), "look": Vector2(82, 1), "hour": 8.4, "zoom": 6.2, "pitch": -0.12, "yaw_offset": -10.0, "hide_player": true},
		{"name": "11_campfire_lit", "pos": Vector2(89, -5), "look": Vector2(82, 1), "hour": 21.0, "fire": true, "zoom": 5.0, "pitch": -0.15},
		{"name": "12_bridge_deck", "pos": Vector2(31, 60), "look": Vector2(48, 60), "hour": 11.5, "y": 1.9},
		{"name": "13_bridge_side", "pos": Vector2(32, 60), "look": Vector2(48, 60), "hour": 10.5, "y": 8.0, "zoom": 6.0, "pitch": -0.45, "hide_player": true},
		{"name": "14_cabin", "pos": Vector2(186, 56), "look": Vector2(186, 46), "hour": 15.5},
		{"name": "15_stone_circle", "pos": Vector2(-181, 52), "look": Vector2(-168, 52), "hour": 9.5, "zoom": 4.8, "hide_player": true},
		{"name": "16_lake", "pos": Vector2(148, 238), "look": Vector2(148, 290), "hour": 17.2, "y": 2.5, "zoom": 6.5, "pitch": -0.12, "hide_player": true},
		{"name": "17_title_vista", "pos": Vector2(100, 16), "look": Vector2(76, -6), "hour": 17.3, "fire": true, "zoom": 7.0, "pitch": -0.1, "y_offset": 3.0, "hide_hud": true, "hide_player": true},
	]
	for shot in shots:
		TimeSystem.set_time(float(shot["hour"]))
		if shot.has("fire"):
			for fire in get_tree().get_nodes_in_group("campfires"):
				(fire as Campfire).light_fire()
		_place(shot)
		await get_tree().create_timer(0.7).timeout
		if hud != null:
			hud.suppress_overlays()
			hud.visible = not bool(shot.get("hide_hud", false))
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		image.save_png(ProjectSettings.globalize_path(capture_dir + str(shot["name"]) + ".png"))
		print("Captured ", shot["name"])
	get_tree().quit()


func _place(shot: Dictionary) -> void:
	var veg := world.get_node_or_null("Vegetation")
	if veg != null:
		veg.visible = not bool(shot.get("hide_vegetation", false))
	var terrain_mesh := world.get_node_or_null("Terrain/TerrainMesh")
	if terrain_mesh != null:
		terrain_mesh.visible = not bool(shot.get("hide_terrain", false))
	var from: Vector2 = shot["pos"]
	var look: Vector2 = shot["look"]
	var h := terrain.get_height(from.x, from.y)
	var y_override := float(shot.get("y", -9999.0))
	var y := y_override if y_override > -1000.0 else h + float(shot.get("y_offset", 0.02))
	player.visible = not bool(shot.get("hide_player", false))
	player.global_position = Vector3(from.x, y, from.y)
	player.velocity = Vector3.ZERO
	var direction := (look - from).normalized()
	var yaw := atan2(-direction.x, -direction.y) + deg_to_rad(float(shot.get("yaw_offset", 0.0)))
	player.camera_rig.set_yaw(yaw)
	player.camera_rig.rotation.x = float(shot.get("pitch", -0.14))
	player.camera_rig.set_zoom(float(shot.get("zoom", 4.2)))
	var camera := player.camera_rig.camera
	camera.h_offset = float(shot.get("h_offset", 0.0))
